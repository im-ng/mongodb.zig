# Examples

A native MongoDB driver for Zig 0.17. This page lists complete programs you can
build and copy.

## What / Why

An example compiles the public API the way a reader will actually use it. CI
builds the example, so a snippet here cannot quietly drift from the library.

## Core

Every example is its own Zig package under `examples/<name>-basic/`, with a
`build.zig`, `build.zig.zon`, `configs/.env`, `src/main.zig` and `readme.md`.
The example's zon pins `translate_c` and its build file imports the library
source directly, so there is no sibling path dependency.

| Example | Shows | Status |
| ------- | ----- | ------ |
| `mongodb-basic` | Client construction, optional command, JSON output, todo CRUD | ✅ |

## Example first

```bash [shell]
cd examples/mongodb-basic
zig build
./zig-out/bin/mongodb-basic
```

Without a database, the program prints:

```text
Client ready. Set MONGODB_RUN_QUERY=1 to ping MongoDB.
```

With a database available:

```bash [shell]
MONGODB_RUN_QUERY=1 MONGODB_COMMAND='{"ping":1}' \
  ./zig-out/bin/mongodb-basic
```

The JSON reply goes to standard output. Use `MONGODB_CONTACT_POINTS`,
`MONGODB_USER`, `MONGODB_PASSWORD`, `MONGODB_AUTH_SOURCE` and `MONGODB_DB` to
match your server. `zig build run` builds and runs in one step.

```zig [src/main.zig]
const std = @import("std");
const mongodb = @import("mongodb");

pub fn main(init: std.process.Init) !void {
    var db = try mongodb.MongoDB.create(init.gpa, .{
        .io = init.io,
        .contact_points = "127.0.0.1:27017",
        .db = "test",
    });
    defer db.deinit();
}
```

The real example continues with a command when `MONGODB_RUN_QUERY` is set; see
`examples/mongodb-basic/src/main.zig`.

## Configuration file

The example reads `configs/.env` at startup, so keys can live in a file instead
of the shell. Uncomment the ones you need and run:

```bash [shell]
cd examples/mongodb-basic && zig build run
```

Process environment values win over file values. Set `MONGODB_ENV_FILE` to read
another path; a missing explicit path is an error. The syntax and quote handling
are described in the example's own readme.

## Todo CRUD

Set `MONGODB_TODO=1` to run a full create/read/update/delete cycle on one
document in the `todos` collection:

```bash [shell]
MONGODB_TODO=1 ./zig-out/bin/mongodb-basic
```

The app clears old rows first, so a second run does not hit a duplicate `_id`.
It prints the raw command reply for each step. The server may add its own
metadata fields:

```text
created:  {"n":1,"ok":1}
title:    {"queryResult":{"title":"Write the example"},"ok":1}
updated:  {"n":1,"nModified":1,"ok":1}
deleted:  {"n":1,"ok":1}
```

This mode ignores `MONGODB_RUN_QUERY` and `MONGODB_COMMAND`. The command JSON
lives in `examples/mongodb-basic/src/main.zig`; the driver has no value binding,
so the todo id is written into the literals.

## TLS

`MONGODB_TLS_ENABLED` and `MONGODB_TLS_VERIFY` turn on native TLS. Point the
example at a TLS-enabled server and trust its CA:

```bash [shell]
MONGODB_TLS_ENABLED=1 MONGODB_TLS_VERIFY=1 \
  MONGODB_TLS_CA_PATH=/absolute/path/to/ca.pem \
  MONGODB_TLS_SERVER_NAME=localhost MONGODB_RUN_QUERY=1 \
  ./zig-out/bin/mongodb-basic
```

`testing/mongodb/mongod.conf` is the fixture used by the gated TLS test. See
[operations](./operations.md) for the test switches and overrides.

## Trade-offs and limits

Examples are deliberately small. They do not cover error recovery, pooling or
production configuration. The example has its own `test` step for defaults that
live in its package; the library tests remain the default gate.

> [!NOTE]
> The example builds and tests from its own directory. There is no
> `examples/build.zig` and no `cd examples && zig build` step.

## See also

- [Guide](./guide.md)
- [API reference](./api.md)
- [Documentation hub](./README.md)
