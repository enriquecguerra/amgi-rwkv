# RWKV: deliberate differences from the desktop

The RWKV code in `anki-bridge-rs/src/rwkv/` ports the desktop fork's
`qt/aqt/rwkv_scheduler.py` and aims to match it exactly. This file records the
places where it deliberately does not, and why, so nobody "fixes" them back.

## Build 124 runtime and the next-family Small pair

*Decided 2026-12-12 for v0.2 Build 5.*

AMGI pins the same Anki backend as Windows Build 124, but bundles the
next-family Small pair: SM195th for RWKV-Curve and SM197sio for RWKV-Instant.
**Desktop:** Build 124 still runs SM118 and SM113 by default and loads the next
family only with `ANKI_RWKV_NEXT_FAMILY=1`. **iOS:** only the next family is
bundled, so the two apps give different predictions unless the desktop opts in.

Both models read six session inputs built from each review's show time. The
bridge fills `show_millis` the way the desktop does: history replay uses the
native builder's value (review id minus revlog duration), a live answer uses
its revlog id minus its duration, and a live query uses the current time.
Queries derived from an earlier input (calibration and memorised replays) keep
that input's show time.

The default precision is Compact low-rank. AMGI keeps it in a separate iOS
preference and rebuilds model state in a separate local cache. The cache key
includes a digest of both weight files, so the model switch forces one full
rebuild. Deck presets and the review history remain in the collection and
sync normally through the configured server.

Verify the next card, answer intervals, and sync behavior on a copy of the
same collection before switching daily builds. Compare predictions after a
full state rebuild on both devices.

## Synced reviews are always replayed

*Decided 2026-10-16.*

**Desktop:** after a sync, synced reviews older than 8 days are not replayed
(`ignoredReviewIds` in the state cache, cutoff
`_RWKV_STATE_CACHE_CHECKPOINT_MAX_AGE_MILLIS`). The desktop keeps its previous
state, warns that it left those reviews out, and suggests running Rebuild RWKV
State.

**iOS:** `history_params` in `mod.rs` never sets `ignored_review_ids`, so a sync
that brings in older reviews leads to a full replay. The result is what the
desktop's Rebuild RWKV State produces.

**Why:** skipping saves a replay, but it costs too much accuracy for what it
saves. Measured on a real 27,335-review, 4,193-review-card collection by
replaying the history in full and again with the skipped reviews left out:

| Reviews skipped | Cards reviewed in that period: mean / p90 R gap | Other cards: mean R gap | Due status differs (R above or below 90%) |
|---|---|---|---|
| 7 days | 8.9 / 20 points | 1.6 points | 6% of review cards |
| 14 days | 9.7 / 25 points | 2.2 points | 9% |
| 30 days | 12.9 / 31 points | 5.1 points | 16% |

Cards that weren't reviewed in that period also shift, because RWKV keeps state
shared across cards. A full replay of that history took a few seconds on a
desktop CPU.

**Consequence:** a device that studies for more than 8 days without syncing
leaves the two apps disagreeing until the desktop rebuilds. iOS is the exact
one.
