#!/usr/bin/env bash
# Makes each screen-<name>.png in a folder 600 pixels wide: enough for a web
# page (Learn shows them at about 270), and a quarter of the size. With sips
# on macOS, else Pillow; a picture is left as it is if neither works.
#
#   shrink-pictures.sh <folder>
set -uo pipefail
folder=$1
shopt -s nullglob
pictures=("$folder"/screen-*.png)
[ ${#pictures[@]} -gt 0 ] || exit 0
if command -v sips > /dev/null; then
  for p in "${pictures[@]}"; do sips --resampleWidth 600 "$p" > /dev/null || echo "::warning::$p is left as taken"; done
else
  python3 -m pip install --quiet --user pillow 2> /dev/null || python3 -m pip install --quiet --user --break-system-packages pillow
  python3 - "${pictures[@]}" <<'PY' || echo "::warning::the pictures are left as taken"
import sys
from PIL import Image
for path in sys.argv[1:]:
    with Image.open(path) as image:
        if image.width > 600:
            image.resize((600, round(image.height * 600 / image.width)), Image.LANCZOS).save(path, optimize=True)
PY
fi
