> [!NOTE]
> **iOS 17 Support Branch (`ios17-support`):** This is an isolated compatibility branch of Amgi RWKV targeting **iOS 17.0+** (the main branch targets iOS 18+). The Rust/RWKV core already targeted iOS 17.0, and the small number of iOS 18 SwiftUI APIs (`Tab(...)`, `Color.mix`, `.toolbarVisibility`, `.onScrollGeometryChange`, `.searchFocused`) have been shimmed with iOS 17 fallbacks. This branch is CI-verified to compile cleanly for iOS 17.0; on-device iOS 17 testing relies on community feedback.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Documentation/amgi-rwkv-logo-dark.png">
    <img src="Documentation/amgi-rwkv-logo-light.png" width="80" alt="Amgi RWKV logo">
  </picture>
</p>

<h1 align="center">Amgi RWKV</h1>

<p align="center">
  Amgi RWKV is a modified version of Amgi. The application code is available under AGPL-3.0-or-later. <a href="https://github.com/enriquecguerra/amgi-rwkv/blob/amgi-rwkv/LICENSE">License</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Swift-6.2-F05138?logo=swift&amp;logoColor=white" alt="Swift 6.2">
  <img src="https://img.shields.io/badge/iOS-17%2B-000000?logo=apple&amp;logoColor=white" alt="iOS 17+">
  <img src="https://img.shields.io/badge/Rust-FFI-DEA584?logo=rust&amp;logoColor=white" alt="Rust FFI">
  <img src="https://img.shields.io/badge/License-AGPL--3.0--or--later-blue" alt="AGPL-3.0-or-later">
</p>

---

Amgi RWKV is an unofficial iOS fork of Amgi, developed for personal research and experimentation with on-device RWKV scheduling. It provides a compact review interface, supports offline study, and can synchronize with compatible self-hosted Anki sync servers.

AnkiWeb sync is technically supported through the integration inherited from Amgi. However, it's still unclear whether the arrangement made with AnkiWeb also extends to independently maintained forks, or whether they would need separate approval. Until that's clarified, using a self-hosted sync server is the endorsed safer option.

