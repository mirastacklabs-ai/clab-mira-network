#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Copy teacher/session-rules.md into every labs/*/teacher.md, after its H1.
# --check writes nothing: it names the files that differ and exits 1.
set -eu

case "${1:-}" in
'') check= ;;
--check) check=1 ;;
*)
	echo "usage: $0 [--check]" >&2
	exit 2
	;;
esac

cd "$(dirname "$0")/.."
rules=teacher/session-rules.md
[ -s "$rules" ] || { echo "sync-rules: no $rules" >&2; exit 1; }

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

rc=0
for f in labs/*/teacher.md; do
	# Drop the old block and the blank line after it, then insert the new one.
	# Headings of the rules go one level down, below the H1 of the lab notes.
	awk -v rules="$rules" '
		BEGIN {
			begin = "<!-- session-rules:begin (generated from teacher/session-rules.md by make sync-rules) -->"
			end = "<!-- session-rules:end -->"
		}
		$0 == begin { skip = 1; next }
		skip { if ($0 == end) { skip = 0; blank = 1 }; next }
		blank { blank = 0; if ($0 == "") next }
		{ print }
		!done && /^# / {
			print ""
			print begin
			print ""
			while ((getline line < rules) > 0) print (line ~ /^#/ ? "#" line : line)
			print ""
			print end
			done = 1
		}
		END { if (skip || !done) exit 1 }
	' "$f" >"$tmp" || { echo "sync-rules: $f: no H1, or no end marker" >&2; exit 1; }
	cmp -s "$tmp" "$f" && continue
	if [ -n "$check" ]; then
		echo "sync-rules: $f differs from $rules (run: make sync-rules)" >&2
		rc=1
	else
		cat "$tmp" >"$f"
		echo "sync-rules: updated $f"
	fi
done
exit $rc
