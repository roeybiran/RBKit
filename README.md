# RBKit

Utilities for developing Mac apps with Swift.

## Development setup

[rb-swiftlint](https://github.com/roeybiran/rb-swiftlint) runs on every build of this package, so lint and formatting violations fail it. Apps that depend on RBKit by URL don't get the plugin.

To fix formatting:

```sh
swift package --allow-writing-to-directory "$PWD" rb-format
```

## Contents

Everything lives in the single `RBKit` module:

- **AXKit** (`Sources/RBKit/Features/AXKit`): a type-safe wrapper around `AXUIElement.h`.
- **OutlineViewDiffable**: a diffable data source for `NSOutlineView`.
- **CrashReporterKit**, **InputSourceKit**, **LoginItemKit**, **CommandPalette**, **SettingsKit**, **RBUILib**: app building blocks.
- Feature clients (AppWatcher, EventTapManager, HotKeyManager, FuzzyKit, FrecencyKit, PathWatcher, …), extensions and views.

`RBKitTestSupport` provides shared test helpers and mocks.

### Opt-in libraries

These are separate products. Importing `RBKit` never compiles or links them or their dependencies:

| Product | Adds |
|---|---|
| `HotKeyRecorder` | ComposableArchitecture |
| `LicenseKit` | ComposableArchitecture |
| `PermissionsKit` | ComposableArchitecture |
| `OnboardingKit` | ComposableArchitecture, PermissionsKit, RBAnalytics |
| `RBAnalytics` | TelemetryDeck |
| `RBMenuBarApp` | LicenseKit, OnboardingKit, PermissionsKit, RBAnalytics, SparkleExtras |
| `SparkleExtras` | Sparkle |

The `RBKitDemo` app (`RBKitDemo/RBKitDemo.xcodeproj`) has a page for each area.

## Logging

Every module logs to the `com.roeybiran.RBKit` subsystem, with the feature's name as the category (`AppWatcher`, `FrecencyKit`, `LoginItemKit`, `OutlineViewDiffable`, `SparkleManager`, `SymbolicHotKeysClient`, `ToastView`). Errors are always logged.

Verbose tracing is off by default. Turn it on per category in the host app:

```sh
defaults write <bundle-id> RBKitVerboseLogging -array AppWatcher OutlineViewDiffable
```

Watch it with:

```sh
log stream --level debug --predicate 'subsystem == "com.roeybiran.RBKit"'
```

## Clients with opaque CF handles

Clients that hand out opaque system objects (`CFMachPort`, `CFRunLoopSource`, `AXUIElement`, `AXObserver`, `TISInputSource`, …) all follow one shape, in `Sources/RBKit/Dependencies/<Name>Client/`:

- **`<Name>ClientProtocol`**: `Sendable`. Each handle is an `associatedtype` constrained to `Hashable & Sendable`, never `AnyObject`. Feature code is generic over the client, so it only knows a handle is `Hashable`: it can't hold one weakly or compare it with `===`. Those behave differently for CF objects than for mocks, and the compiler now rejects them.
- **`<Name>ClientLive`**: a `struct` whose handle typealiases are the real CF types. It forwards each call to the system API and is the only place that deals with `Unmanaged` ownership and bridging casts.
- **`<Name>ClientMock`**: a `final class` with one `public nonisolated(unsafe) var _method` closure per method, each with a harmless default.
- **Handle mocks** (`MachPortMock`, `RunLoopSourceMock`, `UIElementMock`, `ObserverMock`, `UIElementValueMock`, `TextInputSourceMock`): `public final class …: Hashable, Sendable` with an `id`, equal when their `id`s are equal.
- **`<Name>ClientKey`**: `liveValue` is the live client, `testValue` the mock.

In Live and Mock, a concrete handle type appears only on its `typealias` line; signatures and closure types use the associated type's name (`MachPort`, `RunLoopSource`, …).

## AXKit

### Testability

Because `AXUIElement.h` uses opaque CF types, testing is nearly impossible without resorting to mocks. The AX client is generic mainly for this purpose, and RBKit ships a complete mock implementation (`AXClientMock`, `UIElementMock`, `ObserverMock`).

#### Usage

In your app, you'll typically create a generic class that wraps over `AXClientProtocol`. That class should return native Swift types relevant to your domain. For example:

```swift
import RBKit

struct MenuItem {
  let title: String
}

class MenuService<AXClient: AXClientProtocol> {
  let client: Client

  init(client: Client) {
    self.client = client
  }

  func getMenuItems(for application: pid_t) throws -> [MenuItem] {
    let appElement = client.application(pid: application)
    let menuBar = try client.attributeValue(element: appElement, for: client.menuBar)
    // ... convert to MenuItem array
    return []
  }
}
```

In production, you'll use `AXClientLive`:

```swift
let service = MenuService(client: AXClientLive())
```

#### Testing with mocks

When testing your class, inject `AXClientMock` and override the `var _closures` (not the methods). The mock exposes configurable closures for every protocol method:

```swift
import RBKit
import Testing

@Test
func getMenuItems_shouldReturnMenuItems() throws {
  let mock = AXClientMock()
  let mockElement = UIElementMock(id: "menu-bar")
  
  // Override the closure, not the method
  mock._application = { pid in UIElementMock(id: "app-\(pid)") }
  mock._attributeValue = { element, attribute, value in
    value.pointee = mockElement
    return .success
  }
  
  let sut = MenuService(client: mock)
  let items = try sut.getMenuItems(for: 12345)
  // Assert on items...
}
```

**Important**: Always override the `var _closures` (like `_application`, `_attributeValue`, etc.), not the protocol methods themselves. The mock methods delegate to these closures, allowing you to control behavior in tests.

### References

- [/System/Library/Accessibility/AccessibilityDefinitions.plist](/System/Library/Accessibility/AccessibilityDefinitions.plist) (a snapshot is in `Scripts/`; see `Scripts/generate_accessibility_types.sh`)

### Acknowledgements

- [AXSwift](https://github.com/tmandry/AXSwift)
