# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

SwiftUI currency converter ("câmbio.") that reads live quotes from the free AwesomeAPI (`https://economia.awesomeapi.com.br`). It has no third-party dependencies. It targets Xcode 27 with a 27.2 deployment target, and the screens are built from a Figma design.

## Commands

There is one scheme, `currencyConversionApp`. Tests run on an iOS Simulator. Any available iPhone works; `iPhone 17e` is an example.

```bash
# Build
xcodebuild build -project currencyConversionApp.xcodeproj -scheme currencyConversionApp -destination 'platform=iOS Simulator,name=iPhone 17e'

# All tests
xcodebuild test -project currencyConversionApp.xcodeproj -scheme currencyConversionApp -destination 'platform=iOS Simulator,name=iPhone 17e'

# One suite / one test (Swift Testing: Target/Suite/function())
xcodebuild test -project currencyConversionApp.xcodeproj -scheme currencyConversionApp -destination 'platform=iOS Simulator,name=iPhone 17e' -only-testing:'currencyConversionAppTests/ExchangeRateTests'
xcodebuild test -project currencyConversionApp.xcodeproj -scheme currencyConversionApp -destination 'platform=iOS Simulator,name=iPhone 17e' -only-testing:'currencyConversionAppTests/ExchangeRateTests/converteMultiplicandoPelaTaxa()'
```

In the test output, the XCTest summary always says `Executed 0 tests`. The real results are the Swift Testing lines below it (`◇ Test … started`, `✔ Test run with N tests … passed`).

No linter or formatter is configured.

## Project file

`currencyConversionApp.xcodeproj/project.xcproj` uses the new text-based Xcode project format, and both targets point at whole folders (`"kind": "folder"`). Any file you add under `currencyConversionApp/` or `currencyConversionAppTests/` joins its target automatically, so the project file doesn't need editing when you add files.

