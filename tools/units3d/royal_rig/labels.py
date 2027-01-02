"""An int label on each vertex of a mesh, read and written; each vertex's neighbours; a colour per vertex to look at.
Run after common.py in the same namespace."""
import csv
from mathutils import kdtree


def neighbours(me):
    nb = [[] for _ in me.vertices]
    for e in me.edges:
        a, b = e.vertices
        nb[a].append(b); nb[b].append(a)
    return nb


def write_int(o, name, values):
    at = o.data.attributes.get(name) or o.data.attributes.new(name, "INT", "POINT")
    at.data.foreach_set("value", [int(x) for x in values])


def read_int(o, name):
    at = o.data.attributes[name]
    a = np.empty(len(at.data), dtype=np.int64)
    at.data.foreach_get("value", a)
    return a


def paint(colours, name="debug_col"):
    """A per-vertex colour (N x 3) as a byte colour attribute, shown with the Workbench."""
    o = mesh()
    at = o.data.color_attributes.get(name) or o.data.color_attributes.new(name, "BYTE_COLOR", "POINT")
    rgba = np.ones((len(colours), 4))
    rgba[:, :3] = colours
    at.data.foreach_set("color", rgba.ravel())
    o.data.color_attributes.active_color = at
    sc = bpy.context.scene
    sc.display.shading.color_type = "VERTEX"
    return name


