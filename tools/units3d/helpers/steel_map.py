"""Mark every grey plate of a soldier's atlas as steel in his metal-rough map (B metal, G roughness).

    python3 tools/units3d/helpers/steel_map.py assets/3D/units/archers/archers_archers_atlas.jpg [...]

A Tripo body's own map names its steel in patches: half a helm metal, the other half painted plaster. Here one
piece of the unwrap (an island) is one material: where most of it is grey it is steel from edge to edge, and where a
grey part shares its island with a face or a strap, the grey texels alone are. Only the body's region of the atlas
is read (infantry_arp/game_export.py, REGION): a quiver's white feathers are grey too.
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

BODY = 0.75            # the body's share of the atlas, from its lower left corner
GREY = 0.16            # a texel less coloured than this, and lighter than DARK, is bare metal
DARK = 0.28
MOST = 0.6             # an island with this share of grey is one plate
METAL = 0.45           # GAME_METAL of infantry_arp/game_export.py, which the map's shader reads as bare steel
ROUGH = 0.44


def steel(atlas):
    top, light = atlas.max(-1), atlas.min(-1)
    grey = ((top - light) / np.maximum(top, 0.01) < GREY) & (top > DARK)
    islands, count = ndimage.label(top > 0.04)
    share = ndimage.mean(grey, islands, np.arange(count + 1))
    share[0] = 0.0
    mask = (share[islands] > MOST) | ndimage.binary_opening(grey, iterations=2)
    side = atlas.shape[0]
    mask[: side - int(side * BODY)] = False
    mask[:, int(side * BODY):] = False
    return ndimage.binary_dilation(mask, iterations=2) & ((islands == 0) | mask)     # the bleed round an island too


def main(paths):
    for path in paths:
        atlas = np.asarray(Image.open(path).convert("RGB"), np.float32) / 255
        out = path.replace("_atlas.jpg", "_atlas_mr.jpg")
        maps = np.asarray(Image.open(out).convert("RGB"), np.float32) / 255
        mask = steel(atlas)
        soft = ndimage.gaussian_filter(mask.astype(np.float32), 0.7)
        new = maps.copy()
        new[..., 2] = np.maximum(maps[..., 2], soft * METAL)
        new[..., 1] = maps[..., 1] * (1 - soft) + np.minimum(maps[..., 1], ROUGH) * soft
        Image.fromarray((new * 255 + 0.5).astype(np.uint8)).save(out, quality=95, subsampling=0)
        print(out, "steel %.3f of the atlas, newly metal %.3f" % (mask.mean(), (mask & (maps[..., 2] < 0.3)).mean()))


if __name__ == "__main__":
    main(sys.argv[1:])
