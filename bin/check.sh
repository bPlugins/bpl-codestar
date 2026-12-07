#!/usr/bin/env bash
# wp.org checks on a Codestar copy: no remote assets, no core-file includes, no removed parts.
#   bin/check.sh [codestar-dir]    (default: this repo's codestar-framework/)
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="${1:-$ROOT/codestar-framework}"
[ -f "$DIR/codestar-framework.php" ] || { echo "Not a Codestar copy: $DIR" >&2; exit 2; }

errors=0
# Drops grep hits on lines that start a comment (licence and credit lines), except in minified
# files, where code can follow a comment on the same line.
skip_comments() { awk -F: '$1 ~ /\.min\.(js|css)$/ || $0 !~ /^[^:]+:[0-9]+:[[:space:]]*(\*|\/\/|\/\*)/'; }
fail() { echo "  ERROR: $*"; errors=$((errors + 1)); }

echo "== Remote assets (Guideline 8)"
hits=$(grep -rn -I -E --include='*.php' --include='*.js' --include='*.css' \
	'jsdelivr\.net|cdnjs\.|unpkg\.com|googleapis\.com|gstatic\.com|(use|kit|ka-f)\.fontawesome\.com|maxcdn\.|bootstrapcdn\.|ps\.w\.org|unsplash\.com|picsum\.photos|i\.ibb\.co|cdnURL' "$DIR" \
	| skip_comments | cut -c1-200)
# Licence and credit comments name these hosts without loading anything; lines that start a comment are skipped.
[ -z "$hits" ] || { fail "remote asset URL:"; echo "$hits" | sed 's/^/    /'; }

echo "== Remote loads (any host)"
hits=$(grep -rn -I -E --include='*.php' --include='*.js' --include='*.css' \
	"url\([[:space:]]*['\"]?(https?:)?//|@import[[:space:]]+(url\()?['\"]?(https?:)?//|<script[^>]+src=['\"]?(https?:)?//|wp_(enqueue|register)_(script|style)\([^,]+,[[:space:]]*['\"](https?:)?//|wp_remote_|wp_safe_remote_|curl_init|file_get_contents\([[:space:]]*['\"]https?:|openstreetmap\.org|mapbox\.com" "$DIR" \
	| skip_comments | cut -c1-200)
[ -z "$hits" ] || { fail "remote load:"; echo "$hits" | sed 's/^/    /'; }

echo "== A request never picks the function that runs"
grep -q "hash_equals( csf_chosen_sign(" "$DIR/functions/actions.php" 2>/dev/null \
	|| fail "functions/actions.php: csf_chosen_ajax() must verify csf_chosen_sign() before CSF_Fields::field_data()"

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
for p in functions/customize.php functions/walker.php samples views assets/js/gutenberg.js assets/images/wp-logo.svg assets/images/wp-plugin-logo.svg; do
	[ -e "$DIR/$p" ] && fail "$p is back"
done

echo "== Change list ships, and nothing links the private repo"
[ -f "$DIR/CHANGES.md" ] || fail "CHANGES.md is missing: plugins must ship the list of changes from upstream"
hits=$(grep -rn -I "github\.com/bPlugins/bpl-codestar" "$DIR" | cut -c1-200)
[ -z "$hits" ] || { fail "link to the private bpl-codestar repo (404 for wp.org):"; echo "$hits" | sed 's/^/    /'; }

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
