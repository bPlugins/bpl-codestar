#!/usr/bin/env bash
# Suggests which Codestar fields a plugin uses, from 'type' => '...' in its PHP.
# A starting point for sync.sh --exclude: confirm by hand (types can be built dynamically).
#   bin/fields-used.sh <plugin-dir>
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PLUGIN="${1:?usage: bin/fields-used.sh <plugin-dir>}"
[ -d "$PLUGIN" ] || { echo "No such folder: $PLUGIN" >&2; exit 2; }

available=$(ls "$ROOT/codestar-framework/fields" | grep -v '\.php$')
types=$(grep -rhoI -E --include='*.php' "['\"]type['\"][[:space:]]*=>[[:space:]]*['\"][a-z_]+['\"]" "$PLUGIN" \
	--exclude-dir=vendor --exclude-dir=node_modules --exclude-dir=libs --exclude-dir=zip \
	| sed -E "s/.*=>[[:space:]]*['\"]([a-z_]+)['\"]/\1/" | sort -u)

used=""; unused=""
for f in $available; do
	if echo "$types" | grep -qx "$f"; then used="$used $f"; else unused="$unused $f"; fi
done

echo "Used:  ${used# }"
echo "Not found in the plugin's PHP:  ${unused# }"
echo
echo "Suggested: --exclude=$(echo ${unused# } | tr ' ' ',')"
