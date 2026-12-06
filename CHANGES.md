# Changes from Codestar Framework 2.3.1

This copy is based on Codestar Framework 2.3.1, Premium edition (https://codestarframework.com/), licensed GPLv2. bPlugins changed it in 2026 so it can ship in plugins hosted on WordPress.org. Every modified file carries a one-line notice that points here.

## Removed

- **Fields:** `map`, `typography`, `code_editor`, `icon`, `link`. The first four loaded Leaflet, webfontloader with Google Fonts, CodeMirror and Font Awesome from jsDelivr or Google. `link` included `wp-includes/class-wp-editor.php` directly.
- **Option classes:** Customizer, widget, nav menu, profile, taxonomy, comment and shortcode, plus `functions/customize.php`. Only admin options and metaboxes remain.
- **Extras:** `samples/` and the `about`, `documentation`, `free-vs-premium` and `quickstart` views.
- **JavaScript:** the `code_editor` handler in `assets/js/main.js` and `main.min.js`, which built CodeMirror theme and mode URLs on jsDelivr, and the `icon` field's AJAX handler (`csf_get_icons`).

## Remote assets

- Font Awesome 7.3.1 (Free) ships in `assets/fontawesome/` instead of loading from a CDN. Its icons are CC BY 4.0, its fonts SIL OFL 1.1 and its code MIT.
- Remote web fonts are not loaded.

## Security

- **Saving:** admin options save only for users with the page's `menu_capability`, and network storage also needs `manage_network_options`. Default values are written only for those users. Metaboxes save only with `edit_post` on the post.
- **Backup:** export, import and reset check the page's capability first and then a nonce. They work only for options pages registered with CSF that store their data in the options table.
- **Escaping:** output is escaped where it is printed. Markup goes through `wp_kses()` with `CSF::allowed_html()` (post HTML plus form controls), and saved values go through `esc_textarea()` or `esc_attr()`.

## Loading

- The framework URL comes from `plugin_dir_url()` instead of the old theme and plugin path finder.
- Output CSS goes through `wp_add_inline_style()` on `wp_enqueue_scripts`, not `wp_head`.
- Assets load only on screens that show framework fields.

## Not changed

- Text domain `csf`. The class names `CSF` and `CSF_Setup` and the load guard `class_exists( 'CSF_Setup' )` are kept, so whichever Codestar copy loads first wins (see README).
- `Version: 2.3.1` in `codestar-framework.php`. Plugins' wp.org checks read it for the readme's Third-Party Libraries entry.