Two build settings shape how the code is written:
- **App target:** `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and approachable concurrency are on (Swift 5 language mode). Types are `@MainActor` by default, so there are no explicit annotations.
- **Test target:** it has no default isolation, so test suites and test doubles are marked `@MainActor` explicitly. That includes structs nested inside a `@MainActor` test double, because nested types don't inherit the isolation. Without it, a synthesized `==` uses the app types' MainActor-isolated `Equatable` and the compiler warns.

The project's development language is `pt-BR`. The app has no other localization, so this is what makes iOS run it in Portuguese. As a result, system-formatted dates come out in Portuguese ("Seg", "27 de nov."), as do system controls. If you change it back to `en`, they render in English even on a pt-BR device.

## Architecture

The app uses Clean Architecture with dependencies pointing inward: `Presentation → Domain ← Data`. `App/` wires everything together.

- **Domain/** has no SwiftUI or network imports.
  - **Entities:** `Currency` (a fixed list in `Currency.supported`), `CurrencyPair`, `CurrencyQuote` (a published quote) and `ExchangeRate` (a rate that may be derived and that owns `convert`).
  - **History entities:** `RatePoint`, `RateChange` and `RateHistory`. `RateHistory` holds daily closes in chronological order and owns the chart math: `points(last:)`, `change(overLast:)` and `dailyChanges`.
  - **Repository protocols:** there are two, kept separate on purpose (interface segregation).
    - **`CurrencyQuoteRepository`:** a single requirement, `latestQuotes(for: [CurrencyPair])`.
    - **`RateHistoryRepository`:** `dailyRates(for:count:)`, which returns chronological closes, or an empty list when the pair doesn't exist.
  - **Use cases:** structs with an `execute` method.
    - **`FetchExchangeRateUseCase`:** asks for both directions of a pair in one call and falls back to `1 / inverse.bid`. It throws `ExchangeRateError.unavailable` when neither direction exists.
    - **`FetchRateHistoryUseCase`:** follows the same rule. It inverts every point when only the reverse pair exists, and it throws `unavailable` for identical currencies or for fewer than 2 points.
- **Data/** implements the repository against AwesomeAPI, using `HTTPClient`. `URLSession` conforms to `HTTPClient` directly, and tests replace it with a stub.
  - **Key API quirk:** `/json/last/A-B,C-D` returns 404 for the whole request if any one pair doesn't exist. `AwesomeAPIQuoteRepository` therefore loads `/json/available` first and requests only pairs that are listed. That list is cached once per session as a `Task`, so concurrent callers share one request, and it is cleared if the request fails.
  - **Matching responses:** response keys look like `"USDBRL"`. Quotes are matched back to the requested pairs by `code`/`codein`.
  - **`QuoteDTO.toDomain`:** parses the API's string fields with the `en_US_POSIX` locale. It turns `pctChange` from a percentage into a fraction (÷100) and throws on non-numeric values instead of dropping them.
  - **One adapter, two protocols:** `AwesomeAPIQuoteRepository` implements both repository protocols, so they share the cache of available pairs. `AppContainer` keeps one instance and passes it as both.
  - **History endpoint:** `/json/daily/A-B/N` returns the latest N closes, newest first and **business days only**, and gives 404 for unknown pairs. It is checked against `/json/available` and decoded with `DailyQuoteDTO`. Only the first item of the response has `code`/`codein`.
- **Presentation/** holds SwiftUI views and `@Observable` view models.
  - **View models:** each takes ready-made use cases in `init` and exposes a state enum (`loading` / `loaded` / `unavailable` / `empty` / `failed`).
  - **Reloading:** views reload with `.task(id:)`, keyed on the current pair or the selected currency.
  - **Stale results:** view models drop results that arrive too late. `isStillRelevant` checks `Task.isCancelled` and whether the selection is still the same.
  - **Converting amounts:** typing an amount never triggers a request. The rate is fetched only when the pair changes, and the conversion is recalculated locally.
  - **Home charts:** the charts in `Presentation/Home/Charts/` reload with `.task(id: historyQuery)`, keyed on pair plus period.
    - **Periods:** the line chart uses the selected `HistoryPeriod` (7, 30 or 90 closes). The daily-change bars always show the last `HomeViewModel.dailyChangeCount` (7) closes.
    - **Requests:** one request serves both charts, for `max(period, 7) + 1` closes. The extra close is the baseline for the first daily change.
    - **Drawing:** charts use Swift Charts with an index-based x axis, so weekends leave no gaps. Lines use `.interpolationMethod(.monotone)`, which is smooth without overshooting real values. Values are converted with `Decimal.doubleValue` only at the moment of plotting.
  - **Wide screens:** when `horizontalSizeClass == .regular` (iPhone Duo opened, iPad), `HomeView` shows the Home column and a `QuoteListView` side by side, in two equal halves so the split matches the Duo's fold. It also hides "De olho no câmbio" there, since it would duplicate the list. With `.compact` (Duo closed, regular iPhones) it keeps the single column. The Home column stays the same view in both layouts, so opening or closing the device keeps its state. A pushed "Ver todas" is popped when the layout widens.
    - **Checking the Duo:** `simctl` can't open the Duo's hinge, so check the open layout in the Simulator's own UI or on an iPad running iOS 27.2.
  - **Theme:** `ThemeViewModel` holds the chosen `AppTheme`, saved through `ThemeRepository` (`UserDefaults`). `nil` means no choice yet, so the app follows the device. `MainTabView` applies it with `.preferredColorScheme`, and `HomeView` only receives an `onSelectTheme` closure for its `ThemeToggleButton`. `AppContainer` keeps a single `ThemeViewModel` so both refer to the same one.
    - **Animated switch:** `ThemeTransition` cross-dissolves the change with a window snapshot. It exists because SwiftUI doesn't animate `preferredColorScheme` or the asset catalog's dynamic colors: the old appearance is frozen with `snapshotView(afterScreenUpdates:)`, the theme changes, and the snapshot fades out with `UIView.animate` (0.3 s). Reduce Motion makes the change instant. `AppContainer` wraps `themeViewModel.select` in it.
- **App/AppContainer** is the composition root and the only place that knows concrete types. Views never build their dependencies. For example, `HomeView` receives a `makeQuoteList` factory closure and pushes it through its own `NavigationStack` with a `Route` enum. `QuoteListView` has no `NavigationStack` of its own.

## Conventions

- **Money:** use `Decimal` for all amounts, never `Double`.
  - **Colors and arrows:** decide the color or arrow for a change from the rounded value the screen shows, `percentChange.rounded(toPlaces: 4)`. That way a change displayed as 0.00% isn't colored red.
  - **Locale:** `HomeViewModel` takes a `Locale` for parsing and formatting, and tests pin it to `pt_BR`, as in `"1.000,00"`.
- **Language:** identifiers are in English. Doc comments, UI strings and test function names are in Brazilian Portuguese, with test names written as camelCase descriptions such as `converteComATaxaCarregada`. Keep that split.
- **Colors:** use the named colors in `Assets.xcassets/Colors` through the generated asset symbols (`.brand`, `.positive`, `.textPrimary`, `.appBackground`, `.chartLabel`, …) rather than literal colors. Every color has a light and a dark variant, so a new colorset needs both. For card surfaces, and for content on top of a `.brand` or `.positive` fill, use `.cardBackground` instead of `.white`.
- **Cards:** use `.cardStyle(cornerRadius:)` from `Presentation/Shared` for the bordered card look. The converter uses a radius of 24 and the charts use 20.
- **Previews:** use `PreviewQuoteRepository`, which is wrapped in `#if DEBUG` like the previews that depend on it.
- **Tests:** they use Swift Testing (`@Test`, `#expect`, `#require`), not XCTest.
  - **`QuoteRepositorySpy`:** test double for use cases and view models. It records `receivedPairs` and `callCount`.
  - **`RateHistoryRepositorySpy`:** answers per pair through `pointsByPair` and records each request's pair and count. It is used together with `RatePoint.fixture(day:rate:)`.
  - **`HTTPClientStub`:** test double for the repository. It returns canned JSON based on a URL path fragment.
  - **`CurrencyQuote.fixture(...)`:** builds test data.
  - **JSON samples:** the repository tests embed trimmed copies of real AwesomeAPI responses.
