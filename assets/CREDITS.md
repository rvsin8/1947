# Punjab, 1947 · The Crossing

## Works in this build

The story follows a fictional family. People, private conversations, routes,
timetable, signal, message board, documents, neighbourhoods and chronology of
the household are authored for the game. No oral history or broadcast is
presented in a witness's own voice. The project owner retains responsibility
for the rights and permissions associated with the underlying work.

The active cover, `assets/cover/knot.png`, is a new AI-generated illustration
of a tied handkerchief, created for this revision with OpenAI image generation.
The knot icon is a separate vector drawing. Codex assisted with implementation,
writing, translation drafts, art, sound synthesis, documentation and testing.
The player sees live scenes built in Godot and a schematic painted map.

The older photographic cover, the painted story stills and the layered rooftop
reference remain only in the pre-existing source branch pending permissions. They are
excluded from this build and reconciliation tree. The sky uses a shader.

## Human figures

The inherited production notes identify the base bodies, facial targets and
eyes as MakeHuman assets under CC0 1.0. The MakeHuman project publishes its
[asset licence](https://github.com/makehumancommunity/makehuman/blob/master/LICENSE.ASSETS.md).
The figures are fictional. The production notes describe script-built clothing,
shawls, turbans and hair, with generated skin and textile materials. Seven
owner-supplied photographs informed clothing. The actual photographs are
absent from this project. Their provenance and the exact ancestry of each
mesh still need owner confirmation. The first four meshes with working arms are
derived from the existing project meshes at `bd54807578cc6ae6432385486b4eb76fe51f65db`.
The scripts `tools/reader_sleeves.py`, `tools/child_sleeves.py` and
`tools/printer_sleeves.py` assign weights in the vertex colour channels.
Rebuilding those weights from that revision reproduced the versions of
`reader`, `girl_up`, `mother` and `aunt` in `7204fe8` byte for byte. This verifies the edit and leaves the underlying
source permissions open for the owner to review.

The seated sister can also offer her hand. From revision `7204fe8`,
`tools/seated_sleeve.py` assigns weights in the spare blue and alpha channels
of `assets/meshes/girl.glb` and corrects a few vertices on the skinned tunic
in `assets/cast/sister_sat.glb`. The same approach in `tools/father_sleeves.py`
separates Father’s crossed arms on the lighter model. Run those two scripts
in the project root before `tools/close_palms.py`. The last step adds skin
triangles at openings exposed when the three figures unfold their arms.
It retains all original vertices, normals, texture coordinates and faces.
Kiran’s hand and sleeve are built in the game from the same materials as
the hand that holds the tumbler.

All the people who are now seen in the game (`assets/cast`: 21 with a name, and the travellers put together from them) were made anew by Claude (Anthropic) from MakeHuman's CC0 bodies,
face shapes and skeleton. No photograph, scan or likeness was used, the owner's photographs included. Every file that was
read or made is listed with its SHA-256 in `docs/cast/PROVENANCE.md`. The older figures still measure eye heights, colliders and steps, and are
no longer drawn.

## The old city, the small things and the light

The brick, lime and timber houses (`scripts/world/old_city`, `shaders/old_city`), thirteen props (`assets/meshes/props`,
with a record for each in `manifest.json`) and the light in the lanes (`assets/light`) were written, modelled or reckoned
for this game by Claude at the owner's request, and so were the square, the gatehouse and the lane in Amritsar
(`scripts/world/old_city/katra.gd`). No downloaded, scanned or generated meshes and no photographs are in them.
The light was computed from the game's own geometry by `tools/light`. The reading behind the houses is in
`docs/map-dec28/REFERENCES.md`; nothing was copied from a picture.

## Other artwork

The knotted handkerchief was simulated in Blender. The original project
documents procedurally made plaster, brick, earth, wood, weave, clay,
newsprint, foliage, footprints and block prints. The project includes the
animal and detail-texture source tools. Buildings, vehicles, the well, crop
movement, water, furniture, shop objects and the quilt corner use game code.
The two bird designs in `assets/prints/birds.svg` are original to this story.
They appear on the blocks, on the bench and in Kiran’s handkerchief. The
working hands use vertex weights from `tools/printer_sleeves.py`.

The original map credits identify [Natural Earth](https://www.naturalearthdata.com/)
for public-domain coastlines, borders, rivers and lakes. The terrain source was
Mapzen / Tilezen Terrain Tiles on AWS Open Data. Credits include NOAA for
global ETOPO1 and the US Geological Survey for global GMTED2010 and SRTM.
The animated water follows [Natural Earth 1:10m river centre lines](https://github.com/nvkelso/natural-earth-vector/blob/master/geojson/ne_10m_rivers_lake_centerlines.geojson)
processed with `tools/river_courses.py`. The Jhelum, Chenab, Ravi, Beas and
Sutlej give the region its name. The paper, ochre stain, compass and brush
were made for the project. The stain has no territorial meaning. The red
marks are imagined. [Gazetteer Atlas plates 32 and 59](https://dsal.uchicago.edu/reference/gaz_atlas_1909/)
provided an earlier comparison. River bends, terrain and the wide view are
approximate and incorporate modern data.

## Text and sound

Source Sans 3, Crimson Pro, Archivo Narrow, Noto Sans Gurmukhi and Noto Naskh
Arabic are distributed with their SIL Open Font License 1.1 notices.
The Punjabi text is a draft for review by native readers of both scripts.

Engine noise, footsteps, household sounds, bells, ambience and nonlexical
vocal sound are synthesized by the project. Words are conveyed through
captions. There are no licensed songs, archival recordings or impersonations.

## Engine

Made with [Godot Engine](https://godotengine.org/license/), version 4.8.
See the accompanying Godot licence and third-party copyright notices.
