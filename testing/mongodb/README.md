# MongoDB test fixtures

The unit tests in `src/` run with `zig build test` and need no server. Two live
tests are opt-in and use the `std.Io` supplied by the test runner.

## Plaintext round-trip

Start any MongoDB 5.0+ server on `127.0.0.1:27017`, then:

```bash
MONGODB_TEST=1 zig build test
```

Overrides: `MONGODB_HOST`, `MONGODB_PORT`, `MONGODB_USER`, `MONGODB_PASSWORD`,
`MONGODB_AUTH_SOURCE`, `MONGODB_DB`. If the server cannot be reached, the test
prints a note and returns instead of failing.

## Native TLS round-trip

`mongod.conf` in this directory is the TLS fixture: it requires TLS, uses a
server certificate/key bundle and trusts a CA file. Generate those with your
usual tooling, mount them at the paths in the config, then:

```bash
MONGODB_TLS_TEST=1 \
MONGODB_TLS_CA_PATH=/absolute/path/to/ca.pem \
MONGODB_TLS_SERVER_NAME=localhost \
zig build test
```

Overrides: `MONGODB_TLS_CONTACT_POINTS`, `MONGODB_TLS_SERVER_NAME`,
`MONGODB_TLS_CA_PATH`, plus the same credentials variables as above. The client
uses OpenSSL directly; no TLS-terminating bridge is needed.
