# duckdb.yazi

duckdb.yazi is a Yazi previewer and preloader plugin. It shows CSV, TSV, JSON, Parquet, Avro, XLSX, and tabular TXT files, and DuckDB databases, through the DuckDB CLI. All plugin code is in `main.lua`. The plugin builds SQL, starts `duckdb` with Yazi's `Command` API, renders the output, and caches both views as Parquet files. `README.md` covers installation, options, and supported file types. `SECURITY.md` has the threat model.

`CLAUDE.md` is a symlink to this file. Edit `AGENTS.md` only. The CI lint job fails when the symlink is missing or wrong.

## Commands

    HOME="$(mktemp -d)" ./scripts/smoke-test.sh  # DuckDB version, preview hardening, lambda syntax, agent mode
    lua tests/peek_test.lua          # runs peek, preload, and entry from main.lua against the DuckDB CLI with Yazi stand-ins
    luacheck --no-color -q main.lua  # lint, as in the CI lint job; config in .luacheckrc
    ./scripts/check-cve.sh           # list DuckDB advisories from OSV; needs network
    ./scripts/record-demo.sh         # record docs/demo.gif; needs vhs, yazi, the DuckDB CLI with the avro extension, and the DejaVuSansM Nerd Font Mono font

The smoke test, the peek test, and luacheck are the checks for a typical change. The smoke test and the peek test need `duckdb` on `PATH`, at `MIN_DUCKDB_VERSION` in `scripts/smoke-test.sh` or later. CI runs both on each DuckDB version in the `smoke` job matrix in `.github/workflows/ci.yml`. When you change that matrix, update the tested-version lists in `README.md`. There is no build step and no formatter. Match the 4-space indentation in `main.lua`.

The smoke test installs the httpfs and azure extensions into `$HOME/.duckdb`, so it needs network on its first run in a new `HOME`. Run it with a scratch `HOME`, as shown, so that it does not change the real DuckDB install. `scripts/record-demo.sh` links `$HOME/.duckdb` into its demo home. Do not run it unless the user asks for a new demo GIF.

PRs merge by squash only. No commit or PR title format is enforced.

## Layout

- `main.lua`: the whole plugin. `M:setup` reads options, `M:entry` handles column scroll, `-toggle`, `-open`, and `-ui`, `M:preload` writes the Parquet caches, and `M:peek` and `M:seek` render and scroll the preview.
- `tests/peek_test.lua`: stand-ins for `ya`, `cx`, `fs`, `ui`, `Command`, and `Url`, then tests against `tests/fixtures/sample.csv`. When `main.lua` uses another Yazi API, add a stand-in here.
- `docs/demo/`: the VHS tape, Yazi config, and `gen.sql` sample data that `scripts/record-demo.sh` uses to generate `docs/demo.gif`.
- `docs/history/github/`: JSON snapshots of GitHub metadata from before the repository left the fork network. Do not edit them.
- `.github/workflows/release.yml`: creates a GitHub release page for each pushed `v*.*.*` tag.

## Rules

- Start every preview and preload DuckDB process through `run_query`. It adds `-init /dev/null` (`-init NUL` on Windows), the hardening queries from `add_duckdb_security_queries`, and `DUCKDB_AGENT_MODE=0`. DuckDB 2.0 agent mode writes to stderr, and the plugin treats stderr as a failed preview.
- `scripts/smoke-test.sh` reads the `SET disabled_filesystems` statement from `main.lua` with `sed`. Keep the statement on one line as a double-quoted string followed by a comma.
- DuckDB accepts an unknown file system name in `disabled_filesystems` without an error. When you add a name, add a URL for its scheme to the smoke test loop that checks the scheme is refused.
- Bump `cache_version` in `get_cache_path` when a change alters the cached Parquet content, so that old caches are rebuilt. The cache key includes `cache_version`, so also update `SUMMARIZED_CACHE` in `tests/peek_test.lua`.
- The minimum DuckDB version appears in the `main.lua` header, `README.md`, `SECURITY.md`, `scripts/check-cve.sh`, `MIN_DUCKDB_VERSION` in `scripts/smoke-test.sh`, and the CI matrix. The minimum Yazi version appears in the `main.lua` header, `README.md`, `SECURITY.md`, and `scripts/check-cve.sh`. Change all of them together.
- `CHANGELOG.md` uses semantic versioning, and a higher minimum DuckDB or Yazi version is a breaking change. Add an entry for each change that a user can see.
- A release is a `CHANGELOG.md` section with its link at the end of the file, then a pushed `vX.Y.Z` tag. Push a tag only when the user asks, because the tag publishes the release.
