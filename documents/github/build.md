# Build from source

You need Xcode (tested with Xcode 27.2), [XcodeGen](https://github.com/yonaskolb/XcodeGen), an Apple developer team for signing and an "Apple Development" certificate (Xcode > Settings > Accounts).

1. Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and enter your team ID as `DEVELOPMENT_TEAM`.
2. Run:

```bash
xcodegen generate && xcodebuild -project RapidFileCreator.xcodeproj -scheme RapidFileCreator -configuration Debug -derivedDataPath build/dd build
```

The app is then in `build/dd/Build/Products/Debug/`. Move it to the Applications folder before you open it.

Tests: `swift test --package-path Core`