[Upstream discussion](https://github.com/antigluten/amgi/issues/12)

**v0.2 Build 3**

## Purpose of this fork

This fork makes RWKV-based scheduling available on iOS, allowing users to experiment with memory models and evaluate their behavior in everyday study. It uses the same RWKV model family as supported desktop Anki builds, with compatible state precision options and synchronization of review history and deck settings.

RWKV-Instant supports review queue prioritization, while RWKV-Curve estimates forgetting curves and schedules future reviews. They can be used together or configured separately. Traditional schedulers—including **SM-2**, **FSRS-6**, and **FSRS-7**—are also available as alternative schedulers or fallbacks.

## RWKV and FSRS

Amgi RWKV uses [JSchoreels’ Anki Rust backend, Build 118 (`26.11b1+fsrs7`)](https://github.com/JSchoreels/anki/releases/tag/26.11b1%2Bfsrs7.build.118). The same backend includes **FSRS-6 and FSRS-7**, which are available as review schedulers or as due-date fallbacks for Instant.

Rather than chasing every incremental upstream release, this fork aims to stay on a backend build that matches the latest relevant RWKV weights and needed features, updating as needed when new model weights or meaningful backend changes land.

| Bundled configuration | Setting |
| --- | --- |
| Model size | Small only |
| RWKV-Instant | SM113 |
| RWKV-Curve | SM118 |
| Default state precision | Compact low-rank, using 6-bit factors for Small |

**Deck Options** lets you choose the scheduler and fallback, adjust desired retention and review limits, and tune RWKV queue refresh and same-day repeats. Compatible deck preset settings, including supported review queue preferences, are synchronized across devices. AMGI honors the preset’s **Precompute next card** setting. With it turned off, RWKV-Instant refreshes scores after grading and before choosing the next card.

**Settings → Review Behavior → RWKV State** offers Compact low-rank, Compact int4 cards, int8, and f32. Storage precision is local to each device. The app can rebuild its local RWKV state from review history.

[RWKV model family and weight terms](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28) · [RWKV differences from desktop](Documentation/RWKV_DESKTOP_DIFFERENCES.md)

## Reviewer and study

In portrait and landscape, swipe right from the left edge to leave a review or swipe left from the right edge to open Review settings. Review settings let you hide the reviewer bars, match them to the card background, choose whether to show counts, the status bar, or the Show Answer button, and configure **Card Appearance** defaults (`Card template default`, `Remember last used`, or `Always use defaults`) along with per-deck OLED and Compact presets that inherit down subdecks.

Tap the upper-left corner zone to open the reviewer controls (horizontal bar in portrait; vertical column in landscape with Back first, followed by Review Settings, Card Actions, OLED, and Compact). Controls match the card background seamlessly, and tapping outside dismisses them without flipping or grading the card. On iPhone in landscape (front camera on the left), card content uses the center two-thirds of the screen while the left third handles Undo/Again and the right two-thirds handle Show Answer/Good.

OLED (`#000000` background) and Compact mode (auto-collapsing extra fields after the primary answer) work across note types rather than only specific templates. In dark mode, Settings and app page backgrounds use OLED black while card content and controls keep their own colors.

Browse shows notes below compact deck filters. **Collection actions** on Decks opens Browse Notes, Add Note, New Deck, and Import Deck.

## Screenshots

v0.2 Build 3 with the **Doom Anki** theme and the 48-card Astronomy demo deck.

<p align="center">
  <a href="Documentation/screenshots/today.png"><img src="Documentation/screenshots/today.png" width="30%" alt="Today screen with the due count and upcoming decks"></a>
  <a href="Documentation/screenshots/decks.png"><img src="Documentation/screenshots/decks.png" width="30%" alt="Decks with the Astronomy deck and study activity"></a>
  <a href="Documentation/screenshots/statistics.png"><img src="Documentation/screenshots/statistics.png" width="30%" alt="Review statistics, study streak, and due-card forecast"></a>
</p>

<p align="center">
  <a href="Documentation/screenshots/review.png"><img src="Documentation/screenshots/review.png" width="30%" alt="Astronomy sample card with the four Doom Anki grade buttons"></a>
  <a href="Documentation/screenshots/settings.png"><img src="Documentation/screenshots/settings.png" width="30%" alt="Settings with appearance, profiles, and review options"></a>
  <a href="Documentation/screenshots/about.png"><img src="Documentation/screenshots/about.png" width="30%" alt="About screen with the build number and upstream credits"></a>
</p>

## Build and install

Given the research-use terms of the Anki Revlogs 10K dataset and the uncertainty surrounding the redistribution of models trained on it, this repository does not independently host or redistribute the RWKV model weights. Instead, they are obtained directly from the upstream project through a pinned submodule and bundled at build time for personal use. To avoid publicly distributing IPA files containing the weights, the GitHub Actions workflow encrypts each IPA to the builder’s public key before uploading it.

For further information, see the [dataset license](https://huggingface.co/datasets/open-spaced-repetition/anki-revlogs-10k/resolve/main/LICENSE), the [upstream model weight notice](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/WEIGHTS-NOTICE.md), and the [ongoing discussion regarding model redistribution](https://github.com/open-spaced-repetition/srs-benchmark/issues/353).

To build the app for personal use, clone this repository with its submodules:

```bash
git clone --recurse-submodules --branch ios17-support https://github.com/enriquecguerra/amgi-rwkv.git amgi
cd amgi
```

The pinned [JSchoreels/anki Build 118 backend](https://github.com/JSchoreels/anki/releases/tag/26.11b1%2Bfsrs7.build.118) supplies the two model folders under `anki-upstream/qt/aqt/rwkv_inference/`. If the model files are missing from the recursive checkout or need to be restored, use the [November 28 model release](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28):

| Release archive | Destination under `anki-upstream/qt/aqt/rwkv_inference/` |
| --- | --- |
| [Small two-head (SM118)](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/rwkv-small-two-head.zip) | `sm118/` |
| [Small Instant-Only (SM113)](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/rwkv-small-instant-only.zip) | `sm113/` |

Check the archives against the release’s [SHA256SUMS](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/SHA256SUMS). Copy the weights, answer-time files, `architecture.json`, and `manifest.json` into their respective folders.

Follow the [local build guide](Documentation/BUILDING.md) to build the app in Xcode. To create an unsigned IPA with GitHub Actions, run **Build Unsigned IPA** and supply your age public key as `ipa_recipient`. Download the encrypted artifact and decrypt it locally with your matching private key. Sign and provision the resulting unsigned IPA before installing it on an iOS device. [Build workflow](https://github.com/enriquecguerra/amgi-rwkv/actions/workflows/build-ipa.yml) · [Apple’s signing and installation guide](https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices)

## Roadmap

- **iPad & iPhone Duo support:** Enable native iPad and iPhone Duo availability and optimize layouts across Today, Decks, Reviewer, Browse, Statistics, Settings, and Split View / multitasking.
- **watchOS support:** Build out and verify the Apple Watch companion experience.
- **Interactive app tutorial:** Add an onboarding tutorial that appears on first launch and can be re-triggered anytime from Settings.
- **Bluetooth game controller support:** Add controller mapping (e.g., 8BitDo) for reviewing cards.
- **Deck hierarchy badge palette:** Refine the depth-tier badge color sequence across `Up Next` and `Decks` to follow `purple → blue → green → yellow → orange → red`.
- **RWKV-Instant queue parity edge cases:** Targeted verification across RWKV-Instant daily limits, sibling burying, and the due-date fallback when model scores are unavailable.
- **Housekeeping & verification:** Run another full UX & device audit pass, including an on-device round-trip verification of `Edit Note` on structured/cloze/media notes.

### Latest: v0.2 Build 3

- **Note-type-independent OLED & Compact mode + Settings presets:** Generic OLED (`#000000` even in Light Mode and on native cards) and generic Compact mode across note types, plus **Review Settings → Card Appearance** (`Card template default`, `Remember last used`, `Always use defaults`, OLED & Compact defaults, and per-deck presets inheriting down `::` subdecks).
- **Reviewer top-left controls & seamless tap zones:** Kept the horizontal bar in portrait and switched to a single vertical column in landscape (`Back` first, then `Settings`, `Card Actions`, `OLED`, `Compact`) with seamless card-background styling, refined corner tap zones, and a full-screen dismiss backdrop that does not flip or grade the card.
- **Landscape Reviewer ↔ Review Settings swipe fix:** Eliminated the safe-area gap and `Today` bleed-through during landscape edge swipes.
- **Hierarchy depth-tier badge colors:** Updated `Up Next` and `Decks` (List & Grid) badges to color by deck hierarchy depth.
- **Reviewer update-queue resilience:** Fixed an invalid `#1by1-btns` CSS selector on cards with empty `Extra` fields, made the card update queue self-healing, and applied per-card CSS atomically inside the DOM update.
- **Also shipped in v0.2 Builds 1–2:** Collapsible deck tree with workload summary and estimated study time, Today Ring/Card and filtered/unfiltered count settings, unified Sync/Refresh/Profile toolbar, Statistics `Resume Last Used` period and improved charts/axes, and separated Card Templates settings.

## Contributing

Send code and documentation changes through pull requests. Keep the model files and IPA artifacts that contain them out of PRs and public releases. Anki’s permission is required before redistributing the weights, including in free apps. [Anki Support](https://anki.tenderapp.com)

Amgi application development tracks original Amgi. See [Upstream synchronization](Documentation/UPSTREAM_SYNC.md) for the remotes and integration workflow.

## Credits and license

Amgi RWKV is based on [Ivan Melck’s FSRS-7 / RWKV fork](https://github.com/Ivan-Melck/amgi-fsrs7-rwkv) of [Vladimir Gusev’s original Amgi](https://github.com/antigluten/amgi). [DreamAfar’s Amgi fork](https://github.com/DreamAfar/Amgi) contributed features including image occlusion and template editing. The Anki project developed the [original Anki Rust engine](https://github.com/ankitects/anki), [JSchoreels](https://github.com/JSchoreels/anki) maintains the engine fork and [RWKV models](https://github.com/JSchoreels/anki-rwkv) used here, and Open Spaced Repetition maintains the [FSRS scheduling models](https://github.com/open-spaced-repetition/free-spaced-repetition-scheduler).

- [Amgi RWKV fork](https://github.com/enriquecguerra/amgi-rwkv)
- [Ivan Melck’s FSRS-7 / RWKV fork](https://github.com/Ivan-Melck/amgi-fsrs7-rwkv)
- [Original Amgi by Vladimir Gusev](https://github.com/antigluten/amgi)
- [DreamAfar’s Amgi fork](https://github.com/DreamAfar/Amgi)
- [Original Anki engine](https://github.com/ankitects/anki)
- [JSchoreels’ Anki engine fork](https://github.com/JSchoreels/anki)
- [JSchoreels’ RWKV models](https://github.com/JSchoreels/anki-rwkv)
- [FSRS scheduling models](https://github.com/open-spaced-repetition/free-spaced-repetition-scheduler)

Purchasing AnkiMobile, the official iPhone and iPad app, helps fund Anki development and keep AnkiWeb running. [AnkiMobile on the App Store](https://apps.apple.com/app/id373493387)

The RWKV model weights are subject to terms separate from the application code license. [Model weight terms](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28)
