# GeoSDG-Local
**Prepared by:** Sude Sevinç  
**Student ID:** 2220674059  
**Course:** GMT 352 - Geographical Information Systems  


**Global Geospatial SDG Monitoring and Decision-Support Database**  
GMT 352 — Geographical Information Systems

## Project purpose

GeoSDG-Local is a globally reusable PostgreSQL/PostGIS data model for monitoring locally relevant Sustainable Development Goal (SDG) indicators and linking validated results to governance actions. Its primary worked example is **UN SDG Indicator 11.3.1: Ratio of land consumption rate to population growth rate (LCRPGR)**. The model is designed to accept different countries, administrative levels, indicators, spatial resolutions, data providers, and local extensions.

The database architecture is global; the included city records are a synthetic test dataset, not a set of official city boundaries or observed SDG values.

## Repository structure

- `sql/01_schema.sql` — PostgreSQL/PostGIS schema (7 core tables, constraints, spatial indexes, and source-linked country boundaries).
- `sql/02_seed_data.sql` — sample seed rows (2,238 total across seven core tables; at least 200 in every core table).
- `sql/03_queries.sql` — seven analytical and spatial SQL queries plus two QGIS views.
- `sql/04_quality_checks.sql` — database-side count, uniqueness, geometry, and containment checks.
- `scripts/validate_package.py` — portable static validation of seed counts, keys, GeoJSON, geometry and source links.
- `data/global_admin_units_demo.geojson` — 210 synthetic city test extents (not official city boundaries).
- `data/citizen_observations_demo.geojson` — 260 synthetic citizen-observation points.
- `data/naturalearth_countries_reference.geojson` — real Natural Earth low-resolution country-boundary reference layer (177 features in the included extract).
- `data/REAL_DATA_SOURCES.md` — data provenance, limitations, and instructions for operational datasets.
- `diagrams/` — ER/UML diagrams and supporting charts/maps.
- `qgis/QGIS_GUIDE.md` — QGIS setup and layer styling guide.
- `qgis/load_real_data_notes.py` — optional online download helper for Natural Earth and World Bank datasets.
- `docs/GeoSDG_Local_Final_Report.pdf` — ten-page project report.
- `docs/FINAL_CHECKLIST.md` — remaining tasks before academic submission.
- `docs/GITHUB_UPLOAD_GUIDE.md` — instructions for creating and pushing the repository.

## Core database record counts

| Core table | Seed rows |
|---|---:|
| `administrative_unit` | 387 (210 synthetic city units + 177 Natural Earth country units) |
| `sdg_indicator` | 210 (10 UN catalog entries + 200 local extension templates) |
| `data_source` | 211 (210 illustrative records + 1 Natural Earth source record; its metre-resolution field is NULL because map scale is not ground resolution) |
| `stakeholder` | 220 |
| `observation_measurement` | 735 |
| `citizen_observation` | 260 |
| `decision_action` | 215 |
| **Total** | **2,238** |

The 177 Natural Earth records are integrated into the existing `administrative_unit` core table. They are not a separate sub-200 table. The data-source catalogue contains a source record for this layer.

## Important data distinction

**Real data included:** 177 generalized Natural Earth country-boundary geometries are loaded into `administrative_unit` with `boundary_source_id = 211`; the same layer is also available as GeoJSON for QGIS.  
**Synthetic data:** 210 city test polygons, citizen reports, indicator measurements, stakeholder profiles, 210 illustrative data-source rows, 200 local indicator templates, and intervention budgets. Ten additional indicator rows are UN catalog definitions.

The included Natural Earth layer is generalized and contains 177 Admin-0 map-unit features. The five source features without a valid ISO alpha-3 code use `UNK` as a database placeholder, not as an official country code. It is not a complete current list of all country map units and is not suitable for municipal-scale measurements. See `data/REAL_DATA_SOURCES.md`.

## SDG 11.3.1 calculation

For comparable initial and final years:

- `LCR = ((V_present - V_past) / V_past) * (1 / t)`
- `PGR = LN(Pop_tn / Pop_t) / y`
- `LCRPGR = LCR / PGR`

*(Updated to match the official UNSD SDG 11.3.1 metadata, April 2025: LCR uses proportional change rather than a logarithm.)*

The value 1.0 is the reference point in the UN-Habitat metadata. A value above 1 indicates land consumption is growing faster than population; interpretation still requires context. The `>1.5` alert used in the demo query is a configurable project rule, not an official UN threshold.

## Quick start (PostgreSQL 14+ / PostGIS 3+)

Use a new empty database. **The schema script drops and recreates the project tables. Do not run it against a database containing data you need.**

```bash
createdb geosdg_local
psql -d geosdg_local -f sql/01_schema.sql
psql -d geosdg_local -f sql/02_seed_data.sql
psql -d geosdg_local -f sql/03_queries.sql
psql -d geosdg_local -f sql/04_quality_checks.sql
psql -d geosdg_local -f sql/05_qgis_views.sql
```

The SQL files were statically checked for seed counts, unique keys, foreign-key references, field lengths, and sample spatial containment in the available environment. A live PostgreSQL/PostGIS server was not available here, so the SQL has **not** been claimed as executed against a running database. Run the commands above to perform the database-side verification.

## Submission status

The project package and ten-page report are prepared and published at https://github.com/sudesevinc/GeoSDG-Local . Optional user-side verification steps (live PostgreSQL/PostGIS execution, saving a native QGIS `.qgz` file, and institutional Scopus EID lookup) are listed in `docs/FINAL_CHECKLIST.md`.

## Validation

Run `python scripts/validate_package.py` from any folder to repeat the static package checks. This does not replace executing the SQL files on a live PostgreSQL/PostGIS server.

## Article used

Tarek, M., Roche, S., & Berthold, E. (2026). *Using Geospatial Data to Monitor and Evaluate Local SDG Implementation: A Systematic Review*. Sustainability, 18(16), 8139. https://doi.org/10.3390/su18168139

The journal is listed by its publisher among Scopus-indexed sources. Confirm the individual article record through institutional Scopus access before quoting an article-level Scopus EID; no EID is asserted in this package.

## QGIS Views
Run `sql/05_qgis_views.sql` **after** `01_schema.sql` through `04_quality_checks.sql` to create `v_admin_lcrpgr_2025` (filtered strictly to 2025 SDG 11.3.1 observations at `<= 38 m`). `sql/03_queries.sql` also defines `qgis_lcrpgr_2025_fine`.
