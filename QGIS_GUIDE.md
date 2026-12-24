# QGIS Connection & Styling Guide (GeoSDG-Local)

1. **Instant Preview (No Server Needed):**
   - Drag and drop `data/global_admin_units_demo.geojson` and `data/citizen_observations_demo.geojson` into QGIS.
2. **PostgreSQL / PostGIS Connection:**
   - Open QGIS → **Browser** panel → right-click **PostGIS** → **New Connection**.
   - Host: `localhost`, Port: `5432`, Database: `geosdg_local`, Authentication: your PostgreSQL user.
   - Add `administrative_unit` (`MultiPolygon`, EPSG:4326) and `citizen_observation` (`Point`, EPSG:4326).
3. **Recommended Symbology:**
   - `global_admin_units_demo` / `administrative_unit`: Graduated color ramp on `lcrpgr_2025_fine` (`<= 1.0` Green = compact efficient growth, `1.0–1.5` Yellow = moderate expansion, `> 1.5` Red = urban sprawl alert).
   - `citizen_observation`: Categorized colors by `verification_status` (`Verified` Teal, `Pending` Amber, `Rejected` Gray).
