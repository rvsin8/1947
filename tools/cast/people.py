"""Who they are. Every face is made up from MakeHuman's shape controls; none follows a photograph.

`tall` is the height in metres to the crown. The game gives every adult 1.72 m, see person.gd.
"""

PUNJAB = {"caucasian": 0.68, "asian": 0.14, "african": 0.18}

PEOPLE = {
    # Thirty-three. Broad cheekbones, a straight nose with a soft tip, heavy lids. She looks before she speaks.
    "mother": {
        "age": 33, "male": 0.0, "muscle": 0.42, "weight": 0.47, "height": 0.5, "descent": PUNJAB,
        "detail": {
            "head/head-oval": 0.75, "head/head-fat": -0.22, "head/head-scale-horiz": -0.14,
            "forehead/forehead-scale-vert": -0.35,
            "cheek/*-cheek-bones": 0.38, "cheek/*-cheek-volume": 0.16, "cheek/*-cheek-inner": -0.12,
            "eyes/*-eye-scale": 0.44, "eyes/*-eye-corner2": 0.12, "eyes/*-eye-height2": 0.14, "eyes/*-eye-bag": 0.10,
            "eyes/*-eye-eyefold-angle": -0.10,
            "eyebrows/eyebrows-trans-up": 0.22, "eyebrows/eyebrows-angle-up": 0.30,
            "nose/nose-width1": -0.25, "nose/nose-width3": -0.10, "nose/nose-scale-depth": 0.28, "nose/nose-hump": 0.22,
            "nose/nose-point-width": 0.10, "nose/nose-point": -0.10, "nose/nose-scale-vert": 0.12,
            "mouth/mouth-scale-horiz": 0.02, "mouth/mouth-lowerlip-volume": 0.02, "mouth/mouth-upperlip-volume": -0.12,
            "mouth/mouth-angles": 0.08,
            "chin/chin-width": -0.42, "chin/chin-prominent": 0.06, "chin/chin-bones": -0.15, "neck/neck-scale-horiz": -0.15,
        },
    },
    # Thirty-eight. Long face, deep-set eyes, a nose that was broken once, hollow under the cheekbones.
    "father": {
        "age": 38, "male": 1.0, "muscle": 0.52, "weight": 0.36, "height": 0.55, "descent": PUNJAB,
        "detail": {
            "head/head-rectangular": 0.45, "head/head-fat": -0.35, "head/head-scale-vert": 0.12,
            "forehead/forehead-temple": -0.20,
            "cheek/*-cheek-bones": 0.45, "cheek/*-cheek-volume": -0.35, "cheek/*-cheek-inner": -0.25,
            "eyes/*-eye-push1": -0.12, "eyes/*-eye-scale": 0.30, "eyes/*-eye-height1": 0.12, "eyes/*-eye-corner2": 0.10, "eyes/*-eye-bag": 0.30,
            "eyes/*-eye-height2": 0.12,
            "eyebrows/eyebrows-trans-down": 0.02, "eyebrows/eyebrows-angle-up": 0.22, "eyebrows/eyebrows-trans-forward": 0.15,
            "nose/nose-hump": 0.40, "nose/nose-scale-depth": 0.12, "nose/nose-scale-vert": 0.15, "nose/nose-width1": -0.10,
            "nose/nose-width2": 0.18, "nose/nose-trans-out": 0.0,
            "mouth/mouth-scale-horiz": 0.10, "mouth/mouth-upperlip-volume": -0.15,
            "chin/chin-jaw-drop": 0.05, "chin/chin-width": 0.12, "chin/chin-bones": 0.25, "chin/chin-prominent": 0.12,
            "ears/*-ear-scale": 0.15, "neck/neck-scale-horiz": -0.12,
        },
    },
    # Seventy-one. The same nose thirty years on, long ears, lids that have come down over the outer corners.
    "grandfather": {
        "age": 71, "male": 1.0, "muscle": 0.38, "weight": 0.30, "height": 0.5, "descent": PUNJAB,
        "detail": {
            "head/head-rectangular": 0.30, "head/head-fat": -0.45, "head/head-age": 0.35,
            "forehead/forehead-temple": -0.40,
            "cheek/*-cheek-bones": 0.55, "cheek/*-cheek-volume": -0.45, "cheek/*-cheek-inner": -0.40,
            "eyes/*-eye-push1": -0.15, "eyes/*-eye-corner2": -0.45, "eyes/*-eye-bag": 0.60, "eyes/*-eye-eyefold-angle": -0.50,
            "eyes/*-eye-height2": 0.05,
            "eyebrows/eyebrows-angle-up": 0.45, "eyebrows/eyebrows-trans-up": 0.10, "eyes/*-eye-scale": 0.16, "mouth/mouth-angles": 0.20,
            "nose/nose-hump": 0.34, "nose/nose-scale-depth": 0.14, "nose/nose-scale-vert": 0.20, "nose/nose-width2": 0.16,
            "nose/nose-point": -0.06, "nose/nose-width3": 0.20, "nose/nose-volume": 0.05,
            "mouth/mouth-upperlip-volume": -0.40, "mouth/mouth-lowerlip-volume": -0.20,
            "chin/chin-width": 0.05, "chin/chin-bones": 0.15,
            "ears/*-ear-scale": 0.45, "ears/*-ear-lobe": 0.50, "neck/neck-scale-horiz": -0.25,
        },
    },
    # Six. Her mother's cheeks and eyes, her father's ears.
    "sister": {
        "age": 7.6, "male": 0.25, "muscle": 0.45, "weight": 0.42, "height": 0.5, "descent": PUNJAB,
        "detail": {
            "head/head-round": 0.30, "head/head-fat": 0.02, "forehead/forehead-scale-vert": -0.30,
            "cheek/*-cheek-bones": 0.12, "cheek/*-cheek-volume": 0.22, "cheek/*-cheek-trans": 0.12,
            "eyes/*-eye-scale": 0.40, "eyes/*-eye-corner2": 0.12, "eyes/*-eye-height2": 0.12, "eyes/*-eye-bag": -0.30,
            "eyebrows/eyebrows-trans-up": 0.30, "eyebrows/eyebrows-angle-up": 0.35,
            "nose/nose-width3": -0.22, "nose/nose-scale-vert": -0.12, "nose/nose-point-width": -0.05, "nose/nose-scale-depth": -0.05, "nose/nose-point": 0.12,
            "mouth/mouth-lowerlip-volume": -0.42, "mouth/mouth-upperlip-volume": -0.50, "mouth/mouth-scale-horiz": -0.12, "mouth/mouth-angles": 0.22,
            "chin/chin-prominent": 0.05, "chin/chin-width": -0.34,
            "ears/*-ear-scale": 0.12, "ears/*-ear-wing": 0.35,
        },
    },
    # Fifty-eight, the neighbour across the lane. Square jaw, short broad nose, a mouth made for telling things.
    "neighbour": {
        "age": 58, "male": 0.05, "muscle": 0.45, "weight": 0.60, "height": 0.45, "descent": {"caucasian": 0.62, "asian": 0.20, "african": 0.18},
        "detail": {
            "head/head-square": 0.40, "head/head-fat": 0.18, "head/head-age": 0.10,
            "cheek/*-cheek-bones": 0.10, "cheek/*-cheek-volume": 0.30, "cheek/*-cheek-trans": -0.25,
            "eyes/*-eye-scale": 0.16, "eyes/*-eye-corner2": -0.08, "eyes/*-eye-height2": 0.12, "eyes/*-eye-bag": 0.45, "eyes/*-eye-eyefold-angle": -0.35,
            "eyebrows/eyebrows-trans-up": 0.42, "eyebrows/eyebrows-angle-up": 0.25,
            "nose/nose-width3": 0.25, "nose/nose-width2": 0.25, "nose/nose-scale-vert": -0.10, "nose/nose-volume": 0.20, "nose/nose-point": 0.12,
            "mouth/mouth-scale-horiz": 0.28, "mouth/mouth-upperlip-volume": -0.20, "mouth/mouth-angles": 0.18,
            "chin/chin-width": 0.25, "chin/chin-bones": 0.20, "neck/neck-double": 0.35,
        },
    },
    # Forty-nine, the man with the newspaper. Narrow head, high forehead, close-set eyes behind steel rims.
    "reader": {
        "age": 49, "male": 1.0, "muscle": 0.36, "weight": 0.44, "height": 0.5, "descent": {"caucasian": 0.74, "asian": 0.10, "african": 0.16},
        "detail": {
            "head/head-invertedtriangular": 0.40, "head/head-scale-horiz": -0.15,
            "forehead/forehead-scale-vert": 0.25, "forehead/forehead-trans-forward": 0.10,
            "cheek/*-cheek-volume": -0.05, "cheek/*-cheek-bones": 0.05,
            "eyes/*-eye-trans-in": 0.18, "eyes/*-eye-bag": 0.35, "eyes/*-eye-scale": 0.14,
            "eyebrows/eyebrows-angle-up": 0.50, "eyebrows/eyebrows-trans-up": 0.25, "eyes/*-eye-height2": 0.20,
            "nose/nose-width1": -0.20, "nose/nose-width3": 0.18, "nose/nose-width2": 0.15, "nose/nose-hump": -0.30, "nose/nose-volume": 0.18, "nose/nose-scale-depth": -0.10, "nose/nose-point": 0.22, "nose/nose-scale-vert": -0.08,
            "mouth/mouth-scale-horiz": -0.15, "mouth/mouth-lowerlip-volume": 0.05,
            "chin/chin-width": -0.25, "chin/chin-triangle": 0.30, "chin/chin-prominent": -0.10,
            "ears/*-ear-wing": 0.25,
        },
    },

    # ---- the people around them. `LIKE` below says whose clothes and habits each starts from.
    # Forty-six, the corner shop. Round, heavy, amused: a man who weighs things for a living.
    "keeper": {
        "age": 46, "male": 1.0, "muscle": 0.45, "weight": 0.80, "height": 0.5, "descent": {"caucasian": 0.70, "asian": 0.14, "african": 0.16},
        "detail": {
            "head/head-round": 0.55, "head/head-fat": 0.42, "head/head-scale-horiz": 0.12,
            "cheek/*-cheek-volume": 0.50, "cheek/*-cheek-bones": -0.10, "cheek/*-cheek-trans": -0.15,
            "eyes/*-eye-scale": 0.12, "eyes/*-eye-bag": 0.42, "eyes/*-eye-corner2": -0.12, "eyes/*-eye-height2": 0.05,
            "eyebrows/eyebrows-trans-up": 0.35, "eyebrows/eyebrows-angle-up": 0.30,
            "nose/nose-width2": 0.35, "nose/nose-width3": 0.32, "nose/nose-volume": 0.35, "nose/nose-hump": 0.05, "nose/nose-scale-vert": 0.05, "nose/nose-scale-depth": 0.05,
            "mouth/mouth-lowerlip-volume": 0.25, "mouth/mouth-angles": 0.25, "chin/chin-width": 0.25, "neck/neck-double": 0.70, "ears/*-ear-scale": 0.15,
        },
    },
    # Twenty-eight, the lampman. All bone and patience; ears that stand off, a jaw he has not grown into.
    "lampman": {
        "age": 28, "male": 1.0, "muscle": 0.40, "weight": 0.22, "height": 0.60, "descent": {"caucasian": 0.66, "asian": 0.12, "african": 0.22},
        "detail": {
            "head/head-oval": 0.35, "head/head-fat": -0.40, "head/head-scale-vert": 0.10,
            "cheek/*-cheek-bones": 0.42, "cheek/*-cheek-volume": -0.30, "cheek/*-cheek-inner": -0.10,
            "eyes/*-eye-scale": 0.34, "eyes/*-eye-corner2": 0.05, "eyes/*-eye-height2": 0.08, "eyes/*-eye-bag": 0.05,
            "eyebrows/eyebrows-trans-up": 0.05, "eyebrows/eyebrows-angle-up": 0.30,
            "nose/nose-scale-vert": 0.22, "nose/nose-width1": -0.25, "nose/nose-width3": -0.05, "nose/nose-scale-depth": 0.10, "nose/nose-hump": -0.05, "nose/nose-point": -0.12,
            "mouth/mouth-scale-horiz": 0.05, "mouth/mouth-lowerlip-volume": 0.10, "chin/chin-triangle": 0.35, "chin/chin-prominent": 0.05, "chin/chin-bones": 0.10,
            "ears/*-ear-wing": 0.60, "ears/*-ear-scale": 0.10, "neck/neck-scale-horiz": -0.35,
        },
    },
    # Fifty-four, Baldev, who tends the pump. Broad forehead, heavy brow bone, a short grey beard.
    "baldev": {
        "age": 54, "male": 1.0, "muscle": 0.45, "weight": 0.80, "height": 0.5, "descent": PUNJAB,
        "detail": {
            "head/head-square": 0.45, "head/head-fat": -0.05, "forehead/forehead-scale-vert": 0.15, "forehead/forehead-trans-forward": 0.15,
            "cheek/*-cheek-bones": 0.35, "cheek/*-cheek-volume": -0.05,
            "eyes/*-eye-scale": 0.05, "eyes/*-eye-bag": 0.40, "eyes/*-eye-corner2": -0.30, "eyes/*-eye-push1": -0.10,
            "eyebrows/eyebrows-angle-up": 0.35, "eyebrows/eyebrows-trans-forward": 0.20,
            "nose/nose-scale-vert": 0.20, "nose/nose-hump": 0.22, "nose/nose-width1": 0.10, "nose/nose-width2": 0.25, "nose/nose-width3": 0.12, "nose/nose-scale-depth": 0.12,
            "mouth/mouth-scale-horiz": 0.15, "chin/chin-width": 0.20, "neck/neck-double": 0.20,
        },
    },
    # Nineteen, the runner with the names. Still soft along the jaw; brows that almost meet.
    "runner": {
        "age": 19, "male": 1.0, "muscle": 0.40, "weight": 0.22, "height": 0.60, "descent": PUNJAB,
        "detail": {
            "head/head-round": 0.20, "head/head-fat": -0.10, "cheek/*-cheek-bones": 0.10, "cheek/*-cheek-volume": 0.15,
            "eyes/*-eye-scale": 0.42, "eyes/*-eye-height2": 0.10, "eyes/*-eye-corner2": 0.18, "eyes/*-eye-bag": -0.20,
            "eyebrows/eyebrows-trans-up": 0.12, "eyebrows/eyebrows-angle-up": 0.18,
            "nose/nose-width3": 0.10, "nose/nose-scale-vert": -0.05, "nose/nose-point": 0.10, "nose/nose-volume": 0.05,
            "mouth/mouth-lowerlip-volume": 0.20, "mouth/mouth-upperlip-volume": 0.08, "mouth/mouth-angles": 0.12, "chin/chin-width": -0.12, "chin/chin-prominent": -0.05,
            "ears/*-ear-wing": 0.30, "neck/neck-scale-horiz": -0.20,
        },
    },
    # Fifty-one, Bashir, the dyer. A long calm face, a clipped grey moustache, lids stained by steam and years.
    "dyer": {
        "age": 51, "male": 1.0, "muscle": 0.36, "weight": 0.44, "height": 0.5, "descent": {"caucasian": 0.60, "asian": 0.18, "african": 0.22},
        "detail": {
            "head/head-rectangular": 0.55, "head/head-scale-vert": 0.15, "head/head-fat": -0.15, "forehead/forehead-scale-vert": 0.20,
            "cheek/*-cheek-bones": 0.15, "cheek/*-cheek-volume": -0.10, "cheek/*-cheek-inner": -0.15,
            "eyes/*-eye-scale": 0.10, "eyes/*-eye-corner2": -0.28, "eyes/*-eye-bag": 0.50, "eyes/*-eye-eyefold-angle": -0.25,
            "eyebrows/eyebrows-angle-up": 0.55, "eyebrows/eyebrows-trans-up": 0.10,
            "nose/nose-width2": 0.30, "nose/nose-width3": 0.28, "nose/nose-hump": -0.05, "nose/nose-scale-vert": 0.12, "nose/nose-volume": 0.10,
            "mouth/mouth-scale-horiz": 0.10, "mouth/mouth-lowerlip-volume": 0.15, "chin/chin-jaw-drop": 0.15, "ears/*-ear-scale": 0.30,
        },
    },
    # Fifty-seven, the carter. Weather more than years: burnt, creased, a white stubble, one shoulder lower.
    "carter": {
        "age": 57, "male": 1.0, "muscle": 0.58, "weight": 0.40, "height": 0.5, "descent": {"caucasian": 0.60, "asian": 0.12, "african": 0.28},
        "detail": {
            "head/head-square": 0.25, "head/head-fat": -0.30, "head/head-age": 0.20,
            "cheek/*-cheek-bones": 0.50, "cheek/*-cheek-volume": -0.30, "cheek/*-cheek-inner": -0.20,
            "eyes/*-eye-scale": -0.05, "eyes/*-eye-corner2": -0.20, "eyes/*-eye-bag": 0.55, "eyes/*-eye-eyefold-angle": -0.40,
            "eyebrows/eyebrows-angle-up": 0.25, "eyebrows/eyebrows-trans-forward": 0.25,
            "nose/nose-width2": 0.20, "nose/nose-width3": 0.35, "nose/nose-volume": 0.22, "nose/nose-scale-vert": 0.05, "nose/nose-point": 0.05,
            "mouth/mouth-scale-horiz": 0.22, "mouth/mouth-upperlip-volume": -0.20, "chin/chin-width": 0.20, "chin/chin-bones": 0.20, "ears/*-ear-lobe": 0.25,
        },
    },
    # Twenty-nine, Sakina, who waits in the shade. Naseem's daughter: the same wide-set eyes and short chin.
    "sakina": {
        "age": 29, "male": 0.0, "muscle": 0.42, "weight": 0.47, "height": 0.5, "descent": {"caucasian": 0.60, "asian": 0.24, "african": 0.16},
        "detail": {
            "head/head-round": 0.35, "head/head-fat": 0.05, "cheek/*-cheek-bones": 0.25, "cheek/*-cheek-volume": 0.28,
            "eyes/*-eye-scale": 0.42, "eyes/*-eye-trans": 0.22, "eyes/*-eye-height2": 0.12, "eyes/*-eye-corner2": -0.05,
            "eyebrows/eyebrows-trans-up": 0.30, "eyebrows/eyebrows-angle-up": 0.45,
            "nose/nose-scale-vert": -0.12, "nose/nose-width3": 0.12, "nose/nose-point": 0.18, "nose/nose-hump": -0.15, "nose/nose-scale-depth": -0.05,
            "mouth/mouth-lowerlip-volume": 0.18, "mouth/mouth-upperlip-volume": 0.05, "mouth/mouth-scale-horiz": -0.08, "chin/chin-height": -0.25, "chin/chin-width": -0.18, "neck/neck-scale-horiz": -0.15,
        },
    },
    # Twenty-three, Shanti, with the printing blocks. Narrow, quick, a high-bridged nose and a pointed chin.
    "shanti": {
        "age": 23, "male": 0.0, "muscle": 0.42, "weight": 0.47, "height": 0.5, "descent": {"caucasian": 0.74, "asian": 0.08, "african": 0.18},
        "detail": {
            "head/head-invertedtriangular": 0.45, "head/head-fat": -0.25, "head/head-scale-horiz": -0.12, "cheek/*-cheek-bones": 0.45, "cheek/*-cheek-volume": -0.05,
            "eyes/*-eye-scale": 0.40, "eyes/*-eye-corner2": 0.30, "eyes/*-eye-height2": 0.06,
            "eyebrows/eyebrows-trans-up": 0.25, "eyebrows/eyebrows-angle-up": 0.10,
            "nose/nose-scale-vert": 0.18, "nose/nose-width1": -0.30, "nose/nose-width3": -0.12, "nose/nose-scale-depth": 0.22, "nose/nose-hump": 0.12, "nose/nose-point": -0.05,
            "mouth/mouth-scale-horiz": 0.12, "mouth/mouth-upperlip-volume": -0.10, "mouth/mouth-angles": 0.15, "chin/chin-triangle": 0.45, "chin/chin-width": -0.35, "neck/neck-scale-horiz": -0.25,
        },
    },
    # Forty-two, Bimla at the wrong bridge. Full cheeks, tired eyes, the beginnings of a double chin.
    "bimla": {
        "age": 42, "male": 0.0, "muscle": 0.42, "weight": 0.47, "height": 0.5, "descent": PUNJAB,
        "detail": {
            "head/head-oval": 0.30, "head/head-fat": 0.30, "cheek/*-cheek-volume": 0.45, "cheek/*-cheek-bones": 0.05, "cheek/*-cheek-trans": -0.15,
            "eyes/*-eye-scale": 0.22, "eyes/*-eye-bag": 0.45, "eyes/*-eye-corner2": -0.18, "eyes/*-eye-height2": 0.15, "eyes/*-eye-eyefold-angle": -0.20,
            "eyebrows/eyebrows-trans-up": 0.20, "eyebrows/eyebrows-angle-up": 0.45,
            "nose/nose-width2": 0.15, "nose/nose-width3": 0.22, "nose/nose-volume": 0.15, "nose/nose-scale-vert": 0.0, "nose/nose-hump": 0.05,
            "mouth/mouth-scale-horiz": -0.05, "mouth/mouth-lowerlip-volume": 0.10, "chin/chin-width": 0.05, "neck/neck-double": 0.45,
        },
    },
    # Fifty, Naseem, on the cart road with a parcel. Sakina's mother, twenty years of sun later.
    "naseem": {
        "age": 50, "male": 0.0, "muscle": 0.45, "weight": 0.60, "height": 0.45, "descent": {"caucasian": 0.60, "asian": 0.24, "african": 0.16},
        "detail": {
            "head/head-round": 0.25, "head/head-fat": -0.10, "head/head-age": 0.05, "cheek/*-cheek-bones": 0.40, "cheek/*-cheek-volume": 0.05, "cheek/*-cheek-inner": -0.10,
            "eyes/*-eye-scale": 0.30, "eyes/*-eye-trans": 0.22, "eyes/*-eye-height2": 0.15, "eyes/*-eye-corner2": -0.22, "eyes/*-eye-bag": 0.40,
            "eyebrows/eyebrows-trans-up": 0.22, "eyebrows/eyebrows-angle-up": 0.55,
            "nose/nose-scale-vert": -0.08, "nose/nose-width3": 0.20, "nose/nose-point": 0.12, "nose/nose-hump": -0.05,
            "mouth/mouth-upperlip-volume": -0.15, "mouth/mouth-scale-horiz": -0.02, "chin/chin-height": -0.20, "chin/chin-width": -0.05,
        },
    },
    # Twenty-one, Leela, who writes the names on the slate. Long neck, level brows, a wide mouth kept shut.
    "leela": {
        "age": 21, "male": 0.0, "muscle": 0.45, "weight": 0.60, "height": 0.45, "descent": {"caucasian": 0.66, "asian": 0.10, "african": 0.24},
        "detail": {
            "head/head-oval": 0.60, "head/head-fat": -0.35, "head/head-scale-vert": 0.08, "cheek/*-cheek-bones": 0.35, "cheek/*-cheek-volume": -0.02,
            "eyes/*-eye-scale": 0.38, "eyes/*-eye-corner2": 0.10, "eyes/*-eye-height2": 0.14,
            "eyebrows/eyebrows-trans-up": 0.10, "eyebrows/eyebrows-angle-up": 0.05,
            "nose/nose-scale-vert": 0.08, "nose/nose-width3": 0.05, "nose/nose-point-width": 0.12, "nose/nose-scale-depth": 0.05, "nose/nose-hump": -0.10,
            "mouth/mouth-scale-horiz": 0.22, "mouth/mouth-lowerlip-volume": 0.22, "mouth/mouth-upperlip-volume": 0.10, "chin/chin-width": -0.15, "chin/chin-jaw-drop": 0.05, "neck/neck-scale-horiz": -0.30,
        },
    },
    # Sixty-three, Devki at the other bridge. Small bright eyes in a net of lines, a hooked nose, few teeth.
    "devki": {
        "age": 63, "male": 0.0, "muscle": 0.45, "weight": 0.60, "height": 0.45, "descent": PUNJAB,
        "detail": {
            "head/head-diamond": 0.25, "head/head-fat": -0.35, "head/head-age": 0.35, "cheek/*-cheek-bones": 0.50, "cheek/*-cheek-volume": -0.35, "cheek/*-cheek-inner": -0.30,
            "eyes/*-eye-scale": 0.05, "eyes/*-eye-corner2": -0.35, "eyes/*-eye-bag": 0.55, "eyes/*-eye-eyefold-angle": -0.45,
            "eyebrows/eyebrows-trans-up": 0.25, "eyebrows/eyebrows-angle-up": 0.60,
            "nose/nose-hump": 0.40, "nose/nose-scale-vert": 0.18, "nose/nose-point": -0.25, "nose/nose-width3": 0.05, "nose/nose-scale-depth": 0.15,
            "mouth/mouth-upperlip-volume": -0.45, "mouth/mouth-lowerlip-volume": -0.30, "mouth/mouth-angles": 0.25, "chin/chin-prominent": 0.18, "chin/chin-triangle": 0.20, "ears/*-ear-lobe": 0.35,
        },
    },
    # Thirty-eight, Masi: Mother's elder sister, and it shows. The same brow and nose, more laughter round the eyes, more bread.
    "masi": {
        "age": 38, "male": 0.0, "muscle": 0.45, "weight": 0.60, "height": 0.45, "descent": PUNJAB,
        "detail": {
            "head/head-oval": 0.60, "head/head-fat": 0.12, "head/head-scale-horiz": -0.06, "forehead/forehead-scale-vert": -0.32,
            "cheek/*-cheek-bones": 0.36, "cheek/*-cheek-volume": 0.36, "cheek/*-cheek-inner": -0.05,
            "eyes/*-eye-scale": 0.38, "eyes/*-eye-corner2": 0.02, "eyes/*-eye-height2": 0.14, "eyes/*-eye-bag": 0.28, "eyes/*-eye-eyefold-angle": -0.18,
            "eyebrows/eyebrows-trans-up": 0.24, "eyebrows/eyebrows-angle-up": 0.32,
            "nose/nose-width1": -0.18, "nose/nose-width3": 0.02, "nose/nose-scale-depth": 0.30, "nose/nose-hump": 0.26, "nose/nose-point-width": 0.16, "nose/nose-point": -0.12, "nose/nose-scale-vert": 0.12,
            "mouth/mouth-scale-horiz": 0.10, "mouth/mouth-lowerlip-volume": 0.08, "mouth/mouth-upperlip-volume": -0.08, "mouth/mouth-angles": 0.26,
            "chin/chin-width": -0.24, "chin/chin-prominent": 0.05, "neck/neck-double": 0.15,
        },
    },
    # Twenty-eight, Farida, the other pair of hands at the printing table. A round face, a short nose, a dimpled chin.
    "farida": {
        "age": 28, "male": 0.0, "muscle": 0.45, "weight": 0.60, "height": 0.45, "descent": {"caucasian": 0.58, "asian": 0.30, "african": 0.12},
        "detail": {
            "head/head-round": 0.45, "head/head-fat": 0.05, "cheek/*-cheek-bones": 0.22, "cheek/*-cheek-volume": 0.32,
            "eyes/*-eye-scale": 0.36, "eyes/*-eye-trans": 0.12, "eyes/*-eye-height2": 0.10, "eyes/*-eye-corner2": 0.18,
            "eyebrows/eyebrows-trans-up": 0.18, "eyebrows/eyebrows-angle-up": 0.12,
            "nose/nose-scale-vert": -0.16, "nose/nose-width1": -0.10, "nose/nose-width3": 0.12, "nose/nose-point": 0.16, "nose/nose-hump": -0.18, "nose/nose-scale-depth": 0.02,
            "mouth/mouth-scale-horiz": -0.06, "mouth/mouth-lowerlip-volume": 0.18, "mouth/mouth-upperlip-volume": 0.06, "mouth/mouth-angles": 0.14, "chin/chin-cleft": 0.35, "chin/chin-width": -0.05,
        },
    },
    # Ten, Noor at the green window. Kiran's own age, nearly; a gap where a tooth was, and never still.
    "noor": {
        "age": 10, "male": 0.25, "muscle": 0.45, "weight": 0.42, "height": 0.5, "descent": {"caucasian": 0.70, "asian": 0.18, "african": 0.12},
        "detail": {
            "head/head-oval": 0.35, "head/head-fat": -0.12, "forehead/forehead-scale-vert": -0.15, "cheek/*-cheek-bones": 0.25, "cheek/*-cheek-volume": 0.15,
            "eyes/*-eye-scale": 0.38, "eyes/*-eye-corner2": 0.24, "eyes/*-eye-height2": 0.08, "eyes/*-eye-bag": -0.25,
            "eyebrows/eyebrows-trans-up": 0.20, "eyebrows/eyebrows-angle-up": 0.15,
            "nose/nose-scale-vert": 0.0, "nose/nose-width3": -0.10, "nose/nose-scale-depth": 0.05, "nose/nose-point": 0.05,
            "mouth/mouth-lowerlip-volume": -0.15, "mouth/mouth-upperlip-volume": -0.25, "mouth/mouth-scale-horiz": -0.12, "mouth/mouth-angles": 0.25, "chin/chin-triangle": 0.20, "chin/chin-width": -0.30,
        },
    },
}

# Whose cut of clothes, hands and habits somebody starts from.
LIKE = {"keeper": "father", "baldev": "father", "carter": "father", "lampman": "reader", "runner": "reader", "dyer": "reader",
        "sakina": "mother", "shanti": "mother", "bimla": "mother", "naseem": "neighbour", "leela": "neighbour", "devki": "neighbour", "masi": "neighbour", "farida": "neighbour", "noor": "sister"}
# Whose drawer of draped clothes fits them without another fitting: the same body below the neck.
FITS = {"baldev": "keeper", "runner": "lampman", "dyer": "reader", "sakina": "mother", "shanti": "mother", "bimla": "mother", "naseem": "neighbour", "leela": "neighbour", "devki": "neighbour", "masi": "neighbour", "farida": "neighbour"}


def kind(name):
    return LIKE.get(name, name)
