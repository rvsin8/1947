# Lahore · Evidence review · 28 December 2026

This pass revisits all 61 open entries at `2f53245`. It supplements the [story audit](1947-story-audit-2026-12-28.md). The [register](../data/historical_claims.json) retains the questions, evidence limits and paths into the game.

* **54 remain unverified.** A matching object from another place or a curfew on another day can support plausibility without establishing the whole claim.
* **Six describe original inventions.** Their historical plausibility remains open. In particular, the cut of a turban is an artistic decision. The former inference about what observers could deduce from it was unsupportable.
* **One is a conditional calculation.** For 13 August, the two authored solar elevations agree within 0.25° with NOAA’s fractional-year approximation. The train leaves ten minutes before the second lighting reference. This check assumes 31.55° N, 74.34° E, UTC+05:30 and an unobstructed horizon. The time-zone data cannot certify individual clocks or visibility.
* **No historical event gained a verified date** from a picture, a retrospective interview or a calculation in this pass. The count for the entire register is 54 sourced, 30 fictional and 54 unverified. All 138 retain review questions. Four records were added on 29 December with the new buildings, hour and people in Amritsar (one sourced at second hand, three fictional); they are outside this review.

Run `python3 tests/check_history.py` from the repository with IANA time-zone data installed. It checks the 61 decisions against the register and recalculates the light references. It reports the difference in the July scene. It cannot authenticate a source, judge a translation or verify how the lighting looks.

## Setting and opening light

| Register entry | Decision | Evidence and limit |
| --- | --- | --- |
| `map_outline` | UNVERIFIED | The relief is an orientation aid. Its water bodies and frontier marks have no dated survey match here. |
| `stage_rooftops` | UNVERIFIED | Glover’s municipal plans show upper floors and rooftop rooms. Exposed beam ends and the plaster treatment still need a period comparison. [Glover][] |
| `stage_courtyard` | UNVERIFIED | Qureshi’s historic courtyard examples include havelis. Scale and means matter when applying them to Kiran’s household. [Qureshi][] |
| `stage_radio` | UNVERIFIED | Hayat recalls a small radio in Lahore. Chopra recalls a set packed on 14 August. Neither establishes this cabinet, power supply or niche. [Hayat][] [Chopra][] |
| `stage_courtyard_objects` | UNVERIFIED | The individual furnishings have stronger evidence than the arrangement. [Das][] |
| `stage_smoke` | UNVERIFIED | Hayat remembers smoke around independence in August. June fires at Shah Almi also cannot date these plumes to 25 July. Treat the opening view as dramatized. [Hayat][] [Tariq][] |
| `stage_skyline` | FICTION | No specific monument was intended. The date of any buildings it might resemble remains an open visual question. |
| `story_opening_time` | UNVERIFIED | NOAA equations for 31.55° N, 74.34° E at UTC+05:30 give about 21° elevation at 17:45. The 36° key light is stylized. [NOAA][] [tz][] |

## Risk, movement and household decisions

