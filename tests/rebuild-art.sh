#!/usr/bin/env bash
# The image builders must work with no input images or prior atlas present.
set -euo pipefail
root=$(pwd)
output=$(mktemp -d)
mkdir "$output/art"
cd "$output"
for builder in draw figures metal icon sanctuary magic wilds sunmeads relief horizon aurelis strand rillhaven illuminations shadows bells world_atlas rooms; do
  python "$root/tools/$builder.py"
done
for file in "$root"/art/*.png "$root"/art/rig.json "$root"/art/cast.meshbin "$root"/art/relief.meshbin "$root"/art/magic.json "$root"/art/frames.json "$root"/art/wilds.json "$root"/art/sunmeads.json "$root"/art/aurelis.json "$root"/art/strand.json "$root"/art/rillhaven.json; do
  cmp "$file" "art/${file##*/}"
  echo "Reproduced ${file##*/}"
done
