# Common

An iOS app that helps U.S. adults learn and keep general knowledge, built on Wikipedia's Vital Articles (levels 1–5, 49,760 topics). "Common" is a working name.

- `App/`: SwiftUI app. `Packages/CommonCore/`: scheduling, answer checking, sessions, storage.
- `content/`: topic list and question batches. `docs/LEARNING.md`: the learning method and its evidence.

## Working here

- Make small commits and push straight to `main`. No pull requests.
- The repository is public. Never commit keys, signing details or personal information.
- `xcode-select` may point at the Command Line Tools: `export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.
- Core tests: `cd Packages/CommonCore && swift test`.
- UI tests, with screenshots: `tools/ui_test.sh <new folder>`.
- App: `tools/build_content.py && xcodegen`, then open `Common.xcodeproj`. The project file and `content.sqlite` are generated, so don't commit them.

## Interface

- Native Apple look: neutral surfaces, system type, subject colour only as an accent. Use `screenTitle`, `panel()` and `ActionStyle`.
- Keep interface text as short as possible: one or two words, no explanations. Questions and facts are exempt.

## "Continue the questions"

Follow `content/GUIDE.md`: Codex drafts on the Secondary account, you edit every batch. Subscription usage only, never credits or a paid API.
