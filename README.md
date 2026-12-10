> [!NOTE]
> **iOS 17 support branch (`ios17-support`):** This is a compatibility branch of Amgi RWKV that targets **iOS 17.0 and later**. The main branch targets iOS 18 and later. The Rust and RWKV core already supported iOS 17.0, and the few iOS 18 SwiftUI APIs the app uses (`Tab(...)`, `Color.mix`, `.toolbarVisibility`, `.onScrollGeometryChange`, `.searchFocused`, and `Mutex`) have iOS 17 fallbacks here. CI confirms the branch builds for iOS 17.0. Testing on iOS 17 devices relies on community feedback.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Documentation/amgi-rwkv-logo-dark.png">
    <img src="Documentation/amgi-rwkv-logo-light.png" width="80" alt="Amgi RWKV logo">
  </picture>
</p>

<h1 align="center">Amgi RWKV</h1>

<p align="center">
  RWKV spaced repetition scheduling, running on your iPhone.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Swift-6.2-F05138?logo=swift&logoColor=white" alt="Swift 6.2">
  <img src="https://img.shields.io/badge/iOS-17%2B-000000?logo=apple&logoColor=white" alt="iOS 17+">
  <img src="https://img.shields.io/badge/Rust-FFI-DEA584?logo=rust&logoColor=white" alt="Rust FFI">
  <img src="https://img.shields.io/badge/License-AGPL--3.0--or--later-blue" alt="AGPL-3.0-or-later">
</p>

---

