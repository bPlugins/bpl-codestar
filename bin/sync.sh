#!/usr/bin/env bash
# Copies this repo's Codestar into a plugin, leaving out fields the plugin doesn't use.
# Dry run by default: it lists what would change. --apply writes, and removes target
# files that are not in the source (that is what keeps the copy identical).
#   bin/sync.sh <plugin-dir> [--dest=vendor/codestar-framework] [--exclude=field1,field2] [--apply]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/codestar-framework"
PLUGIN=""; DEST_REL="vendor/codestar-framework"; EXCLUDE=""; APPLY=0

for arg in "$@"; do
	case "$arg" in
		--dest=*) DEST_REL="${arg#--dest=}" ;;
		--exclude=*) EXCLUDE="${arg#--exclude=}" ;;
		--apply) APPLY=1 ;;
		-*) echo "Unknown option: $arg" >&2; exit 2 ;;
		*) PLUGIN="$arg" ;;
	esac
done
[ -n "$PLUGIN" ] || { echo "usage: bin/sync.sh <plugin-dir> [--dest=…] [--exclude=a,b] [--apply]" >&2; exit 2; }
PLUGIN="$(cd "$PLUGIN" && pwd)"
case "/$DEST_REL/" in */../*|*/./*|//*|"//") echo "--dest must be a plain path inside the plugin" >&2; exit 2 ;; esac
DEST="$PLUGIN/${DEST_REL%/}"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$SRC/." "$STAGE/"

for f in $(echo "$EXCLUDE" | tr ',' ' '); do
	case "$f" in *[!a-z_]*|"") echo "Bad field name: $f" >&2; exit 2 ;; esac
	[ -d "$STAGE/fields/$f" ] || { echo "No such field: $f" >&2; exit 2; }
	rm -rf "${STAGE:?}/fields/$f"
done

"$ROOT/bin/check.sh" "$STAGE" >/dev/null || { "$ROOT/bin/check.sh" "$STAGE"; exit 1; }

if [ "$APPLY" -eq 0 ]; then
	echo "Dry run: $SRC -> $DEST"
	if [ -d "$DEST" ]; then
		rsync -rlc --delete --dry-run --itemize-changes "$STAGE/" "$DEST/" | grep -E '^(>|c|\*deleting)' || echo "(no changes)"
	else
		echo "$DEST does not exist; it would be created."
	fi
	echo
	echo "Lines starting with *deleting are files that --apply removes from the plugin."
	echo "Run again with --apply to write."
else
	mkdir -p "$DEST"
	rsync -rlc --delete "$STAGE/" "$DEST/"
	echo "Synced to $DEST"
	"$ROOT/bin/check.sh" "$DEST"
fi
