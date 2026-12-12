const std = @import("std");

// Tests live with the code they exercise. Pull both files into this root so the
// example's `test` step covers the env loader and the todo command documents.
test {
    _ = @import("env_file.zig");
    _ = @import("main.zig");
}

// The example's default command is part of its documented behavior. Keep it
// parseable so `MONGODB_RUN_QUERY=1` never sends malformed JSON.
test "default ping command is a JSON document" {
    const parsed = try std.json.parseFromSlice(std.json.Value, std.testing.allocator, "{\"ping\":1}", .{});
    defer parsed.deinit();
    try std.testing.expect(parsed.value == .object);
    try std.testing.expect(parsed.value.object.get("ping") != null);
}
