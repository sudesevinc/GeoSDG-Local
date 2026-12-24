# QGIS Connection & Styling Guide (GeoSDG-Local)

## 1. SQL Execution Order (PostgreSQL / PostGIS)
Run the scripts strictly in this order before opening QGIS:
1. `sql/01_schema.sql` — Creates PostGIS tables (including `admin_level = 'Country / Admin-0'`), constraints, and GIST indexes.
2. `sql/02_seed_data.sql` — Loads 2,238 core rows (210 demo cities + 177 real Natural Earth Admin-0 countries).
3. `sql/03_queries.sql` — Runs the 7 analytical/spatial queries (also provides `qgis_lcrpgr_2025_fine`).
4. `sql/04_quality_checks.sql` — Runs database-side FK, UNIQUE, geometry, and row-count checks.
5. `sql/05_qgis_views.sql` — Creates the pre-filtered **`v_admin_lcrpgr_2025`** view for QGIS symbology.

## 2. Connecting QGIS to PostGIS
- Open QGIS -> **Browser** -> **PostGIS** -> **New Connection** (`localhost:5432`, DB: `geosdg_local`).
- Add **`v_admin_lcrpgr_2025`** (polygons with `lcrpgr_2025_fine`, `uncertainty_pct`, `validation_status`, `admin_level`) and **`citizen_observation`** (`Point`, `EPSG:4326`).
- Filter `admin_level = 'Country / Admin-0'` for global background context or `admin_level <> 'Country / Admin-0'` for city demo layers.

## 3. Recommended Symbology
- `v_admin_lcrpgr_2025`: Graduated color ramp on `lcrpgr_2025_fine` (`<= 1.0` Green = compact relative to population, `1.0–1.5` Yellow = moderate expansion, `> 1.5` Red = project-defined sprawl warning threshold; `NULL` = country reference geometry with no city-level measurement).
- `citizen_observation`: Categorized by `verification_status` (`Verified` Teal, `Pending` Amber, `Rejected` Gray).

## 4. Instant Preview Without PostgreSQL
- Drag and drop `data/naturalearth_countries_reference.geojson` (real 177 Admin-0 polygons), `data/global_admin_units_demo.geojson` (210 synthetic demo extents), and `data/citizen_observations_demo.geojson` (260 synthetic points) directly into QGIS.
