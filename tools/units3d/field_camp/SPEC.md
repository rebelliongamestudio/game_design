# Field camp asset specification

Game low-poly mode: <=11,000 triangles, <=5 materials; no subdivision, no ground disc. Metres, ground at Z=0 in Blender, exported Y up. Dimensions below are authoring assumptions.

## Dimensions and parts

Camp: CommandTent 4 x 5 x 3 m, TentA/B each 2.4 x 3 x 1.8 m, SupplyCart 1.5 x 2.6 x 1.5 m, Stores roughly 2 x 2 m, Watch a 3 m pole/lantern, barrier and ordinary pennon. Each is a root component around origin with its own feet at zero. Command tent has separate porch, hanging entrance flaps, seams, ridge poles, guy ropes and pegs; ordinary tents have entrance flaps, seams and ropes. Cart has plank deck, side rails, axle, spoked wheels and shafts; stores have bound crates, sacks and casks. No royal flag anywhere in camp.

## Topology

New cloth uses quad row surfaces following ridge/eave and drape folds; deliberate open hems, two-sided material. Poles, wheels and casks use 12/16 radial segments, quad walls, triangulated small caps. Boxes use six quad faces; no n-gons. Camp components join their constituent meshes but remain separate from each other.

## Edges

Cloth smooth with seams modeled as narrow strips. Timber flat-faced at plank edges; round parts smooth with 40 degree sharp edges. No subdivision/support-loop multiplication; small hardware remains silhouette-sized.

## Detail levels

Primary: tent roof and cart wheel silhouettes. Secondary: tent flaps, porch, ropes, wheel spokes, crate bindings, cask hoops. Tertiary: muted fabric/timber roughness variation; avoid unreadable ornament. The camp has no animation.

## Engineering and gates

Load quadkit in isolated background Blender. Build camp components individually; UV and angle normals; audit_game every component and combined totals. Export runtime GLBs, save local packed blends, reimport to verify names and dimensions. Render the camp overview. The root integrator handles editor scenes/import settings and real-window flat/slope/water visual review.
