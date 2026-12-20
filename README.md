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
  <img src="https://img.shields.io/badge/iOS-18%2B-000000?logo=apple&logoColor=white" alt="iOS 18+">
  <img src="https://img.shields.io/badge/Rust-FFI-DEA584?logo=rust&logoColor=white" alt="Rust FFI">
  <img src="https://img.shields.io/badge/License-AGPL--3.0--or--later-blue" alt="AGPL-3.0-or-later">
</p>

---

Amgi RWKV is an unofficial, Anki-compatible iOS app that schedules reviews with RWKV models on the phone itself. The models predict how likely you are to remember each card. RWKV-Instant uses that to pick the next card, and RWKV-Curve uses it to set the next interval. Nothing is sent to a server for scheduling. Your collection works offline and syncs through a self-hosted Anki-compatible sync server.

It is a personal research project and a modified version of [Amgi](https://github.com/antigluten/amgi), built to find out how RWKV scheduling holds up in daily study alongside desktop Anki. It is not an official Anki app, it is not on the App Store, and you build and install it yourself.

> [!IMPORTANT]
> This fork does not connect to AnkiWeb. AnkiWeb sync exists in earlier commits and in the upstream `antigluten/amgi` repository, but this project has no permission from AnkiWeb's operators (Ankitects and AnkiHub), so re-enabling it is not supported here. Use a self-hosted Anki-compatible sync server. [Upstream discussion](https://github.com/antigluten/amgi/issues/12)

## What you get

- **RWKV scheduling on the device.** RWKV-Instant and RWKV-Curve run locally and can be used together or on their own. The queue is rescored between cards, so the next card reflects the answer you just gave.
- **Shared history with desktop Anki.** The app runs the same Rust engine and model family as [JSchoreels' Anki fork](https://github.com/JSchoreels/anki). Reviews and deck presets sync both ways, and either device can rebuild its RWKV state from the shared review history.
- **Classic schedulers as well.** SM-2, FSRS-6 and FSRS-7 work as schedulers in their own right or as the fallback for RWKV-Instant.
- **A reviewer for long sessions.** Edge swipes, a corner control zone, hideable bars with the grade buttons a tap away, and OLED and Compact modes that work on any note type, with per-deck presets.
- **Today, Decks and Statistics.** A due ring, a Due Today card with your streak or a Focus layout with no counts, a collapsible deck tree with estimated study time, and charts including a review heatmap and FSRS and RWKV calibration.

## The bundled model

Each build bundles one **Small** RWKV pair. Small rescores the queue between cards quickly on a phone while staying close to the larger model's accuracy, which makes it the practical size for daily use.

| Bundled configuration | Setting |
| --- | --- |
| Model size | Small, next family |
| RWKV-Curve | SM195th (two-head, with session inputs) |
| RWKV-Instant | SM197sio (instant-only, with session inputs) |
| Default state precision | Compact low-rank |

The next-family models also read *when* each card was shown within a study session, not only the review history. Upstream ships them as release candidates: desktop Anki keeps the November 28 pair (SM118 and SM113) by default and runs these only when started with `ANKI_RWKV_NEXT_FAMILY=1`. Desktop and phone therefore give different predictions unless both run the same pair. Review history and presets still sync normally, and each device keeps its own model state.

**Deck Options** sets the scheduler and fallback, desired retention, review limits, RWKV queue refresh and same-day repeats. These settings live in the deck preset and sync across devices. With **Precompute next card** off, RWKV-Instant rescores after each grade before choosing the next card.

**Settings → Review Behavior → RWKV State** offers Compact low-rank, Compact int4 cards, int8 and f32. Precision is a per-device setting, and the app can rebuild its RWKV state from review history at any time.

## Backend

Amgi RWKV runs [JSchoreels' Anki Rust backend, Build 124 (`26.11b1+fsrs7`)](https://github.com/JSchoreels/anki/releases/tag/26.11b1%2Bfsrs7.build.124), which also provides FSRS-6 and FSRS-7. The fork does not follow every upstream release. It moves to a new build when new weights or backend fixes it needs land, and the bridge is checked against each new build before it ships.

[Where the iOS port differs from desktop](Documentation/RWKV_DESKTOP_DIFFERENCES.md) · [How the Swift and Rust layers connect](Documentation/RUST_BRIDGE.md)

## Reviewing

- **Navigation.** Swipe right from the left edge to leave a review, or left from the right edge to open Review settings, in portrait and landscape.
- **Corner controls.** Tap the upper-left corner for Back, Review Settings, Card Actions, OLED and Compact. Tapping outside closes them without flipping or grading.
- **Tap zones.** The left third of the card handles Undo and Again. The rest handles Show Answer and Good. In landscape the card sits in the center and the sides become tap zones.
- **Hideable bars.** Hide the top bar, the bottom bar or both, and match them to the card background. With the bottom bar hidden, tap the bottom center of an answer to bring up the grade buttons. They fade on their own or as soon as you grade.
- **Card Appearance.** OLED (`#000000` background) and Compact (extra fields fold away below the main answer) work on any note type. Start each card from the template default, the last mode used or your own defaults, and set per-deck presets that also apply to subdecks.

Browse lists notes under compact deck filters. **Collection actions** on Decks opens Browse Notes, Add Note, New Deck and Import Deck.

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

This repository does not host or redistribute the RWKV weights. The models were trained on the Anki Revlogs 10K dataset, whose terms limit use to research, and it is not settled whether models trained on it may be redistributed. The weights come straight from the upstream engine through a pinned submodule and are bundled at build time for personal use. For the same reason, the GitHub Actions workflow encrypts each IPA to the builder's public key before uploading it.

[Dataset license](https://huggingface.co/datasets/open-spaced-repetition/anki-revlogs-10k/resolve/main/LICENSE) · [Upstream weight notice](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/WEIGHTS-NOTICE.md) · [Discussion about model redistribution](https://github.com/open-spaced-repetition/srs-benchmark/issues/353)

Clone the repository with its submodules:

```bash
git clone --recurse-submodules --branch amgi-rwkv https://github.com/enriquecguerra/amgi-rwkv.git amgi
cd amgi
```

The pinned Build 124 submodule supplies both model folders, `sm195th/` and `sm197sio/`, under `anki-upstream/qt/aqt/rwkv_inference/`. They are part of that build's source tree and have no separate release archive yet. If they are missing, update the submodule with `git submodule update --init --recursive`.

To build in Xcode, follow the [local build guide](Documentation/BUILDING.md). To build an unsigned IPA with GitHub Actions, run **Build Unsigned IPA** with your age public key as `ipa_recipient`, download the encrypted artifact and decrypt it with your private key. Sign and provision the IPA before installing it on a device. [Build workflow](https://github.com/enriquecguerra/amgi-rwkv/actions/workflows/build-ipa.yml) · [Apple's guide to installing on your devices](https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices)

An [`ios17-support`](https://github.com/enriquecguerra/amgi-rwkv/tree/ios17-support) branch carries the same app with iOS 17 fallbacks. It builds in CI but has not been verified on an iOS 17 device.

## Roadmap

- **Model sizes and settings.** Choose other RWKV model sizes in the app and expose the full set of RWKV options, matching the desktop.
- **RWKV-Instant queue checks.** Verify daily limits, sibling burying and the due-date fallback against desktop.
- **iPad and iPhone Duo.** Native layouts for larger and dual screens across every tab, including Split View and multitasking.
- **watchOS.** Build out and verify the Apple Watch companion app.
- **Widgets.** Home Screen, Lock Screen, StandBy, Control Center, Live Activities and watch complications.
- **Interactive tutorial.** A walkthrough on first launch that can be replayed from Settings.
- **Game controllers.** Review with a Bluetooth controller such as an 8BitDo.

## Latest: v0.2 Build 11

- **Snappier shake mode.** The loose pieces fall faster, drift less and follow your finger more closely when dragged.
- **Throw the star.** Drag the star by its body and it comes out of the ring and follows your finger. Let go and it glides, bounces off the screen edges and drifts back into the ring. Its points still turn and spin it.
- **Star and ring can come apart.** In shake mode the star starts threaded through the ring, but a hard throw or shake pulls it free.
- **Firmer shake.** Breaking the screen loose now takes a real shake (two strong jolts), not a bump. Once loose, ordinary shakes keep the heat building.
- **Pull to refresh** uses the same grey spinner as the other tabs, and drags that start on the star or ring no longer refresh the page.

### v0.2 Build 10

- **The ring turns freely in 3D.** Grab it anywhere and drag any way, like rolling a ball: sideways swings it round the star, the front or back up or down skips it over the star like a jump rope, round an end turns it flat, and anything in between mixes those. Flick it and it spins about that axis, either way round, then slows and eases back into the logo's tilt.
- **The front of the ring comes first.** Where the ring passes in front of the star, a touch moves the ring instead of pressing the star, so it can be flung from there too. A tap there only wobbles it.
- **Orbit light on a flipped ring.** When the ring is turned over, the light now passes behind and in front of the star on the correct side.

### v0.2 Build 9

- **Shake the Focus screen.** A shake breaks it loose. Every separate bit of ink in the date and the greeting, down to the dot of an i, plus the star and the ring, falls with the phone's gravity, bumps into the others by its shape and can be dragged and thrown. The star stays threaded through the ring's hole. Tap empty space to put everything back.
- **Keep shaking.** The pieces heartbeat to blue, then turn blue, green, yellow, orange and red. Past red the screen freezes, trembles and goes off as a supernova, a black hole or a vortex, then puts itself back together with a line about it. After three in half an hour it gets tired and only answers with a message.
- **Pull down to refresh on Focus.** Pull down anywhere outside the star. The page itself doesn't scroll. A refresh checks the time again: a new part of the day always brings a new greeting, and the same part of the day often does.
- **Star points spin.** Grabbing a point of the star now turns it, and a flick sends it spinning. Stretching the points is a switch under Focus Animations, off by default.
- **Orbit light stays visible.** Behind the star it keeps its full strength instead of fading out for half of each lap.
- **Portrait menus.** On iPhone only the reviewer turns sideways; Today, Decks, Stats and Settings stay upright.

### v0.2 Build 8

- **Focus screen.** The star and ring are drawn as vectors and can be played with: spin the star, swing or turn the ring, hold or flick the orbit light. Tap the star to begin. Each animation is its own switch under Settings, Today.
- **Launch screen.** A short branded screen when the app opens from closed, or comes back after 15 minutes, gliding into the Focus star.
- **New tab icons** and a quieter **Extra** button for cloze cards in Compact mode.

### v0.2 Build 7

- **Edge taps grade on the answer.** The outer fifth of the card on each side grades the card even when a button, hint or link reaches into it from the middle, so a grading tap no longer opens a field. Those controls still open from the middle. A control that sits wholly inside the edge, such as a small icon, still works there. Text fields are not affected, and the question side is unchanged.

### v0.2 Build 6

- **Focus layout for Today.** A third choice beside Ring and Card in the Today settings. It shows only the logo and a Begin Session button, with no due counts, progress, streak or deck list. Counts still appear in Decks, Statistics and the reviewer.
- **Today polish.** The due ring sits lower under the page title, and the Today logo is sharper.

### v0.2 Build 5

- **Backend Build 124.** The Rust engine moves from Build 118 to Build 124. When two devices review the same FSRS card, the device that syncs second now reconciles its memory state from the combined history. Same-day repeats no longer take slots from the review limit when **Same-day reviews ignore review limit** is on. The update also brings two security fixes in the JSON library.
- **Next-family Small models.** RWKV-Curve now runs SM195th and RWKV-Instant runs SM197sio, both of which use session timing. The app rebuilds its RWKV state once after updating, so the first load takes longer than usual.
- **Smoother reveal and grading.** The reviewer no longer reapplies OLED and Compact a second time after each card appears, and it keeps a note type's stylesheets in place when they have not changed, so flipping and advancing restyle the card less.

Earlier v0.2 builds added grade buttons on demand, the iOS-style Settings icon tiles, deck hierarchy colors, note-type-independent OLED and Compact modes with per-deck presets, the vertical landscape corner controls, smoother landscape edge swipes, the collapsible deck tree with estimated study time, the Today ring and Due Today card, the unified Sync, Refresh and Profile toolbar, and the Statistics `Resume Last Used` period.

## Contributing

Send code and documentation changes through pull requests. Keep the model files, and IPA artifacts that contain them, out of pull requests and public releases. Anki's permission is required before redistributing the weights, including in free apps. [Anki Support](https://anki.tenderapp.com)

Application development tracks the original Amgi. See [Upstream synchronization](Documentation/UPSTREAM_SYNC.md) for the remotes and integration workflow.

## Credits and license

[Amgi RWKV](https://github.com/enriquecguerra/amgi-rwkv) is based on [Ivan Melck's FSRS-7 and RWKV fork](https://github.com/Ivan-Melck/amgi-fsrs7-rwkv) of [Vladimir Gusev's original Amgi](https://github.com/antigluten/amgi). [DreamAfar's Amgi fork](https://github.com/DreamAfar/Amgi) contributed features including image occlusion and template editing. The Anki project developed the [original Anki Rust engine](https://github.com/ankitects/anki). JSchoreels maintains the [Anki engine fork](https://github.com/JSchoreels/anki) and the [RWKV models](https://github.com/JSchoreels/anki-rwkv) used here, and Open Spaced Repetition maintains the [FSRS scheduling models](https://github.com/open-spaced-repetition/free-spaced-repetition-scheduler).

The application code is available under the [AGPL-3.0-or-later license](https://github.com/enriquecguerra/amgi-rwkv/blob/amgi-rwkv/LICENSE). The RWKV weights are subject to separate terms. [Model weight terms](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28)

Buying AnkiMobile, the official iPhone and iPad app, helps fund Anki's development. [AnkiMobile on the App Store](https://apps.apple.com/app/id373493387)
