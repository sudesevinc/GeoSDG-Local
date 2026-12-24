-- ============================================================================
-- GeoSDG-Local: QGIS-Ready PostGIS View (run AFTER 01_schema.sql - 04_quality_checks.sql)
-- Uses an INNER JOIN CTE so ONLY 2025 SDG 11.3.1 fine-resolution (<=38 m)
-- measurements enter the average (avoids LEFT JOIN over-inclusion).
-- ============================================================================

CREATE OR REPLACE VIEW v_admin_lcrpgr_2025 AS
WITH fine_lcrpgr_2025 AS (
    SELECT m.unit_id,
           ROUND(AVG(m.measured_value)::numeric, 3) AS lcrpgr_2025_fine,
           ROUND(AVG(m.uncertainty_pct)::numeric, 2) AS uncertainty_pct,
           CASE
               WHEN COUNT(*) FILTER (WHERE m.validation_status = 'Validated') > 0 THEN 'Validated'
               ELSE MIN(m.validation_status)
           END AS validation_status
    FROM observation_measurement m
    INNER JOIN sdg_indicator i
            ON i.indicator_id = m.indicator_id
    INNER JOIN data_source ds
            ON ds.source_id = m.source_id
    WHERE i.indicator_code = '11.3.1'
      AND m.period_end = DATE '2025-01-01'
      AND ds.spatial_resolution_m <= 38
    GROUP BY m.unit_id
)
SELECT u.unit_id,
       u.name,
       u.iso_country_code,
       u.region,
       u.admin_level,
       u.area_km2,
       u.population_latest,
       u.boundary_source_id,
       f.lcrpgr_2025_fine,
       f.uncertainty_pct,
       f.validation_status,
       u.geom
FROM administrative_unit u
LEFT JOIN fine_lcrpgr_2025 f
       ON f.unit_id = u.unit_id;
