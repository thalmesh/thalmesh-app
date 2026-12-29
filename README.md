# Thalmesh app

The iPhone and Mac app for [Thalmesh](https://github.com/thalmesh/thalmesh): talk to your agents and your
assistant, answer their questions and permission requests, on any Thalmesh host or cluster you run.

The app is a node of its own in each host's mesh. It talks to your hosts only, end to end encrypted, through
the [Swift client](https://github.com/thalmesh/thalmesh/tree/main/client/swift). Its identity key stays in the
Secure Enclave of the device.

> Work in progress. The screens run against a demo host built into the app; the Thalmesh adapter follows.

## Layout

| Path | What |
|---|---|
| `App` | The iPhone and Mac app shells (Xcode project, shared code, UI tests, build settings) |
| `scripts` | Build and UI test scripts for the apps |
| `Sources/ThalmeshAppUI` | The screens: chats list, chat, cards, app shell, lock cover |
| `Sources/ThalmeshAppCore` | Models, stores and `HostLink`, the app's port to one host; `DemoHost`, an in-app host with invented content |
| `Tests/ThalmeshAppCoreTests` | Tests of the core, run with `swift test` |

## Build and test

```sh
swift build
swift test
```

The package needs Swift 6 tools (Xcode 16 or later) and builds for macOS 14 and iOS 17. The apps need Xcode 26
(the UI tests run on the iPhone 17 simulator).

## Run the app

```sh
scripts/ios-build.sh            # iPhone app for the simulator, unsigned
scripts/ios-test.sh [TestName]  # UI tests on the iPhone 17 simulator, headless
scripts/mac-build.sh            # Mac app, unsigned
```

Open `App/ThalmeshApp.xcodeproj` in Xcode to run it. The app connects a demo host built into it; launch a Debug
build with `-uiTesting` for the fast, unlocked variant the UI tests use (Debug only: a release build ignores it).

## Signing

Copy `App/Config/Signing.local.xcconfig.example` to `App/Config/Signing.local.xcconfig` for your team and bundle id
prefix. Nothing in this repository signs: team ids, bundle ids of a deployment and hosts come from a private file of
the person who builds a release, never from here.

## License

AGPL-3.0, see [LICENSE](LICENSE).
