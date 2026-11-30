# Extracting a module

The app target went from ~18.7k LOC to 13 lines across a series of lifts:
`BrowseFeature`, `ReviewCore`,
`ReviewFeature`, `DecksFeature`, `SettingsFeature`, `WidgetFeature`,
`WatchFeature`, and finally `RootFeature`, which carried the composition root
out and let every other feature narrow from `public` to `package`.

Order was forced by the coupling graph each time: `DecksFeature` presents
`ReviewView`, so it followed Review; `ReviewCore` had to exist before Review
could move, because `project.yml` was cherry-picking its files into the watch
target by path.

## Budget for these five

Every lift hit at least two.

1. **`DesignConformanceTests` fails in both directions.** Its allowlist is keyed
   by path *and* it asserts no stale entries, so a file move breaks it coming
   and going. Update `permanentlyExempt` in the same commit.
2. **`@testable import AmgiApp` tests** that reach moved types need a second
   `@testable import <NewModule>`.
3. **`MemberImportVisibility`** is on in the packages and off in the app target.
   A file that borrowed a transitive `import SwiftUI` or
   `import UniformTypeIdentifiers` spells it out once it moves.
4. **Scan for free functions, not just types.** A type-level survey called
   `Decks/` dependency-free; it was calling `switchProfile(to:)`, a free
   function in `AmgiAppApp.swift`. The compiler caught what the survey missed.
5. **Verify with `xcodebuild clean build`.** See `agents/build-and-verify.md`.

## What the lifts actually bought

A package target compiles under the package's stricter settings, and its
previews render independently. That is the reliable payoff.

## Extensions

`WidgetFeature` and `WatchFeature` leave only `@main` in the extension target.
Neither shrank the app target, because `Sources/Widgets` and `Sources/Watch`
were already excluded from it. The watch lift bought no previews and no iOS
build coverage — every watch screen reaches `AnkiBackend`, and nothing on iOS
links the product. What it bought is the package's stricter settings.

Moving `AmgiWidget`, its intent and its provider into a package cost the real
WidgetKit previews; see `agents/build-and-verify.md`. Getting them back means
undoing that extraction.
