# Credits for files in `assets/`

## Cover and icon (`cover/`)
The loading screen is a game-rendered title frame from the same artwork.
The siblings at the doorway and the knotted handkerchief were generated for this game with
OpenAI image generation from written descriptions. Neither used an image reference. The skyline
is imagined. Check disclosure requirements for the intended distributor or festival before release.

The earlier camp cover and cropped icon remain recoverable from commit 0c89302. They relate to a
Margaret Bourke-White photograph at Purana Qila in Delhi. Permission was never confirmed, so
keep those older assets out of distribution builds.

## Family album (`cover/courtyard.webp` and `cover/veranda.webp`)
OpenAI image generation created both fictional illustrations from written descriptions.
The bicycle prints portray imagined family scenes. They are not archival photographs.

## Opening illustrations (`textures/story/` and `textures/rooftops/`)
OpenAI image generation produced these three original sheets from text prompts for this project.
The opening presents imagined scenes. None is an archival photograph or an eyewitness record.

- `broadcast.webp` pairs an empty radio studio with a village family packing a cart.
- `crossing.webp` pairs an offer of water at a carriage window with a convoy.
- `lahore.webp` supplies the rooftop panorama and the horizon around the playable world.
  The game draws the flock, drifting haze and dust in code.

The previous four scenes, including the table scene based on a press photograph, and the
previous layered rooftop picture were supplied with unclear provenance. Those files remain in
Git history at 0c89302. Use a fresh export folder to avoid including older images.

## People (`meshes/`, `textures/people/`)
Eleven figures made for this project by software. Nobody in them is a real person, and no face was
taken from a photograph.
- Bodies, face shapes, skeleton and the eye picture: MakeHuman base mesh and targets, released by the
  MakeHuman project under CC0 1.0 (`LICENSE.ASSETS.md` in github.com/makehumancommunity/makehuman).
- Clothes, shawls, turbans and hair were cut, draped and wound by scripts written for this project, in
  Blender. Skin, cotton, checks, sprigs and dots are generated pictures.
- What they wear follows seven photographs supplied by the project owner as references. The
  photographs themselves are not part of this repository.

## Handkerchief (`handkerchief/`)
Made for this project: cloth simulated and rendered in Blender, flat and with its corners tied.

## Courtyard, lane and streets (`textures/materials/`)
Made for this project by software: plaster, brick, earth, wood, clay, rope weave, checked cotton,
newsprint without readable words, and leaves. Their colours are matched to the rooftops picture; none of it was copied into them. The new panorama supplies the sky over the courtyard.

## Finer things (`textures/detail/`) and animals (`meshes/animals/`)
Made for this project by software, from nothing but numbers: cracks, grit, prints of feet, broom marks,
soot, chalk, tufts of grass, a pierced screen and block prints (`tools/make_detail_textures.py`), and
bullocks, a goat, a dog, hens and birds (`tools/make_animals.py`). No photograph, scan or finished model
went into them.

## Map (`textures/map/`)
Drawn for this project from public data, in the style of the same reference picture:
- Coasts, borders, provinces, rivers and lakes: Natural Earth, public domain (naturalearthdata.com).
- Hills and mountains: Terrain Tiles (Mapzen / Tilezen, hosted on AWS Open Data). Attribution asked for
  the sources that cover this region:
  - Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration
  - Global GMTED2010 and SRTM terrain data courtesy of the U.S. Geological Survey

The paper, washes, compass and brush are original to this project.

## Fonts (`fonts/`)
SIL Open Font License 1.1; the licence texts are next to the fonts.
- Source Sans 3 (`SourceSans3-OFL.txt`)
- Crimson Pro (`CrimsonPro-OFL.txt`)
- Noto Sans Gurmukhi and Noto Naskh Arabic, Google, distributed by Debian fonts-noto-core (`Noto-OFL.txt`)
- Archivo Narrow (`ArchivoNarrow-OFL.txt`)

## Sound
The 26 desktop effects in sounds/ are synthesized by scripts/audio/spot_sounds.gd. Verify them with godot --headless --script res://tools/prepare_effects.gd -- --check. Ambience is synthesized by scripts/audio/procedural_audio.gd.
