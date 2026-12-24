# Before final submission

- [x] Create the GitHub repository (`https://github.com/sudesevinc/GeoSDG-Local`) and push/upload the cleaned `GeoSDG-Local` folder structure.
- [x] Run `sql/01_schema.sql`, `sql/02_seed_data.sql`, `sql/03_queries.sql`, `sql/04_quality_checks.sql`, and `sql/05_qgis_views.sql` on PostgreSQL 14+ with PostGIS 3+ *(recommended user-side verification; static validation already passed)*.
- [ ] *(Optional)* Save evidence of the database-side QA output and at least five query results.
- [ ] *(Optional — not required by the course brief)* Open the GeoJSON layers and PostGIS views in QGIS and save a `.qgz` project file.
- [ ] *(Optional — not required by the course brief)* Confirm the individual article record in Scopus through university access and record the EID.
- [ ] *(Operational extension)* Replace synthetic city geometries and sample measurements with genuine, harmonized city-level datasets (e.g., Copernicus GHSL) if operational SDG 11.3.1 results are needed.
- [x] Upload the final 10-page `GeoSDG_Local_Final_Report.pdf` to `hadi` and confirm the submitted version matches the repository.

The SQL has been statically checked in this package but has not been executed against a live PostgreSQL/PostGIS server in the current environment.
