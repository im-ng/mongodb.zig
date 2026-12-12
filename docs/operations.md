# Operations

A native MongoDB driver for Zig 0.17. This page covers building, testing,
configuration, live fixtures and troubleshooting.

## What / Why

Local checks mirror CI: the same format check, Debug and ReleaseSafe tests,
standalone example build and docs build. Live database tests are opt-in because
they need a running MongoDB server.

## Core

```mermaid
flowchart LR
    fmt[zig fmt --check] --> test[zig build test]
    test --> safe[zig build test -Doptimize=ReleaseSafe]
    safe --> ex[example: zig build]
    ex --> docs[bun run docs:build]
```

| Task | Command |
| ---- | ------- |
| Format check | `zig fmt --check build.zig build.zig.zon src examples` |
| Tests (Debug) | `zig build test` |
| Tests (ReleaseSafe) | `zig build test -Doptimize=ReleaseSafe` |
| Demo | `zig build run` |
| Example | `cd examples/mongodb-basic && zig build` |
| Docs | `bun install --frozen-lockfile && bun run docs:build` |
| Docs sync | `bash scripts/sync-docs.sh` |
| Deploy | GitHub Pages, gated to push. Plain PRs never deploy. |

The example loads its own `configs/.env` at startup with `MONGODB_`-prefixed
keys. `zig build run` sets the working directory to the example package. Set
`MONGODB_ENV_FILE` to read another path; process environment values win over file
values. The library itself only reads `Options`; it never reads the environment.

## Example first

```bash [shell]
zig fmt --check build.zig build.zig.zon src examples
zig build test
zig build test -Doptimize=ReleaseSafe
cd examples/mongodb-basic && zig build
cd ../.. && bun install --frozen-lockfile && bun run docs:build
```

Brace and catch audits apply to code changes. A braceless `if` or `for` with a
non-return body needs braces. A `catch {}` or `catch unreachable` needs a
comment saying why it cannot fail or why the best effort is enough.

## Configuration and gated tests

The example reads these keys: `MONGODB_CONTACT_POINTS`, `MONGODB_USER`,
`MONGODB_PASSWORD`, `MONGODB_AUTH_SOURCE`, `MONGODB_DB`, `MONGODB_RUN_QUERY`,
`MONGODB_COMMAND` and `MONGODB_TODO`. It connects only when `MONGODB_RUN_QUERY`
or `MONGODB_TODO` is set. TLS is
enabled with `MONGODB_TLS_ENABLED` and `MONGODB_TLS_VERIFY`; trust and identity
come from `MONGODB_TLS_CA_PATH` and `MONGODB_TLS_SERVER_NAME`.

Live round trips in the test suite are gated:

```bash [shell]
MONGODB_TEST=1 zig build test
MONGODB_TLS_TEST=1 zig build test
```

`MONGODB_TEST=1` starts a plaintext round trip against `127.0.0.1:27017` by
default. Override it with `MONGODB_HOST` and `MONGODB_PORT`, plus the same
credential variables the example uses. If the server cannot be reached, the
plaintext test prints a note and returns instead of failing.

`MONGODB_TLS_TEST=1` uses native OpenSSL TLS. Override the defaults with
`MONGODB_TLS_CONTACT_POINTS`, `MONGODB_TLS_SERVER_NAME` and
`MONGODB_TLS_CA_PATH`. `testing/mongodb/mongod.conf` is the TLS fixture: it
requires TLS, uses a certificate/key bundle and trusts a CA file. See
`testing/mongodb/README.md` for how to generate those files and mount them. No
TLS-terminating bridge is needed.

## Trade-offs and limits

There is no coverage, benchmark or cross-target job by default. CI does not
start a MongoDB service, so the live and TLS tests stay opt-in.

> [!WARNING]
> A contact point without a colon is skipped silently. Write `host:port`, not
> just `host`. With `tls_verify` on, you must also supply a CA path and a server
> name that matches the certificate, or the handshake will fail.

> [!NOTE]
> TLS uses system OpenSSL through `translate_c`, not `std.crypto.tls`. MongoDB 8
> with OpenSSL 3 rejects Zig's native ClientHello. OpenSSL development headers
> are needed at build time for the `translate_c` translation to work.

## See also

- [Architecture](./architecture.md)
- [API reference](./api.md)
- [Documentation hub](./README.md)
