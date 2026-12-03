# câmbio.

A SwiftUI currency converter for iOS that reads live quotes from the free [AwesomeAPI](https://economia.awesomeapi.com.br). Built as a study of Clean Architecture end to end — no third-party dependencies, and no shortcuts on money math.

<!-- Add a screenshot when you have one: ![Home screen](docs/screenshot.png) -->

## What it does

- Converts between 11 currencies (BRL, USD, EUR, GBP, JPY, CAD, CHF, AUD, CNY, ARS, BTC) with a one-tap swap. Typing never triggers a request: the rate is fetched when the pair changes, and the conversion is recalculated locally.
- Shows a smoothed line chart of the quote over 7, 30 or 90 business days, plus a bar chart of the last 7 daily changes. A single request feeds both charts.
- Keeps a "De olho no câmbio" watchlist (USD and EUR against BRL), with a "Ver todas" screen listing every supported currency against a base of your choice.
- Gives every screen explicit loading, unavailable and failed states, with retry and pull to refresh.

## Requirements

Xcode 27 or later, targeting iOS 27.2. Swift 5 language mode with approachable concurrency and `MainActor` as the default actor isolation. No packages, no generated code.

## Architecture

```
Presentation  ──→  Domain  ←──  Data
   SwiftUI            rules        AwesomeAPI
   @Observable        protocols    URLSession
```

Dependencies point inward. `Domain` imports only `Foundation`, so the conversion rules and the chart math are testable without a screen or a network. `App/AppContainer` is the composition root and the only place that knows concrete types.

| Layer | Holds |
|---|---|
| `Domain` | Entities (`Currency`, `CurrencyPair`, `ExchangeRate`, `CurrencyQuote`, `RateHistory`, `RatePoint`), two repository protocols, and four use cases with an `execute` method |
| `Data` | The `HTTPClient` protocol (`URLSession` conforms directly), the endpoint builder, DTOs, and one adapter implementing both repository protocols |
| `Presentation` | `@Observable` view models exposing state enums, the SwiftUI views, and `cardStyle` plus Decimal helpers in `Shared/` |
| `App` | `AppContainer` and the `@main` entry point |

`HomeView` receives a factory closure (`makeQuoteList`) instead of the container, so it can push `QuoteListView` without knowing how to build it. `QuoteListView` has no `NavigationStack` of its own — it is stacked on the Home one.

## Design decisions worth knowing

- **`Decimal` everywhere, `Double` only at the pixel.** All money and rates are `Decimal`; `Double` appears just where Swift Charts needs it, in `Decimal+Double`.
- **The inverse pair is a first-class fallback.** `FetchExchangeRateUseCase` asks for both directions in one request and falls back to `1 / inverse.bid`. `FetchRateHistoryUseCase` inverts *every* point when only the reverse pair exists.
- **The API quirk stays in `Data`.** `/json/last/A-B,C-D` returns 404 for the whole request if any one pair doesn't exist, so the repository reads `/json/available` first and requests only the pairs that are listed. That is a limitation of the source, not a business rule.
- **The cache stores a `Task`, not a value.** The available-pairs list is downloaded once per session; concurrent callers await the same in-flight request, and a failure clears it.
- **One adapter, two protocols.** `AwesomeAPIQuoteRepository` implements both `CurrencyQuoteRepository` and `RateHistoryRepository`, so quotes and history share that cache.
- **Color follows the rounded number.** Color and arrow come from `percentChange.rounded(toPlaces: 4)`, so a change displayed as `0.00%` is never painted red.
- **Late responses are dropped.** View models check `Task.isCancelled` and whether the pair or period is still the current one before writing state. `.task(id:)` keys reloads on the pair and on the chart period.
- **`Locale` is injected.** `HomeViewModel` takes a `Locale` for parsing and formatting; the tests pin it to `pt_BR` and assert on `"1.000,00"`.
- **Theme changes cross-dissolve.** `preferredColorScheme` and the asset catalog's dynamic colors aren't animatable, so `ThemeTransition` snapshots the window and fades the old appearance out over the new one with UIKit; Reduce Motion skips the animation.
- **Two `pctChange` details.** The API's percentage is divided by 100, and every string number is parsed with `en_US_POSIX`; a non-numeric value throws instead of being silently dropped.
- **Charts use an index-based x axis**, so weekends leave no gaps, with `.interpolationMethod(.monotone)` for smoothness without overshooting real values.

## Testing

53 tests in 9 Swift Testing suites (`@Test`, `#expect`, `#require`), split across Data, Domain and Presentation. The doubles are `QuoteRepositorySpy`, `RateHistoryRepositorySpy` and `HTTPClientStub`, which returns canned JSON by URL path fragment; the repository tests embed trimmed copies of real AwesomeAPI responses.

```bash
# All tests
xcodebuild test -project currencyConversionApp.xcodeproj -scheme currencyConversionApp \
  -destination 'platform=iOS Simulator,name=iPhone 17e'

# One suite, or one test
xcodebuild test ... -only-testing:'currencyConversionAppTests/ExchangeRateTests'
xcodebuild test ... -only-testing:'currencyConversionAppTests/ExchangeRateTests/converteMultiplicandoPelaTaxa()'
```

Ignore the XCTest summary in the output (`Executed 0 tests`); the real results are the Swift Testing lines below it.

## Running

```bash
git clone <repo-url> && cd currencyConversionApp
open currencyConversionApp.xcodeproj
```

Pick any iPhone simulator and run. The project uses Xcode's text-based format with folder-based targets, so new files under `currencyConversionApp/` join the target automatically.

## What this project taught me

- **Clean Architecture stops being abstract once you have to name the protocols.** Drawing the dependency arrows first made later decisions obvious instead of debatable: where the 404 workaround lives, which layer owns `1 / bid`, what a view model is allowed to know.
- **Dependency injection is what makes tests possible, not a formality.** Swapping `URLSession` for a stub and the repository for a spy turned hard-to-reach code — network, time, locale — into plain assertions.
- **`async/await` needs a cancellation story.** Structured concurrency made the happy path short, but the real work was dropping stale results and sharing one in-flight request through a cached `Task`.
- **Money deserves its own type.** Keeping `Decimal` from the API boundary to the screen, and converting to `Double` at the last moment, removed a whole class of rounding bugs before they existed.
- **Design fidelity is mostly details.** Matching a Figma frame meant a shared `cardStyle` modifier, named colors from the asset catalog, monospaced digits, redacted placeholders instead of spinners, and accessibility labels that read "Queda de 0,32% hoje" rather than an arrow glyph.
- **A public API is not a contract you control.** The all-or-nothing 404, the `pctChange` unit and the single-header daily response taught me to isolate each imperfection in one adapter instead of letting it spread through the domain.

## Known console noise

Running from Xcode logs UIKit warnings whenever a `Menu` opens or closes (`updateVisibleMenuWithBlock: while no context menu is visible`), plus `Lexicon creation for pt_BR failed` when a text field gets focus. Both are simulator debug noise from the iOS 27 menu morph animation and the missing pt-BR keyboard dictionary — not app bugs. Use **Hide Similar Items** or filter `-DebugAssertion`.

## Roadmap

The "Favoritas" and "Histórico" tabs are placeholders showing "Em breve". Next steps: persist favorites, and build a dedicated history screen reusing `RateHistory` and its chart math.
