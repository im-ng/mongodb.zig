# mongodb.zig Documentation

> These Markdown files are the source of the VitePress site. `bun run docs:dev`
> serves them locally; `bun run docs:build` publishes them. This page is the
> canonical hub; `index.md` is the site home and `start.md` is the published copy
> of this hub.

**Start here. This page is the map.** Read the mental model once, then follow
the path that matches what you're doing: using the module ([guide](./guide.md)),
looking up a symbol ([api](./api.md)), copying a working program
([examples](./examples.md)), reading the wire code
([architecture](./architecture.md)), or running tests against a real server
([operations](./operations.md)).

> [!NOTE]
> These sources are derived from the MongoDB datasource driver in the zero
> framework (`datasource/nosql/mongodb.zig`, `mongodbClient.zig` and
> `tls/openssl.zig`). Zero's `Context`, error taxonomy and global `utils.io`
> were replaced with explicit `std.Io` and allocator parameters, so this module
> has no zero dependency. To wire it into zero, see the
> [integration section](https://github.com/im-ng/mongodb.zig#integrating-with-zero)
> in the root README.

---

## Mental model

mongodb.zig is a MongoDB client for Zig 0.17.0. It speaks OP_MSG (opcode 2013)
over a socket driven by the `std.Io` you supply. There are two layers:

- `Connection` is the wire client. It sends one command JSON document and
  returns the reply as JSON.
- `MongoDB` is a thin facade. It exposes `get`, `put`, `delete`, `query` and
  `dropCollection`, all taking an explicit allocator.

> [!IMPORTANT]
> **The caller owns the allocator, the `std.Io` reactor and every returned slice.**

```mermaid
flowchart LR
    app[Application] -->|allocator + io + options| facade[MongoDB facade]
    facade -->|command JSON| conn[Connection<br/>OP_MSG + SCRAM-SHA-256]
    conn --> tls[Optional OpenSSL TLS]
    conn --> stream[std.Io.net.Stream]
    stream --> db[(MongoDB)]
    db -->|BSON reply| conn
    conn -->|caller-owned JSON| app
```

Constructing a client allocates buffers and copies the config strings. The first
command opens the socket, performs the `hello` handshake and authenticates with
SCRAM-SHA-256 when a user is set. There is no global reactor, no background
worker and no connection pool.

---

## Glossary

| Term | Meaning |
| ---- | ------- |
| **Connection** | Wire client (`src/mongodb_client.zig`). `runCommand` sends a command and returns JSON. |
| **MongoDB** | Allocator-based facade (`src/mongodb.zig`) with `get`/`put`/`delete`/`query`/`dropCollection`. |
| **Options** / **ClientOptions** | Construction settings: `io`, contact points, credentials, `db` and TLS flags. Both names have the same fields. |
| **Statement** | A full MongoDB command JSON document, such as `{"ping":1}`. There is no query builder or value binding. |
| **OP_MSG** | The MongoDB wire message used here, opcode 2013. It carries a flag word, a section kind and a BSON body. |
| **BSON** | MongoDB's binary document format. Commands are encoded to BSON; replies are decoded back to JSON. |
| **Contact point** | A `host:port` string. Several points are comma-separated and tried in order. |
| **LastError** | A copy of the last failure class. `status` is 0 and `code` is an `ErrorKind` tag name. |

> [!NOTE]
> Other docs link back here instead of repeating these definitions.

---

## End-to-end path

```mermaid
sequenceDiagram
    participant App as Application
    participant Facade as MongoDB
    participant Conn as Connection
    participant DB as MongoDB

    App->>Facade: create(allocator, options)
    App->>Facade: query(allocator, command JSON)
    Facade->>Conn: runCommand(allocator, db, command JSON)
    Conn->>DB: TCP connect (contact points in order)
    Conn->>DB: OP_MSG hello
    Conn->>DB: saslStart / saslContinue (SCRAM-SHA-256, if user set)
    Conn->>DB: OP_MSG command (BSON body)
    DB-->>Conn: OP_MSG reply
    Conn-->>Facade: JSON (allocated by caller's allocator)
    Facade-->>App: JSON (caller frees)
    App->>Facade: deinit()
```

1. **Construct.** Pass an allocator and `Options` with your `std.Io`. Strings are
   copied, so your config buffers can go away.
2. **Call.** Pass a full command JSON document to a facade method or to
   `Connection.runCommand`. The first call connects and authenticates.
3. **Handle results.** A reply is a JSON slice owned by the allocator you
   passed. Free it when you are done. Errors come back as Zig errors.
4. **Inspect failures.** `lastError()` returns the failure class on the facade.
   The precise error is still returned by the call itself.
5. **Tear down.** `deinit` closes TLS and the socket, then frees owned memory.

> [!WARNING]
> Contact points need a colon and a port. `127.0.0.1:27017` works;
> `127.0.0.1` is skipped silently.

---

## Doc map

| Read this to… | Doc |
| ------------- | --- |
| Use the module in a first program | [guide](./guide.md) |
| Look up every public symbol, signature and error | [api](./api.md) |
| Copy a complete, buildable mini-app | [examples](./examples.md) |
| Understand the module layout and wire flow | [architecture](./architecture.md) |
| Build, configure, run and troubleshoot | [operations](./operations.md) |
| Change history | [changelog](./changelog.md) |
| What is planned next | [roadmap](./roadmap.md) |

> [!NOTE]
> `changelog.md` and `roadmap.md` are historical notes at the repository root.
> `scripts/sync-docs.sh` copies them into `docs/` before a site build. When they
> disagree with this directory, trust `docs/`. The published starting page is
> [`start.md`](./start.md), generated from this file.
