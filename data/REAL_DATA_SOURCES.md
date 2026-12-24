# Real-world data provenance and scope

## Included dataset

**Natural Earth low-resolution Admin-0 country boundaries** (distributed in the local GeoPandas/pyogrio Natural Earth test-data bundle) are included as `naturalearth_countries_reference.geojson`.

- Feature count in the included extract: **177** polygon features.
- CRS: **EPSG:4326 (WGS 84)**.
- Geometry types: Polygon and MultiPolygon.
- Attributes retained: country name, ISO alpha-3 code where available, continent, a historical Natural Earth population estimate, and an estimated GDP attribute.
- Purpose: world-scale reference overlay in QGIS and integration with a real geospatial dataset. The 177 features are also loaded into the core `administrative_unit` table and linked to `data_source` record 211 through `boundary_source_id`. The original Natural Earth geometries are real reference geometry; this packaged extract is a legacy low-resolution copy, not a newly retrieved current release.
- Limitation: this is a low-resolution legacy extract; it is not a complete current country register and is not suitable for municipal-scale boundary work. Five records in the source extract do not have a valid ISO alpha-3 code; these are stored as `UNK` placeholders, not assigned invented country codes.
- The included population estimate is historical/contextual and is not used as a current measurement or as an input to the SDG 11.3.1 sample values. The `spatial_resolution_m` field is NULL for source 211 because a 1:110m map scale is not a ground sampling distance.

Natural Earth provides a current Admin-0 country product and describes its boundary conventions on its official download page: https://www.naturalearthdata.com/downloads/110m-cultural-vectors/110m-admin-0-countries/ . The official portal currently describes 258 map units. The bundled 177-feature extract should therefore be treated as a reference sample, not as a complete contemporary geopolitical dataset.

## Optional current downloads

Run `python qgis/load_real_data_notes.py` on a computer with internet access to download:

1. Natural Earth Admin-0 GeoJSON from the official Natural Earth GitHub distribution.
2. World Bank `SP.URB.TOTL` urban-population observations (2015–2024) through the World Bank API.

The World Bank series is national-level urban population based on national statistical office definitions and UN World Urbanization Prospects. It is useful context, but it is not a city-level population series and must not be substituted for the urban-extent population data required by SDG 11.3.1.

## Synthetic project data (not real observations)

The following sample data are synthetic and exist only to test the database and query workflow:

- `global_admin_units_demo.geojson`: 210 rectangular test extents associated with named city anchors; these are not official city boundaries.
- `citizen_observations_demo.geojson`: 260 fabricated point reports.
- 2,050 synthetic test rows across the core tables (excluding the 177 real boundary features, one real Natural Earth source record and ten UN indicator catalogue definitions), including indicator measurements, illustrative source rows, stakeholder profiles and action budgets.
- All LCRPGR values in the sample database and charts based on them.
- 210 data-source catalogue rows, including provider labels, license labels and legal-basis notes; these are illustrative seed records and must be replaced with verified metadata for operational use. The additional Natural Earth source record is real provenance metadata.

## Requirements for an operational SDG 11.3.1 calculation

Use built-up area and population values for the same urban extent and matching initial/final years. Compute Land Consumption Rate (LCR) using proportional annual change and Population Growth Rate (PGR) using the logarithmic annual growth rate, matching the official UNSD SDG 11.3.1 metadata (April 2025):

`LCR = ((V_present - V_past) / V_past) * (1 / t)`

`PGR = LN(Pop_tn / Pop_t) / y`

`LCRPGR = LCR / PGR`

The included Natural Earth country boundaries and World Bank country-level urban population data alone do not meet these city-level input requirements. For a real operational calculation, use an appropriate urban boundary/extent and built-up area and population series (for example, validated GHSL or national statistical data).