- **Unfinished tabs:** the "Favoritas" and "Histórico" tabs in `MainTabView` are placeholders that show "Em breve".

## Known console noise

When you run the app from Xcode, opening or closing **any** `Menu` logs these messages: the converter's currency pickers, the chart's period selector, and the toolbar picker in "Ver todas".

```
[UILog] Called -[UIContextMenuInteraction updateVisibleMenuWithBlock:] while no context menu is visible. This won't do anything.
[DebugAssertion] Decomposition of 'bounds' / 'position' was requested on layer (delegate UIViewInProcessLayerAnimationCoordinator) while a composite animation is already running on it.
```

They are internal UIKit debug warnings from the iOS 26/27 animation that morphs a menu out of its button and back. They are not app bugs. The system-styled toolbar menu logs them too, and actions that change app state, such as swap, reloads or typing, never do. They only appear when `os_log` is mirrored to the console, as Xcode does with `OS_ACTIVITY_DT_MODE`.

To deal with them:
- Leave them alone. Don't replace `Menu { Picker }` just to silence them.
- Don't set `OS_ACTIVITY_MODE=disable`, because that hides every log.
- To declutter the Xcode console, use **Hide Similar Items** or the filter `-DebugAssertion`.

`Lexicon creation for pt_BR failed`, logged when a text field gets focus, is also simulator-only noise. The simulator lacks the pt-BR keyboard dictionary.
