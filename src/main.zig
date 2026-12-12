const std = @import("std");
const mongodb = @import("mongodb");

/// Small demo: build a client without connecting. A command triggers the lazy
/// connect, so this runs even when no MongoDB server is available.
pub fn main(init: std.process.Init) !void {
    var db = try mongodb.MongoDB.create(init.gpa, .{
        .io = init.io,
        .contact_points = "127.0.0.1:27017",
        .db = "test",
    });
    defer db.deinit();
    try std.Io.File.stdout().writeStreamingAll(init.io, "mongodb.zig: MongoDB client ready for 127.0.0.1:27017\n");
}
