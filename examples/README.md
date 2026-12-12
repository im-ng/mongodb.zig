# Examples

Standalone Zig 0.17 mini-apps that exercise the mongodb.zig API. Each one
is its own package, so it builds from its own directory with no sibling path
dependencies.

| Example | What it shows | Build |
| --- | --- | --- |
| `mongodb-basic` | Construct a client and run one MongoDB command when asked. | `cd examples/mongodb-basic && zig build` |

After building, run it with:

```bash [shell]
./examples/mongodb-basic/zig-out/bin/mongodb-basic
```

`cd examples/mongodb-basic && zig build test` runs the example's own tests, and
`zig build run` builds and runs in one step. The example reads its `configs/.env`
at startup; point `MONGODB_ENV_FILE` at another path to override it.
See [`mongodb-basic/readme.md`](./mongodb-basic/readme.md) for the environment
keys, todo CRUD mode and expected output.