Amgi RWKV is an unofficial, Anki-compatible iOS app for studying with RWKV scheduling on the device itself. The models predict how well you remember each card and decide what to show next, with no server involved. Your collection stays offline-first and syncs through a self-hosted Anki-compatible sync server. It is a modified version of [Amgi](https://github.com/antigluten/amgi) and a personal research project, built to see how RWKV scheduling holds up in everyday study.

> [!IMPORTANT]
> In the latest commit, AnkiWeb server access has been removed from this fork. Although AnkiWeb sync support exists in earlier commits and in the upstream `antigluten/amgi` repository, re-enabling AnkiWeb access is not supported or endorsed here because this project has not received explicit permission from AnkiWeb's operators (Ankitects and AnkiHub). This fork only supports self-hosted Anki-compatible sync servers.

[Upstream discussion](https://github.com/antigluten/amgi/issues/12)

## What it offers

- **On-device RWKV scheduling.** RWKV-Instant picks the next card from predicted recall. RWKV-Curve estimates each card's forgetting curve and schedules its next review. Use them together or on their own.
- **The same models as desktop Anki.** The app runs the RWKV model family from [JSchoreels' Anki fork](https://github.com/JSchoreels/anki), so review history and deck presets carry over between desktop and phone.
- **Traditional schedulers too.** SM-2, FSRS-6, and FSRS-7 are available as schedulers in their own right or as fallbacks for RWKV-Instant.
- **Offline first, self-hosted sync.** Study without a connection and sync review history and deck settings through your own Anki-compatible server.
- **A reviewer built for long sessions.** Edge swipes, a corner control zone, hideable bars (with the grade buttons a tap away), and OLED and Compact modes that work across note types, with presets per deck.
- **Today, Decks, and Statistics.** A due ring or Due Today card with your streak, a collapsible deck tree with estimated study time, and charts that include a review heatmap and FSRS and RWKV calibration.

## The bundled model

Builds bundle the **Small** RWKV pair. Of the sizes in the model family, Small gives the best balance between speed and recall prediction on a phone. It stays quick enough to rescore the queue between cards without giving up much accuracy.

| Bundled configuration | Setting |
| --- | --- |
| Model size | Small |
| RWKV-Instant | SM113 |
| RWKV-Curve | SM118 |
| Default state precision | Compact low-rank, using 6-bit factors for Small |

Other sizes from the same [model release](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28) can be bundled instead by pointing the two model folders in `AmgiApp/project.yml` at them before building. Choosing a model size inside the app is on the roadmap.

**Deck Options** sets the scheduler and fallback, desired retention, review limits, RWKV queue refresh, and same-day repeats. These preset settings sync across devices. The app honors the preset's **Precompute next card** setting. With it off, RWKV-Instant rescores after each grade, before choosing the next card.

**Settings → Review Behavior → RWKV State** offers Compact low-rank, Compact int4 cards, int8, and f32. Storage precision is local to each device, and the app can rebuild its RWKV state from review history at any time.

## Backend

Amgi RWKV runs [JSchoreels' Anki Rust backend, Build 118 (`26.11b1+fsrs7`)](https://github.com/JSchoreels/anki/releases/tag/26.11b1%2Bfsrs7.build.118), which also provides FSRS-6 and FSRS-7. Rather than following every upstream release, the fork stays on a build that matches the current RWKV weights and the features it needs, and moves when new weights or meaningful backend changes land.

[RWKV model family and weight terms](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28) · [Where the iOS port differs from desktop](Documentation/RWKV_DESKTOP_DIFFERENCES.md)

## Reviewing

- **Navigation.** Swipe right from the left edge to leave a review, or left from the right edge to open Review settings. Both work in portrait and landscape.
- **Corner controls.** Tap the upper-left corner to open Back, Review Settings, Card Actions, OLED, and Compact. Tapping outside closes them without flipping or grading the card.
- **Tap zones.** The left third of the card handles Undo and Again. The rest handles Show Answer and Good. In landscape on iPhone, the card uses the center of the screen and the sides become tap zones.
- **Hideable bars.** Hide the top bar, the bottom bar, or both, and match them to the card background. With the bottom bar hidden, tap the bottom center of an answer to bring the grade buttons up. They fade away on their own or as soon as you grade.
- **Card Appearance.** OLED (`#000000` background) and Compact (extra fields fold away after the main answer) work on any note type. Start each card from the template default, the last mode used, or your own defaults, and set per-deck presets that apply to subdecks.

Browse lists notes under compact deck filters. **Collection actions** on Decks opens Browse Notes, Add Note, New Deck, and Import Deck.

## Screenshots

v0.2 Build 3 with the **Doom** theme and the 48-card Astronomy demo deck.

<p align="center">
  <a href="Documentation/screenshots/today.png"><img src="Documentation/screenshots/today.png" width="30%" alt="Today screen with the due count and upcoming decks"></a>
  <a href="Documentation/screenshots/decks.png"><img src="Documentation/screenshots/decks.png" width="30%" alt="Decks with the Astronomy deck and study activity"></a>
  <a href="Documentation/screenshots/statistics.png"><img src="Documentation/screenshots/statistics.png" width="30%" alt="Review statistics, study streak, and due-card forecast"></a>
</p>

<p align="center">
  <a href="Documentation/screenshots/review.png"><img src="Documentation/screenshots/review.png" width="30%" alt="Astronomy sample card with the four Doom grade buttons"></a>
  <a href="Documentation/screenshots/settings.png"><img src="Documentation/screenshots/settings.png" width="30%" alt="Settings with appearance, profiles, and review options"></a>
  <a href="Documentation/screenshots/about.png"><img src="Documentation/screenshots/about.png" width="30%" alt="About screen with the build number and upstream credits"></a>
</p>

## Build and install

This repository does not host or redistribute the RWKV model weights. The models were trained on the Anki Revlogs 10K dataset, whose terms limit use to research, and it is not settled whether models trained on it may be redistributed. The weights therefore come straight from the upstream project through a pinned submodule and are bundled at build time for personal use. For the same reason, the GitHub Actions workflow encrypts each IPA to the builder's public key before uploading it.

See the [dataset license](https://huggingface.co/datasets/open-spaced-repetition/anki-revlogs-10k/resolve/main/LICENSE), the [upstream model weight notice](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/WEIGHTS-NOTICE.md), and the [discussion about model redistribution](https://github.com/open-spaced-repetition/srs-benchmark/issues/353).

Clone the repository with its submodules:

```bash
git clone --recurse-submodules --branch ios17-support https://github.com/enriquecguerra/amgi-rwkv.git amgi
cd amgi
```

The pinned [Build 118 backend](https://github.com/JSchoreels/anki/releases/tag/26.11b1%2Bfsrs7.build.118) supplies the two model folders under `anki-upstream/qt/aqt/rwkv_inference/`. If they are missing or need restoring, download them from the [November 28 model release](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28):

| Release archive | Destination under `anki-upstream/qt/aqt/rwkv_inference/` |
| --- | --- |
| [Small two-head (SM118)](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/rwkv-small-two-head.zip) | `sm118/` |
| [Small Instant-Only (SM113)](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/rwkv-small-instant-only.zip) | `sm113/` |

Check the archives against the release's [SHA256SUMS](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/SHA256SUMS), then copy the weights, answer-time files, `architecture.json`, and `manifest.json` into each folder.

To build in Xcode, follow the [local build guide](Documentation/BUILDING.md). To build an unsigned IPA with GitHub Actions, run **Build Unsigned IPA** with your age public key as `ipa_recipient`, download the encrypted artifact, and decrypt it with your private key. Sign and provision the IPA before installing it on a device. [Build workflow](https://github.com/enriquecguerra/amgi-rwkv/actions/workflows/build-ipa.yml) · [Apple's guide to installing on your devices](https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices)

## Roadmap

- **Model sizes and settings.** Choose other RWKV model sizes and expose the full set of RWKV options, matching the desktop.
- **iPad and iPhone Duo.** Native layouts for larger and dual screens across every tab, including Split View and multitasking.
- **watchOS.** Build out and verify the Apple Watch companion app.
- **Widgets.** Home Screen, Lock Screen, StandBy, Control Center, Live Activities, and watch complications.
- **Interactive tutorial.** A walkthrough on first launch that can be replayed from Settings.
- **Game controllers.** Review with a Bluetooth controller such as an 8BitDo.
- **RWKV-Instant queue checks.** Verify daily limits, sibling burying, and the due-date fallback against desktop.

## Latest: v0.2 Build 4

- **Grade buttons on demand.** With the bottom bar hidden, tap the bottom center of an answer to show the grade buttons over the card. They fade out after a few seconds and disappear as soon as you grade. Turn this off under Review Settings, below Hide bottom bar.
- **Due Today card on Today.** The Card layout is the original Due Today card from Decks again, with its streak and 14-day activity. Switch between it and the ring in Settings → Dashboards → Today.
- **iOS-style Settings.** Every settings row has a filled icon tile colored by what it does: purple for appearance, cyan for account and connections, green for study, orange for cards and media, yellow for progress, gray for data, and red only for destructive actions. In Doom these are the Monokai Pro hues. Groups use the system inset-grouped shape without outlines, and Deck Options uses the same theme surfaces. The Settings title now sits on the left when scrolled, like the other tabs.
- **Deck hierarchy colors.** Deck badges in Up Next and Decks follow purple, blue, green, yellow, orange, and red by depth.
- **Statistics.** The heatmap now sits under the period summary, above Future Due.

Earlier v0.2 builds added note-type-independent OLED and Compact modes with per-deck presets, the vertical landscape corner controls, smoother landscape edge swipes, a self-healing card update queue, the collapsible deck tree with estimated study time, the Today ring and count settings, the unified Sync, Refresh, and Profile toolbar, and the Statistics `Resume Last Used` period.

## Contributing

Send code and documentation changes through pull requests. Keep the model files, and IPA artifacts that contain them, out of pull requests and public releases. Anki's permission is required before redistributing the weights, including in free apps. [Anki Support](https://anki.tenderapp.com)

Application development tracks the original Amgi. See [Upstream synchronization](Documentation/UPSTREAM_SYNC.md) for the remotes and integration workflow.

## Credits and license

[Amgi RWKV](https://github.com/enriquecguerra/amgi-rwkv) is based on [Ivan Melck's FSRS-7 and RWKV fork](https://github.com/Ivan-Melck/amgi-fsrs7-rwkv) of [Vladimir Gusev's original Amgi](https://github.com/antigluten/amgi). [DreamAfar's Amgi fork](https://github.com/DreamAfar/Amgi) contributed features including image occlusion and template editing. The Anki project developed the [original Anki Rust engine](https://github.com/ankitects/anki). JSchoreels maintains the [Anki engine fork](https://github.com/JSchoreels/anki) and the [RWKV models](https://github.com/JSchoreels/anki-rwkv) used here, and Open Spaced Repetition maintains the [FSRS scheduling models](https://github.com/open-spaced-repetition/free-spaced-repetition-scheduler).

The application code is available under the [AGPL-3.0-or-later license](https://github.com/enriquecguerra/amgi-rwkv/blob/amgi-rwkv/LICENSE). The RWKV model weights are subject to separate terms. [Model weight terms](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28)

Buying AnkiMobile, the official iPhone and iPad app, helps fund Anki's development. [AnkiMobile on the App Store](https://apps.apple.com/app/id373493387)
