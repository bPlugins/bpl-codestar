#!/usr/bin/env bash
# wp.org checks on a Codestar copy: no remote assets, no core-file includes, no removed parts.
#   bin/check.sh [codestar-dir]    (default: this repo's codestar-framework/)
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="${1:-$ROOT/codestar-framework}"
[ -f "$DIR/codestar-framework.php" ] || { echo "Not a Codestar copy: $DIR" >&2; exit 2; }

errors=0
fail() { echo "  ERROR: $*"; errors=$((errors + 1)); }

echo "== Remote assets (Guideline 8)"
hits=$(grep -rn -I -E --include='*.php' --include='*.js' --include='*.css' \
	'jsdelivr\.net|cdnjs\.|unpkg\.com|googleapis\.com|gstatic\.com|(use|kit|ka-f)\.fontawesome\.com|maxcdn\.|bootstrapcdn\.|cdnURL' "$DIR" \
	| grep -v -E '^[^:]+:[0-9]+:[[:space:]]*(\*|//|/\*)' | cut -c1-200)
# Licence and credit comments name these hosts without loading anything; lines that start a comment are skipped.
[ -z "$hits" ] || { fail "remote asset URL:"; echo "$hits" | sed 's/^/    /'; }

echo "== Core files included directly"
hits=$(grep -rn -I -E --include='*.php' "ABSPATH[[:space:]]*\.[[:space:]]*WPINC|wp-load\.php|wp-config\.php" "$DIR" | cut -c1-200)
[ -z "$hits" ] || { fail "direct core include:"; echo "$hits" | sed 's/^/    /'; }

echo "== Removed parts stay removed"
for f in map typography code_editor icon link; do
	[ -e "$DIR/fields/$f" ] && fail "fields/$f is back (CDN or core-file include)"
done
for c in comment customize nav-menu profile shortcode taxonomy widget; do
	[ -e "$DIR/classes/$c-options.class.php" ] && fail "classes/$c-options.class.php is back"
done
for p in functions/customize.php samples views/about.php views/documentation.php views/free-vs-premium.php views/quickstart.php; do
	[ -e "$DIR/$p" ] && fail "$p is back"
done

echo "== Hidden files"
hidden=$(find "$DIR" -name '.*' -not -path "$DIR" | head -5)
[ -z "$hidden" ] || { fail "hidden files ship:"; echo "$hidden" | sed 's/^/    /'; }

echo "== PHP syntax"
if command -v php >/dev/null 2>&1; then
	while IFS= read -r f; do
		php -l "$f" >/dev/null 2>&1 || fail "syntax: $f"
	done < <(find "$DIR" -name '*.php')
else
	echo "  skipped: no php binary"
fi

echo
echo "check: $errors error(s)"
[ "$errors" -eq 0 ]
