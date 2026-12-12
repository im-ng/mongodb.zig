# Architecture

A native MongoDB driver for Zig 0.17. This page maps the source files, the wire
flow and who owns each piece of state.

## What / Why

The port from zero removed every zero-internal dependency. What remains is a
small set of files that any Zig 0.17 application can import. The caller supplies
the reactor and the allocator, and the wire client owns one socket at a time.

## Core

```mermaid
flowchart LR
    app[Application / example] -->|import| root[src/root.zig<br/>public API]
    root --> facade[src/mongodb.zig<br/>MongoDB facade]
    root --> wire[src/mongodb_client.zig<br/>OP_MSG wire client]
    facade --> wire
    wire --> tls[src/tls/openssl.zig<br/>optional TLS]
    wire --> stream[std.Io.net.Stream]
    stream --> db[(MongoDB)]
    wire --> codec[JSON to BSON<br/>BSON to JSON]
```

| Layer | Lives in | Owns |
| ----- | -------- | ---- |
| Public API | `src/root.zig` | Re-exports `client`, `Options`, `MongoDB`, `ErrorKind`, `LastError`, `Connection` and `ClientOptions`. |
| Facade | `src/mongodb.zig` | Allocator-based get/put/delete/query/dropCollection and the atomic last-error class. |
| Wire client | `src/mongodb_client.zig` | OP_MSG framing, lazy connect, `hello`, SCRAM-SHA-256, JSON/BSON conversion and the command mutex. |
| TLS | `src/tls/openssl.zig`, `src/tls/openssl.h` | OpenSSL context and `std.Io` reader/writer adapters. |
| Build | `build.zig`, `build/common.zig`, `build.zig.zon` | Module graph, OpenSSL translation, `test` and `run` steps. |
| Demo | `src/main.zig` | Constructs a client without connecting. |
| Example | `examples/mongodb-basic/` | Standalone package importing `src/root.zig` directly. |

The test module is separate from the demo module so `zig build test` compiles
the library on its own. The example has its own `build.zig.zon` pinning
`translate_c`; it imports the library source directly, with no sibling path
dependency.

> [!IMPORTANT]
> `Connection.init` copies every string from `Options` and `deinit` frees them.
> Replies from `runCommand` and the facade are allocated with the caller's
> allocator and must be freed by the caller.

## Example first

```bash [shell]
zig build test
zig build test -Doptimize=ReleaseSafe
cd examples/mongodb-basic && zig build
```

Wire flow for the first command:

```mermaid
sequenceDiagram
    participant App
    participant Facade as MongoDB
    participant Conn as Connection
    participant DB as MongoDB

    App->>Facade: create(allocator, options)
    App->>Facade: query(allocator, command JSON)
    Facade->>Conn: runCommand(allocator, db, command JSON)
    Conn->>DB: TCP connect (contact points in order)
    opt TLS enabled
        Conn->>DB: OpenSSL handshake
    end
    Conn->>DB: OP_MSG hello
    DB-->>Conn: ok: 1
    opt user set
        Conn->>DB: saslStart / saslContinue (SCRAM-SHA-256)
        DB-->>Conn: ok: 1, done: true
    end
    Conn->>DB: OP_MSG command with BSON body
    DB-->>Conn: OP_MSG reply
    Conn-->>Facade: JSON allocated by caller
    Facade-->>App: JSON
```

The mutex on `Connection` serialises commands, so one connection is safe to
share. There is no pool, no node discovery and no retry budget. The client
targets MongoDB 5.0+ and uses OP_MSG only: no OP_QUERY handshake and no
OP_COMPRESSED. TLS is layered on the socket by swapping the reader and writer
interfaces after the TCP connect.

## Trade-offs and limits

The BSON layer covers the common types: doubles, strings, documents, arrays,
binary, ObjectId, booleans, datetimes, int32 and int64. An ObjectId is written
in JSON as `{"$oid":"..."}`. Unsupported BSON types return
`MongoBsonUnsupported` rather than being silently dropped.

The facade records a failure class on error and clears it at the start of the
next call. The precise Zig error still comes back from the call itself.

## See also

- [API reference](./api.md)
- [Guide](./guide.md)
- [Documentation hub](./README.md)
