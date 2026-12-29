"""How each of them stands (metres, the game's axes: X to their left, Y up, Z ahead) and how tall."""

from people import FITS

SEATED = {"grandfather_sat": "bed", "sister_sat": "ground", "carter_sat": "bed"}
BED = 0.388  # what Grandfather sits on, measured on the old figure

# Height of the point between the eyes above the ground, taken over from face.gd, so that sight, gaze,
# captions and the child's own view meet the same eyes as before.
EYES = {"mother": 1.4512, "father": 1.5355, "grandfather": 1.4633, "sister": 1.0373, "neighbour": 1.3719, "reader": 1.4884,
        "grandfather_sat": 1.1160, "sister_sat": 0.5507,
        "keeper": 1.5339, "lampman": 1.5962, "carter": 1.5355, "carter_sat": 1.0894, "noor": 1.0373}

REST_FINGERS = {1: (8, 14, 12), 2: (14, 22, 14), 3: (18, 28, 16), 4: (22, 32, 18), 5: (26, 34, 20)}


def standing(**own):
    pose = {"fingers": REST_FINGERS}
    pose.update(own)
    return pose


STANCE = {
    # The weight is on her left leg, the shoulders give a little against the hips.
    "mother": standing(**{
        "hips": (0, 4, 1.6), "spine": (2, -2, -1.4), "chest": (3, -2, -0.8), "ribs": (3, -1, 0), "neck": (6, 1, 0.6), "head": (-11, 2, 0.8),
        "clavicle.L": (0, 0, -2), "clavicle.R": (0, 0, 3),
        "wrist.L": (0.232, 0.800, 0.120), "elbow.L": (0.45, 0, -1), "palm.L": ((-0.10, -0.92, 0.36), (-0.96, 0.1, -0.12)),
        "wrist.R": (-0.230, 0.803, 0.125), "elbow.R": (-0.45, 0, -1), "palm.R": ((0.10, -0.92, 0.36), (0.96, 0.1, -0.12)),
        "ankle.L": (0.078, 0.075, 0.000), "toe_out.L": 9, "ankle.R": (-0.098, 0.075, 0.045), "toe_out.R": -15}),
    # Stands square, as someone does who has carried things all day; the chest a little sunk.
    "father": standing(**{
        "hips": (0, -4, -1.2), "spine": (1, 2, 1.0), "chest": (3, 1, 0.6), "ribs": (3, 1, 0), "neck": (7, 0, 0), "head": (-12, -2, -0.8),
        "clavicle.L": (0, 2, -4), "clavicle.R": (0, -2, 3),
        "wrist.L": (0.262, 0.835, 0.095), "elbow.L": (0.40, 0, -1), "palm.L": ((-0.05, -0.95, 0.28), (-0.93, 0.0, -0.36)),
        "wrist.R": (-0.258, 0.830, 0.105), "elbow.R": (-0.40, 0, -1), "palm.R": ((0.05, -0.95, 0.28), (0.93, 0.0, -0.36)),
        "ankle.L": (0.108, 0.082, 0.030), "toe_out.L": 14, "ankle.R": (-0.104, 0.082, -0.020), "toe_out.R": -11}),
    # Leans on what he has left of his height. The knees do not quite straighten.
    "grandfather": standing(**{
        "hips": (2, 3, 1.0), "spine": (4, -1, -0.8), "chest": (7, -1, -0.4), "ribs": (7, 0, 0), "neck": (12, 0, 0.5), "head": (-27, 2, 1.4),
        "move": (0, 0.0, -0.03),
        "clavicle.L": (0, 5, -1), "clavicle.R": (0, -5, 2),
        "wrist.L": (0.245, 0.800, 0.170), "elbow.L": (0.5, 0, -1), "palm.L": ((-0.06, -0.90, 0.42), (-0.92, 0.0, -0.38)),
        "wrist.R": (-0.262, 0.845, 0.225), "elbow.R": (-0.5, 0, -1), "palm.R": ((0.04, -0.62, 0.78), (0.96, 0.0, 0.10)),
        "ankle.L": (0.115, 0.078, 0.035), "toe_out.L": 16, "ankle.R": (-0.118, 0.078, -0.010), "toe_out.R": -18}),
    # A child does not stand still: one knee soft, the belly forward.
    "sister": standing(**{
        "hips": (-4, -5, -2.0), "spine": (-3, 2, 1.6), "chest": (2, 2, 0.8), "ribs": (3, 1, 0), "neck": (6, 0, -1.0), "head": (-3, -3, -2.2),
        "wrist.L": (0.185, 0.560, 0.070), "elbow.L": (0.4, 0, -1), "palm.L": ((-0.06, -0.95, 0.24), (-0.95, 0.0, -0.2)),
        "wrist.R": (-0.187, 0.564, 0.080), "elbow.R": (-0.4, 0, -1), "palm.R": ((0.06, -0.95, 0.24), (0.95, 0.0, -0.2)),
        "ankle.L": (0.066, 0.052, 0.030), "toe_out.L": 6, "ankle.R": (-0.058, 0.052, 0.000), "toe_out.R": -4}),
    # Planted, elbows out, the chin a little up.
    "neighbour": standing(**{
        "hips": (-1, -3, -1.0), "spine": (1, 1, 0.8), "chest": (3, 1, 0.4), "ribs": (4, 1, 0), "neck": (7, 0, 0), "head": (-13, -3, -1.2),
        "wrist.L": (0.250, 0.752, 0.125), "elbow.L": (0.5, 0, -1), "palm.L": ((-0.08, -0.92, 0.36), (-0.94, 0.0, -0.3)),
        "wrist.R": (-0.250, 0.756, 0.120), "elbow.R": (-0.5, 0, -1), "palm.R": ((0.08, -0.92, 0.36), (0.94, 0.0, -0.3)),
        "ankle.L": (0.098, 0.072, 0.055), "toe_out.L": 13, "ankle.R": (-0.098, 0.072, 0.005), "toe_out.R": -13}),
    # Slight, and always bent toward something to read.
    "reader": standing(**{
        "hips": (0, 2, 0.8), "spine": (2, -1, -0.6), "chest": (4, 0, -0.4), "ribs": (5, 0, 0), "neck": (11, 0, 0), "head": (-18, 1, 0.6),
        "wrist.L": (0.232, 0.815, 0.130), "elbow.L": (0.4, 0, -1), "palm.L": ((-0.05, -0.93, 0.32), (-0.94, 0.0, -0.3)),
        "wrist.R": (-0.235, 0.810, 0.135), "elbow.R": (-0.4, 0, -1), "palm.R": ((0.05, -0.93, 0.32), (0.94, 0.0, -0.3)),
        "ankle.L": (0.096, 0.080, 0.060), "toe_out.L": 12, "ankle.R": (-0.100, 0.080, 0.000), "toe_out.R": -12}),
    # On the edge of his bed, both hands over the head of the stick.
    "grandfather_sat": standing(**{
        "hips": (-5, 0, 0.6), "spine": (2, -1, -0.4), "chest": (5, -1, -0.2), "ribs": (6, 0, 0), "neck": (10, 0, 0.5), "head": (-15, 2, 1.0),
        "wrist.R": (-0.030, 0.905, 0.455), "elbow.R": (-0.9, -0.5, -0.5), "palm.R": ((0.22, -0.16, 0.95), (0.05, -0.98, -0.12)),
        "wrist.L": (0.052, 0.930, 0.452), "elbow.L": (0.9, -0.5, -0.5), "palm.L": ((-0.42, -0.14, 0.88), (-0.05, -0.98, -0.12)),
        "fingers.R": {1: (22, 20, 16), 2: (34, 48, 26), 3: (36, 52, 28), 4: (38, 54, 30), 5: (40, 54, 30)},
        "fingers.L": {1: (14, 16, 12), 2: (24, 34, 20), 3: (26, 38, 22), 4: (30, 40, 24), 5: (32, 42, 24)},
        "ankle.L": (0.165, 0.078, 0.440), "toe_out.L": 13, "ankle.R": (-0.170, 0.078, 0.500), "toe_out.R": -16, "knee.L": (0.35, 0.9, 0.5), "knee.R": (-0.38, 0.9, 0.5)}),
    # Cross-legged on the ground, a little forward over her lap.
    "sister_sat": standing(**{
        "hips": (-8, 2, 0.8), "spine": (9, -1, -0.8), "chest": (7, 0, -0.4), "ribs": (5, 1, 0), "neck": (5, 0, -1.0), "head": (-16, -2, -1.8),
        "wrist.L": (0.075, 0.150, 0.190), "elbow.L": (0.9, -0.2, -0.5), "palm.L": ((-0.80, -0.20, 0.45), (-0.10, -0.90, -0.30)),
        "wrist.R": (-0.070, 0.155, 0.200), "elbow.R": (-0.9, -0.2, -0.5), "palm.R": ((0.80, -0.20, 0.45), (0.10, -0.90, -0.30)),
        "ankle.L": (-0.070, 0.050, 0.165), "ankle.R": (0.070, 0.045, 0.225), "knee.L": (1.0, 0.30, 0.45), "knee.R": (-1.0, 0.30, 0.45),
        "sole.L": ((-0.62, -0.05, 0.75), (0.75, 0.10, 0.62)), "sole.R": ((0.62, -0.05, 0.75), (-0.75, 0.10, 0.62))}),
    # Weight well back on the heels, the belly leading, both hands ready on what is in front of him.
    "keeper": standing(**{
        "hips": (-3, 2, 0.8), "spine": (-4, 1, -0.4), "chest": (4, 0, 0), "ribs": (5, 0, 0), "neck": (8, 0, 0), "head": (-9, 0, 1.0),
        "clavicle.L": (0, 0, 1), "clavicle.R": (0, 0, -1),
        "wrist.L": (0.262, 0.905, 0.205), "elbow.L": (0.65, 0, -0.9), "palm.L": ((-0.22, -0.72, 0.66), (-0.90, -0.10, -0.34)),
        "wrist.R": (-0.262, 0.905, 0.205), "elbow.R": (-0.65, 0, -0.9), "palm.R": ((0.22, -0.72, 0.66), (0.90, -0.10, -0.34)),
        "ankle.L": (0.128, 0.082, 0.045), "toe_out.L": 17, "ankle.R": (-0.128, 0.082, -0.002), "toe_out.R": -17}),
    # Tall and not sure where to put it: one hip dropped, the shoulders rounded over the length of him.
    "lampman": standing(**{
        "hips": (1, 4, 2.4), "spine": (2, -2, -2.0), "chest": (6, -2, -0.8), "ribs": (6, 0, 0), "neck": (9, 0, 0.6), "head": (-15, 1, 1.4),
        "clavicle.L": (0, 5, -2), "clavicle.R": (0, -5, 4),
        "wrist.L": (0.236, 0.872, 0.112), "elbow.L": (0.40, 0, -1), "palm.L": ((-0.05, -0.94, 0.32), (-0.93, 0.0, -0.36)),
        "wrist.R": (-0.244, 0.862, 0.122), "elbow.R": (-0.40, 0, -1), "palm.R": ((0.05, -0.94, 0.32), (0.93, 0.0, -0.36)),
        "ankle.L": (0.092, 0.082, 0.018), "toe_out.L": 10, "ankle.R": (-0.112, 0.082, 0.060), "toe_out.R": -20}),
    "carter": standing(**{
        "hips": (0, 0, 1.6), "spine": (3, 0, -1.4), "chest": (6, 0, -0.8), "ribs": (6, 0, 0), "neck": (9, 0, 0), "head": (-15, 0, 0.8),
        "clavicle.L": (0, 2, -6), "clavicle.R": (0, -2, 0),
        "wrist.L": (0.262, 0.835, 0.115), "elbow.L": (0.40, 0, -1), "palm.L": ((-0.05, -0.95, 0.28), (-0.93, 0.0, -0.36)),
        "wrist.R": (-0.258, 0.830, 0.120), "elbow.R": (-0.40, 0, -1), "palm.R": ((0.05, -0.95, 0.28), (0.93, 0.0, -0.36)),
        "ankle.L": (0.110, 0.082, 0.030), "toe_out.L": 16, "ankle.R": (-0.110, 0.082, -0.010), "toe_out.R": -16}),
    # On the edge of his cart, elbows on his knees, the hands hanging between them.
    "carter_sat": standing(**{
        "hips": (6, 0, 1.0), "spine": (13, -1, -0.6), "chest": (11, -1, -0.3), "ribs": (8, 0, 0), "neck": (8, 0, 0.5), "head": (-31, 2, 1.0),
        "wrist.L": (0.075, 0.560, 0.545), "elbow.L": (0.9, -0.1, -0.4), "palm.L": ((-0.42, -0.70, 0.55), (-0.62, -0.10, -0.72)),
        "wrist.R": (-0.090, 0.585, 0.530), "elbow.R": (-0.9, -0.1, -0.4), "palm.R": ((0.46, -0.68, 0.55), (0.62, -0.14, -0.72)),
        "ankle.L": (0.205, 0.082, 0.470), "toe_out.L": 18, "ankle.R": (-0.210, 0.082, 0.425), "toe_out.R": -20, "knee.L": (0.42, 0.9, 0.5), "knee.R": (-0.44, 0.9, 0.5)}),
    # Ten, on a sill or at a wall: already leaning toward whatever it is.
    "noor": standing(**{
        "hips": (2, 4, 1.6), "spine": (3, -2, -1.4), "chest": (4, -2, -0.6), "ribs": (3, 0, 0), "neck": (7, 0, 0.6), "head": (-13, 3, 2.6),
        "wrist.L": (0.178, 0.560, 0.082), "elbow.L": (0.4, 0, -1), "palm.L": ((-0.06, -0.95, 0.24), (-0.95, 0.0, -0.2)),
        "wrist.R": (-0.182, 0.556, 0.076), "elbow.R": (-0.4, 0, -1), "palm.R": ((0.06, -0.95, 0.24), (0.95, 0.0, -0.2)),
        "ankle.L": (0.058, 0.052, 0.022), "toe_out.L": 5, "ankle.R": (-0.064, 0.052, 0.006), "toe_out.R": -7}),
}
for _n, _o in FITS.items():
    EYES[_n], STANCE[_n] = EYES[_o], STANCE[_o]
