# mongodb.zig

[![CI](https://github.com/im-ng/mongodb.zig/actions/workflows/ci.yml/badge.svg)](https://github.com/im-ng/mongodb.zig/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A native MongoDB driver for Zig. It speaks the OP_MSG wire protocol directly,
with SCRAM-SHA-256 authentication and optional TLS through the system OpenSSL
library. It is a standalone Zig 0.17.0.

## Origin

The sources are derived from the MongoDB datasource driver in the zero
framework: `zero/src/datasource/nosql/mongodb.zig`,
`mongodbClient.zig` and `zero/src/tls/openssl.{zig,h}` were moved here and made
self-contained. Zero's `Context`, error taxonomy and global `utils.io` were
replaced with explicit `std.Io` and allocator parameters. The wire protocol,
SCRAM authentication, BSON conversion and TLS behavior are preserved; nothing
in `src/`, `build.zig` or `build.zig.zon` imports zero.

## Quickstart

Requires Zig 0.17.0. OpenSSL development headers are needed for TLS. Bun is
needed only for the documentation site.

```bash
git clone https://github.com/im-ng/mongodb.zig.git
cd mongodb.zig
zig build test
zig build test -Doptimize=ReleaseSafe
```

Add it as a dependency:

```bash
zig fetch --save https://github.com/im-ng/mongodb.zig/archive/refs/heads/main.tar.gz
```

Then import the module. You supply the allocator and the `std.Io` reactor; there
is no global state to install.

```zig
const std = @import("std");
const mongodb = @import("mongodb");

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    var db = try mongodb.MongoDB.create(allocator, .{
        .io = init.io,
        .contact_points = "127.0.0.1:27017",
        .db = "test",
    });
    defer db.deinit();

    const reply = try db.query(allocator, "{\"ping\":1}");
    defer allocator.free(reply);
    std.debug.print("{s}\n", .{reply});
}
```

`create` only allocates buffers and copies the options. The first command opens
the socket, sends the `hello` handshake and, when a user is set, authenticates
with SCRAM-SHA-256. Each statement is a full MongoDB command JSON document. The
reply is JSON allocated by the allocator you pass, so you free it.

The lower layer is `mongodb.Connection`. Its `runCommand(allocator, db, cmd_json)`
takes a command JSON document and returns the same caller-owned JSON.

## TLS

Set `tls_enabled`, then hand the client a CA file and the DNS name on the server
certificate:

```zig
var db = try mongodb.MongoDB.create(allocator, .{
    .io = io,
    .contact_points = "127.0.0.1:27017",
    .user = "user",
    .pass = "pass",
    .tls_enabled = true,
    .tls_verify = true,
    .tls_ca_path = ca_path,
    .tls_server_name = "localhost",
});
```

TLS uses the system OpenSSL library through a `translate-c` binding. No TLS
proxy is needed. `src/main.zig` is a small demo you can run with `zig build run`;
it constructs a client without connecting.

## Integrating with zero

The module is consumable as an ordinary Zig dependency; no zero-side source
changes are required to compile against it. For local development, add a path
dependency; for a published checkout, replace it with a pinned `git+https` URL
and hash:

```zig
// zero/build.zig.zon
.dependencies = .{
    .mongodb = .{ .path = "../mongodb.zig" },
},
```

Resolve the module in `build.zig` and add it to the zero module (and to any
test module that exercises the datasource):

```zig
const mongodb_dep = b.dependency("mongodb", .{ .target = target, .optimize = optimize });
zero_module.addImport("mongodb", mongodb_dep.module("mongodb"));
```

A zero datasource adapter then passes the request context's allocator and
reactor instead of installing its own:

```zig
const mongodb = @import("mongodb");

const db = try mongodb.MongoDB.create(ctx.allocator, .{
    .io = ctx.io,
    .contact_points = opts.contact_points,
    .user = opts.user,
    .pass = opts.pass,
    .auth_source = opts.auth_source,
    .db = opts.db,
});
defer db.deinit();

// Same statement model as zero's NoSQL interface: a full command JSON document.
const reply = try db.query(ctx.allocator, statement);
```

`get` and `query` return a caller-owned reply that the adapter frees; `put` and
`delete` free their reply internally. `lastError()` reports a standalone
`ErrorKind` tag;
map it to zero's error taxonomy in the adapter if the health probe needs it.
`ctx.io` is preferred over `utils.io` because it keeps the driver free of
zero globals. This integration was checked with a separate consumer package
that imported `mongodb` via `b.dependency(...).module("mongodb")`.

## Documentation

The canonical hub is [`docs/README.md`](docs/README.md). Start with the
[guide](docs/guide.md) for a first program, the [API](docs/api.md) for exact
signatures, and [operations](docs/operations.md) for the test gates and TLS
fixture.

## Examples

[`examples/README.md`](examples/README.md) indexes the runnable mini-app. It is
a standalone Zig package, so you build it from its own directory:

```bash
cd examples/mongodb-basic
zig build
./zig-out/bin/mongodb-basic
```

Without a database it prints
`Client ready. Set MONGODB_RUN_QUERY=1 to ping MongoDB.`

## Configuration

[`configs/.env`](configs/.env) lists the `MONGODB_`-prefixed keys used by the
example and the gated tests. The example also loads its own
`examples/mongodb-basic/configs/.env` at startup. Process environment values win;
set `MONGODB_ENV_FILE` to read another path. The library only reads `Options`; it
never reads the environment.

## Verify

```bash
zig fmt --check build.zig build.zig.zon src examples
zig build test
zig build test -Doptimize=ReleaseSafe
cd examples/mongodb-basic && zig build test && zig build
bun install --frozen-lockfile && bun run docs:build
```

Brace and catch audits apply to code changes. Live round trips are opt-in with
`MONGODB_TEST=1` and `MONGODB_TLS_TEST=1`; see
[`testing/mongodb/README.md`](testing/mongodb/README.md).

## Limits

The target is MongoDB 5.0+. OP_MSG (opcode 2013) is the only wire protocol: no
OP_QUERY handshake and no OP_COMPRESSED. Contact points must be `host:port`.
Statements go to the server as written, so there is no value binding or query
builder. There is no connection pool and no per-command retry policy yet.

## License

MIT. See [LICENSE](LICENSE).
