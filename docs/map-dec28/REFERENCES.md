# What the old city is modelled on, and how sure we are

Read on 27 and 28 December 2026 by the map agent. Every page below was read by a program, some only as an
excerpt or through a summary; none has been checked by a person, and no photograph was copied. Nothing here
should be shown to players as established until a historian of Lahore has been through it.

How sure: **A** the source describes this for Lahore's old city; **B** it describes it for Punjab, for
another date, or at second hand; **C** inference, or a choice made for the game.

## Sources

| | Source | How it was read | Worth |
|---|---|---|---|
| L | Syad Muhammad Latif, *Lahore*, 1892, p. 272. [Archive](https://archive.org/details/McGillLibrary-isl_lahore_DS486L3L31892-22490/page/n415/mode/1up) | found by Codex, in `data/historical_claims.json` on `main` (`lahore_street_fronts`); not opened by me | period, first hand; Latif says newer buildings already differed |
| W | G. C. Walker, *Gazetteer of the Lahore District, 1893–94*, pp. 62–63. [Archive](https://archive.org/details/in.gov.ignca.30664/page/n82/mode/2up) | found by Codex (`lahore_roof_sleep`); not opened by me | period, colonial; the author notes the limits of what he knew |
| G | A thesis on colonial railway buildings that quotes the Lahore gazetteer on narrow, winding streets and burnt-brick houses of three or four storeys. [Scribd](https://www.scribd.com/document/439004798/Architectural-Analysis-of-British-Colonial-Railway-Buildings-of-Colonial-Lahore) | excerpt only. I looked for the passage in the 1883–84 scan and did not find it in the parts I could open | second hand |
| T | "Typology of traditional houses in Lohari Mandi Bazar", *Research Mosaic* 5(3). [PDF](https://www.researchmosaic.com/index.php/rm/article/download/134/65) | through a summary, with its figure numbers | recent survey of standing Sikh- and British-period houses |
| K | Aga Khan Development Network on the Walled City. [Page](https://www.akdn.org/project/walled-city-lahore-preserving-heritage-and-catalysing-renewal) | excerpt | the conservators themselves; general |
| M | W. J. Glover, *Making Lahore Modern*, 2008, pp. 16, 39. [Copy](https://apnaorg.com/books/english/making-lahore-modern/making-lahore-modern.pdf) | two parts, through a summary | scholarly; cites Kipling, 1885, and a property deed |
| S | Lahore station: [UBC](https://blogs.ubc.ca/buildingempire/?p=734), quoting Latif; [Gulf News, 2018](https://www.pressreader.com/uae/gulf-news/20180331/282007557948032) | excerpts | good on the fort-like design |
| N | Nanakshahi and Lakhori brick: [SikhiWiki](https://www.sikhiwiki.org/index.php/Nanak_shahi_Bricks), [Wikipedia](https://en.wikipedia.org/wiki/Lakhori_bricks) | pages | weak; the two disagree about names, and one gives no size |
| F | Lime plaster with painted decoration on a small-brick wall in Punjab. [Google Arts & Culture](https://artsandculture.google.com/asset/XAEiI53isbMh9w) | caption | one example, not in Lahore |
| Z | *Gazetteer of the Amritsar District, 1892–93*, p. 148, already `detail_kucha` on `main` | from the project's own record | Amritsar, fifty years early |

## The ledger

| What is built | Where | Source | Sure | What is not known |
|---|---|---|---|---|
| Brick houses of two to three storeys over a narrow lane, flat walled roofs, a small room on top | all lots in `old_city.gd` | L, W, G, K, T | **A** | how tall this particular kind of lane was in 1947. T found four storeys; ours stop at three, and west of the yard at 5.8 m, for the sun's sake |
| Shops at street level with homes above | bazaar | L, T | **A** | that a family would let shops in the back of its own rooms |
| Projecting timber bays with shutters, pierced work and arches; left bare or painted blue or green | `jharokha()`, `bukharcha()` | L, K, T | **A** for the form, **B** for the colours | the oxblood ones are ours, to keep the houses apart |
| Half domes with ribs over the small bays, on turned bases | `jharokha()` | T (segmental domes, brackets) | **B** | the bud below, and the brass finial |
| Barred windows, slatted shutters | `window()` | M (Kipling, 1885), K | **A** | the pattern of slats |
| Fanlights over windows | `fanlight()` | T, one house | **B** | coloured glass in them is ours |
| Painted fronts, washes over lime | `fabric.gd` | L, T (whitewash) | **A** that there was colour, **C** for each colour | which washes ordinary people used in the 1940s |
| Clay grilles in the parapets | `parapet()` | T, two houses | **A** | the pattern, which is the project's own `jali.webp` |
| Awnings over shops, sailcloth over the street | `awning()`, `over_street()` | L (ornamented awnings) | **B** | stripes, colours, and cloth from side to side |
| Thin bricks, 152 x 102 x 32 mm with 12 mm of lime, in the older walls | `lahori_wall.gdshader` | N | **B** | larger bricks had replaced them for new work long before 1947; many of these fronts would have both |
| Cornices of bricks laid cornerwise, copings of brick on edge, flat brick arches | `cornice()`, `coping()`, `relieving_arch()` | T (mouldings, cut brick) in general | **B** | these exact courses |
| Lanes paved with brick on edge, with an open drain | `brick_lane.gdshader` | Z | **B** | Lahore itself; G and M speak of foul and muddy lanes, so earth lies over much of ours |
| Painted vases in lime niches | `painted_vase()` | F | **C** | subject, colours, and whether a men's shelter would have them. Whoever knows naqqashi should redraw them |
| A room built over the dyers' gate | `_bazaar_north()` | none | **C** | plausible for a closed quarter, unsourced |
| Iron balconies | `balcony()` | none | **C** | |
| Plank shutters lifted out of grooves | `planks()` | none | **C** | the project's claim about a shutter at the corner shop is unverified too |
| Red band along the foot of the yard's walls | `lahori_home` | none | **C** | |
| The station as a brick fort with two towers, battlements and clocks | already on `main`; only its brick is new | S | **A** | it is a small invention after the real one, not a survey |
| Empty chairs, children's shirts on a line, a merchant's bolts | `_kept()` | none | **C** | fiction |

## Against the sources, on purpose

- **The family's yard is large.** G says very few houses had even a courtyard in front. Main's 9 m yard
  is where the story lives, so it stays.
- **The lane is 3 m wide**, and the houses across from the yard are lower than T's. Both keep main's collision and
  its light.
- **Round beam ends are gone** from the street fronts. Main's own note (`stage_rooftops`) says they follow a
  picture, not a place, and that Lahore had many taller brick houses.

## Left out

- **Writing.** The board over the corner shop is painted with flowers. Any word on a shop would have to be in the
  right script for its owner and read by somebody who reads it.
- **Signs of anybody's faith on a house.** Nothing on a wall tells the player who lives there.
- Any named house, haveli, gate or mosque. Concrete, tin sheets, water tanks, plastic, neon.

`claims.json` beside this file has these as records in the shape of `data/historical_claims.json`, for whoever
keeps that file.
