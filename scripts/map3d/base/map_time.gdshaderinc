// The time a shader on the map moves by, in seconds: Map3DMotion's, which stands while the map
// does. Where no map gives it (the editor, another screen that wears the same material) it is
// below 0, and the engine's own TIME is taken. A shader under scripts/map3d/ that moves reads
// MAP_TIME, never TIME (tests/map3d/base/test_map3d_motion.gd).
global uniform float map_time;

#define MAP_TIME (map_time < 0.0 ? TIME : map_time)
