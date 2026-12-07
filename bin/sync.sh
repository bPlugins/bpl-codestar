#!/usr/bin/env bash
# Copies this repo's Codestar into a plugin, leaving out fields the plugin doesn't use.
# The copy comes from a git ref (default HEAD), so the plugin ships committed code that
# matches the tag its readme names. Dry run by default: it lists what would change.
# --apply writes, and removes target files that are not in the source.
#   bin/sync.sh <plugin-dir> [--dest=vendor/codestar-framework] [--exclude=field1,field2]
#               [--ref=v2.3.1-bpl.2] [--apply] [--force]
# It refuses, unless --force, when the plugin may use a removed field, when an excluded field
# looks used, or when the target folder doesn't exist.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
PLUGIN=""; DEST_REL="vendor/codestar-framework"; EXCLUDE=""; APPLY=0; REF="HEAD"; FORCE=0

for arg in "$@"; do
	case "$arg" in
		--dest=*) DEST_REL="${arg#--dest=}" ;;
		--exclude=*) EXCLUDE="${arg#--exclude=}" ;;
		--ref=*) REF="${arg#--ref=}" ;;
		--apply) APPLY=1 ;;
		--force) FORCE=1 ;;
		-*) echo "Unknown option: $arg" >&2; exit 2 ;;
		*) PLUGIN="$arg" ;;
	esac
done
[ -n "$PLUGIN" ] || { echo "usage: bin/sync.sh <plugin-dir> [--dest=…] [--exclude=a,b] [--ref=tag] [--apply]" >&2; exit 2; }
[ -d "$PLUGIN" ] || { echo "No such folder: $PLUGIN" >&2; exit 2; }
PLUGIN="$(cd "$PLUGIN" && pwd -P)"

# The target: a plain relative path, inside the plugin, not a symlink, not inside bpl-codestar.
case "/$DEST_REL/" in */../*|*/./*|//*|"//") echo "--dest must be a plain path inside the plugin" >&2; exit 2 ;; esac
DEST="$PLUGIN/${DEST_REL%/}"
p="$PLUGIN"
for part in $(echo "${DEST_REL%/}" | tr '/' ' '); do
	p="$p/$part"
	[ -L "$p" ] && { echo "Refusing: $p is a symlink" >&2; exit 2; }
done
case "$DEST/" in "$ROOT"/*) echo "Refusing: the target is inside bpl-codestar" >&2; exit 2 ;; esac
case "$PLUGIN/" in "$ROOT"/*) echo "Refusing: the plugin folder is inside bpl-codestar" >&2; exit 2 ;; esac

# An existing, non-empty target must already be a Codestar copy (never vendor/, inc/ and so on).
if [ -d "$DEST" ] && [ -n "$(ls -A "$DEST")" ]; then
	grep -q 'Codestar Framework' "$DEST/codestar-framework.php" 2>/dev/null \
		|| { echo "Refusing: $DEST is not empty and is not a Codestar copy" >&2; exit 2; }
fi

# Guards: fields the plugin needs, and a target that really is its Codestar copy.
problems=""
used="$("$ROOT/bin/fields-used.sh" "$PLUGIN" --list)" || problems="${problems}  - the plugin may use a field bpl-codestar removed (run bin/fields-used.sh $PLUGIN)\n"
for f in $(echo "$EXCLUDE" | tr ',' ' '); do
	echo "$used" | grep -qx "$f" && problems="${problems}  - --exclude=$f, but the plugin looks like it uses $f\n"
done
[ -d "$DEST" ] || problems="${problems}  - $DEST does not exist: check --dest (a second copy would sit next to the one the plugin loads)\n"
if [ -n "$problems" ]; then
	if [ "$FORCE" -eq 1 ]; then
		printf "Warning (--force):\n$problems" >&2
	else
		printf "Refusing to sync:\n$problems" >&2
		echo "Check by hand, then tell the user. Use --force only once they agree." >&2
		exit 1
	fi
fi

git -C "$ROOT" rev-parse --verify --quiet "$REF^{commit}" >/dev/null || { echo "No such git ref: $REF" >&2; exit 2; }
if [ "$REF" = "HEAD" ] && [ -n "$(git -C "$ROOT" status --porcelain -- codestar-framework)" ]; then
	echo "Note: codestar-framework/ has uncommitted changes; they are NOT synced (the copy comes from HEAD)." >&2
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
git -C "$ROOT" archive "$REF" codestar-framework | tar -x -C "$STAGE"
STAGE="$STAGE/codestar-framework"

for f in $(echo "$EXCLUDE" | tr ',' ' '); do
	case "$f" in *[!a-z_]*|"") echo "Bad field name: $f" >&2; exit 2 ;; esac
	[ -d "$STAGE/fields/$f" ] || { echo "No such field: $f" >&2; exit 2; }
	rm -rf "${STAGE:?}/fields/$f"
done

"$ROOT/bin/check.sh" "$STAGE" >/dev/null || { "$ROOT/bin/check.sh" "$STAGE"; exit 1; }

if [ "$APPLY" -eq 0 ]; then
	echo "Dry run: bpl-codestar $(git -C "$ROOT" rev-parse --short "$REF") ($REF) -> $DEST"
	if [ -d "$DEST" ]; then
		changes="$(rsync -rlc --delete --dry-run --itemize-changes "$STAGE/" "$DEST/")"
		echo "$changes" | grep -E '^(>|c|\*deleting)' || echo "(no changes)"
	else
		echo "$DEST does not exist; it would be created."
	fi
	echo
	echo "Lines starting with *deleting are files that --apply removes from the plugin."
	echo "Run again with --apply to write."
else
	mkdir -p "$DEST"
	rsync -rlc --delete "$STAGE/" "$DEST/"
	echo "Synced bpl-codestar $(git -C "$ROOT" rev-parse --short "$REF") ($REF) to $DEST"
	"$ROOT/bin/check.sh" "$DEST"
fi
