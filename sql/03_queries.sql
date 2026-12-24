-- ============================================================================
-- GeoSDG-Local: 7 Analytical & PostGIS Spatial Queries Supporting Use Cases
-- The measurement/action/citizen records in the seed file are synthetic demos.
-- The >1.5 alert in Q4 is a configurable project rule, NOT a UN threshold.
-- ============================================================================

-- Q1 [Global Spatial Area Check - PostGIS Geography]
-- Compares stored demonstration area with ellipsoidal geometry area.
SELECT unit_id, name, iso_country_code, region,
       area_km2 AS stored_area_km2,
       ROUND((ST_Area(geom::geography) / 1000000.0)::numeric, 2) AS geometry_area_km2
FROM administrative_unit
ORDER BY geometry_area_km2 DESC
LIMIT 15;

-- Q2 [Spatial Resolution Sensitivity Audit - LCRPGR]
-- Compares fine (<=38 m) and coarse (>=90 m) demo measurements for the same period.
SELECT u.name, u.iso_country_code, u.region,
       ROUND(AVG(CASE WHEN ds.spatial_resolution_m <= 38 THEN m.measured_value END), 3) AS fine_res_lcrpgr,
       ROUND(AVG(CASE WHEN ds.spatial_resolution_m >= 90 THEN m.measured_value END), 3) AS coarse_res_lcrpgr,
       ROUND(AVG(CASE WHEN ds.spatial_resolution_m >= 90 THEN m.measured_value END) -
             AVG(CASE WHEN ds.spatial_resolution_m <= 38 THEN m.measured_value END), 3) AS resolution_difference,
       ROUND(AVG(CASE WHEN ds.spatial_resolution_m >= 90 THEN m.uncertainty_pct END), 2) AS coarse_uncertainty_pct
FROM observation_measurement m
JOIN administrative_unit u ON u.unit_id = m.unit_id
JOIN sdg_indicator i ON i.indicator_id = m.indicator_id
JOIN data_source ds ON ds.source_id = m.source_id
WHERE i.indicator_code = '11.3.1' AND m.period_end = DATE '2025-01-01'
GROUP BY u.unit_id, u.name, u.iso_country_code, u.region
ORDER BY resolution_difference DESC NULLS LAST
LIMIT 15;

-- Q3 [Spatial Containment: Citizen Observations Inside Demo City Extents]
SELECT u.name, u.iso_country_code, u.region,
       COUNT(c.obs_id) AS total_reports,
       COUNT(*) FILTER (WHERE c.verification_status = 'Verified') AS verified_reports,
       COUNT(*) FILTER (WHERE c.verification_status = 'Pending') AS pending_reports,
       COUNT(*) FILTER (WHERE c.verification_status = 'Rejected') AS rejected_reports,
       ROUND(AVG(c.confidence_score), 2) AS avg_confidence
FROM administrative_unit u
JOIN citizen_observation c ON ST_Within(c.geom, u.geom) AND c.unit_id = u.unit_id
GROUP BY u.unit_id, u.name, u.iso_country_code, u.region
ORDER BY total_reports DESC, verified_reports DESC
LIMIT 15;

-- Q4 [Decision Support: Project-defined High-Priority Alert]
-- 1.5 is an illustrative project alert threshold; UN metadata identifies 1.0 as the reference value.
SELECT u.name, u.iso_country_code, u.region,
       m.measured_value AS lcrpgr_2025_demo,
       m.uncertainty_pct,
       d.action_type, d.status, d.priority_score, d.estimated_budget_usd
FROM observation_measurement m
JOIN administrative_unit u ON u.unit_id = m.unit_id
JOIN data_source ds ON ds.source_id = m.source_id
JOIN sdg_indicator i ON i.indicator_id = m.indicator_id
LEFT JOIN decision_action d ON d.unit_id = u.unit_id AND d.indicator_id = m.indicator_id
WHERE i.indicator_code = '11.3.1'
  AND m.period_end = DATE '2025-01-01'
  AND ds.spatial_resolution_m <= 38
  AND m.measured_value > 1.50
ORDER BY m.measured_value DESC, d.priority_score DESC NULLS LAST
LIMIT 15;

