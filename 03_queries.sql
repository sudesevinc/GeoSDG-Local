-- ============================================================================
-- GeoSDG-Local: 7 Analytical & PostGIS Spatial Queries Supporting Use Cases
-- ============================================================================

-- Q1 [Global Spatial Area Verification - PostGIS Geography]
-- Calculates true ellipsoidal area (km2) globally without a single UTM zone.
SELECT unit_id, name, iso_country_code, region,
       area_km2 AS stored_area_km2,
       ROUND((ST_Area(geom::geography) / 1000000.0)::numeric, 2) AS postgis_area_km2
FROM administrative_unit
ORDER BY postgis_area_km2 DESC
LIMIT 15;

-- Q2 [Scale & Spatial Resolution Sensitivity Audit - Tarek et al. (2026)]
-- Compares SDG 11.3.1 (LCRPGR) values measured from fine (<=38m) vs coarse (>=90m) EO data.
SELECT u.name, u.iso_country_code, u.region,
       ROUND(AVG(CASE WHEN ds.spatial_resolution_m <= 38 THEN m.measured_value END), 3) AS fine_res_lcrpgr,
       ROUND(AVG(CASE WHEN ds.spatial_resolution_m >= 90 THEN m.measured_value END), 3) AS coarse_res_lcrpgr,
       ROUND(AVG(CASE WHEN ds.spatial_resolution_m >= 90 THEN m.measured_value END) -
             AVG(CASE WHEN ds.spatial_resolution_m <= 38 THEN m.measured_value END), 3) AS resolution_bias,
       ROUND(AVG(CASE WHEN ds.spatial_resolution_m >= 90 THEN m.uncertainty_pct END), 2) AS coarse_uncertainty_pct
FROM observation_measurement m
JOIN administrative_unit u ON u.unit_id = m.unit_id
JOIN sdg_indicator i ON i.indicator_id = m.indicator_id
JOIN data_source ds ON ds.source_id = m.source_id
WHERE i.indicator_code = '11.3.1' AND m.period_end = '2025-01-01'
GROUP BY u.unit_id, u.name, u.iso_country_code, u.region
ORDER BY resolution_bias DESC
LIMIT 15;

-- Q3 [Spatial Containment: Citizen Observations Inside Urban Boundaries]
-- Uses PostGIS ST_Within to count verified vs pending participatory field reports per city.
SELECT u.name, u.iso_country_code, u.region,
       COUNT(c.obs_id) AS total_reports,
       SUM(CASE WHEN c.verification_status = 'Verified' THEN 1 ELSE 0 END) AS verified_reports,
       SUM(CASE WHEN c.verification_status = 'Pending' THEN 1 ELSE 0 END) AS pending_reports,
       ROUND(AVG(c.confidence_score), 2) AS avg_confidence
FROM administrative_unit u
JOIN citizen_observation c ON ST_Within(c.geom, u.geom)
GROUP BY u.unit_id, u.name, u.iso_country_code, u.region
ORDER BY total_reports DESC, verified_reports DESC
LIMIT 15;

-- Q4 [Monitoring-to-Decision Support: Priority Municipalities for Intervention]
-- Flags high-sprawl municipalities (LCRPGR > 1.5, fine res) with active or proposed actions.
SELECT u.name, u.iso_country_code, u.region,
       m.measured_value AS lcrpgr_2025,
       m.uncertainty_pct,
       d.action_type, d.status, d.priority_score, d.estimated_budget_usd
FROM observation_measurement m
JOIN administrative_unit u ON u.unit_id = m.unit_id
JOIN data_source ds ON ds.source_id = m.source_id
JOIN sdg_indicator i ON i.indicator_id = m.indicator_id
LEFT JOIN decision_action d ON d.unit_id = u.unit_id AND d.indicator_id = m.indicator_id
WHERE i.indicator_code = '11.3.1'
  AND m.period_end = '2025-01-01'
  AND ds.spatial_resolution_m <= 38
  AND m.measured_value > 1.50
ORDER BY m.measured_value DESC, d.priority_score DESC NULLS LAST
LIMIT 15;

-- Q5 [Temporal Trend Analysis: 2015-2020 vs 2020-2025 Urban Efficiency Shift]
-- Detects whether cities are moving toward compact growth (LCRPGR -> 1.0) or worsening sprawl.
WITH fine_series AS (
    SELECT m.unit_id,
           MAX(CASE WHEN m.period_end = '2020-01-01' THEN m.measured_value END) AS lcrpgr_2020,
           MAX(CASE WHEN m.period_end = '2025-01-01' THEN m.measured_value END) AS lcrpgr_2025
    FROM observation_measurement m
    JOIN data_source ds ON ds.source_id = m.source_id
    JOIN sdg_indicator i ON i.indicator_id = m.indicator_id
    WHERE i.indicator_code = '11.3.1' AND ds.spatial_resolution_m <= 38
    GROUP BY m.unit_id
)
SELECT u.region,
       COUNT(*) AS cities_tracked,
       ROUND(AVG(f.lcrpgr_2020), 3) AS avg_2015_2020,
       ROUND(AVG(f.lcrpgr_2025), 3) AS avg_2020_2025,
       ROUND(AVG(f.lcrpgr_2025 - f.lcrpgr_2020), 3) AS avg_change
FROM fine_series f
JOIN administrative_unit u ON u.unit_id = f.unit_id
GROUP BY u.region
ORDER BY avg_2020_2025 DESC;

-- Q6 [Data Governance, Uncertainty & Validation Quality Audit]
-- Quantifies validation status and mean uncertainty by data source type.
SELECT ds.source_type,
       COUNT(m.measurement_id) AS total_measurements,
       ROUND(AVG(m.uncertainty_pct), 2) AS avg_uncertainty_pct,
       SUM(CASE WHEN m.validation_status = 'Validated' THEN 1 ELSE 0 END) AS validated_cnt,
       SUM(CASE WHEN m.validation_status = 'Unvalidated' THEN 1 ELSE 0 END) AS unvalidated_cnt,
       SUM(CASE WHEN m.validation_status = 'Disputed' THEN 1 ELSE 0 END) AS disputed_cnt
FROM observation_measurement m
JOIN data_source ds ON ds.source_id = m.source_id
GROUP BY ds.source_type
ORDER BY avg_uncertainty_pct ASC;

-- Q7 [Decision-Action Portfolio & Budget Summary by Lifecycle State]
-- Supports municipal executives tracking intervention progress and budget allocation.
SELECT status,
       COUNT(*) AS action_count,
       ROUND(AVG(priority_score), 1) AS avg_priority_score,
       ROUND(SUM(estimated_budget_usd) / 1000000.0, 2) AS total_budget_million_usd
FROM decision_action
GROUP BY status
ORDER BY action_count DESC;
