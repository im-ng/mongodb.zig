# mongodb-basic

The smallest runnable app in mongodb.zig. It constructs a real `MongoDB`
client from the library source and connects only when asked to.

## Run

From the repository root:

```bash
cd examples/mongodb-basic
zig build
./zig-out/bin/mongodb-basic
```

`zig build test` runs the example's own unit tests; `zig build run` builds and
runs in one step. Without a database the output is:

```
Client ready. Set MONGODB_RUN_QUERY=1 to ping MongoDB.
```

## Configuration file

The example reads `configs/.env` on startup. `zig build run` sets the working
directory to this package, so the path resolves from anywhere. Uncomment keys in
the file instead of exporting them by hand:

```bash [shell]
cd examples/mongodb-basic
zig build run
```

Values already in the process environment win over the file. Point
`MONGODB_ENV_FILE` at another path to use a different file:

```bash [shell]
MONGODB_ENV_FILE=./configs/.todo.env MONGODB_TODO=1 zig build run
```

Blank lines, `#` comments and `export ` prefixes are ignored. Quoted values are
supported; double quotes decode `\n`, `\r`, `\t` and escapes. The file is capped
at 1 MiB.

## Ping a server

```bash
MONGODB_RUN_QUERY=1 \
MONGODB_COMMAND='{"ping":1}' \
./zig-out/bin/mongodb-basic
```

The JSON reply goes to standard output. Use `MONGODB_CONTACT_POINTS`,
`MONGODB_USER`, `MONGODB_PASSWORD`, `MONGODB_AUTH_SOURCE` and `MONGODB_DB` to
match your server.

## Todo CRUD

Set `MONGODB_TODO=1` to run a full create/read/update/delete cycle on one
document in the `todos` collection. The app clears old rows first, inserts a
todo, reads its title, marks it done, then deletes it. Each step prints its raw
command reply:

```bash [shell]
MONGODB_TODO=1 ./zig-out/bin/mongodb-basic
```

```text
created:  {"n":1,"ok":1}
title:    {"queryResult":{"title":"Write the example"},"ok":1}
updated:  {"n":1,"nModified":1,"ok":1}
deleted:  {"n":1,"ok":1}
```

The reply fields come from the server, which may add its own metadata. This mode
ignores `MONGODB_RUN_QUERY` and `MONGODB_COMMAND`; TLS settings still apply.

## TLS

Point the client at a TLS-enabled server and trust its CA:

```bash
MONGODB_TLS_ENABLED=1 MONGODB_TLS_VERIFY=1 \
MONGODB_TLS_CA_PATH=/absolute/path/to/ca.pem \
MONGODB_TLS_SERVER_NAME=localhost MONGODB_RUN_QUERY=1 \
./zig-out/bin/mongodb-basic
```

`testing/mongodb/` holds the TLS fixture used by the gated tests.

## Build layout

This is its own Zig package with `build.zig`, `build.zig.zon`, `configs/.env`
and `src/main.zig`. Its zon pins `translate_c`; `build.zig` imports the library
source and the OpenSSL header directly, so no sibling path dependency is needed.
The env loader lives in `src/env_file.zig` and the todo commands in `src/main.zig`.
