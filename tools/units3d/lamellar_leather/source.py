"""Step 1 for both men: the import's parts, copied to the game's height and the middle of the world, and the rays and
colours that the later steps read off them. Run in the Blender that holds the imports.

`Man("lamellar")` or `Man("leather")` names one of them: `man.copy()` makes his parts `<key>_src_NN` (the import itself
is never touched), `man.tree((3, 4))` is a ray target of some of them, `man.colour(part, place)` the import's colour.
"""
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

SCALE = 1.87                # as the mail soldier's: the joints then stand where the infantry's do
IMPORTS = {"lamellar": ("lam", "lamellar_soldier 3d model", 19, 0.0158),        # key, empty, parts, height of the ground
           "leather": ("lea", "medieval warrior leather", 25, 0.0)}


def arrays(me):
    v = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", v)
    me.calc_loop_triangles()
    f = np.empty(len(me.loop_triangles) * 3, int)
    me.loop_triangles.foreach_get("vertices", f)
    loops = np.empty(len(me.loop_triangles) * 3, int)
    me.loop_triangles.foreach_get("loops", loops)
    return v.reshape(-1, 3), f.reshape(-1, 3), loops.reshape(-1, 3)


class Man:
    def __init__(self, name):
        self.name = name
        self.key, self.root, self.parts, self.ground = IMPORTS[name]
        self.work = name + "_soldier"
        self._trees, self._pixels = {}, None

    def collection(self, name, parent=None):
        col = bpy.data.collections.get(name)
        if col is None:
            col = bpy.data.collections.new(name)
            (parent or bpy.context.scene.collection).children.link(col)
        return col

    def source(self, i):
        return bpy.data.objects["%s_src_%02d" % (self.key, i)]

    def copy(self):
        col = self.collection(self.key + "_src", self.collection(self.work))
        for o in list(col.objects):
            bpy.data.meshes.remove(o.data)
        root = bpy.data.objects[self.root]
        x = root.matrix_world.translation.x
        for o in root.children:
            i = int(o.name.split("_")[2].split(".")[0])
            me = o.data.copy()
            m = np.array(o.matrix_world)
            v, _, _ = arrays(me)
            v = (v @ m[:3, :3].T + m[:3, 3] - (x, 0, self.ground)) * SCALE
            me.vertices.foreach_set("co", v.astype(np.float32).ravel())
            me.update()
            col.objects.link(bpy.data.objects.new("%s_src_%02d" % (self.key, i), me))

    def tree(self, parts):
        if parts not in self._trees:
            v, f, n = [], [], 0
            for i in parts:
                a, b, _ = arrays(self.source(i).data)
                v.append(a)
                f.append(b + n)
                n += len(a)
            self._trees[parts] = BVHTree.FromPolygons([tuple(p) for p in np.concatenate(v)], np.concatenate(f).tolist())
        return self._trees[parts]

    def colours(self, part):
        """The import's colour at every corner of a part's triangles."""
        me = self.source(part).data
        _, f, loops = arrays(me)
        uv = np.empty(len(me.loops) * 2)
        me.uv_layers[0].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2)[loops]
        if self._pixels is None:
            mat = me.materials[0]
            bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            image = bsdf.inputs["Base Color"].links[0].from_node.image
            px = np.empty(image.size[0] * image.size[1] * 4, np.float32)
            image.pixels.foreach_get(px)
            self._pixels = px.reshape(image.size[1], image.size[0], 4)[..., :3]
        h, w = self._pixels.shape[:2]
        x = np.clip((uv[..., 0] % 1 * w).astype(int), 0, w - 1)
        y = np.clip((uv[..., 1] % 1 * h).astype(int), 0, h - 1)
        return self._pixels[y, x]

    def unrolled(self, parts, angles, zs, axis=(0.0, 0.015)):
        """The colour and the distance seen from outside all round an upright axis: (heights, angles, 3) and (.., ..)."""
        col, owner = [], []
        for i in parts:
            col.append(self.colours(i).mean(1))
        col = np.concatenate(col)
        tree = self.tree(parts)
        pic, far = np.zeros((len(zs), len(angles), 3)), np.full((len(zs), len(angles)), np.nan)
        for j, a in enumerate(angles):
            d = Vector((np.sin(a), -np.cos(a), 0))
            for i, z in enumerate(zs):
                c = Vector((*axis, z))
                hit = tree.ray_cast(c + d * 0.6, -d, 0.6)
                if hit[0] is not None:
                    pic[i, j], far[i, j] = col[hit[2]], (hit[0] - c).length
        return pic, far
