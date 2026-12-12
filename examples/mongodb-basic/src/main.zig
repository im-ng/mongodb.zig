const std = @import("std");
const mongodb = @import("mongodb");
const env_file = @import("env_file.zig");

// MongoDB creates a collection on first insert, so todo mode clears old rows
// instead of creating a collection. Commands are full JSON documents: the
// driver has no value binding, so the todo id is written into these literals.
const todo_clear =
    "{\"delete\":\"todos\",\"deletes\":[{\"q\":{},\"limit\":0}]}";
const todo_insert =
    "{\"insert\":\"todos\",\"documents\":[{\"_id\":\"todo-1\"," ++
    "\"title\":\"Write the example\",\"done\":false}]}";
const todo_title =
    "{\"findOne\":\"todos\",\"filter\":{\"_id\":\"todo-1\"}," ++
    "\"projection\":{\"title\":1,\"_id\":0}}";
const todo_update =
    "{\"update\":\"todos\",\"updates\":[{\"q\":{\"_id\":\"todo-1\"}," ++
    "\"u\":{\"$set\":{\"done\":true}}}]}";
const todo_delete =
    "{\"delete\":\"todos\",\"deletes\":[{\"q\":{\"_id\":\"todo-1\"}," ++
    "\"limit\":1}]}";

fn writeLine(init: std.process.Init, prefix: []const u8, text: []const u8) !void {
    try std.Io.File.stdout().writeStreamingAll(init.io, prefix);
    try std.Io.File.stdout().writeStreamingAll(init.io, text);
    try std.Io.File.stdout().writeStreamingAll(init.io, "\n");
}

/// Run a full create/read/update/delete cycle on one todo document.
/// Old rows are cleared first, so this works on a fresh server and on a second
/// run against the same collection.
fn runTodo(
    init: std.process.Init,
    allocator: std.mem.Allocator,
    db: *mongodb.MongoDB,
) !void {
    try db.delete(allocator, todo_clear);

    const created = try db.get(allocator, todo_insert);
    defer allocator.free(created);
    try writeLine(init, "created:  ", created);

    const title = try db.get(allocator, todo_title);
    defer allocator.free(title);
    try writeLine(init, "title:    ", title);

    const updated = try db.get(allocator, todo_update);
    defer allocator.free(updated);
    try writeLine(init, "updated:  ", updated);

    const deleted = try db.get(allocator, todo_delete);
    defer allocator.free(deleted);
    try writeLine(init, "deleted:  ", deleted);
}

/// Smallest runnable client. It constructs a `MongoDB` and only connects when
/// MONGODB_RUN_QUERY or MONGODB_TODO is set, so it works without a database
/// for a quick check.
pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    try env_file.load(allocator, init.io, init.environ_map);
    const todo_mode = init.environ_map.get("MONGODB_TODO") != null;
    var db = try mongodb.MongoDB.create(allocator, .{
        .io = init.io,
        .contact_points = init.environ_map.get("MONGODB_CONTACT_POINTS") orelse "127.0.0.1:27017",
        .user = init.environ_map.get("MONGODB_USER") orelse "",
        .pass = init.environ_map.get("MONGODB_PASSWORD") orelse "",
        .auth_source = init.environ_map.get("MONGODB_AUTH_SOURCE") orelse "admin",
        .db = init.environ_map.get("MONGODB_DB") orelse "test",
        .tls_enabled = init.environ_map.get("MONGODB_TLS_ENABLED") != null,
        .tls_verify = init.environ_map.get("MONGODB_TLS_VERIFY") != null,
        .tls_ca_path = init.environ_map.get("MONGODB_TLS_CA_PATH"),
        .tls_server_name = init.environ_map.get("MONGODB_TLS_SERVER_NAME"),
    });
    defer db.deinit();

    if (todo_mode) {
        try runTodo(init, allocator, db);
        return;
    }

    if (init.environ_map.get("MONGODB_RUN_QUERY") == null) {
        try std.Io.File.stdout().writeStreamingAll(
            init.io,
            "Client ready. Set MONGODB_RUN_QUERY=1 to ping MongoDB.\n",
        );
        return;
    }

    const command = init.environ_map.get("MONGODB_COMMAND") orelse "{\"ping\":1}";
    const reply = try db.query(allocator, command);
    defer allocator.free(reply);
    try std.Io.File.stdout().writeStreamingAll(init.io, reply);
    try std.Io.File.stdout().writeStreamingAll(init.io, "\n");
}

test "todo commands are JSON documents" {
    inline for (.{ todo_clear, todo_insert, todo_title, todo_update, todo_delete }) |cmd| {
        const parsed = try std.json.parseFromSlice(std.json.Value, std.testing.allocator, cmd, .{});
        defer parsed.deinit();
        try std.testing.expect(parsed.value == .object);
    }
}
