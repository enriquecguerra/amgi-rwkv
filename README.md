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
  <img src="https://img.shields.io/badge/iOS-18%2B-000000?logo=apple&amp;logoColor=white" alt="iOS 18+">
  <img src="https://img.shields.io/badge/Rust-FFI-DEA584?logo=rust&amp;logoColor=white" alt="Rust FFI">
  <img src="https://img.shields.io/badge/License-AGPL--3.0--or--later-blue" alt="AGPL-3.0-or-later">
</p>

---

Amgi RWKV is an unofficial iOS fork of Amgi, developed for personal research and experimentation with on-device RWKV scheduling. It provides a compact review interface, supports offline study, and can synchronize with compatible self-hosted Anki sync servers.

AnkiWeb sync is technically supported through the integration inherited from Amgi. However, it's still unclear whether the arrangement made with AnkiWeb also extends to independently maintained forks, or whether they would need separate approval. Until that's clarified, using a self-hosted sync server is the endorsed safer option.

[Upstream discussion](https://github.com/antigluten/amgi/issues/12)

**v0.2 Build 1**

## Purpose of this fork

This fork makes RWKV-based scheduling available on iOS, allowing users to experiment with memory models and evaluate their behavior in everyday study. It uses the same RWKV model family as supported desktop Anki builds, with compatible state precision options and synchronization of review history and deck settings.

RWKV-Instant supports review queue prioritization, while RWKV-Curve estimates forgetting curves and schedules future reviews. They can be used together or configured separately. FSRS-6 and FSRS-7 are also supported as alternative schedulers and fallbacks. The iOS and desktop implementations can produce different results, for example when replaying review history after a sync.

## RWKV and FSRS

Amgi RWKV uses [JSchoreels’ Anki Rust backend, Build 118 (`26.11b1+fsrs7`)](https://github.com/JSchoreels/anki/releases/tag/26.11b1%2Bfsrs7.build.118). The same backend includes **FSRS-6 and FSRS-7**, which are available as review schedulers or as due-date fallbacks for Instant.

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

In portrait, swipe right from the left edge to leave a review or swipe left from the right edge to open Review settings. Review settings let you hide the reviewer bars, match them to the card background, and choose whether to show counts, the status bar, or the Show Answer button.

On iPhone, the reviewer also supports landscape with the front camera on the left. Card content uses the center two-thirds of the screen. The left third handles Undo or Again, and the right two-thirds handle Show Answer or Good. Tap the upper-left corner to reveal Back and Review Settings, or the upper-right corner to reveal the card actions menu. When enabled, grade feedback appears just to the left of the menu.

In dark mode, the Settings and other app page backgrounds use OLED black. Card content and controls keep their own colors.

Browse shows notes below compact deck filters. **Collection actions** on Decks opens Browse Notes, Add Note, New Deck, and Import Deck.

## Screenshots

Build 33 with the **Doom Anki** theme and the 48-card Astronomy demo deck.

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
git clone --recurse-submodules --branch amgi-rwkv https://github.com/enriquecguerra/amgi-rwkv.git amgi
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

- Keep the JSchoreels Anki backend pinned to Build 118.
- Tidy the About page and add credit links for DreamAfar’s Amgi fork, the [original Anki engine](https://github.com/ankitects/anki), and the [FSRS scheduling models](https://github.com/open-spaced-repetition/free-spaced-repetition-scheduler).
- Fix the Statistics page and make it more useful for evaluating RWKV scheduling, with an emphasis on RWKV-Instant review queue prioritization.
- Verify Today’s Due Now count with RWKV-Instant. Compare each top-level deck’s new, learning, and review counts with its live reviewer queue, including nested decks, daily limits, and the due-date fallback when model scores are unavailable.
- Keep the 10-minute study-count refresh on Today and Decks, and apply the timed reviewer queue refresh after the next grade.

### v0.2 Build 1

- **Reviewer:** Use a top-left tap area in portrait and landscape to open the reviewer controls. The trigger and controls consume their own taps. Leave tap-to-grade active elsewhere. Add the landscape edge swipes for Back and Review Settings. Let supported note templates expose their OLED and compact controls through the top-left menu while retaining their existing state and behavior in other clients.
- **Decks:** Use a collapsible deck tree. The chevron expands or collapses children, and the row opens the deck detail and its menu. Remove Due Today and Activity from Decks and keep the heatmap in Statistics. Add a compact workload summary below the tree, with due-card categories and estimated study time, inspired by [More Decks Stats and Time Left](https://github.com/cjdduarte/MDS_Time_Left). Check the new layout at rest and while scrolling.
- **Today:** Add the Amgi logo below Up Next. Offer independent settings for the ring or Due Today card and for filtered or unfiltered counts. Default to the ring and the filtered study queue. Label the selected count clearly and keep Begin session tied to the actual study queue.
- **Toolbar:** Show three controls in order. **Sync** synchronizes the collection, **Refresh** recalculates the study queue, and the **Profile** icon opens the profile picker.
- **Statistics settings:** Let the user choose a fixed default period or Resume Last Used. Default to Resume Last Used and verify that it survives restarting the app.

## Contributing

Send code and documentation changes through pull requests. Keep the model files and IPA artifacts that contain them out of PRs and public releases. Anki’s permission is required before redistributing the weights, including in free apps. [Anki Support](https://anki.tenderapp.com)

Amgi application development tracks original Amgi. See [Upstream synchronization](Documentation/UPSTREAM_SYNC.md) for the remotes and integration workflow.

## Credits and license

Amgi RWKV is based on Ivan Melck’s FSRS-7 / RWKV fork of Vladimir Gusev’s original Amgi. DreamAfar contributed features including image occlusion and template editing. The Anki project developed the original Rust engine, and JSchoreels maintains the engine fork and RWKV models used here. [Ivan Melck’s fork](https://github.com/Ivan-Melck/amgi-fsrs7-rwkv) · [Original Amgi README](https://github.com/antigluten/amgi#readme) · [Anki](https://github.com/ankitects/anki)

Purchasing AnkiMobile, the official iPhone and iPad app, helps fund Anki development and keep AnkiWeb running. [AnkiMobile on the App Store](https://apps.apple.com/app/id373493387)

The RWKV model weights are subject to terms separate from the application code license. [Model weight terms](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28)
