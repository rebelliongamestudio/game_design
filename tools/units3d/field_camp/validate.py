"""Isolated Blender round-trip and numeric asset checks (no game/editor writes)."""
import bpy,json,struct,math
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[3]
CAMP=ROOT/'assets/3D/buildings/field_camp'
CW=ROOT/'assets/3D/model_wip/blender_output/buildings/field_camp'

def glb(path):
 b=path.read_bytes(); n=struct.unpack_from('<I',b,12)[0]; return json.loads(b[20:20+n])

def load(path):
 bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps=30
 bpy.ops.import_scene.gltf(filepath=str(path))
 return [o for o in bpy.context.scene.objects if o.type=='MESH' and o.name!='Icosphere']

def box(o):
 bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); ev=o.evaluated_get(dg); m=ev.to_mesh()
 v=[o.matrix_world@p.co for p in m.vertices]; ev.to_mesh_clear()
 return {'min':[min(p[i] for p in v) for i in range(3)],'max':[max(p[i] for p in v) for i in range(3)]}

meshes=load(CAMP/'field_camp.glb'); j=glb(CAMP/'field_camp.glb')
assert {o.name for o in meshes}=={'CommandTent','TentA','TentB','SupplyCart','Stores','Watch'}
assert len(j['materials'])<=5
tris=sum(j['accessors'][p['indices']]['count']//3 for m in j['meshes'] for p in m['primitives']); assert tris<=11000
bounds={o.name:box(o) for o in meshes}; assert all(v['min'][2]>=-1e-5 for v in bounds.values()),bounds
camp={'tris':tris,'materials':len(j['materials']),'bounds':bounds,'nodes':[o.name for o in meshes]}
report={'camp':camp,'limits':['No game-window flat/slope/near-water review performed by this asset task.']}
(CW/'roundtrip.json').write_text(json.dumps(report,indent=2))
print('P33_ROUNDTRIP',json.dumps(report))
