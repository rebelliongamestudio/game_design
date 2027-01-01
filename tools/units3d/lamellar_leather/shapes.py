"""What more than one step reads about the two men's shapes; no Blender in it."""
import numpy as np

LIFT, STEEP = 1.27, np.radians(420)     # above this height the rays that read the cuirass rise, so that they meet the shoulders from above
# the cuirass's neck line, by the angle from the front and the height as `body.ray` counts it
NECK = {"lamellar": ((0, 20, 35, 45, 60, 75, 90, 105, 120, 140, 180), (1.398, 1.399, 1.405, 1.412, 1.428, 1.444, 1.444, 1.438, 1.431, 1.426, 1.424)),
        "leather": ((0, 20, 35, 50, 60, 75, 90, 105, 120, 135, 150, 180), (1.394, 1.395, 1.401, 1.411, 1.419, 1.429, 1.434, 1.434, 1.428, 1.417, 1.410, 1.409))}
# the line under the jaw, from the chin to the nape (y, z): what is above it is the skull's
JAW = {"lamellar": ((-0.13, -0.08, -0.03, 0.05), (1.485, 1.495, 1.555, 1.570)),
       "leather": ((-0.13, -0.07, -0.02, 0.06), (1.510, 1.520, 1.580, 1.595))}
# where the import's throat is whole (y, z): below it the skin is made, down into the collar
THROAT = {"lamellar": ((-0.16, -0.07, 0.0, 0.10), (1.447, 1.505, 1.553, 1.572)),
          "leather": ((-0.16, -0.07, -0.035, 0.0, 0.10), (1.440, 1.505, 1.542, 1.580, 1.592))}
