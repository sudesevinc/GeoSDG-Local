# GeoSDG-Local: Globally Applicable Multi-Scale Local SDG Monitoring & Decision-Support Database

**Course:** GMT 352 – Geographical Information Systems (Hacettepe University, Dept. of Geomatics Engineering)  
**Instructor:** Dr. Berk Anbaroğlu  
**Submission Deadline:** 27 December 2026 (23:59)  
**Reference Paper:** Tarek, M., Roche, S., & Berthold, E. (2026). *Using Geospatial Data to Monitor and Evaluate Local SDG Implementation: A Systematic Review*. Sustainability, 18(16), 8139. https://doi.org/10.3390/su18168139

## Overview
`GeoSDG-Local` is a PostgreSQL/PostGIS geospatial database schema and decision-support architecture designed to monitor localized **UN Sustainable Development Goal (SDG)** indicators—anchored on **SDG 11.3.1 (Ratio of Land Consumption Rate to Population Growth Rate, LCRPGR)** and extensible to **SDG 6** and **SDG 15**—for any municipality or administrative region worldwide (`EPSG:4326` + PostGIS `geography` ellipsoidal calculations).

## Repository Structure
- `sql/01_schema.sql` — PostGIS DDL (7 normalized tables, CHECK constraints, GIST spatial indexes).
- `sql/02_seed_data.sql` — Reproducible dataset with **2,060 total rows** (≥200 rows in every table).
- `sql/03_queries.sql` — 7 analytical & PostGIS spatial queries (`ST_Area`, `ST_Within`, resolution bias audit, priority actions, trend analysis).
- `data/global_admin_units_demo.geojson` — 210 global city polygons ready for QGIS drag-and-drop.
- `data/citizen_observations_demo.geojson` — 260 participatory field observations (`Point`, EPSG:4326).
- `qgis/QGIS_GUIDE.md` — Connection and graduated symbology instructions for QGIS.
- `qgis/load_real_data_notes.py` — Instructions & endpoints for loading real Natural Earth & UN SDG open datasets.
- `diagrams/` — Quantitative charts and visual diagrams embedded in the final report.
- `docs/GeoSDG_Local_Final_Report.pdf` — Final project report (10 pages max).

## Row Counts (Every Table ≥ 200 Rows)
| Table | Rows |
| :--- | ---: |
| `administrative_unit` | 210 |
| `sdg_indicator` | 210 |
| `data_source` | 210 |
| `stakeholder` | 220 |
| `observation_measurement` | 735 |
| `citizen_observation` | 260 |
| `decision_action` | 215 |
| **Total** | **2,060** |

## Quick Start (PostgreSQL / PostGIS)
```bash
createdb geosdg_local
psql -d geosdg_local -f sql/01_schema.sql
psql -d geosdg_local -f sql/02_seed_data.sql
psql -d geosdg_local -f sql/03_queries.sql
```

## Real-Life Data Sources
- **UN SDG 11.3.1 Official Metadata:** https://unstats.un.org/sdgs/metadata/files/Metadata-11-03-01.pdf
- **UNSD SDG Global API:** https://unstats.un.org/sdgapi/v1/sdg/Indicator/List
- **Natural Earth Admin-0 Vector Boundaries (CC0):** https://github.com/nvkelso/natural-earth-vector/blob/master/geojson/ne_110m_admin_0_countries.geojson
- **World Bank Urban Population Data:** https://data.worldbank.org/indicator/SP.URB.TOTL
- **Copernicus GHSL Urban Centre Database:** https://human-settlement.emergency.copernicus.eu/documents/GHSL_UCDB_R2024.pdf
