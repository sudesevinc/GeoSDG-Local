-- Database-side QA checks. Run after 01_schema.sql, 02_seed_data.sql, and 03_queries.sql.
-- Each core table must contain at least 200 sample rows.
DO $$
DECLARE
    tbl text;
    n bigint;
BEGIN
    FOREACH tbl IN ARRAY ARRAY[
        'administrative_unit','sdg_indicator','data_source','stakeholder',
        'observation_measurement','citizen_observation','decision_action'
    ] LOOP
        EXECUTE format('SELECT COUNT(*) FROM %I', tbl) INTO n;
        IF n < 200 THEN
            RAISE EXCEPTION 'Table % has only % rows; expected at least 200', tbl, n;
        END IF;
        RAISE NOTICE 'Table %: % rows', tbl, n;
    END LOOP;
END $$;

-- Indicator codes must be unique (also enforced by a UNIQUE constraint).
SELECT indicator_code, COUNT(*)
FROM sdg_indicator
GROUP BY indicator_code
HAVING COUNT(*) > 1;

-- Verify sample citizen reports are inside the city extent referenced by unit_id.
SELECT COUNT(*) AS reports_outside_assigned_demo_extent
FROM citizen_observation c
JOIN administrative_unit u ON u.unit_id = c.unit_id
WHERE NOT ST_Within(c.geom, u.geom);

-- Verify that all indicator measurements point to an official SDG 11.3.1 record or a local extension.
SELECT indicator_scope, COUNT(*)
FROM sdg_indicator
GROUP BY indicator_scope
ORDER BY indicator_scope;

-- Verify that the QGIS view is available and populated.
SELECT COUNT(*) AS qgis_view_rows FROM qgis_lcrpgr_2025_fine;

-- Confirm that real Natural Earth country geometries are integrated in the core spatial table.
SELECT COUNT(*) AS natural_earth_country_boundary_rows
FROM administrative_unit
WHERE boundary_source_id = 211;

-- Check geometry validity for all spatial units in the database.
SELECT COUNT(*) AS invalid_administrative_unit_geometries
FROM administrative_unit
WHERE NOT ST_IsValid(geom);

-- Boundary source provenance: only the Natural Earth reference features should use source 211.
SELECT boundary_source_id, COUNT(*) AS linked_units
FROM administrative_unit
WHERE boundary_source_id IS NOT NULL
GROUP BY boundary_source_id
ORDER BY boundary_source_id;
