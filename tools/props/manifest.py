"""Writes assets/meshes/props/manifest.json from what build.py measured and what is written down here.

    python3 tools/props/manifest.py

The manifest is what the map, character and code agents agree on: read it instead of the scripts."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
FOLDER = os.path.join(ROOT, "assets", "meshes", "props")
TEXTURES = os.path.join(ROOT, "assets", "textures", "detail", "props")

GAC = "https://artsandculture.google.com/asset/"
IRFCA = "https://irfca.org/gallery/Heritage/NWRHeritage/"

# name: [where the origin is, where and when it is seen, why, the line or place in the game it answers to,
#        colours by the names in the palette, what is claimed, what a person still has to check, sources seen]
PROPS = {
    "writing_board": ["ground", "Courtyard, against the east wall under the radio's corner. Always.",
        "Father's question is always how somebody knows a thing, and when. This is where the child learned to put that down: washed ready for a lesson, and nobody has written on it since. On 17 August the child writes Mother's card in three lines.",
        "scripts/story/seventeenth.gd, script_text.gd: “You write it, child.”", ["lime", "teak"],
        "Children in Punjab practised writing on a wooden board coated with pale clay, with a reed pen.",
        "Date and region: the accounts found describe schools of the 1950s and later. Ask whether a Lahore schoolchild in 1947 still used one, and whether the tab on top is right. The marks on it are smears, not letters.",
        ["https://collections.penn.museum/collections/object/177812", "https://thenews.com.pk/tns/detail/852049-a-drip-or-a-sprinkle-keetay-doaba-keetay-thoaba"]],
    "ink_and_pen": ["ground", "On the ground before the writing board. Always.",
        "Ink has run down the pot and dried. Somebody meant to come back to it after the radio.",
        "Goes with the writing board.", ["clay", "undyed"],
        "Reed pens and small inkpots went with the writing board.",
        "The shape of a cheap clay inkpot. Brass ones are recorded in collections.",
        [GAC + "artefacts-for-use-in-writing/_wFK8GV49tN5nQ", "https://thepenpk.com/?p=41108"]],
    "school_bag": ["wall", "On a peg on the east wall, between the lamp and the quern. Always, also when the house is packed.",
        "On 10 August there is room for three things out of six, and this is not one of the six. It stays on its peg on the last morning with two books in it, and nobody mentions it.",
        "scripts/story/packing.gd: SHAPES", ["indigo", "undyed", "madder"],
        "Children carried books and board to school in a cloth bag.",
        "The cut of the bag, and stamped cotton as its cloth. The flower on it was drawn for this game.",
        ["https://thepenpk.com/?p=41108"]],
    "hand_fan": ["wall", "On a peg on the east wall, within Grandfather's reach from his bed. Always.",
        "Nobody in this house has an electric fan. It hangs where Grandfather can reach it in July, and it is still there in August, because the one who should carry it has said that he is staying.",
        "scripts/story/script_text.gd: “Who will bring you water?”", ["madder", "turmeric", "undyed"],
        "Hand fans that turn on a lacquered stick, with an embroidered cotton face and a frill, were made at home in Punjab and hung from a peg by a cord.",
        "Age: the fans recorded by the furniture survey are mostly later than 1947. The embroidery is an original pattern and should be seen by an embroiderer.",
        [GAC + "pakkhi-fan/6AGANoc7GZFmKg", "https://artsandculture.google.com/incognito/asset/pakkhi-fan/PQFGqTlZufutGg"]],
    "low_stool": ["ground", "Courtyard, before the mud stove. Always.",
        "Mother's place at the fire. In July there is a pot on the stove behind it. In August the ashes are cold and the stool has not been put away, because one only does that when one is coming back.",
        "scripts/world/detail/furnish.gd: Hearth, ColdHearth", ["madder", "turmeric", "undyed", "indigo"],
        "Low stools with turned, lacquered legs and a woven seat were used in Punjab, among other places beside the cooking fire.",
        "The webbing: cotton tape is assumed, the examples seen from kitchens are later and in nylon.",
        [GAC + "tQGVDOpn85kjUQ", GAC + "4wGdblHHaqj70w"]],
    "tiffin": ["ground", "By the north wall, beside the brass pot. Only while the house is lived in.",
        "One of the last pages says that Masi came home “with the same two tiffins she'd taken”. The word only hurts if the child, and the player, has once seen what is carried in one.",
        "scripts/story/script_text.gd: “with the same two tiffins”", ["bronze", "teak"],
        "Families carried food in stacked brass bowls held together by clasps under one handle.",
        "Whether a household like this one would have owned one in brass.",
        ["https://museum-collection.hackney.gov.uk/object-2015-6"]],
    "rolled_dhurrie": ["ground", "By the lane door on 14 August, with the trunk and the bundles.",
        "Something to sit on for nobody knows how long. It is the only thing at the door that was chosen for waiting and not for arriving.",
        "scripts/world/lahore_stage.gd: “August: what can be carried stands ready by the door”", ["indigo", "madder", "undyed"],
        "Striped flat-woven cotton rugs were household goods in Punjab.",
        "No source has been looked up yet for a rug of this kind. The stripes and the stepped triangles are an original pattern.",
        []],
    "lamp_rack": ["wall", "On the platform wall across from the family's carriage.",
        "The lampman says: “I hung the lamp on its last carriage myself.” Here is the proof for anybody who looks. Three hooks, two lamps, and behind the empty hook the shape of a lamp where the smoke never reached the wood.",
        "scripts/story/morning_text.gd: train_lamp", ["teak", "station iron", "station cream"],
        "Stations kept their oil lamps in a lamp room and hung them up between trains.",
        "The rack itself, and its place on the platform, are invented. English lettering only: Urdu and Gurmukhi lines should be added by a reader of both (data/language_review.md).",
        ["https://indianrailways.gov.in/railwayboard/uploads/directorate/Heritage/2024/8-%20%20NR-%20Artefacts%202024.pdf"]],
    "tail_lamp": ["hook", "Two on the rack.",
        "The third one is on the 8.40.",
        "scripts/story/morning_text.gd: train_lamp", ["oxblood", "bronze"],
        "The North Western Railway hung an oil lamp by its hook from the last vehicle of a train, to show that the train was complete.",
        "Size, the red front glass and the colour of the paint. The lamp in the source is dated 1903; this one is not a copy of it.",
        [IRFCA + "nwr_hand_lamp.jpg.html"]],
    "handbell": ["wall", "On a small shelf between the two ways through to the trains.",
        "The game already rings a handbell from this spot five minutes before the train leaves. Until now nothing was there to ring.",
        "scripts/story/morning.gd: play(\"handbell\", Vector3(-8.6, 2.2, 49.0))", ["bronze", "teak"],
        "Trains were announced by a bell at stations of the North Western Railway.",
        "The bell in the source, from Kasur and dated 1891, need not be a handbell. The game's text says handbell.",
        [IRFCA + "nwr_bell.jpg.html"]],
    "fire_buckets": ["ground", "Platform, by the water jars.",
        "Two buckets hang there. The empty hook belongs to the bucket on the ground, and leads the eye from the station's order to what the people on the platform need.",
        "Goes with the water bucket.", ["oxblood", "station iron", "station cream"],
        "Railway stations in India kept red buckets of sand against fire.",
        "The stand, and the English lettering. The source is a railway writer's page about another company's stations.",
        ["https://railwaysofraj.blogspot.com/2015/09/of-station-clocks-and-bells.html"]],
    "water_bucket": ["ground", "Platform, under the empty hook, by the water jars.",
        "Somebody has tipped out the sand and filled it with water. Father, when he has walked back along the line, asks: “Is there water?”",
        "scripts/story/morning_text.gd: “They went on, and I walked back along the line. Is there water?”", ["oxblood"],
        "Invented for this scene.",
        "Nothing historical is claimed.", []],
    "parcel_crate": ["ground", "Platform, by a roof post, its lettering towards whoever comes out of the hall.",
        "Stencilled LAHORE TO AMRITSAR, 9.20 MON 11 AUG. That was the time until Monday. The train went at 8.40, and the case has stood here since: the lampman's “since Monday”, for a player who reads it. Nothing depends on it.",
        "scripts/story/morning_text.gd: “Since Monday. Before that it was twenty past.”", ["teak", "undyed"],
        "Goods went by rail in corded wooden packing cases with stencilled destinations.",
        "The wording is written for the game. 11 August 1947 was a Monday. Both times are the game's own and not a real timetable.",
        ["https://canmore.org.uk/collection/1196622"]],
}

PALETTE = {  # linear light, as the scripts write it, and sRGB
    "lime": [[0.68, 0.55, 0.39], "#d7c4a8"], "undyed": [[0.52, 0.45, 0.33], "#bfb39b"], "indigo": [[0.022, 0.040, 0.145], "#29386a"],
    "madder": [[0.255, 0.036, 0.022], "#8a3529"], "turmeric": [[0.62, 0.335, 0.030], "#ce9d30"], "teak": [[0.165, 0.085, 0.040], "#715238"],
    "station iron": [[0.045, 0.075, 0.062], "#3c4d46"], "bronze": [[0.55, 0.34, 0.13], "#c49e65"], "oxblood": [[0.165, 0.040, 0.026], "#71382d"],
    "station cream": [[0.80, 0.74, 0.60], "#e7dfcb"], "clay": [[0.32, 0.135, 0.066], "#996749"],
}

LEVELS = [6.0, 16.0, 62.0]


def main():
    measured = json.load(open(os.path.join(HERE, "measured.json")))
    out = {
        "about": "Original props for Punjab, 1947: The Crossing. Written by tools/props/manifest.py; change that file, not this one.",
        "made_with": "tools/props/build.py (Blender 5.3.0 as a Python module). Fixed seeds: the same scripts give the same shapes.",
        "scale": "1 unit = 1 metre. The front looks along +Z. No scaling is needed or wanted when placing.",
        "origins": {"ground": "on the ground under the middle", "wall": "where it touches the wall; hung things hang down from their peg", "hook": "where the hook goes, under the top of the handle"},
        "provenance": {
            "meshes": "Computed from points written in tools/props/props.py. The school bag was hung up in Blender's cloth simulation. No downloaded, scanned, traced or generated meshes.",
            "textures": "Computed in tools/props/patterns.py or baked from the materials in tools/props/props.py. No photographs, no texture libraries, no image generation.",
            "lettering": "Archivo Narrow, SIL Open Font License 1.1, already in assets/fonts.",
            "sources": "The pages under `source` were read as text to find out whether such a thing existed. No picture on them was copied, traced or used as a texture.",
            "rights": "Made for this project by Claude at the request of Ravneet Singh. No third-party rights are known in these files.",
        },
        "palette": {"status": "Agreed by the map agent on 27 December 2026, all ten rows (docs/visual-assets/REPLIES.md on visual/map-dec28). The character agent has not answered yet. Clay was added later, for the inkpot.", "colours": {k: {"linear": v[0], "srgb": v[1]} for k, v in PALETTE.items()}},
        "budgets": {"triangles_nearest_level_per_prop": 6500, "triangles_last_level_per_prop": 900, "glb_bytes_all": 2600000, "texture_bytes_all": 3600000, "materials": 2, "draw_calls_per_prop": 1},
        "atlases": {}, "props": {},
    }
    total = 0
    for atlas in ("home", "station"):
        files = {}
        for end in ("", "_normal", "_orm"):
            path = os.path.join(TEXTURES, atlas + end + ".webp")
            files["assets/textures/detail/props/" + atlas + end + ".webp"] = os.path.getsize(path)
            total += os.path.getsize(path)
        out["atlases"][atlas] = {**measured[atlas]["atlas"], "material": "assets/meshes/props/props_%s.tres" % atlas, "files": files}
        for name, m in measured[atlas]["props"].items():
            where, seen, why, answers, colours, claim, check, sources = PROPS[name]
            k = min(max(max(m["size_m"].values()) ** 0.5, 0.45), 1.1)
            out["props"][name] = {
                "file": "assets/meshes/props/%s.glb" % name, "load": "AssetFactory.create(\"props/%s\")" % name, "atlas": atlas, "origin": where,
                "size_m": m["size_m"], "triangles": m["triangles"], "drawn_to_m": [round(d * k, 1) for d in LEVELS], "glb_bytes": m["glb_bytes"],
                "seen": seen, "reason": why, "answers_to": answers, "colours": colours,
                "claim": {"id": "prop_" + name, "claim": claim, "date": "1947", "used_in": ["assets/meshes/props/%s.glb" % name], "to_check": check, "source": "; ".join(sources), "status": "UNVERIFIED", "needs_review": True},
            }
    out["totals"] = {"props": len(out["props"]), "glb_bytes": sum(p["glb_bytes"] for p in out["props"].values()), "texture_bytes": total,
                     "triangles": [sum(p["triangles"][i] for p in out["props"].values()) for i in range(3)]}
    with open(os.path.join(FOLDER, "manifest.json"), "w") as f:
        json.dump(out, f, indent=1, ensure_ascii=False)
        f.write("\n")
    print(json.dumps(out["totals"]))


if __name__ == "__main__":
    main()
