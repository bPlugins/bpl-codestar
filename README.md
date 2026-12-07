# bpl-codestar

> **Setup prompt for an AI agent.** Paste this into the agent, in the plugin's folder:
>
> Switch this plugin to the shared Codestar Framework in `bPlugins/bpl-codestar`. Clone it next to this plugin, or `git pull` an existing clone; if you can't (it's private), stop and tell me. Then follow its README:
> 1. Find where the plugin bundles and loads Codestar.
> 2. Run `bin/fields-used.sh <plugin>` and confirm it by searching the plugin, including `'type' =>` values that aren't plain strings. Never exclude a field the plugin uses. If it uses a field bpl-codestar removed, stop and tell me: don't sync and don't replace the field.
> 3. Run `bin/sync.sh <plugin> --ref=<latest tag> --exclude=<unused fields>` as a dry run (add `--dest=<folder, relative to the plugin>` if Codestar isn't in `vendor/codestar-framework`). Show me the deletions and a count of the other changes, and wait for my yes before adding `--apply`. If it refuses, tell me why; never add `--force` yourself.
> 4. Update the readme's Third-Party Libraries entry from the README template: name the tag you synced (as text, not a link: this repo is private), point to the `CHANGES.md` inside the plugin's Codestar folder, list the excluded fields by slug, and keep the plugin's own lines (purpose, licences). Every URL in the entry must open without logging in: wp.org must not get a 404.
> 5. Make sure each screen really renders through Codestar (switch any new-UI setting to the classic one, and activate the plugins its screens depend on). On every settings page and metabox, open each tab, then change, save and reload a field. Report any PHP notice, JS error, "Field not found!" text, or request to another host made by the plugin or Codestar.
>
> Never edit the framework, in the plugin or in bpl-codestar. If it needs a fix, tell me the file, the line and why, so the bpl-codestar maintainer can make it. Don't commit or push unless I ask.

The Codestar Framework copy used in bPlugins plugins. It's based on Codestar 2.3.1 (Premium edition, GPLv2) and changed to meet the WordPress.org plugin guidelines: no remote assets, no direct core-file includes, capability and nonce checks on every handler, and escaping where output is printed. [codestar-framework/CHANGES.md](codestar-framework/CHANGES.md) lists every change. It ships inside the framework folder, so every plugin carries it: this repo is private, and the plugin's readme must not link here.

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
bin/sync.sh ../my-plugin --ref=v2.3.1-bpl.2 --exclude=gallery,sorter,palette

# 3. Write it
bin/sync.sh ../my-plugin --ref=v2.3.1-bpl.2 --exclude=gallery,sorter,palette --apply
```

- The copy comes from a git tag (`--ref`; default `HEAD`), never from uncommitted files, so what a plugin ships matches the tag its readme names.
- `--apply` makes the plugin's copy identical to the tag, so it removes files there that aren't in it (the dry run lists them as `*deleting`).
- Use `--dest=libs/codestar-framework` if the plugin keeps Codestar elsewhere. The script refuses a target that is outside the plugin, a symlink, inside bpl-codestar, or a non-empty folder that isn't a Codestar copy.

The plugin loads it as before:

```php
require_once __DIR__ . '/vendor/codestar-framework/codestar-framework.php';
```

## Readme entry for the plugin

Every plugin that ships this copy lists it under Third-Party Libraries:

```
= Codestar Framework 2.3.1 =

* **Folder:** `vendor/codestar-framework/`
* **Source:** Premium edition from https://codestarframework.com/ (free edition: https://github.com/Codestar/codestar-framework), modified by bPlugins (build <tag>). The unminified source ships in the folder, and `vendor/codestar-framework/CHANGES.md` lists every change from upstream.
* **License:** GPLv2 – https://github.com/Codestar/codestar-framework/blob/master/LICENSE.md
* **Changes in this copy:** Font Awesome 7.3.1 ships locally instead of loading from a CDN; remote web fonts are not loaded; handlers check capability and nonce; output is escaped where it is printed; assets load only on screens with its fields. Map, typography, code editor, icon and link fields, the welcome page and the Customizer, widget, menu, profile, taxonomy, comment and shortcode option classes are left out. <Also left out in this plugin: the fields passed to --exclude.>
* **Bundled in it:** flatpickr 4.6.13, Chosen 1.8.7, Chosen Order 1.2.1, ajax-chosen, jQuery Interdependencies (all MIT), jQuery serializeObject 2.5.0 (BSD), Font Awesome Free 7.3.1 (CC BY 4.0, SIL OFL 1.1, MIT).
```

## When two plugins bundle Codestar

Only one Codestar runs per request: the first copy that loads (`class_exists( 'CSF_Setup' )`).

- If this copy loads first, it keeps its own paths: a later copy can't re-point it. A plugin that relies on a field removed here (`code_editor`, for example) then loses that field.
- If a stock Codestar loads first, your plugin runs on the stock copy. Stock Codestar re-points its paths to whichever copy loads last, so its assets may come from this folder.

Neither case affects the wp.org review, which looks only at your zip. Test plugins that are often used together.

## Updating Codestar

wp.org flags out-of-date libraries. When Codestar releases a new version:

1. Diff the new release against 2.3.1.
2. Apply the upstream changes here, keeping every change in `codestar-framework/CHANGES.md`.
3. Run `bin/check.sh`, update `Version` and `codestar-framework/CHANGES.md`, and tag a new release (`v2.3.2-bpl.1`).
4. Sync every plugin and update its readme entry.

## Releases

Tags use the Codestar version plus a build number: `v2.3.1-bpl.1`. A plugin's readme names the tag it ships (as text: this repo is private, so a link would 404 for wp.org reviewers). What reviewers need, the unminified source and the list of changes, ships inside the plugin's Codestar folder.
