# The blueprint man-at-arms (superseded)

The game's infantry is built by `../infantry_arp/`. This folder modelled a man-at-arms by hand in Blender, from a drawing.

**What still reads it**: `../infantry_tripo/`, itself superseded, which runs `march.py`, `garrison.py` and `export.py` on its own figure. Nothing else does, so the two folders can go together.

`build.sh` builds the figure into a work folder. Never give it `OUT=assets/3D/units`: that writes over the game's infantry.
