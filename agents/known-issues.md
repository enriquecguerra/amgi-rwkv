# Known issues

Behaviour that looks like a bug in the code you are touching, and is not.

## Engine

- **Deck tree with counts fails on a fresh sync.** Pass `now=0` to skip counts
  and fetch per-deck counts separately.
- **`SyncCollection` returns `FULL_DOWNLOAD` for an empty local collection.**
  Act on it — trigger the download — rather than reporting "already complete".
- **Apple's Compression framework has no zstd.** Rust handles zstd internally;
  no Swift-side compression is needed.

## Toolchain

- **SourceKit reports errors that do not exist.** Trust `build_sim` /
  `BuildProject` over the editor.
- **`CODE_SIGNING_ALLOWED=NO` breaks a keychain test.** See
  `agents/build-and-verify.md`.
