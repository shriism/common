"""Shared helpers for reading the topic list and question batches."""
import csv, json, pathlib, re, time, urllib.error, urllib.parse, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent

def topics():
    """All topics, most important first. Extras of ours come first within a level."""
    rows = []
    for name in ("extra_topics.tsv", "topics.tsv"):
        with open(ROOT / "content" / name, newline="") as f:
            rows += [{**r, "level": int(r["level"])} for r in csv.DictReader(f, delimiter="\t")]
    return sorted(rows, key=lambda r: r["level"])

def batches(*drafts):
    """Yields (path, topic entry) for every written topic, then for any draft files."""
    for path in [*sorted((ROOT / "content/batches").glob("*.json")), *map(pathlib.Path, drafts)]:
        for entry in json.loads(path.read_text()):
            yield path, entry

def slug(title):
    return re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")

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
