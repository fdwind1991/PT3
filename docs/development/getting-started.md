# Getting Started

1. Read `AGENTS.md`.
2. Read `docs/project/product-vision.md`.
3. Run `git status`.
4. Build the Swift package:

```sh
swift build
```

5. Run focused tests for the area you are changing.

6. Run the current SwiftUI app shell on macOS for local preview:

```sh
scripts/run-mac-preview.sh
```

The preview runner opens the Today-first PT 3.0 shell with the floating capsule navigation. It is the current way to visually inspect the UI until a real iOS app target exists.

Xcode iOS/watchOS project setup is pending. Do not invent iOS/watchOS schemes until the project file exists.
