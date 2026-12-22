## Goat Rulings

https://goatrulings.com/

**Rulings for Yu-Gi-Oh! Goat Format**
- Hosting Rulings for Goat Format
- Help is always appreciated feel free to drop missing rulings either by opening an issue or pull request

## Adding or Editing Rulings
Individual card files in `_rulings/` are the single source of truth. Both `index.html` and `goat-all-rulings.html` are generated automatically from `_rulings/` at Jekyll build time, and `_plugins/mentioned_in_rulings.rb` automatically builds the collapsible `Mentioned In Other Rulings:` section on individual card pages by matching quoted card names (e.g. `"Snatch Steal"`) across other cards' rulings.

- **Edit an existing card:** Update its file in `_rulings/<card-name>.md`. Keep card names in quotes so cross-references are picked up automatically.
- **Add a new card:** Create `_rulings/<card-name>.md` with a quoted `title` in front matter (the `goat-indv-card` layout is applied automatically via `_config.yml`):
  ```markdown
  ---
  title: "CARD NAME"
  ---

  #### CARD NAME

  ...
  ```
- **Edit Format Basics:** Update `_includes/the-basics.md`.
- **Build the site:** Run a full `jekyll build` (avoid `--incremental`, which can skip regenerating `goat-all-rulings.html`, `index.html`, and cross-referenced rulings).

## Environment
- Ruby version 3.4.11
- Jekyll version 4.4.1
- Bootstrap version 5.3.9
- Font Awesome version 6.7.2
