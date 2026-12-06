# bpl-codestar

The Codestar Framework copy used in bPlugins plugins. It's based on Codestar 2.3.1 (Premium edition, GPLv2) and changed to meet the WordPress.org plugin guidelines: no remote assets, no direct core-file includes, capability and nonce checks on every handler, and escaping where output is printed. [CHANGES.md](CHANGES.md) lists every change.

Fix the framework here, never inside a plugin. Plugins receive it through `bin/sync.sh`.

## Layout

| Path | What it is |
|---|---|
| `codestar-framework/` | The framework, exactly as plugins ship it |
| `bin/check.sh` | wp.org checks: remote URLs, core includes, removed parts, PHP syntax |
| `bin/fields-used.sh` | Suggests which fields a plugin uses |
| `bin/sync.sh` | Copies the framework into a plugin, leaving out the fields it doesn't use |

This folder sits next to the plugins, like `bpl-tools`. The framework lives in a subfolder, so WordPress doesn't list it as a plugin.

## Using it in a plugin

```bash
# 1. See which fields the plugin uses (a suggestion; confirm by hand)
bin/fields-used.sh ../my-plugin

# 2. Dry run: list what would change in ../my-plugin/vendor/codestar-framework
bin/sync.sh ../my-plugin --exclude=gallery,sorter,palette

# 3. Write it
bin/sync.sh ../my-plugin --exclude=gallery,sorter,palette --apply
```

`--apply` makes the plugin's copy identical to this one, so it removes files there that aren't here (the dry run lists them as `*deleting`). Use `--dest=libs/codestar-framework` if the plugin keeps Codestar elsewhere.

The plugin loads it as before:

```php
require_once __DIR__ . '/vendor/codestar-framework/codestar-framework.php';
```

## Readme entry for the plugin

Every plugin that ships this copy lists it under Third-Party Libraries:

```
= Codestar Framework 2.3.1 =

* **Folder:** `vendor/codestar-framework/`
* **Source:** Premium edition from https://codestarframework.com/; bPlugins build: <repo URL>/tree/<tag>. Free edition: https://github.com/Codestar/codestar-framework
* **License:** GPLv2 – https://github.com/Codestar/codestar-framework/blob/master/LICENSE.md
* **Changes in this copy:** Font Awesome 7.3.1 ships locally instead of loading from a CDN; remote web fonts are not loaded; handlers check capability and nonce; output is escaped where it is printed; assets load only on screens with its fields. Map, typography, code editor, icon and link fields and the Customizer, widget, menu, profile, taxonomy, comment and shortcode option classes are left out. <Fields this plugin leaves out.>
```

## When two plugins bundle Codestar

Codestar loads only the first copy it finds (`class_exists( 'CSF_Setup' )`). If another plugin's stock Codestar loads first, your plugin runs on that copy, and the reverse is also true. A plugin that uses a field removed here can lose it when this copy loads first. That doesn't affect the wp.org review, which looks only at your zip, but test plugins that are often used together.

## Updating Codestar

wp.org flags out-of-date libraries. When Codestar releases a new version:

1. Diff the new release against 2.3.1.
2. Apply the upstream changes here, keeping every change in CHANGES.md.
3. Run `bin/check.sh`, update `Version` and CHANGES.md, and tag a new release (`v2.3.2-bpl.1`).
4. Sync every plugin and update its readme entry.

## Releases

Tags use the Codestar version plus a build number: `v2.3.1-bpl.1`. A plugin's readme links the tag it ships, so the tag must be public before that plugin is submitted.
