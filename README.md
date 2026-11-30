# Amgi RWKV

Amgi RWKV is an unofficial Amgi fork for iPhone, maintained for personal use. It is tailored to on-device RWKV review scheduling and a compact reviewer. It supports offline study and sync with a compatible self-hosted server. AnkiWeb sync may be technically possible through the integration inherited from Amgi. Whether Amgi’s arrangement with AnkiWeb extends to this fork remains unconfirmed. [Upstream discussion](https://github.com/antigluten/amgi/issues/12)

**Build 26 · 0.1 · iOS 18 or later**

## What this fork is for

I use this fork to study on iPhone with the same RWKV models and storage precision as my Windows Anki setup. I sync the two devices through my own self-hosted Anki sync server. My usual setup is **RWKV-Instant with RWKV-Curve as the fallback**. Instant helps choose which card to review now, and Curve calculates its next interval and due date.

## RWKV and FSRS

Build 26 uses [JSchoreels’ Anki Rust backend, Build 118 (`26.11b1+fsrs7`)](https://github.com/JSchoreels/anki/releases/tag/26.11b1%2Bfsrs7.build.118). The same backend includes **FSRS-6 and FSRS-7**, which are available as review schedulers or as due-date fallbacks for Instant.

| Bundled configuration | Setting |
| --- | --- |
| Model size | Small only |
| RWKV-Instant | SM113 |
| RWKV-Curve | SM118 |
| Default state precision | Compact low-rank, using 6-bit factors for Small |

**Deck Options** lets you choose the scheduler and fallback, adjust desired retention and review limits, and tune RWKV queue refresh and same-day repeats. The app can read synced preset settings (for example if **Precompute next card** is toggled, etc.).

**Settings → Review Behavior → RWKV State** offers Compact low-rank, Compact int4 cards, int8, and f32. Storage precision is local to each device. Build 26 rebuilds the local RWKV state from review history on first use.

[RWKV model family and weight terms](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28) · [RWKV differences from desktop](Documentation/RWKV_DESKTOP_DIFFERENCES.md)

## Reviewer and study

Swipe right from the left edge to leave a review, or left from the right edge to open Review settings. Show or hide the reviewer bars, match them to the card background, and choose whether to display counts, the status bar, or the Show Answer button. Browse shows notes below compact deck filters, and the main **+** menu offers **Add Note** and **New Deck**.

## Build and install

For a personal build, clone this repository with its submodules:

```bash
git clone --recurse-submodules --branch amgi-ios-personal https://github.com/enriquecguerra/amgi-rwkv.git amgi
cd amgi
```

The pinned [JSchoreels/anki Build 118 backend](https://github.com/JSchoreels/anki/releases/tag/26.11b1%2Bfsrs7.build.118) supplies the two model folders under `anki-upstream/qt/aqt/rwkv_inference/`. If you need to fetch the model files separately, use the [November 28 model release](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28):

| Release archive | Destination under `anki-upstream/qt/aqt/rwkv_inference/` |
| --- | --- |
| [Small two-head (SM118)](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/rwkv-small-two-head.zip) | `sm118/` |
| [Small Instant-Only (SM113)](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/rwkv-small-instant-only.zip) | `sm113/` |

Check the archives against the release’s [SHA256SUMS](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/SHA256SUMS). Copy the weights, answer-time files, `architecture.json`, and `manifest.json` into their respective folders.

Follow the [local build guide](Documentation/BUILDING.md) to build the app in Xcode. To create an unsigned IPA with GitHub Actions, run **Build Unsigned IPA** and supply your age public key as `ipa_recipient`. Download the encrypted artifact and decrypt it locally with your matching private key. [Build workflow](https://github.com/enriquecguerra/amgi-rwkv/actions/workflows/build-ipa.yml)

## Contributing

Send code and documentation changes through pull requests. Keep the model files and IPA artifacts that contain them out of PRs and public releases. Anki’s permission is required before redistributing the weights, including in free apps. The upstream release describes the terms and how to request permission. [Model weight notice](https://github.com/JSchoreels/anki-rwkv/releases/download/rwkv-family-2026-11-28/WEIGHTS-NOTICE.md) · [Anki Support](https://anki.tenderapp.com)

## Credits and license

Amgi RWKV is based on Ivan Melck’s FSRS-7 / RWKV fork of Vladimir Gusev’s original Amgi. DreamAfar contributed features including image occlusion and template editing. The Anki project developed the original Rust engine, and JSchoreels maintains the engine fork and RWKV models used here. [Ivan Melck’s fork](https://github.com/Ivan-Melck/amgi-fsrs7-rwkv) · [Original Amgi README](https://github.com/antigluten/amgi#readme) · [Anki](https://github.com/ankitects/anki)

Purchasing AnkiMobile, the official iPhone and iPad app, helps fund Anki development and keep AnkiWeb running. [AnkiMobile on the App Store](https://apps.apple.com/app/id373493387)

The application code is licensed under AGPL-3.0. The RWKV weights are subject to separate terms. [Code license](LICENSE) · [Model weight terms](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28)
