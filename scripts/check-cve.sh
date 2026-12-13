#!/usr/bin/env bash
set -euo pipefail

# Queries the OSV API for DuckDB advisories and prints the local DuckDB and Yazi versions.
# OSV has no Yazi package; check Yazi releases by hand (link printed below).
# Run monthly or before upgrading DuckDB/Yazi.

query_osv() {
    local ecosystem="$1"
    local package="$2"
    curl -fsSL "https://api.osv.dev/v1/query" \
        -H "Content-Type: application/json" \
        -d "{\"package\":{\"name\":\"${package}\",\"ecosystem\":\"${ecosystem}\"}}" \
        | python3 -c "
import json, sys
data = json.load(sys.stdin)
# OSV does not order results, so show the newest first.
vulns = sorted(data.get('vulns', []), key=lambda v: v.get('published', ''), reverse=True)
if not vulns:
    print('  No advisories returned by OSV.')
    sys.exit(0)
for v in vulns[:10]:
    vid = v.get('id', 'unknown')
    published = v.get('published', '')[:10]
    summary = (v.get('summary') or '')[:120]
    print(f'  - {published} {vid}: {summary}')
if len(vulns) > 10:
    print(f'  ... and {len(vulns) - 10} more')
"
}

echo "=== Local versions ==="
if command -v duckdb >/dev/null 2>&1; then
    # -init /dev/null and DUCKDB_AGENT_MODE=0 keep ~/.duckdbrc output and the agent-mode
    # notice out of the version line.
    echo "duckdb: $(DUCKDB_AGENT_MODE=0 duckdb -init /dev/null --version 2>&1 | head -n1)"
else
    echo "duckdb: not installed"
fi

if command -v yazi >/dev/null 2>&1; then
    # Newer Yazi prints "Yazi" and then an indented "Version: X.Y.Z (...)" line; older
    # Yazi prints "Yazi X.Y.Z (...)" on one line. Print the line that has the version number.
    yazi_version="$(yazi --version 2>&1 | grep -E '[0-9]+\.[0-9]+\.[0-9]+' | head -n1 \
        | sed -E 's/^[[:space:]]*(Version:|Yazi)[[:space:]]*//' || true)"
    echo "yazi: ${yazi_version:-unknown}"
else
    echo "yazi: not installed"
fi

echo
echo "=== OSV: PyPI duckdb (CLI releases track closely) ==="
query_osv "PyPI" "duckdb" || echo "  (OSV query failed)"

echo
echo "=== Manual checks ==="
echo "  DuckDB advisories: https://github.com/duckdb/duckdb/security/advisories"
echo "  Yazi releases:     https://github.com/sxyazi/yazi/releases"
echo
echo "Minimum versions for this plugin: DuckDB >= 1.5.0 (1.5.x or 2.x), Yazi >= 25.12.29"
