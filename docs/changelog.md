# Changelog

> [!NOTE]
> This is the timeline: what shipped, and how it was verified. Current behavior
> lives in [`docs/`](./start.md) (published as mongodb.zig). When this
> file and `docs/` disagree, trust `docs/`.

## Unreleased — MongoDB wire driver migration

- Ported zero's MongoDB datasource driver into a standalone `mongodb` module with
  no zero-internal imports.
  - `src/mongodb_client.zig`: a pure-Zig `Connection` that speaks OP_MSG
    (opcode 2013) over `std.Io.net`, encodes command JSON as BSON, decodes BSON
    replies as JSON, authenticates with SCRAM-SHA-256, connects lazily on the
    first command and serialises commands with `std.Io.Mutex`.
  - `src/mongodb.zig`: an allocator-based `MongoDB` facade with `get`, `put`,
    `delete`, `query`, `dropCollection` and a thread-safe `lastError()` accessor.
    `ErrorKind` names the failure class; `LastError.status` stays zero because
    there is no HTTP layer.
  - `src/tls/openssl.zig` and `openssl.h`: optional system OpenSSL TLS with
    verification, CA and server-name checks, plus client certificate and key.
  - `src/root.zig`: re-exports `client`, `Options`, `MongoDB`, `ErrorKind`,
    `LastError`, `Connection` and `ClientOptions`.
  - `build/common.zig`: `translate_c` module and `ssl`/`crypto` linking for both
    the library module and the test module.
- Replaced zero's request context with an explicit allocator and a caller-supplied
  `std.Io`. `Connection.init` copies every config string; returned JSON is owned
  by the caller.
- Added offline BSON/JSON and command-builder tests, and gated plaintext and
  native-TLS round trips with `MONGODB_TEST=1` and `MONGODB_TLS_TEST=1`.
- Added `testing/mongodb/mongod.conf` and its README for the gated fixtures.
- Rewrote the README, docs and example against the real API. The example builds
  as a standalone package from `examples/mongodb-basic`.
- Targets MongoDB 5.0+. There is no OP_QUERY handshake and no OP_COMPRESSED.
- Verified with `zig fmt --check`, brace and catch audits, `zig build test` in
  Debug and ReleaseSafe, the standalone example build, and
  `bun install --frozen-lockfile && bun run docs:build`.
