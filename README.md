# Common

General knowledge you'll actually remember. An iOS app that teaches the essentials of Wikipedia's [Vital Articles](https://en.wikipedia.org/wiki/Wikipedia:Vital_articles) with flashcards and spaced repetition.

## Run it

Needs Xcode 26 or later, Python 3 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
tools/build_content.py
xcodegen
open Common.xcodeproj
```

To run on your own iPhone, choose your team under Signing & Capabilities.

## More

- [How it teaches](docs/LEARNING.md)
- [Writing flashcards](content/GUIDE.md)

The topic list comes from Wikipedia contributors, under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Flashcards are written in original wording, and each fact links to its source article.
