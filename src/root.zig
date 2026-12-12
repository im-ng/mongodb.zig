//! mongodb.zig — a standalone MongoDB wire client for Zig 0.17.
//!
//! `Connection` speaks OP_MSG with SCRAM-SHA-256 and optional TLS. `MongoDB` is
//! a small allocator-based facade for get/put/delete/query/dropCollection.
//! Bring your own `std.Io`.

pub const client = @import("mongodb_client.zig");
pub const Options = @import("mongodb.zig").Options;
pub const MongoDB = @import("mongodb.zig").MongoDB;
pub const ErrorKind = @import("mongodb.zig").ErrorKind;
pub const LastError = @import("mongodb.zig").LastError;
pub const Connection = client.Connection;
pub const ClientOptions = client.Options;

// Importing the modules with `_ =` makes Zig compile their inline tests. A
// bare `pub const` re-export alone does not guarantee test discovery.
test {
    _ = client;
    _ = @import("mongodb.zig");
}
