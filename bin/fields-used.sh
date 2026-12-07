#!/usr/bin/env bash
# Suggests which Codestar fields a plugin uses, from 'type' => '...' in its PHP, and flags
# uses of fields this copy removed. A starting point for sync.sh --exclude: confirm by hand,
# since types built at runtime ('type' => $x ? 'a' : 'b') are found only as literals.
#   bin/fields-used.sh <plugin-dir>          report
#   bin/fields-used.sh <plugin-dir> --list   used fields only, one per line (for sync.sh)
# Exits 1 when the plugin may use a removed field.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLUGIN="${1:?usage: bin/fields-used.sh <plugin-dir> [--list]}"
PLUGIN="${PLUGIN%/}"
MODE="${2:-}"
[ -d "$PLUGIN" ] || { echo "No such folder: $PLUGIN" >&2; exit 2; }

REMOVED="map|typography|code_editor|icon|link"
# Fields that render other fields: keeping the first means keeping the rest.
DEPS="background:color,media,select"

scan() {
	grep -rnI -E --include='*.php' "$1" "$PLUGIN" \
		--exclude-dir=node_modules --exclude-dir=zip --exclude-dir=tests --exclude-dir=.git \
		--exclude-dir=codestar-framework --exclude-dir=bfields
}

available=$(ls "$ROOT/codestar-framework/fields" | grep -v '\.php$')
# Every quoted field name next to 'type' =>, including both sides of a ternary.
types=$(scan "['\"]type['\"][[:space:]]*=>" | grep -oE "['\"][a-z_]+['\"]" | tr -d "'\"" | sort -u)

used=""
for f in $available; do
	echo "$types" | grep -qx "$f" && used="$used $f"
done
for rule in $DEPS; do
	parent="${rule%%:*}"
	case " $used " in *" $parent "*)
		for child in $(echo "${rule#*:}" | tr ',' ' '); do
			case " $used " in *" $child "*) ;; *) used="$used $child" ;; esac
		done ;;
	esac
done
unused=""
for f in $available; do
	case " $used " in *" $f "*) ;; *) unused="$unused $f" ;; esac
done

removed=$(scan "['\"]type['\"][[:space:]]*=>.*['\"]($REMOVED)['\"]" | cut -c1-200)

if [ "$MODE" = "--list" ]; then
	for f in $used; do echo "$f"; done
	[ -z "$removed" ]
	exit $?
fi

echo "Used:  ${used# }"
echo "Not found in the plugin's PHP:  ${unused# }"
echo
echo "Suggested: --exclude=$(echo ${unused# } | tr ' ' ',')"

if [ -n "$removed" ]; then
	echo
	echo "WARNING: these lines may use a field bpl-codestar removed (map, typography, code_editor, icon, link)."
	echo "'type' => 'link' is also common outside Codestar (Elementor conditions, block attributes): check each line."
	echo "If any is a Codestar field, syncing breaks it and its saved value is wiped on the next save."
	echo "STOP: don't sync and don't replace the field yourself. Tell the user."
	echo "$removed" | sed "s#^$PLUGIN/##; s/^/  /"
	exit 1
fi
