# Syncing Amgi RWKV with upstream

[antigluten/amgi](https://github.com/antigluten/amgi) is the upstream for Amgi application code. GitHub records [Ivan-Melck/amgi-fsrs7-rwkv](https://github.com/Ivan-Melck/amgi-fsrs7-rwkv) as this repository’s immediate fork parent and antigluten/amgi as the source of the fork network. The intermediate fork remains part of the project’s history and is a reference for the RWKV port.

| Ref or dependency | Purpose |
| --- | --- |
| `origin/amgi-rwkv` | Published Amgi RWKV branch and default push destination |
| `upstream/main` | Primary branch for tracking and integrating original Amgi changes |
| `fork-parent/main` | Optional reference for comparing inherited work |
| `anki-upstream` | Separate engine submodule pinned to JSchoreels/anki. Update it independently of Amgi application code. |

The maintenance checkout uses these remote names. In another clone, add `upstream` with the commands below. If the original repository is already configured under `amgi-original`, rename that remote with `git remote rename amgi-original upstream`.

```sh
git remote add upstream https://github.com/antigluten/amgi.git
git config remote.pushDefault origin
git fetch --no-tags upstream main
```

Keep the local `amgi-rwkv` branch tracking `origin/amgi-rwkv`. Fetch and review original Amgi through `upstream/main`. GitHub’s **Sync fork** follows the GitHub fork relationship, so use the Git remote for this workflow. [GitHub’s guide to configuring a fork remote](https://docs.github.com/en/pull-requests/how-tos/work-with-forks/configuring-a-remote-repository-for-a-fork)

## Integration assessment

The initial audit compared Amgi RWKV `65a6cef`, original Amgi `f4b145a`, and the intermediate fork `1a47faf`.

| Comparison | Left-only commits | Right-only commits | Merge base |
| --- | ---: | ---: | --- |
| Amgi RWKV / original Amgi | 109 | 187 | `63440c5` |
| Amgi RWKV / intermediate fork | 58 | 2 | `4067be2` |
| Intermediate fork / original Amgi | 53 | 187 | `63440c5` |

The two intermediate-only commits change its README. They cover a backend link and the intermediate fork’s tag-based release process. The application and scheduler work inherited from that fork is already in Amgi RWKV’s history.

A merge simulation against original Amgi reported 42 conflict messages, including content conflicts in the build workflow, reviewer and root navigation, Deck Options, Swift/Rust bridge, and lockfiles. The tree comparison found 62 paths changed on both sides since the common base. Some unwanted changes can apply cleanly, so review the entire resulting tree as well as the conflicts.

- **Build and packaging.** Original Amgi replaced the XcodeGen/SwiftPM project setup with Tuist. Integrating that migration requires carrying over the app target, bundle identity and entitlements, model resources, adaptive icons, and the manual workflow that encrypts IPA artifacts before upload.
- **Scheduler and bridge.** Original Amgi uses the official Anki backend. Amgi RWKV retains the intermediate fork’s on-device RWKV runtime, scheduler and Deck Options wiring, generated protobuf and dispatch mappings, state replay and caching, calibration and memorised statistics, and multi-step undo and redo. Keep the current JSchoreels engine pin, the SM195th/SM197sio models with their show-time inputs, and compact low-rank behavior together while integrating App-side changes.
- **Reviewer and UI.** Upstream’s review re-queueing and changes to review content touch the same code as the custom reviewer and gestures. Reconcile them against the existing navigation, review controls, Browse behavior, and the intentional removal of the EPUB reader and dictionary. The upstream icon picker and reader target definitions also need explicit review.
- **Candidate improvements.** Upstream added sync cancellation and media-sync fixes, foreground refresh, note editing and find/replace improvements, and MathJax scrolling fixes. Review their dependencies before bringing them across.

## Synchronization workflow

1. **Review incoming changes.** Fetch `upstream/main` periodically or at a release milestone. Compare from the merge base and read upstream pull requests in first-parent order. Use a pinned upstream commit for each integration so the result is reproducible.
2. **Take targeted fixes when needed.** If an upstream fix can stand on its own, port it in a small pull request. Record the upstream commit so the fix can be recognized during the first larger integration.
3. **Integrate a milestone on a dedicated branch.** After approval, start from `origin/amgi-rwkv` in an isolated checkout on macOS or Linux. A full Windows checkout hits the reserved filename `anki-bridge-rs/src/aux.rs`. Merge a reviewed upstream commit on this branch to record the shared history. Resolve build tooling and packaging, then the engine and bridge, then reviewer and UI behavior. A first integration may need multiple review checkpoints. Treat a JSchoreels engine bump as a separate change.
4. **Verify before promoting.** Generate the project, build the iOS simulator and encrypted device archive, and test on a disposable collection. Exercise scheduler selection, preset round-trips, Instant queue ordering, Curve intervals, sync and state replay, undo and redo, stats, reviewer gestures, and the affected upstream features. Check the bundle identifier, entitlements, icons, and model resources in the packaged app.
5. **Keep the merge ancestry.** Land the tested integration through a merge commit or a fast-forward to the tested merge. This records the upstream commits as integrated, so the next cycle can focus on new changes. Keep fork-specific patches small and isolated where practical.

## Backport audit

Reviewed original Amgi through `f4b145a` against Amgi RWKV `3573604`, including the v0.3.0 release, 39 first-parent changes after the shared base, and open upstream issues and pull requests. The fixes below use the fork’s existing project structure and the pinned JSchoreels/anki engine.

| Upstream changes | Disposition |
| --- | --- |
| #42, #58, #59, #72, #99 | Ported mixed audio and speech replay, reviewer link hardening, horizontal MathJax scrolling, rich note-field scrolling, and protection for the bottom content inset. Case-insensitive sound markers were already supported. |
| #44, #73, #93, #95 | Ported full and merge media sync, cancellation, sign-in from Sync Server settings, and the logout dialog anchor. The new RPCs were checked against the fork’s pinned protobuf and Rust implementation. |
| #43, #45, #50, #54, #65 | Ported widget snapshots, chart axis layout, swipe-to-delete, integer bounds checking, and foreground refresh at the Anki day rollover. Integer bounds checking also covers the fork’s RWKV options and legacy FSRS request. |
| #101, #112, #114 and `df8420f` | Ported picker layout, deck activity wording, heatmap clipping, and explicit failure when saving media without an open collection. |
| #41, #67, #110 | Existing sub-minute learning steps and Today summary already cover the affected behavior. |
| #53 | The fork has live dispatch coverage built against its own bridge. The new sync factories have matching live probes. Original Amgi’s numeric dispatch table targets its engine. |
| #47, #48, #55 and the EPUB portion of #72 | The affected reader and dictionary components were intentionally removed. |
| #51, #57, #60, #61, #63, #68, #71, #83 | Feature changes or scheduler-sensitive work for separate review. In particular, reviewer re-queueing must work with RWKV-Instant, RWKV-Curve and multi-step undo/redo. |
| #74, #80, #82, #85, #87–89 | Pinned the Actions already in use, disabled persisted checkout credentials, and resolved updated Serde, Ammonia, Quinn and Rustls dependencies against the existing engine pin. #86 targets a Rand series that the fork does not use. |
| #62, #66, #70, #75–79, #84, #96, #109 | Kept the fork’s app versioning, XcodeGen project, asset packaging, encrypted manual distribution and contribution policy. The fork does not use upstream’s release-publishing or attestation jobs. Action major-version updates remain separate from this backport. |

The fork already pages note records and performs search off the main actor. [Upstream #107](https://github.com/antigluten/amgi/issues/107) reports a Browse hang, with no merged fix. The fork still loads matching IDs before displaying the first page, so large-collection performance should be verified with a representative collection. Other open proposals, including localization, controller support and reviewer layout changes, remain separate from this backport.

Before promoting these fixes, exercise local and self-hosted sync on a disposable collection, including cancellation and a media merge. Run the iOS simulator suite and check reviewer taps, MathJax, and TTS on device. Check the chart and widget changes on their supported targets.
