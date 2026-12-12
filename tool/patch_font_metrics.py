"""Tightens Noto Sans Mongolian's line metrics for Latin-only use.

The upstream font reserves a very tall ascent (1457/1000 em) for Mongolian
script. This app only shows Latin text with it, so that space just pushes
text down and clips descenders in tight widgets like chips. This sets the
ascent to regular Noto Sans's value (1069) and leaves the glyphs untouched.
The OFL permits modified versions; Noto has no Reserved Font Name.
(Noto Sans Math, the symbol fallback, is bundled unmodified.)

Usage (needs `pip install fonttools`):
  curl -L -o NotoSansMongolian-Regular.ttf \
    https://raw.githubusercontent.com/google/fonts/main/ofl/notosansmongolian/NotoSansMongolian-Regular.ttf
  python tool/patch_font_metrics.py NotoSansMongolian-Regular.ttf \
    assets/fonts/NotoSansMongolian-Regular.ttf
"""
import sys

from fontTools.ttLib import TTFont

ASCENT = 1069  # Noto Sans's ascent, in font units (1000 per em).

source, target = sys.argv[1], sys.argv[2]
font = TTFont(source)
font["hhea"].ascent = ASCENT
font["OS/2"].sTypoAscender = ASCENT
font.save(target)
print(f"Wrote {target} with ascent {ASCENT}")
