# Guide

A native MongoDB driver for Zig 0.17. This page takes you from a fresh checkout
to a working command.

## What / Why

The driver is a Zig module, not a service. You pass it an allocator and a
`std.Io`, and it opens a TCP connection on the first command. There is no global
reactor to install and no config file to load.

> [!IMPORTANT]
> Connection is lazy. `create` only allocates buffers and copies options. The
> first command does the TCP connect, the `hello` handshake and SCRAM-SHA-256
> auth when a user is set.

## Core

1. Add `mongodb` to your build graph and import it as `@import("mongodb")`.
2. Construct `MongoDB.create(allocator, options)` with your `std.Io`, a contact
   point and a database.
3. Call a method with a full command JSON document. Handle both the Zig error
   and the JSON reply.
4. Free the reply and call `deinit`.

See [api](./api.md) for the exact signatures and error set.

## Example first

```zig [src/main.zig]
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

Run the standalone example:

```bash [shell]
cd examples/mongodb-basic
zig build
./zig-out/bin/mongodb-basic
```

Without `MONGODB_RUN_QUERY` it prints
`Client ready. Set MONGODB_RUN_QUERY=1 to ping MongoDB.`

To ping a real server:

```bash [shell]
MONGODB_RUN_QUERY=1 MONGODB_COMMAND='{"ping":1}' \
  ./zig-out/bin/mongodb-basic
```

The example reads the contact point, credentials and database from
`MONGODB_CONTACT_POINTS`, `MONGODB_USER`, `MONGODB_PASSWORD`,
`MONGODB_AUTH_SOURCE` and `MONGODB_DB`. For a full create/read/update/delete
cycle, see [Todo CRUD](./examples.md#todo-crud).

## Raw commands

The wire layer is available when you need explicit control over the database on
each command:

```zig [src/main.zig]
var conn = try mongodb.Connection.init(allocator, .{
    .io = io,
    .contact_points = "127.0.0.1:27017",
    .db = "test",
});
defer conn.deinit();

const reply = try conn.runCommand(allocator, "test", "{\"ping\":1}");
defer allocator.free(reply);
```

`runCommand` sends the command JSON as BSON in an OP_MSG message and returns the
reply as JSON. The facade methods call the same path with the database from
`Options`.

## TLS

Set `tls_enabled`, then give the client a CA file and the name on the server
certificate:

```zig [src/main.zig]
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

OpenSSL is required at build time. The `translate_c` dependency generates the
bindings from `src/tls/openssl.h` and links `ssl` and `crypto`. No TLS proxy is
needed. `tls_cert_file` and `tls_key_file` add a client certificate when the
server asks for one.

## Trade-offs and limits

| Area | Status |
| ---- | ------ |
| OP_MSG `hello`, SCRAM-SHA-256, command JSON to BSON and back | ✅ |
| Native TLS through OpenSSL | ✅ |
| Facade `get`/`put`/`delete`/`query`/`dropCollection` and `lastError` | ✅ |
| OP_MSG document sequences and cursors | 🚧 |
| More BSON types, pooling, per-command retries | ⏳ |

> [!WARNING]
> Statements are sent verbatim as a command JSON document. There is no value
> binding, so escape untrusted input before putting it into the JSON. Contact
> points must include a port; a bare host is skipped silently.

## See also

- [API reference](./api.md)
- [Examples](./examples.md)
- [Documentation hub](./README.md)
