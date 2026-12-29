# Kiran’s courtyard

## Historical review, 29 December 2026

[Evidence.csv](Evidence.csv) is a companion to the [project ledger](../../data/historical_claims.json). The first 142 rows follow the ledger’s IDs in order. Read each alongside the full claim, its date and the open question there. The final 14 rows describe this pass’s original staging. References in the retained earlier notes resolve in the [28 December evidence review](../1947-historical-evidence-2026-12-28.md). The new source column names references used to inform this pass and its independent follow-up. A blank cell leaves the earlier question in place.

| Original designation | Second reading |
| --- | --- |
| 55 sourced | 48 have support within the stated limits. Five have only partial support. Two were checked by calculation. |
| 54 unverified | 22 have some relevant contextual evidence. One has a partial calculation. 31 remain open. All 54 still need their original qualifications. |
| 33 fictional | Families, outcomes, timing and dialogue belong to this story. |
| 14 additions | Treat the performances, sounds, lighting, architecture and landscape details as interpretations. |

An archive catalogue can establish a subject and a date. A memoir can tell us how one person remembers a home. Neither establishes what everyone wore, how people travelled on a particular night or who could have saved whom. The nineteenth-century district gazetteers are colonial accounts. Their categories, assumptions about households and descriptions of living conditions need particular care. OCR is fallible. Check the page images before quoting.

## Decisions that affect the picture

- The Gazetteer of the Lahore District, 1893–94, describes cramped urban housing and few front courtyards. The generous playing space is an imagined internal court. The city descriptions in Walker and Latif support projecting carved woodwork and coloured awnings, with no record of the specific houses shown here.
- The same gazetteer discusses handwoven cloth, madder and embroidering. Impart’s entry on phulkari describes a commonly red ground and the use of coloured thread. The hanging by the western wall now has a madder-red ground. Its folds, unfinished threads and relationship to the sisters’ tray are original. No museum picture or pattern was traced.
- Princeton University Library catalogues Muhammad Bakhsh Bhatti’s item 120 as refugees travelling by bullock cart in Lahore in 1947. The game’s dawn departure, route and wait remain fictional. The photograph is outside the game.
- Assuming 31.55° N, 74.34° E and UTC+05:30, the NOAA fractional-year approximation gives an elevation of about 21.4° at 17:45 on 25 July. The 36° key light keeps faces readable. The 13 August estimates are 12.4° at 07:00 and 35.7° at 08:50. Light, clouds and compressed travel time should never be used to reconstruct that day’s weather.
- The child learns a family signal. The two moving silhouettes reflect her attention. Neither is an archival account. Present the missed train and every outcome as one possible story. The player cannot explain the fates of real displaced families through a successful or unsuccessful decision.

## Before exhibition

Invite readers with family or community connections on both sides of the border to review the ending, language and framing. Seek independent historical review of the dates, street geography, rail operations and cultural details. Ask fluent readers to compare the English, Gurmukhi and Shahmukhi in play, including at phone size. Engage readers on agreed terms and with permission. Do not use private testimony or identify anyone as a contributor without consent.

Keep [the project credits](../../assets/CREDITS.md) and [the character provenance record](../cast/PROVENANCE.md) with the production record. Code, generated sounds, fonts, original illustrations, models and geographical inputs have distinct attribution and review needs. Citing a source here grants no permission to reuse an image, recording or passage from it.

## Independent release-gate follow-up, 29 December

This bounded desk audit rechecked the date distinctions in the current intro, story notes and final words; it was not an independent human historical or language review.

- The [Indian Independence Act, section 1](https://www.legislation.gov.uk/ukpga/Geo6/10-11/30/section/1/enacted) fixes the appointed day at 15 August. [Section 4](https://www.legislation.gov.uk/ukpga/Geo6/10-11/30/section/4/enacted?view=plain) allows a boundary award before or after that day. Neither establishes the time an individual heard news.
- [The 3 June Commons announcement](https://api.parliament.uk/historic-hansard/commons/1947/jun/03/india-transfer-of-power), paragraphs on the separated legislative assemblies, establishes the procedure. [The Punjab Parliamentarians, printed p. 102 (PDF p. 148)](https://www.pap.gov.pk/uploads/downloads/punjab_parlimentarian.pdf#page=148) confirms the 23 June sectional meetings and decision to divide Punjab, citing the original proceedings. The raw proceedings and vote totals were not inspected in this follow-up.
- The [Gazette of India Extraordinary, 17 August 1947, notification on p. 1059](https://egazette.gov.in/WriteReadData/1947/E-2372-1947-0000-110389.pdf#page=1) publishes the reports; [p. 1068](https://egazette.gov.in/WriteReadData/1947/E-2372-1947-0000-110389.pdf#page=10) bears Radcliffe’s 12 August report date and the start of the schedule. The official indexed page excerpts were readable but the full scanned Gazette was not retrievable here. The [Partition Museum Punjab account](https://www.partitionmuseum.org/partition-of-india/punjab) independently corroborates the 17 August public date. No assertion about an individual's knowledge of the line or a real train timetable is warranted.
- [Impart’s textile entry](https://imp-art.org/articles/phulkari/) and [Philadelphia Museum textile descriptions](https://press.philamuseum.org/phulkari-the-embroidered-textiles-of-punjab-from-the-jill-and-sheldon-bonovitz-collection/) support stitched motifs and cotton grounds with silk thread; this does not authenticate the fictional hanging, and no museum image was used here. The Princeton item title corroborates bullock-cart transport in Lahore, but its individual catalogue page could not be opened in this follow-up. The exact date, place, wait and route of the game's cart gathering remain unverified.

The companion register matches all 142 claim IDs, designations and project paths: the 138 of this review, and four that came with the rebuilt Amritsar and the new faces (`katra_wood_fronts`, `katra_square`, `katra_hour`, `cast_company`). Those four were entered by Claude, who made that work, and have had no second reader. It adds 14 explicitly original staging records. The check exposed a missing path for the doll grip and a missing linked solar table; both are corrected. [Solar.csv](Solar.csv) records the four calculated geometric elevations and the applicable art settings. The 25 July discrepancy is retained rather than hidden. At the fictional 08:40 departure no separate authored elevation is specified. These are conditional estimates for Lahore at 31.55 N, 74.34 E, civil offset +05:30; not observations, weather, a real timetable, or a verification of a railway clock.

Run `python3 tests/check_lantern.py` on a complete checkout to validate the ledger alignment, staging paths, source-reference labels, count/qualification preservation, solar table and deliberate corruption cases. These structural tests do not authenticate every source or grant exhibition clearance.