| Register entry | Decision | Evidence and limit |
| --- | --- | --- |
| `story_gates_nailed` | UNVERIFIED | Tariq describes iron gates and barricades at Shah Almi in June. The three nails at the dyers’ gate on 17 August are invented. [Tariq][] |
| `story_road_by_day` | UNVERIFIED | Krishan recalled reaching the station around 18:00 on 13 August as curfew began. This does not establish opening hours for a particular road on later dates. [Ahmed][] |
| `story_waiting_at_carts` | UNVERIFIED | Chaudhry records a stop on the route to Lahore on the way into Pakistan. The length of the stop and Kiran’s eastbound gathering remain open. [Chaudhry][] [Bhatti][] |
| `story_march_nights` | UNVERIFIED | A contemporary press report describes curfew in Lahore. The lamp and barred door belong to the family’s story. [March][] |
| `story_shut_roads` | UNVERIFIED | Krishan recalls police turning people back under curfew during an earlier fire. The episode cannot establish a July military checkpoint near the railway. [Ahmed][] |
| `story_last_night` | UNVERIFIED | Hayat recalls smoke and Chopra a departure that day. The sources do not establish simultaneous road closures at dusk throughout Lahore. [Hayat][] [Chopra][] [Chattha][] |
| `story_no_current` | FICTION | No local outage record is assumed. Check power supply and battery operation separately. [Hayat][] |
| `story_first_light` | UNVERIFIED | The cart photograph establishes transport in Lahore. It does not establish a particular gathering at first light on 15 August. [Bhatti][] [Chaudhry][] |
| `story_july_weather` | UNVERIFIED | Rao places July within the rainy season. Waiting can mean a gap between showers. Hameed recalls summer mangoes in Model Town. Neither gives the weather on 25 July 1947. [Rao][] [Hameed][] |
| `story_corner_shop` | UNVERIFIED | Glover describes a raised shopfront platform and doors. The inventory, availability and hour of closing remain open. [Glover][] |
| `story_lampman` | UNVERIFIED | A railway hand lamp is evidence for equipment. Private ownership and the walk home are separate questions. |
| `story_dyers_lane` | UNVERIFIED | Scidmore’s 1902 account in Glover describes vats and cloth hung across a shopfront. It leaves vat material, indigo and a whole dyers’ street open. [Glover][] |
| `story_barred_gates` | UNVERIFIED | The iron gates documented at Shah Almi are a comparison for access control only. A liftable timber bar needs separate evidence. [Tariq][] |
| `story_knotted_corner` | UNVERIFIED | Kiran’s knots are a memory mechanic. No local period evidence here establishes a general practice of tying reminders alongside coins. |
| `story_morning_sun` | SOURCED | Calculated elevations at 07:00 and 08:50 are 12.4° and 35.7°. At the fictional 08:40 departure the estimate is 33.6°. [NOAA][] [tz][] |
| `story_packing` | UNVERIFIED | Chopra’s account of packing on 14 August cannot establish secrecy in other households four days earlier. [Chopra][] |
| `story_house_papers` | UNVERIFIED | Parliament discussed verification of urban property claims in 1954. It cannot establish that every family carried deeds or that letters were required at the crossing. [Claims][] |
| `story_turned_back` | UNVERIFIED | An evening curfew recollection on 13 August supports the risk of obstruction. The lampman and carter describe invented encounters. [Ahmed][] |
| `story_chickpeas` | UNVERIFIED | Evidence that people bought sweets locally does not answer the availability or cost of roasted chickpeas. [Das][] |
| `story_carts_for_people` | FICTION | The photograph documents bullock carts. Hiring terms and the particular offer to walkers remain speculative. [Bhatti][] |
| `people_carts` | UNVERIFIED | The Princeton catalogue identifies a refugee bullock cart in Lahore. The wheel and side construction need independent visual comparison. [Bhatti][] |

## Lanes, shops and buildings

