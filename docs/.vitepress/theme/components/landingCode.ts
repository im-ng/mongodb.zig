// Code preview for the home landing. It shows the real import name and API:
// construct a MongoDB facade with a caller-supplied Io, send a command JSON
// document and free the reply with the same allocator.

const lines = [
  'const std = @import("std");',
  'const mongodb = @import("mongodb");',
  '',
  'pub fn main(init: std.process.Init) !void {',
  '    const allocator = init.gpa;',
  '    var db = try mongodb.MongoDB.create(allocator, .{',
  '        .io = init.io,',
  '        .contact_points = "127.0.0.1:27017",',
  '        .db = "test",',
  '    });',
  '    defer db.deinit();',
  '',
  '    const reply = try db.query(allocator, "{\\\"ping\\\":1}");',
  '    defer allocator.free(reply);',
  '}',
];

export const landingCodeHtml =
  '<pre class="shiki shiki-themes catppuccin-latte catppuccin-mocha" tabindex="0"><code>' +
  lines.join("\n") +
  '</code></pre>';
