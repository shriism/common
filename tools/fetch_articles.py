#!/usr/bin/env python3
"""Save the Wikipedia article for every topic, levels 1-5, to .build/articles.sqlite.

Reads Wikimedia's own English dataset file by file, keeps only our topics and deletes each file afterwards.
About 37 GB is downloaded, but only one file per worker is on disk at a time. Safe to stop and run again.

Setup: python3 -m venv .build/venv && .build/venv/bin/pip install duckdb
Usage: .build/venv/bin/python tools/fetch_articles.py [number of files]
"""
import concurrent.futures, hashlib, json, pathlib, shutil, sqlite3, sys, time, urllib.error, urllib.parse, urllib.request
import duckdb
from library import ARTICLES as DATABASE, ROOT, topics

REPO = "datasets/wikimedia/structured-wikipedia"
REVISION = "693ec78d0facb1bda16ed3356728f184cf2c4c83"
FOLDER = ROOT / ".build/wiki"
WORKERS = 4
SKIPPED = {"references", "external links", "see also", "further reading", "notes", "bibliography",
           "citations", "sources", "footnotes", "notes and references", "works cited"}
# Topics whose title is a list of meanings on Wikipedia, and the article meant by their place in the topic list.
PAGES = {
    "Cant": "Cant (language)", "Cheddar": "Cheddar cheese", "Eridanus": "Eridanus (constellation)",
    "Jamestown": "Jamestown, Virginia", "John Hughes": "John Hughes (filmmaker)", "Olaf Haraldsson": "Olaf II of Norway",
    "Paradiso": "Paradiso (Dante)", "Sublimation": "Sublimation (phase transition)", "Surprise": "Surprise (emotion)",
    "The Prime of Miss Jean Brodie": "The Prime of Miss Jean Brodie (novel)", "Thomas Peters": "Thomas Peters (revolutionary)",
}

def prose(part, depth=1):
    """Plain text of a section and everything inside it, with headings."""
    kind, name = part.get("type"), part.get("name") or ""
    if kind == "section" and name.lower() in SKIPPED: return ""
    lines = []
    if kind == "section" and name != "Abstract": lines.append(f"\n{'=' * (depth + 1)} {name} {'=' * (depth + 1)}")
    if part.get("value"): lines.append(("- " if kind == "list_item" else "") + part["value"])
    inner = [prose(p, depth + (kind == "section" and name != "Abstract")) for p in part.get("has_parts") or []]
    lines += [text for text in inner if text]
    return "\n".join(lines)

def fields(part):
    """The labelled values of an infobox, one per line."""
    if part.get("type") == "field" and part.get("name") and part.get("value"):
        return [f"{part['name']}: {part['value']}"]
    return [line for p in part.get("has_parts") or [] for line in fields(p)]

def files():
    url = f"https://huggingface.co/api/{REPO}/tree/{REVISION}/enwiki/data"
    with urllib.request.urlopen(url, timeout=60) as reply: return json.load(reply)

def download(file):
    path = FOLDER / pathlib.Path(file["path"]).name
    url = f"https://huggingface.co/{REPO}/resolve/{REVISION}/{file['path']}"
    for attempt in range(5):
        try:
            with urllib.request.urlopen(url, timeout=120) as reply, open(path, "wb") as out:
                shutil.copyfileobj(reply, out, 1 << 20)
            digest = hashlib.sha256()
            with open(path, "rb") as f:
                for block in iter(lambda: f.read(1 << 20), b""): digest.update(block)
            if digest.hexdigest() == file["lfs"]["oid"]: return path
            problem = "checksum mismatch"
        except OSError as error: problem = error
        print(f"  {path.name}: {problem}, trying again", flush=True)
        time.sleep(10 * (attempt + 1))
    raise RuntimeError(f"could not download {path.name}")

def extract(file, titles):
    path = download(file)
    try:
        db = duckdb.connect(config={"threads": 2, "memory_limit": "3GB"})
        db.execute("create table wanted as select unnest(?) as title", [titles])
        rows = db.execute("""select name, url, main_entity.identifier, description, infoboxes, sections, date_modified
                             from read_parquet(?) where name in (select title from wanted)""", [str(path)]).fetchall()
        db.close()
    finally: path.unlink(missing_ok=True)
    return [(name, url, item, about, "\n".join(line for box in json.loads(boxes or "[]") for line in fields(box)),
             "\n".join(filter(None, map(prose, json.loads(sections or "[]")))).strip(), str(changed)[:10])
            for name, url, item, about, boxes, sections, changed in rows]

def main():
    FOLDER.mkdir(parents=True, exist_ok=True)
    store = sqlite3.connect(DATABASE)
    store.execute("""create table if not exists articles
        (title text primary key, url text, item text, description text, infobox text, body text, modified text)""")
    store.execute("create table if not exists files (path text primary key)")
    titles = sorted({t["title"] for t in topics()})
    finished = {p for p, in store.execute("select path from files")}
    queue = [f for f in files() if f["path"] not in finished]
    if len(sys.argv) > 1: queue = queue[:int(sys.argv[1])]
    with concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        jobs = {pool.submit(extract, f, titles): f["path"] for f in queue}
        for count, job in enumerate(concurrent.futures.as_completed(jobs), 1):
            with store:
                store.executemany("insert or replace into articles values (?,?,?,?,?,?,?)", job.result())
                store.execute("insert into files values (?)", [jobs[job]])
            total = store.execute("select count(*) from articles").fetchone()[0]
            print(f"{count}/{len(queue)} files, {total}/{len(titles)} articles", flush=True)
    if len(sys.argv) == 1: fill(store, titles)

def article(title):
    """Plain text and URL of a Wikipedia article. Paced, and waits when asked to."""
    query = urllib.parse.urlencode(dict(action="query", prop="extracts|info", inprop="url", explaintext=1,
                                        redirects=1, titles=title, format="json", formatversion=2, maxlag=5))
    request = urllib.request.Request("https://en.wikipedia.org/w/api.php?" + query,
                                     headers={"User-Agent": "vital-articles-import/1.0"})
    for attempt in range(4):
        time.sleep(1.5)
        try:
            with urllib.request.urlopen(request, timeout=60) as response:
                reply = json.load(response)
            if "error" not in reply:
                page = reply["query"]["pages"][0]
                return page.get("extract", ""), page.get("fullurl", "")
            wait = 5
        except urllib.error.HTTPError as error:
            if error.code not in (429, 503): raise
            retry = error.headers.get("Retry-After", "")
            wait = int(retry) if retry.isdigit() else 15 * (attempt + 1)
        if wait > 120: break
        print(f"  Wikipedia asked us to wait {wait}s")
        time.sleep(wait)
    raise SystemExit("Wikipedia is limiting requests. Try again later.")

def fill(store, titles):
    """Topics renamed since the dataset was made come from Wikipedia itself, which follows redirects."""
    with store: store.execute("delete from articles where description = 'Topics referred to by the same term'")
    saved = {t for t, in store.execute("select title from articles")}
    for title in (t for t in titles if t not in saved):
        body, url = article(PAGES.get(title, title))
        if not body:
            print(f"no article: {title}", flush=True)
            continue
        if title in PAGES: url = "https://en.wikipedia.org/wiki/" + urllib.parse.quote(PAGES[title].replace(" ", "_"), safe="(),")
        with store:
            store.execute("insert into articles values (?,?,'','','',?,?)", (title, url, body, time.strftime("%Y-%m-%d")))
    print(f"{store.execute('select count(*) from articles').fetchone()[0]}/{len(titles)} articles after filling gaps", flush=True)

if __name__ == "__main__": main()
