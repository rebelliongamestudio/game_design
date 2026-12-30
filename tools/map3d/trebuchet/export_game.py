"""trebuchet.glb as the game loads it, run inside Blender after build_trebuchet.py. Geometry only: the textures lie beside
the .glb files and the scene gives the materials. In the game the engine's middle is its origin and it throws towards -Z."""
import bpy

ROOT = globals()["ROOT"]                                   # the checkout, set by whoever runs it
MIDDLE = 2.61                                              # how far behind the axle the middle of its ground lies

me = bpy.data.objects["trebuchet"].data.copy(); ob = bpy.data.objects.new("trebuchet_game", me); bpy.context.scene.collection.objects.link(ob)
foot = me.uv_layers["Foot"].data
for f in foot:                                             # (x, 1 + y): the engine itself is lifted by the middle, (0, 1)
    if tuple(f.uv) != (0.0, 1.0): f.uv.y += MIDDLE
for v in me.vertices: v.co.y += MIDDLE
ob.modifiers.new("Triangles", "TRIANGULATE")
for o in bpy.data.objects: o.select_set(o.name == ob.name)
bpy.context.view_layer.objects.active = ob
bpy.ops.export_scene.gltf(filepath=ROOT + "/assets/3D/buildings/trebuchet/trebuchet.glb", export_format="GLB", use_selection=True, export_vertex_color="ACTIVE",
                          export_animations=False, export_image_format="NONE", export_tangents=False, export_apply=True)
bpy.data.objects.remove(ob); bpy.data.meshes.remove(me)
