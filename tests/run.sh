#!/usr/bin/env bash
# The official CommonMark and GitHub examples, then the BBCode, viewer, editor and layout checks. No display needed.
#   GODOT=/path/to/godot-4.6 tests/run.sh
set -uo pipefail
cd "$(dirname "$0")/.."
: "${GODOT:?Set GODOT to a Godot 4.6 binary}"
timeout 60 "$GODOT" --headless --path . --import >/dev/null 2>&1
bad=0
for t in spec parts layout; do
	out=$(timeout 60 "$GODOT" --headless --path . -s "tests/${t}_test.gd" 2>&1)
	grep -E '^(PASS|FAIL|INFO|SUMMARY)|SCRIPT ERROR|Parse Error' -A2 <<<"$out" | grep -v '^--$'
	{ grep -q '^SUMMARY.* 0 failed' <<<"$out" && ! grep -q 'SCRIPT ERROR' <<<"$out"; } || bad=1
done
exit $bad
