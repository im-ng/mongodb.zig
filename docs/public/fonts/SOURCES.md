# Font provenance

All fonts are self-hosted and licensed under the SIL Open Font License 1.1
(full text in [`OFL.txt`](./OFL.txt)). Checksums are SHA-256 over the bytes in
this directory; regenerate with `shasum -a 256 *.woff2`.

IBM Plex Sans was copied verbatim from
`/Users/ng/zig-self-learnings/zero-docs/docs/public/fonts/`, as were Bricolage
Grotesque and JetBrains Mono. That bundle ships one variable woff2 per subset,
so the 400, 500 and 600 weight files share a checksum.

Bricolage Grotesque and JetBrains Mono were copied verbatim from
`/Users/ng/zig-self-learnings/failsafe.zig/docs/public/fonts/`. That project
does not record an upstream version; the families are the fontsource packages
`@fontsource/bricolage-grotesque` and `@fontsource/jetbrains-mono`. Each
weight filesize-and-checksum pair is identical across weights because the
source bundle ships a variable font under each weight name.

| File | Origin | SHA-256 |
| --- | --- | --- |
| `bricolage-grotesque-400-latin-ext.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/bricolage-grotesque`) | `776f6dcaf03636cd69a5802c94808cc8896c0a66c8e9ce0fe147231b6ee01957` |
| `bricolage-grotesque-400-latin.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/bricolage-grotesque`) | `a79fdb52d4a5c76552452f69202add96e287401fff03d3e8c0e38b4dcb5a99cd` |
| `bricolage-grotesque-600-latin-ext.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/bricolage-grotesque`) | `776f6dcaf03636cd69a5802c94808cc8896c0a66c8e9ce0fe147231b6ee01957` |
| `bricolage-grotesque-600-latin.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/bricolage-grotesque`) | `a79fdb52d4a5c76552452f69202add96e287401fff03d3e8c0e38b4dcb5a99cd` |
| `bricolage-grotesque-700-latin-ext.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/bricolage-grotesque`) | `776f6dcaf03636cd69a5802c94808cc8896c0a66c8e9ce0fe147231b6ee01957` |
| `bricolage-grotesque-700-latin.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/bricolage-grotesque`) | `a79fdb52d4a5c76552452f69202add96e287401fff03d3e8c0e38b4dcb5a99cd` |
| `bricolage-grotesque-800-latin-ext.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/bricolage-grotesque`) | `776f6dcaf03636cd69a5802c94808cc8896c0a66c8e9ce0fe147231b6ee01957` |
| `bricolage-grotesque-800-latin.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/bricolage-grotesque`) | `a79fdb52d4a5c76552452f69202add96e287401fff03d3e8c0e38b4dcb5a99cd` |
| `ibm-plex-sans-400-latin-ext.woff2` | zero-docs docs font bundle (IBM Plex Sans variable) | `d160e20920ae4d6556518d352d3af27a74e9b0de3d8fe17b1c1044fc75aa2f81` |
| `ibm-plex-sans-400-latin.woff2` | zero-docs docs font bundle (IBM Plex Sans variable) | `e2291e842cf5af167122a22881a740c7f2dda7716f1e8cd76680264f4a859470` |
| `ibm-plex-sans-500-latin-ext.woff2` | zero-docs docs font bundle (IBM Plex Sans variable) | `d160e20920ae4d6556518d352d3af27a74e9b0de3d8fe17b1c1044fc75aa2f81` |
| `ibm-plex-sans-500-latin.woff2` | zero-docs docs font bundle (IBM Plex Sans variable) | `e2291e842cf5af167122a22881a740c7f2dda7716f1e8cd76680264f4a859470` |
| `ibm-plex-sans-600-latin-ext.woff2` | zero-docs docs font bundle (IBM Plex Sans variable) | `d160e20920ae4d6556518d352d3af27a74e9b0de3d8fe17b1c1044fc75aa2f81` |
| `ibm-plex-sans-600-latin.woff2` | zero-docs docs font bundle (IBM Plex Sans variable) | `e2291e842cf5af167122a22881a740c7f2dda7716f1e8cd76680264f4a859470` |
| `jetbrains-mono-400-latin-ext.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/jetbrains-mono`) | `db5ff4db83e580426280e9337a58dc57d3a83784a1b03ad80914651594441d52` |
| `jetbrains-mono-400-latin.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/jetbrains-mono`) | `83c005d49d8a6a50474c73a5a36ac0468076e9c4a29da7bdb14995d80560a5be` |
| `jetbrains-mono-500-latin-ext.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/jetbrains-mono`) | `db5ff4db83e580426280e9337a58dc57d3a83784a1b03ad80914651594441d52` |
| `jetbrains-mono-500-latin.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/jetbrains-mono`) | `83c005d49d8a6a50474c73a5a36ac0468076e9c4a29da7bdb14995d80560a5be` |
| `jetbrains-mono-700-latin-ext.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/jetbrains-mono`) | `db5ff4db83e580426280e9337a58dc57d3a83784a1b03ad80914651594441d52` |
| `jetbrains-mono-700-latin.woff2` | failsafe.zig docs font bundle (upstream `@fontsource/jetbrains-mono`) | `83c005d49d8a6a50474c73a5a36ac0468076e9c4a29da7bdb14995d80560a5be` |
| `OFL.txt` | SIL OFL 1.1 text with the IBM Plex Sans copyright header | see `shasum -a 256 OFL.txt` |