-- Q5 [Temporal Trend: 2015-2020 vs 2020-2025]
WITH fine_series AS (
    SELECT m.unit_id,
           MAX(CASE WHEN m.period_end = DATE '2020-01-01' THEN m.measured_value END) AS lcrpgr_2020,
           MAX(CASE WHEN m.period_end = DATE '2025-01-01' THEN m.measured_value END) AS lcrpgr_2025
    FROM observation_measurement m
    JOIN data_source ds ON ds.source_id = m.source_id
    JOIN sdg_indicator i ON i.indicator_id = m.indicator_id
    WHERE i.indicator_code = '11.3.1' AND ds.spatial_resolution_m <= 38
    GROUP BY m.unit_id
)
SELECT u.region,
       COUNT(*) AS demo_cities_tracked,
       ROUND(AVG(f.lcrpgr_2020), 3) AS avg_2015_2020,
       ROUND(AVG(f.lcrpgr_2025), 3) AS avg_2020_2025,
       ROUND(AVG(f.lcrpgr_2025 - f.lcrpgr_2020), 3) AS avg_change
FROM fine_series f
JOIN administrative_unit u ON u.unit_id = f.unit_id
WHERE f.lcrpgr_2020 IS NOT NULL AND f.lcrpgr_2025 IS NOT NULL
GROUP BY u.region
ORDER BY avg_2020_2025 DESC;

-- Q6 [Data Governance: Uncertainty & Validation Audit]
SELECT ds.source_type,
       COUNT(m.measurement_id) AS total_measurements,
       ROUND(AVG(m.uncertainty_pct), 2) AS avg_uncertainty_pct,
       COUNT(*) FILTER (WHERE m.validation_status = 'Validated') AS validated_count,
       COUNT(*) FILTER (WHERE m.validation_status = 'Pending Review') AS pending_review_count,
       COUNT(*) FILTER (WHERE m.validation_status = 'Unvalidated') AS unvalidated_count,
       COUNT(*) FILTER (WHERE m.validation_status = 'Disputed') AS disputed_count
FROM observation_measurement m
JOIN data_source ds ON ds.source_id = m.source_id
GROUP BY ds.source_type
ORDER BY avg_uncertainty_pct ASC;

-- Q7 [Decision-Action Portfolio & Budget Summary]
SELECT status,
       COUNT(*) AS action_count,
       ROUND(AVG(priority_score), 1) AS avg_priority_score,
       ROUND(SUM(estimated_budget_usd) / 1000000.0, 2) AS total_budget_million_usd
FROM decision_action
GROUP BY status
ORDER BY action_count DESC;

-- QGIS VIEW: use this database view instead of a non-existent table column.
-- The view is based on synthetic demonstration city geometries and seed measurements.
CREATE OR REPLACE VIEW qgis_lcrpgr_2025_fine AS
SELECT u.unit_id, u.name, u.iso_country_code, u.region, u.admin_level,
       AVG(m.measured_value)::numeric(12,4) AS lcrpgr_2025_fine,
       AVG(m.uncertainty_pct)::numeric(5,2) AS uncertainty_pct,
       CASE
         WHEN AVG(m.measured_value) > 1.5 THEN 'Project alert (>1.5)'
         WHEN AVG(m.measured_value) > 1.0 THEN 'Above reference value (1.0)'
         ELSE 'At or below reference value (1.0)'
       END AS interpretation_class,
       u.geom
FROM administrative_unit u
JOIN observation_measurement m ON m.unit_id = u.unit_id
JOIN sdg_indicator i ON i.indicator_id = m.indicator_id AND i.indicator_code = '11.3.1'
JOIN data_source ds ON ds.source_id = m.source_id AND ds.spatial_resolution_m <= 38
WHERE m.period_end = DATE '2025-01-01'
GROUP BY u.unit_id, u.name, u.iso_country_code, u.region, u.admin_level, u.geom;

CREATE OR REPLACE VIEW qgis_citizen_observation AS
SELECT c.obs_id, c.unit_id, u.name AS unit_name, c.observed_at,
       c.category, c.confidence_score, c.verification_status, c.geom
FROM citizen_observation c
JOIN administrative_unit u ON u.unit_id = c.unit_id;
