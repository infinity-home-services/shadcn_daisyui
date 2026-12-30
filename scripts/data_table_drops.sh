#!/usr/bin/env bash
# Writes <.data_table>'s `drop` rules into the theme CSS, one step each 2rem
# from 16 to 160 (@drop_min, @drop_max and @drop_step in
# lib/shadcn_daisyui/components/data_table.ex), between the drops:start and
# drops:end comments. A container query can't read a custom property, so the
# steps are written out.
set -euo pipefail
css="$(dirname "$0")/../priv/static/shadcn-daisyui.css"
rules="$(mktemp)"
for w in $(seq 16 2 160); do
  echo "  @container data-table (width < ${w}rem) { .data-table [data-drop-below=\"$w\"] { display: none; } .data-table :is(th, td)[data-end-below=\"$w\"] { text-align: end; --dt-icon-start: auto; --dt-icon-end: calc(100% + 0.25rem); } }"
  echo "  @container data-table (width >= ${w}rem) { .data-table [data-dropped-below=\"$w\"] { display: none; } }"
done > "$rules"
awk -v rules="$rules" '
  /drops:end/ { skip = 0 }
  !skip { print }
  /drops:start/ { while ((getline line < rules) > 0) print line; skip = 1 }
' "$css" > "$css.new"
cat "$css.new" > "$css"
rm "$rules" "$css.new"
