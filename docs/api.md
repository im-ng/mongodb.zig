# API

A native MongoDB driver for Zig 0.17. This page lists the public symbols,
signatures and errors of `mongodb`.

## What / Why

`src/root.zig` re-exports two layers. `Connection` is the wire client; its
`runCommand` takes a command JSON document and returns a JSON reply. `MongoDB`
is the allocator-based facade. Both are explicit about lifetime and errors.

## Core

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

### Symbols

| Symbol | Signature | Purpose |
| ------ | --------- | ------- |
| `client` | re-export of `mongodb_client.zig` | Wire client module. `client.Options` is also exported as `ClientOptions`. |
| `Connection` | `client.Connection` | Wire client; re-exported at the root. |
| `ClientOptions` | `client.Options` | Settings for `Connection.init`. Same fields and defaults as `Options`. |
| `Connection.init` | `init(allocator, ClientOptions) !Connection` | Allocate buffers and copy all config strings. No network. |
| `Connection.deinit` | `deinit(*Connection) void` | Close TLS/socket, free owned strings and buffers. |
| `Connection.runCommand` | `runCommand(*Connection, allocator, db, cmd_json) ![]u8` | Send a command JSON document; return a JSON reply allocated by `allocator`. |
| `Options` | struct of the fields below | Settings for `MongoDB.create`. |
| `MongoDB.create` | `create(allocator, Options) !*MongoDB` | Allocate the facade and its `Connection`. No network. |
| `MongoDB.deinit` | `deinit(*MongoDB) void` | Release the connection and its memory. |
| `MongoDB.get` | `get(*MongoDB, allocator, statement) ![]u8` | Run a command; return caller-owned JSON. |
| `MongoDB.query` | `query(*MongoDB, allocator, statement) ![]u8` | Same behavior as `get`. |
| `MongoDB.put` | `put(*MongoDB, allocator, statement) !void` | Run a command and discard the reply. |
| `MongoDB.delete` | `delete(*MongoDB, allocator, statement) !void` | Same as `put`, for delete commands. |
| `MongoDB.dropCollection` | `dropCollection(*MongoDB, allocator, name) ![]u8` | Build and run `{"drop":"<name>"}`. |
| `MongoDB.lastError` | `lastError(*MongoDB) ?LastError` | Lock-free copy of the last failure class. |
| `ErrorKind` | `enum(u8) { none, connection, auth, handshake, protocol, command, json, tls, oom, unknown }` | Failure classes recorded by the facade. |
| `LastError` | `struct { status: u16 = 0, code: []const u8, message: []const u8 = "" }` | Copy of the last failure class. |

### Options

Both `Options` and `ClientOptions` have these fields.

| Field | Type | Default | Meaning |
| ----- | ---- | ------- | ------- |
| `io` | `std.Io` | required | Caller-supplied reactor; no global is installed. |
| `contact_points` | `[]const u8` | required | Comma-separated `host:port` list, tried in order. |
| `user` | `[]const u8` | `""` | SCRAM-SHA-256 user. An empty user skips auth. |
| `pass` | `[]const u8` | `""` | Password for `user`. |
| `auth_source` | `[]const u8` | `"admin"` | Database used for authentication. |
| `db` | `[]const u8` | required | Database sent as `$db` with each command. |
| `tls_enabled` | `bool` | `false` | Wrap the socket with OpenSSL TLS. |
| `tls_verify` | `bool` | `false` | Verify the chain and the server name. |
| `tls_ca_path` | `?[]const u8` | `null` | CA file used for verification. |
| `tls_server_name` | `?[]const u8` | `null` | Name expected on the server certificate. |
| `tls_cert_file` | `?[]const u8` | `null` | Client certificate file. |
| `tls_key_file` | `?[]const u8` | `null` | Client private key file. |

### Error set

These errors come from the wire client. Allocator and OpenSSL errors propagate
unchanged.

| Error | Meaning |
| ----- | ------- |
| `MongoConnectionFailed` | No contact point could be reached, or every attempt failed during handshake or auth. |
| `MongoAuthFailed` | SCRAM-SHA-256 exchange failed or the server rejected the credentials. |
| `MongoHandshakeFailed` | The `hello` reply did not contain a usable `ok` field. |
| `MongoProtocolError` | An OP_MSG reply was truncated or malformed. |
| `MongoCommandNotDocument` | The command JSON was not an object. |
| `MongoJsonUnsupported` | A JSON value has no BSON mapping. |
| `MongoJsonNumber` | A number string could not be parsed. |
| `MongoJsonNotDocument` | A JSON value was expected to be a document or array. |
| `MongoInvalidHex` | A `$oid` value was not valid hexadecimal. |
| `MongoBsonUnsupported` | A BSON type in the reply has no JSON mapping. |

> [!NOTE]
> Add a named error here in the same pass that introduces it in code.

## Trade-offs and limits

- The target is MongoDB 5.0+. OP_MSG is the only wire protocol: there is no
  OP_QUERY handshake and no OP_COMPRESSED.
- The first command connects. A `std.Io.Mutex` serialises commands on one
  `Connection`; there is no pool and no per-command retry policy.
- `Connection.init` copies every string from `Options`, so config buffers can be
  freed right away. JSON returned by `runCommand` and the facade methods is
  owned by the caller and must be freed.
- `lastError()` is thread-safe and lock-free. It returns `null` after a success
  and clears the class at the start of each call. `status` is always 0 because
  there is no HTTP layer; `code` is an `ErrorKind` tag name. The precise Zig
  error is still returned by the call.
- `dropCollection` interpolates `name` into a JSON string. It must not contain
  an unescaped `"` or `\`.
- A contact point needs a `host:port` form. A host without a colon is skipped.

> [!NOTE]
> `put` and `delete` allocate the reply with the allocator passed to the call
> and free it with that same allocator before returning. The allocator given to
> `MongoDB.create` is used only for the client's own buffers and config copies.

## See also

- [Guide](./guide.md)
- [Examples](./examples.md)
- [Architecture](./architecture.md)
- [Documentation hub](./README.md)
