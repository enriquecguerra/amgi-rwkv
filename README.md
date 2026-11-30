# Amgi RWKV

Amgi RWKV is an unofficial Amgi fork for iPhone, maintained for personal use. It is tailored to on-device RWKV review scheduling and a compact reviewer. It supports offline study and sync with AnkiWeb or a compatible self-hosted server.

**Build 26 · 0.1 · iOS 18 or later**

## What this fork is for

I use this fork to study on iPhone with the same RWKV models and storage precision as my Windows Anki setup. The usual setup is **RWKV-Instant with RWKV-Curve as the fallback**. Instant helps choose which card to review now, and Curve calculates its next interval and due date.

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

The Build Unsigned IPA workflow packages a personal build for SideStore and encrypts the downloadable artifact to your age public key. Use the local build guide to build from source. [Build workflow](https://github.com/enriquecguerra/amgi-rwkv/actions/workflows/build-ipa.yml) · [Local build guide](Documentation/BUILDING.md)

## Credits and license

Amgi RWKV is based on Ivan Melck’s FSRS-7 / RWKV fork of Vladimir Gusev’s original Amgi. DreamAfar contributed features including image occlusion and template editing. The Anki project developed the original Rust engine, and JSchoreels maintains the engine fork and RWKV models used here. [Ivan Melck’s fork](https://github.com/Ivan-Melck/amgi-fsrs7-rwkv) · [Original Amgi README](https://github.com/antigluten/amgi#readme) · [Anki](https://github.com/ankitects/anki)

Purchasing AnkiMobile, the official iPhone and iPad app, helps fund Anki development and keep AnkiWeb running. [AnkiMobile on the App Store](https://apps.apple.com/app/id373493387)

The application code is licensed under AGPL-3.0. The RWKV weights are subject to separate terms. [Code license](LICENSE) · [Model weight terms](https://github.com/JSchoreels/anki-rwkv/releases/tag/rwkv-family-2026-11-28)
