# Credits for files in `assets/`

## Cover and icon (`cover/`): licence needed before release
Supplied by the project owner as a finished picture. It is a painted colour version of a black-and-white
photograph by Margaret Bourke-White of the refugee camp at the Purana Qila, Delhi, which LIFE printed in
November 1947. An archive entry for the photograph reads "© Time Inc.". Nobody has confirmed permission
to use it. The game shows the whole picture unaltered; the icon is a plain crop. Both files stand alone
in this folder so that they are easy to replace.

## Painted scenes (`textures/story/`): origin and licence needed before release
Four scenes supplied by the project owner in two finished pictures: the June 3 meeting, the road in
Punjab, the train and the foot convoy. Who made them, and under what licence, is **not recorded here**.
The June 3 scene closely follows a press photograph that archives credit to Keystone, whose rights holders
license it. The captions, plates and key hints drawn into the pictures were taken out and are now shown by
the game. What they had covered (ground, table, wheels, a few feet and hands) was recovered from the
pictures or filled in by software; no face was changed. The maps next to each picture (nearness, leaves,
sky, smoke) were made for this project.

## Rooftops picture (`textures/rooftops/`)
Made from one reference picture supplied by the project owner, which also sets the look of the map and
the courtyard. The picture was enlarged and split into five depth layers and three small figures; what
each layer hides was filled in by software. Where the picture came from and its licence are **not
recorded here**: the project owner needs to confirm both.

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
newsprint without readable words, and leaves. Their colours are matched to the rooftops picture; none of it was copied into them. The sky over
the courtyard is the far layer of that picture.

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
- Archivo Narrow (`ArchivoNarrow-OFL.txt`)

## Sound
There are no sound files. Everything heard is generated while the game runs, by
`scripts/audio/procedural_audio.gd` and `scripts/audio/spot_sounds.gd`.