| Register entry | Decision | Evidence and limit |
| --- | --- | --- |
| `detail_house_fronts` | UNVERIFIED | Glover’s historic elevations support projecting bays. The hardware, paint colours and combination on a single frontage remain open. [Glover][] |
| `detail_electric_wires` | UNVERIFIED | Radio ownership cannot establish a local mains connection. A dated streetscape would be needed for pole design. [Hayat][] |
| `detail_hand_pump` | UNVERIFIED | The locality of the remembered pump matters. A comparison outside Lahore cannot establish this well and pump together. |
| `detail_bicycle` | UNVERIFIED | Local riding is attested. The model of bicycle needs separate evidence. [Das][] |
| `detail_household` | UNVERIFIED | Das recalls brass utensils. The rest of this kitchen arrangement needs a comparable household. [Das][] |
| `detail_shop_goods` | UNVERIFIED | Das recalls sweets and Glover describes displays. Neither verifies all the containers and weights. [Das][] [Glover][] |
| `detail_dyed_cloth` | UNVERIFIED | Scidmore describes a printer beside a dyer. A visible colour cannot establish a natural dye or its use in 1947. [Glover][] |
| `detail_animals` | UNVERIFIED | Bullock transport is attested. No inference about the full set of breeds or bird species follows. [Bhatti][] |
| `detail_ash` | UNVERIFIED | Smoke seen over roofs is distinct from ash falling in an unburnt street at a known hour. [Hayat][] |
| `old_city_storeys` | UNVERIFIED | Glover reproduces earlier house plans with rooftop rooms. They provide no 1947 distribution of storey heights. [Glover][] |
| `old_city_bays` | UNVERIFIED | Earlier architectural evidence supports projections. The palette, finials and roof profiles need separate checks. [Glover][] |
| `old_city_shops` | UNVERIFIED | Glover describes shops with pivoting doors. The loose boards here are one possible fictional detail. [Glover][] |
| `old_city_grilles` | UNVERIFIED | Surviving grilles cannot date a specific pattern to the year of the story. |
| `old_city_brick` | UNVERIFIED | Qureshi reports variation even within a building. Treat these dimensions as an art choice, never as a citywide standard. [Qureshi][] |
| `old_city_paving` | UNVERIFIED | Glover’s 1892 drainage plan for Kucha Sar Basta and Qureshi’s account of brick paving do not establish the paving bond beside this drain. [Glover][] [Qureshi][] |
| `old_city_painted_niches` | UNVERIFIED | Painted shopfronts are a weak comparison for floral decoration inside a street niche. |
| `old_city_room_over_gate` | FICTION | The gatehouse belongs to this invented street. Its prevalence is still unknown. |
| `old_city_awnings` | UNVERIFIED | Glover describes cloth lowered from a wooden awning. Stripes, sailcloth and the span across the street remain artistic choices. [Glover][] |

## Props and dress

| Register entry | Decision | Evidence and limit |
| --- | --- | --- |
| `prop_hand_fan` | UNVERIFIED | The later museum examples offer comparisons for construction only. Production date and household use need earlier evidence. |
| `prop_low_stool` | UNVERIFIED | Later stools with synthetic webbing cannot identify the fibres used by a Lahore household in 1947. |
| `prop_school_bag` | UNVERIFIED | A remembered school board establishes neither the form of the bag nor its printed fabric. [Das][] |
| `prop_tiffin` | UNVERIFIED | Syracuse holds a three-container brass carrier from Jagadhri. Its broad twentieth-century dating cannot establish Lahore ownership before Partition. [Syracuse][] |
| `prop_fire_buckets` | UNVERIFIED | Practice on a different railway cannot establish the location, contents or lettering of these buckets. |
| `prop_handbell` | UNVERIFIED | The Kasur example cannot establish portability or how staff announced trains at Lahore. |
| `prop_lamp_rack` | UNVERIFIED | The inventory of railway artefacts cannot locate a rack on this platform in August 1947. |
| `prop_parcel_crate` | UNVERIFIED | The caption identifies boxes of government papers at Lahore station on 10 August. Cord, markings and the packing of ordinary parcels are separate questions. [Station][] |
| `prop_tail_lamp` | UNVERIFIED | A hand lamp cannot verify a tail lamp or a rule for signalling train completeness. |
| `prop_water_bucket` | FICTION | The prop makes no historical claim. The asset manifest separately leaves its physical design unverified. |
| `cast_cotton` | UNVERIFIED | A district account from another generation cannot determine this family’s summer dress. |
| `cast_prints` | UNVERIFIED | Earlier fabric samples establish techniques. They cannot identify the manufacture of these particular garments. |
| `cast_khes` | UNVERIFIED | Das recalls a cotton khes in the context of bedding. That is weak evidence for wearing one at an August dawn. [Das][] |
| `cast_pagri` | FICTION | How a character reads a garment can differ from the artist’s intention. Do not generalize about what could be inferred or the danger of being identified. |

## Sources added or revisited

