# câmbio.

A SwiftUI currency converter for iOS that reads live quotes from the free [AwesomeAPI](https://economia.awesomeapi.com.br). Built as a study of Clean Architecture end to end — no third-party dependencies, and no shortcuts on money math.

![Swift](https://img.shields.io/badge/Swift-5-orange) ![iOS](https://img.shields.io/badge/iOS-27.2%2B-blue) ![Platform](https://img.shields.io/badge/Platform-iOS-lightgrey) ![Dependencies](https://img.shields.io/badge/dependencies-none-success)

<!-- Add screenshots when you have them:
![Home screen](docs/screenshot-home.png)
![Favorites](docs/screenshot-favorites.png)
-->

## Table of Contents

- [Features](#features)
- [Requirements](#requirements)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Design Decisions](#design-decisions)
- [Testing](#testing)
- [Running](#running)
- [Roadmap](#roadmap)
- [Known Console Noise](#known-console-noise)
- [What This Project Taught Me](#what-this-project-taught-me)

## Features

- **Currency converter** between 11 currencies (BRL, USD, EUR, GBP, JPY, CAD, CHF, AUD, CNY, ARS, BTC) with a one-tap swap. Typing never triggers a request: the rate is fetched when the pair changes, and the conversion is recalculated locally.
- **Charts** — a smoothed line chart of the quote over 7, 30 or 90 business days, plus a bar chart of the last 7 daily changes. A single request feeds both charts.
- **Watchlist** — "De olho no câmbio" shows USD and EUR against BRL, and "Ver todas" lists every supported currency against a base of your choice.
- **Favorites** — the star in the converter saves the conversion (pair plus amount). The "Favoritas" tab shows each one with its current rate, supports swipe to delete and pull to refresh, and tapping one reopens the Home converter pre-filled with that pair and amount. Favorites survive app relaunches (`UserDefaults`), and a single shared store keeps the converter and the tab in sync.
- **Theme** — light, dark, or follow the system, persisted across launches and switched with a cross-dissolve transition that respects Reduce Motion.
- **Adaptive layout** — on wide screens (iPhone Duo opened, iPad) the Home converter and the quote list sit side by side in equal halves; on compact widths the list is pushed from "Ver todas".
- **Explicit states** — every screen handles loading, empty, unavailable and failed states, with retry and redacted placeholders instead of spinners.

## Requirements

Xcode 27 or later, targeting iOS 27.2. Swift 5 language mode with approachable concurrency and `MainActor` as the default actor isolation. No packages, no generated code.

## Architecture

```
Presentation  ──→  Domain  ←──  Data
   SwiftUI            rules        AwesomeAPI
   @Observable        protocols    URLSession / UserDefaults
```

Dependencies point inward. `Domain` imports only `Foundation`, so the conversion rules and the chart math are testable without a screen or a network. `App/AppContainer` is the composition root and the only place that knows concrete types.

| Layer | Holds |
|---|---|
| `Domain` | Entities (`Currency`, `CurrencyPair`, `ExchangeRate`, `CurrencyQuote`, `RateHistory`, `RatePoint`, `FavoriteConversion`, `AppTheme`), four repository protocols (`CurrencyQuoteRepository`, `RateHistoryRepository`, `FavoritesRepository`, `ThemeRepository`) and nine use cases with an `execute` method |
| `Data` | The `HTTPClient` protocol (`URLSession` conforms directly), the endpoint builder, DTOs, one adapter implementing both quote protocols, and `UserDefaults` repositories for favorites and theme |
| `Presentation` | `@Observable` view models exposing state enums, the SwiftUI views, `FavoritesStore`, `ThemeViewModel`, and `cardStyle` plus Decimal helpers in `Shared/` |
| `App` | `AppContainer` and the `@main` entry point |

`HomeView` receives a factory closure (`makeQuoteList`) instead of the container, so it can push `QuoteListView` without knowing how to build it. `QuoteListView` has no `NavigationStack` of its own — it is stacked on the Home one. Opening a favorite from the Favorites tab creates a new `HomeView` with its own view model, so the "Início" tab keeps its state.

## Project Structure

```
currencyConversionApp/
├── App/
│   ├── CurrencyConversionApp.swift      @main entry point
│   └── AppContainer.swift               composition root: builds repositories, use cases, view models and views
├── Domain/
│   ├── Entities/                        Currency, CurrencyPair, ExchangeRate, CurrencyQuote,
│   │                                    RateHistory, RatePoint, FavoriteConversion, AppTheme
│   ├── Repositories/                    CurrencyQuoteRepository, RateHistoryRepository,
│   │                                    FavoritesRepository, ThemeRepository
│   └── UseCases/                        FetchExchangeRate, FetchExchangeRates, FetchQuotes,
│                                        FetchWatchlist, FetchRateHistory,
│                                        LoadFavorites / SaveFavorites, LoadTheme / SaveTheme
├── Data/
│   ├── AwesomeAPI/                      endpoint builder, DTOs, AwesomeAPIQuoteRepository
│   ├── Network/                         HTTPClient protocol, NetworkError
│   └── Preferences/                     UserDefaultsFavoritesRepository, UserDefaultsThemeRepository
├── Presentation/
│   ├── MainTabView.swift                Início / Favoritas / Histórico tabs
│   ├── Home/                            converter, watchlist, charts/, favorite button
│   ├── Favorites/                       FavoritesView, FavoritesViewModel, FavoritesStore, FavoriteRow
│   ├── QuoteList/                       full quote list screen
│   ├── Theme/                           ThemeViewModel, toggle button, snapshot transition
│   ├── Shared/                          cardStyle, Decimal rounding/conversion, currency colors
│   └── Preview/                         PreviewQuoteRepository, PreviewFavoritesRepository (DEBUG only)
├── Assets.xcassets/                     named colors (light + dark), flag SVGs
└── PrivacyInfo.xcprivacy

currencyConversionAppTests/
├── Data/                                repository tests against HTTPClientStub
├── Domain/                              entity and use case tests
├── Presentation/                        view model and store tests
└── TestDoubles/                         spies and the HTTP stub
```

## Design Decisions

- **`Decimal` everywhere, `Double` only at the pixel.** All money and rates are `Decimal`; `Double` appears just where Swift Charts needs it, in `Decimal+Double`.
- **The inverse pair is a first-class fallback.** `FetchExchangeRateUseCase` asks for both directions in one request and falls back to `1 / inverse.bid`. `FetchRateHistoryUseCase` inverts *every* point when only the reverse pair exists. `FetchExchangeRatesUseCase` applies the same rule to a batch of pairs, which is what the Favorites tab uses.
- **The API quirk stays in `Data`.** `/json/last/A-B,C-D` returns 404 for the whole request if any one pair doesn't exist, so the repository reads `/json/available` first and requests only the pairs that are listed. That is a limitation of the source, not a business rule.
- **The cache stores a `Task`, not a value.** The available-pairs list is downloaded once per session; concurrent callers await the same in-flight request, and a failure clears it.
- **One adapter, two protocols.** `AwesomeAPIQuoteRepository` implements both `CurrencyQuoteRepository` and `RateHistoryRepository`, so quotes and history share that cache.
- **Favorites are a value plus a saved list.** A favorite is a `FavoriteConversion` (pair and amount, no rate). `FavoritesStore` loads it once and saves on every change; the list lives in `UserDefaults` through `FavoritesRepository`, and the view model fetches fresh rates separately so a network failure never hides the saved list.
- **Theme is opt-in, with an animated switch.** `nil` means no choice yet, so the app follows the device. `preferredColorScheme` and the asset catalog's dynamic colors aren't animatable, so `ThemeTransition` snapshots the old appearance and fades it over the new one with UIKit; Reduce Motion skips the animation.
- **Color follows the rounded number.** Color and arrow come from `percentChange.rounded(toPlaces: 4)`, so a change displayed as `0.00%` is never painted red.
- **Late responses are dropped.** View models check `Task.isCancelled` and whether the pair or period is still the current one before writing state. `.task(id:)` keys reloads on the pair and on the chart period.
- **`Locale` is injected.** `HomeViewModel` takes a `Locale` for parsing and formatting; the tests pin it to `pt_BR` and assert on `"1.000,00"`.
- **Two `pctChange` details.** The API's percentage is divided by 100, and every string number is parsed with `en_US_POSIX`; a non-numeric value throws instead of being silently dropped.
- **Charts use an index-based x axis**, so weekends leave no gaps, with `.interpolationMethod(.monotone)` for smoothness without overshooting real values.

## Testing

85 tests in 15 Swift Testing suites (`@Test`, `#expect`, `#require`), split across Data, Domain and Presentation. The doubles are `QuoteRepositorySpy`, `RateHistoryRepositorySpy`, `FavoritesRepositorySpy`, `ThemeRepositorySpy` and `HTTPClientStub`, which returns canned JSON by URL path fragment; the repository tests embed trimmed copies of real AwesomeAPI responses.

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

## Roadmap

| Area | Improvement | Status |
|---|---|---|
| Favorites | Persist favorite conversions and show their current rates | Done |
| Theme | Light / dark / system theme with persisted choice and transition | Done |
| History | Build the "Histórico" tab on top of `RateHistory` and its chart math | Next |
| Favorites | Edit the amount inline and reorder the list | Planned |
| Converter | Recent pairs and recently used currencies | Planned |
| Data | Cache the last quotes offline, with a "stale data" notice | Planned |
| Quality | UI tests (XCUITest) for the main flows | Planned |
| Quality | CI (GitHub Actions) building and testing on a simulator | Planned |
| Accessibility | Full Dynamic Type support and VoiceOver descriptions for the charts | Planned |
| Localization | Extract strings into `Localizable` (pt-BR and en) | Planned |
| Platform | Quote widget and/or Live Activity | Planned |

## Known Console Noise

Running from Xcode logs UIKit warnings whenever a `Menu` opens or closes (`updateVisibleMenuWithBlock: while no context menu is visible`), plus `Lexicon creation for pt_BR failed` when a text field gets focus. Both are simulator debug noise from the iOS 27 menu morph animation and the missing pt-BR keyboard dictionary — not app bugs. Use **Hide Similar Items** or filter `-DebugAssertion`.

## What This Project Taught Me

- **Clean Architecture stops being abstract once you have to name the protocols.** Drawing the dependency arrows first made later decisions obvious instead of debatable: where the 404 workaround lives, which layer owns `1 / bid`, what a view model is allowed to know.
- **Dependency injection is what makes tests possible, not a formality.** Swapping `URLSession` for a stub and the repository for a spy turned hard-to-reach code — network, time, locale — into plain assertions.
- **`async/await` needs a cancellation story.** Structured concurrency made the happy path short, but the real work was dropping stale results and sharing one in-flight request through a cached `Task`.
- **Money deserves its own type.** Keeping `Decimal` from the API boundary to the screen, and converting to `Double` at the last moment, removed a whole class of rounding bugs before they existed.
- **Local state is a feature with its own boundary.** Favorites and theme each got a repository protocol, use cases and `UserDefaults` storage, which kept persistence out of the views and made it testable with spies.
- **Design fidelity is mostly details.** Matching a Figma frame meant a shared `cardStyle` modifier, named colors from the asset catalog, monospaced digits, redacted placeholders instead of spinners, and accessibility labels that read "Queda de 0,32% hoje" rather than an arrow glyph.
- **A public API is not a contract you control.** The all-or-nothing 404, the `pctChange` unit and the single-header daily response taught me to isolate each imperfection in one adapter instead of letting it spread through the domain.
