# pointfreeco-swift-dependencies

A fork of [pointfreeco/swift-dependencies](https://github.com/pointfreeco/swift-dependencies) 1.17.2: its API over rule.codes' packages. Not affiliated with pointfreeco.

The original is the work of pointfreeco, under the MIT licence, and is available at the link above. Its code in this fork keeps that licence and its notice (`LICENSE-MIT`). rule.codes' own code is under the AGPL 3.0 only, so the package as a whole is under the AGPL 3.0 (`LICENSE`), or under the [commercial licence](https://rule.codes/licence), which is not on sale yet.

The API of Point-Free's [swift-dependencies](https://github.com/pointfreeco/swift-dependencies) 1.17.2, over rule.codes' [dependency](https://github.com/rule-codes/dependency).

Code that is written against Point-Free's library builds against this one when its manifest changes the lines below. The modules are still `Dependencies`, `DependenciesMacros` and `DependenciesTestSupport`, and Point-Free's own tests pass against it, unchanged.

| Point-Free's name | What gives it here |
|---|---|
| The values in scope: `DependencyValues._current`, and what `withDependencies`, `withEscapedDependencies` and `@Dependency` bind for an operation | `Dependency.Scope` of rule.codes' dependency. There is one scope. rule.codes code inside a `withDependencies` reads the same mode and the same root. Point-Free-style code inside `Dependency.Scope.with(mode:)`, or under the `.dependencies` trait of `Dependency Test Support`, reads that mode as its context and keeps its defaults in that root |
| `DependencyValues`: the overrides, `merging`, the context a scope sets | A `Dependency.Values`, which the struct wraps. The context that was set is its mode, read back with `Dependency.Scope.chosen` |
| A default value, made once and kept; a value set by `prepareDependencies`; whether a dependency was read; `resetCache()` | A `Dependency.Context.Root`, its `keeps(_:mode:)` and its `clear()`. There is one root for each Swift Testing test and one for XCTest, emptied when a test case starts |
| The context without a scope: test values in a test, preview values in a preview | `Dependency.Context.detect()` of rule.codes' [environment](https://github.com/rule-codes/environment) |
| `date` | `now` of rule.codes' [clock](https://github.com/rule-codes/clock) (`Clock Dependency`), read as `Date(now)` through `Time Foundation Integration`. `DateGenerator` is Point-Free's type |
| `uuid` | `uuid` of rule.codes' [ietf-rfc-9562](https://github.com/rule-codes/ietf-rfc-9562) (`IETF RFC 9562 Dependency`), given as a Foundation `UUID`. `UUIDGenerator` is Point-Free's type, and `UUID(Int)` stays here |
| `withRandomNumberGenerator` | `random` of rule.codes' [random](https://github.com/rule-codes/random) (`Random Dependency`). The generator that the closure gets reads from it |
| `locale`, `preferredLocales` | Foundation's locales, as Point-Free gives them. A value that `withDependencies` sets is also set as `locale` and `preferredLocales` of rule.codes' [locale](https://github.com/rule-codes/locale) (`Locale Dependency`). A Foundation locale that rule.codes' `Locale` cannot hold (variants, extensions) keeps its language, script and region there |
| `timeZone` | `timeZone` of rule.codes' [time](https://github.com/rule-codes/time) (`Time Dependency`). A zone rule cannot become a Foundation `TimeZone`, so this package keeps the Foundation zone and sets the rule from it |
| `continuousClock`, `suspendingClock` | `continuousClock` and `suspendingClock` of rule.codes' [clock](https://github.com/rule-codes/clock). A Point-Free clock that is set is wrapped. The test value is `UnimplementedClock` of the fork [pointfreeco-swift-clocks](https://github.com/rule-forks/pointfreeco-swift-clocks) |
| `mainQueue`, `mainRunLoop` | Point-Free's keys over the fork [pointfreeco-combine-schedulers](https://github.com/rule-forks/pointfreeco-combine-schedulers) |
| `DependencyKey`, `TestDependencyKey`, `DependencyContext`, `@Dependency`, `withDependencies(from:)`, the issues the library reports | Point-Free's code. A Point-Free key is not a `Dependency.Key`: its default `testValue` reports an issue, a key without a live value is served in a live context with an issue where dependency stops the program, and the key type need not be `Sendable` |
| The rule that a dependency is prepared once and not after it was read | Point-Free's code, with a table of which preparation set a dependency: a root of dependency takes the latest prepared value |
| `calendar`, `urlSession`, `notificationCenter`, `openURL`, `assert`, `assertionFailure`, `precondition`, `fireAndForget` | Point-Free's code: rule.codes holds no such value ([rule-codes/Issues#162](https://github.com/rule-codes/Issues/issues/162)). `calendar` is the Foundation `Calendar`, not `Calendar<Date>` of rule.codes' calendar |
| `context` | `Dependency.Context` of rule.codes' dependency, as `DependencyContext` |
| The SwiftUI parts (`Dependency` as a `DynamicProperty`, `EnvironmentValues.dependencies`, `dependency(_:_:)` on `View` and `Scene`, the preview traits), the deprecated names, the XCTest observer | Point-Free's code |
| `DependenciesMacros`: `@DependencyClient`, `@DependencyEndpoint`, `@DependencyEntry` | Point-Free's code, over [swift-syntax](https://github.com/swiftlang/swift-syntax) |
| `DependenciesTestSupport`: `.dependency(_:_:)`, `.dependency(_:)`, `.dependencies`, `.dependencies { }`, `@Dependency(_:as:)` | Point-Free's code |
| `SWIFT_DEPENDENCIES_CONTEXT` | Point-Free's code |

```swift
// Point-Free's package
.package(url: "https://github.com/pointfreeco/swift-dependencies", from: "1.17.2")
.product(name: "Dependencies", package: "swift-dependencies")

// This fork
.package(url: "https://github.com/rule-forks/pointfreeco-swift-dependencies", branch: "main")
.product(name: "Dependencies", package: "pointfreeco-swift-dependencies")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, so the `package:` name changes in every product the manifest takes from it. Where another dependency still takes `https://github.com/pointfreeco/swift-dependencies`, the root package also sets a mirror, and SwiftPM fetches this fork in its place. SwiftPM matches the address as the other dependency writes it, with or without `.git` at the end, so set the line that fits, or both:

```sh
swift package config set-mirror --original https://github.com/pointfreeco/swift-dependencies --mirror https://github.com/rule-forks/pointfreeco-swift-dependencies
swift package config set-mirror --original https://github.com/pointfreeco/swift-dependencies.git --mirror https://github.com/rule-forks/pointfreeco-swift-dependencies
```

A dependency that names a version of the upstream then takes this fork's `main` as well, because the root package names that branch. A scratch package on Linux with Swift 6.4.2 proved these lines on 14 December 2026: with the mirror it builds, and without it SwiftPM refuses two packages with the same modules.

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It needs Swift 6.4 and macOS, iOS, tvOS, watchOS or visionOS 27, or Linux. Point-Free's 1.17.2 also asks for Swift 6.4, with macOS 12, iOS 15, tvOS 15 and watchOS 9. Windows, Android and WebAssembly are not checked. The traits are Point-Free's: `Clocks`, `CombineSchedulers`, `Foundation` and `FoundationNetworking`, all on by default.

No rule.codes package depends on this one.

## Beside rule.codes' own code

- A file that imports both `Dependencies` and rule.codes' `Dependency` finds the names `Dependency` and `withDependencies` ambiguous. `Dependencies` does not re-export `Dependency`.
- `withDependencies` sets a value for Point-Free-style code and for rule.codes code. `prepareDependencies` of the context, `date`, `uuid`, `withRandomNumberGenerator`, `locale`, `preferredLocales`, `timeZone`, `continuousClock` and `suspendingClock` sets Point-Free's key only, not the value that rule.codes code reads.
- In a test, a dependency that nobody set reports an issue when Point-Free-style code reads it, as in Point-Free's library. rule.codes code that reads its own `now`, `uuid`, `random` or clock gets that package's test value.

## What differs from Point-Free's package

- `DependencyValues.$_current` does not exist. Point-Free's `_current` is a `@TaskLocal`, so its `$_current` is a `TaskLocal` that binds a scope of its own. Here the scope is `Dependency.Scope`, and `_current` is a computed property. Use `withDependencies { $0 = values } operation: { }` where Point-Free's code calls `DependencyValues.$_current.withValue(values) { }`. Swift does not take a property wrapper on a static property here, and only a macro can declare a name that starts with `$`.
- spi `CachedValues.lock`: the cache's state is a value in a `Mutex`, and no lock is held while a value is made, so there is no lock to hand out. `cachedValues.cached` holds which preparation set a dependency, not the values; the values are in the roots. Emptying `cached` by hand does not empty the roots; `resetCache()` does.

## Notice

The names, documentation and the code marked above as Point-Free's are Point-Free's, under the MIT licence in `LICENSE-MIT`. Each file that comes from the upstream keeps its header.

## License

- rule.codes' own code: the AGPL 3.0 only (`LICENSE`), or the [commercial licence](https://rule.codes/licence), which is not on sale yet.
- The original's code: the MIT licence (`LICENSE-MIT`).