The register distinguishes recollections, contemporary reports, later studies and collections. Earlier comparisons and the original design references are preserved in the register.

* [Ahmed][] · Ishtiaq Ahmed, Forced Migration and Ethnic Cleansing in Lahore, Yuvraj Krishan interview, pp. 48–51
* [Tariq][] · Adnan Tariq, JRSP 58 (2), 2021, Shah Almi
* [Chattha][] · Ilyas Chattha, Countdown to Chaos, 12–13 August
* [March][] · Chronicle (Levin), More Riots in Lahore, p. 5, 6 March 1947
* [Hayat][] · Aslam Hayat, Express Tribune, 1 February 2011
* [Chopra][] · Satish Chopra, Dawn, 13 August 2017
* [Bhatti][] · Princeton University Library, Refugees travelling by bullock cart in Lahore, item 120
* [Chaudhry][] · F. E. Chaudhry, Citizens Archive of Pakistan, Refugees en route to Pakistan
* [Claims][] · Lok Sabha, 23 February 1954, Displaced Persons (Claims)
* [Glover][] · William J. Glover, Making Lahore Modern, ch. 4
* [Qureshi][] · Rabia Ahmed Qureshi, The Traditional Courtyard House of Lahore, Building Materials and Construction Techniques
* [Das][] · Mahen Das, My memories, Lahore 1937–1945
* [Rao][] · P. R. Krishna Rao, The Climate of Lahore, 1942
* [Hameed][] · A. Hameed, Hindus, Sikhs and Muslims in pre-1947 Lahore
* [Syracuse][] · Syracuse University Art Museum, 1967.409
* [Station][] · The Friday Times, Lahore Railway Station (1947), photograph caption
* [NOAA][] · NOAA, General Solar Position Calculations
* [tz][] · IANA time zone database, Asia/Karachi

[Ahmed]: https://sacw.info/partition/june2004IshtiaqAhmed.pdf#page=51
[Tariq]: https://pu.edu.pk/images/journal/history/PDF-FILES/9_58_2_21.pdf#page=2
[Chattha]: https://pu.edu.pk/images/journal/HistoryPStudies/PDF-FILES/8-v29_2_16.pdf#page=9
[March]: https://paperspast.natlib.govt.nz/newspapers/CHRONL19470306.2.22
[Hayat]: https://tribune.com.pk/article/4161/1947-a-teenager%E2%80%99s-memories-of-independence
[Chopra]: https://www.dawn.com/news/1351334
[Bhatti]: https://digital-collections.princeton.edu/i/120-%7C-refugees-travelling-bullock/item/74bfe7f8-426a-4290-895c-2ab658a04837
[Chaudhry]: https://artsandculture.google.com/asset/1947-partition-refugees-en-route-to-pakistan/awG12fS0Inp2bA
[Claims]: https://eparlib.sansad.in/bitstream/123456789/893853/1/01_VI_23-02-1954_p40_p77_PII.pdf#page=1
[Glover]: https://apnaorg.com/books/english/making-lahore-modern/making-lahore-modern.pdf#page=155
[Qureshi]: https://files01.core.ac.uk/download/pdf/33355221.pdf#page=57
[Das]: https://www.indiaofthepast.org/mahen-das/life-back-then/my-memories-lahore-1937-1945
[Rao]: https://pu.edu.pk/images/journal/geography/pdf/Punjab%20Geographical%20Review%201942%20Vol.%20I%20No.%201%262.pdf#page=5
[Hameed]: https://www.indiaofthepast.org/sites/indiaofthepast.org/files/pdf/ahameed/hindussikhsmuslims.pdf#page=1
[Syracuse]: https://onlinecollections.syr.edu/objects/9487/tiffin-carrier-with-three-containers
[Station]: https://www.thefridaytimes.com/15-Aug-2014/lahore-railway-station-1947
[NOAA]: https://www.gml.noaa.gov/grad/solcalc/solareqns.PDF
[tz]: https://data.iana.org/time-zones/tzdb/asia
