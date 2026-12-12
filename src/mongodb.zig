const std = @import("std");
const client = @import("mongodb_client.zig");

const Io = std.Io;

/// Failure class recorded by the facade. `lastError()` returns its tag name,
/// so callers get a stable code without depending on another project's error
/// taxonomy. The precise Zig error is still returned by the operation itself.
pub const ErrorKind = enum(u8) {
    none,
    connection,
    auth,
    handshake,
    protocol,
    command,
    json,
    tls,
    oom,
    unknown,
};

/// A copy of the last failure. `status` is always zero: MongoDB has no HTTP
/// layer. `message` is empty because no heap buffer is shared across threads.
pub const LastError = struct {
    status: u16 = 0,
    code: []const u8,
    message: []const u8 = "",
};

/// Everything needed to construct a `MongoDB`. `io` comes from the caller so
/// this module never installs a global reactor.
pub const Options = struct {
    io: Io,
    contact_points: []const u8,
    user: []const u8 = "",
    pass: []const u8 = "",
    auth_source: []const u8 = "admin",
    db: []const u8,
    tls_enabled: bool = false,
    tls_verify: bool = false,
    tls_ca_path: ?[]const u8 = null,
    tls_server_name: ?[]const u8 = null,
    tls_cert_file: ?[]const u8 = null,
    tls_key_file: ?[]const u8 = null,
};

fn classify(err: anyerror) ErrorKind {
    return switch (err) {
        error.MongoConnectionFailed => .connection,
        error.MongoAuthFailed => .auth,
        error.MongoHandshakeFailed => .handshake,
        error.MongoProtocolError => .protocol,
        error.MongoCommandNotDocument => .command,
        error.MongoJsonUnsupported,
        error.MongoJsonNumber,
        error.MongoJsonNotDocument,
        error.MongoInvalidHex,
        error.MongoBsonUnsupported,
        => .json,
        error.OutOfMemory => .oom,
        else => .unknown,
    };
}

/// Thin, allocator-based facade over `Connection`. It mirrors the four calls
/// the original datasource exposes, without depending on a request context.
pub const MongoDB = struct {
    allocator: std.mem.Allocator,
    conn: *client.Connection,
    // The connection owns the `db` copy; this slice borrows it.
    db: []const u8,
    last_kind: std.atomic.Value(u8) = std.atomic.Value(u8).init(0),

    pub fn create(allocator: std.mem.Allocator, opts: Options) !*MongoDB {
        const self = try allocator.create(MongoDB);
        errdefer allocator.destroy(self);
        const conn = try allocator.create(client.Connection);
        errdefer allocator.destroy(conn);
        conn.* = try client.Connection.init(allocator, .{
            .io = opts.io,
            .contact_points = opts.contact_points,
            .user = opts.user,
            .pass = opts.pass,
            .auth_source = opts.auth_source,
            .db = opts.db,
            .tls_enabled = opts.tls_enabled,
            .tls_verify = opts.tls_verify,
            .tls_ca_path = opts.tls_ca_path,
            .tls_server_name = opts.tls_server_name,
            .tls_cert_file = opts.tls_cert_file,
            .tls_key_file = opts.tls_key_file,
        });
        self.* = .{
            .allocator = allocator,
            .conn = conn,
            .db = conn.db,
        };
        return self;
    }

    fn clearErr(self: *MongoDB) void {
        self.last_kind.store(@backingInt(ErrorKind.none), .monotonic);
    }

    fn run(self: *MongoDB, allocator: std.mem.Allocator, statement: []const u8) ![]u8 {
        self.clearErr();
        return self.conn.runCommand(allocator, self.db, statement) catch |e| {
            self.last_kind.store(@backingInt(classify(e)), .monotonic);
            return e;
        };
    }

    /// Run a MongoDB command and return the reply as JSON owned by `allocator`.
    pub fn get(self: *MongoDB, allocator: std.mem.Allocator, statement: []const u8) ![]u8 {
        return try self.run(allocator, statement);
    }

    /// Run a command and discard the reply.
    pub fn put(self: *MongoDB, allocator: std.mem.Allocator, statement: []const u8) !void {
        const reply = try self.run(allocator, statement);
        allocator.free(reply);
    }

    pub fn delete(self: *MongoDB, allocator: std.mem.Allocator, statement: []const u8) !void {
        const reply = try self.run(allocator, statement);
        allocator.free(reply);
    }

    pub fn query(self: *MongoDB, allocator: std.mem.Allocator, statement: []const u8) ![]u8 {
        return try self.run(allocator, statement);
    }

    /// Drop a collection by name via MongoDB's `drop` command. `name` is a
    /// developer-supplied identifier interpolated as a JSON string value, so
    /// it must not contain an unescaped `"` or `\`.
    pub fn dropCollection(self: *MongoDB, allocator: std.mem.Allocator, name: []const u8) ![]u8 {
        const cmd = try std.fmt.allocPrint(allocator, "{{\"drop\":\"{s}\"}}", .{name});
        defer allocator.free(cmd);
        return self.run(allocator, cmd);
    }

    /// Thread-safe last-failure accessor. Returns `null` when the most recent
    /// call succeeded (or none has been made). The value is a copy with no
    /// shared heap buffer, so concurrent callers can read it safely.
    pub fn lastError(self: *MongoDB) ?LastError {
        const raw = self.last_kind.load(.monotonic);
        const kind: ErrorKind = @fromBackingInt(@intCast(raw));
        if (kind == .none) return null;
        return .{ .code = @tagName(kind) };
    }

    pub fn deinit(self: *MongoDB) void {
        self.clearErr();
        self.conn.deinit();
        self.allocator.destroy(self.conn);
        self.allocator.destroy(self);
    }
};

test "lastError starts empty and reports the classified failure" {
    const a = std.testing.allocator;
    var client_db = try MongoDB.create(a, .{
        .io = std.testing.io,
        .contact_points = "127.0.0.1:27017",
        .db = "test",
    });
    defer client_db.deinit();
    try std.testing.expect(client_db.lastError() == null);

    // The configured contact point is deliberately unreachable in a unit
    // test; the error is classified without a network round-trip assertion.
    try std.testing.expectEqual(ErrorKind.connection, classify(error.MongoConnectionFailed));
    try std.testing.expectEqual(ErrorKind.auth, classify(error.MongoAuthFailed));
    try std.testing.expectEqual(ErrorKind.json, classify(error.MongoJsonNumber));

    client_db.last_kind.store(@backingInt(ErrorKind.auth), .monotonic);
    const recorded = client_db.lastError().?;
    try std.testing.expectEqualStrings("auth", recorded.code);
    try std.testing.expectEqual(@as(u16, 0), recorded.status);
}
