-- ============================================================================
-- GeoSDG-Local: Globally Applicable Multi-Scale Local SDG Monitoring &
--               Decision-Support Geospatial Database
-- Course : GMT 352 Geographical Information Systems (Hacettepe University)
-- Engine : PostgreSQL 14+ with PostGIS 3+
-- SRID   : EPSG:4326 (WGS84); use geography casts for ellipsoidal area calculations
-- Paper  : Tarek, Roche & Berthold (2026), Sustainability 18(16), 8139
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS postgis;

DROP TABLE IF EXISTS decision_action CASCADE;
DROP TABLE IF EXISTS citizen_observation CASCADE;
DROP TABLE IF EXISTS observation_measurement CASCADE;
DROP TABLE IF EXISTS stakeholder CASCADE;
DROP TABLE IF EXISTS data_source CASCADE;
DROP TABLE IF EXISTS sdg_indicator CASCADE;
DROP TABLE IF EXISTS administrative_unit CASCADE;

-- 1. Global administrative boundaries (any city/municipality worldwide)
CREATE TABLE administrative_unit (
    unit_id            SERIAL PRIMARY KEY,
    name               VARCHAR(120) NOT NULL,
    iso_country_code   CHAR(3) NOT NULL,
    region             VARCHAR(40) NOT NULL,
    admin_level        VARCHAR(40) NOT NULL
                       CHECK (admin_level IN ('Country / Admin-0', 'Municipality', 'Metropolitan Area', 'Urban District', 'Region')),
    area_km2           NUMERIC(12, 2) CHECK (area_km2 > 0),
    population_latest  BIGINT CHECK (population_latest >= 0),
    geom               GEOMETRY(MultiPolygon, 4326) NOT NULL,
    boundary_source_id INTEGER
);
CREATE INDEX idx_admin_unit_geom ON administrative_unit USING GIST (geom);
CREATE INDEX idx_admin_unit_iso  ON administrative_unit (iso_country_code);

-- 2. Standardized UN SDG indicator catalog (reproducibility & resolution)
CREATE TABLE sdg_indicator (
    indicator_id              SERIAL PRIMARY KEY,
    sdg_goal                  SMALLINT NOT NULL CHECK (sdg_goal BETWEEN 1 AND 17),
    target_code               VARCHAR(10) NOT NULL,
    indicator_code            VARCHAR(15) NOT NULL UNIQUE,
    indicator_scope           VARCHAR(20) NOT NULL CHECK (indicator_scope IN ('UN Official', 'Local Extension')),
    name                      TEXT NOT NULL,
    unit                      VARCHAR(30) NOT NULL,
    formula_ref               TEXT NOT NULL,
    recommended_resolution_m  INTEGER CHECK (recommended_resolution_m > 0),
    reproducibility_url       TEXT
);

-- 3. Multi-scale data sources (open license & legal basis metadata)
CREATE TABLE data_source (
    source_id             SERIAL PRIMARY KEY,
    source_name           VARCHAR(150) NOT NULL,
    source_type           VARCHAR(30) NOT NULL
                          CHECK (source_type IN ('Satellite/EO', 'Official Census', 'GIS/Vector', 'IoT/Sensor', 'Citizen Science')),
    provider_org          VARCHAR(120) NOT NULL,
    spatial_resolution_m  INTEGER CHECK (spatial_resolution_m > 0),
    temporal_frequency    VARCHAR(30) NOT NULL,
    license_type          VARCHAR(60) NOT NULL,
    legal_basis           TEXT NOT NULL
);

ALTER TABLE administrative_unit
    ADD CONSTRAINT fk_admin_boundary_source
    FOREIGN KEY (boundary_source_id) REFERENCES data_source(source_id) ON DELETE RESTRICT;

-- 4. Demonstration stakeholder profiles. The stored SHA-256 token is pseudonymous,
--    not proof of anonymization or GDPR/KVKK compliance by itself.
CREATE TABLE stakeholder (
    stakeholder_id  SERIAL PRIMARY KEY,
    full_name       VARCHAR(120) NOT NULL,
    role            VARCHAR(40) NOT NULL
                    CHECK (role IN ('Citizen', 'Municipal Planner', 'GIS Analyst', 'National Statistical Office', 'NGO/Researcher')),
    organization    VARCHAR(120) NOT NULL,
    unit_id         INTEGER REFERENCES administrative_unit(unit_id) ON DELETE SET NULL,
    email_sha256   CHAR(64) NOT NULL UNIQUE
);

-- 5. Spatiotemporal indicator measurements (validation & uncertainty tracking)
CREATE TABLE observation_measurement (
    measurement_id     SERIAL PRIMARY KEY,
    unit_id            INTEGER NOT NULL REFERENCES administrative_unit(unit_id) ON DELETE CASCADE,
    indicator_id       INTEGER NOT NULL REFERENCES sdg_indicator(indicator_id) ON DELETE RESTRICT,
    source_id          INTEGER NOT NULL REFERENCES data_source(source_id) ON DELETE RESTRICT,
    period_start       DATE NOT NULL,
    period_end         DATE NOT NULL CHECK (period_end >= period_start),
    measured_value     NUMERIC(12, 4) NOT NULL,
    uncertainty_pct    NUMERIC(5, 2) CHECK (uncertainty_pct BETWEEN 0 AND 100),
    validation_status  VARCHAR(20) NOT NULL
                       CHECK (validation_status IN ('Validated', 'Pending Review', 'Unvalidated', 'Disputed'))
);
CREATE INDEX idx_obs_meas_lookup ON observation_measurement (unit_id, indicator_id, period_end);

-- 6. Participatory / Citizen-Generated Data (CGD) field observations
CREATE TABLE citizen_observation (
    obs_id               SERIAL PRIMARY KEY,
    stakeholder_id       INTEGER NOT NULL REFERENCES stakeholder(stakeholder_id) ON DELETE RESTRICT,
    unit_id              INTEGER NOT NULL REFERENCES administrative_unit(unit_id) ON DELETE CASCADE,
    indicator_id         INTEGER NOT NULL REFERENCES sdg_indicator(indicator_id) ON DELETE RESTRICT,
    observed_at          DATE NOT NULL,
    category             VARCHAR(60) NOT NULL,
    description          TEXT,
    confidence_score     NUMERIC(3, 2) CHECK (confidence_score BETWEEN 0 AND 1),
    verification_status  VARCHAR(20) NOT NULL
                         CHECK (verification_status IN ('Verified', 'Pending', 'Rejected')),
    geom                 GEOMETRY(Point, 4326) NOT NULL
);
CREATE INDEX idx_citizen_obs_geom ON citizen_observation USING GIST (geom);

-- 7. Governance & Planning Decision Actions (monitoring -> decision-support)
CREATE TABLE decision_action (
    action_id             SERIAL PRIMARY KEY,
    unit_id               INTEGER NOT NULL REFERENCES administrative_unit(unit_id) ON DELETE CASCADE,
    indicator_id          INTEGER NOT NULL REFERENCES sdg_indicator(indicator_id) ON DELETE RESTRICT,
    created_by            INTEGER NOT NULL REFERENCES stakeholder(stakeholder_id) ON DELETE RESTRICT,
    priority_score        NUMERIC(5, 1) NOT NULL CHECK (priority_score BETWEEN 0 AND 100),
    action_type           VARCHAR(80) NOT NULL,
    status                VARCHAR(20) NOT NULL
                          CHECK (status IN ('Proposed', 'Under Review', 'Approved', 'In Progress', 'Completed', 'On Hold', 'Cancelled')),
    target_year           SMALLINT NOT NULL CHECK (target_year BETWEEN 2025 AND 2050),
    estimated_budget_usd  NUMERIC(14, 2) CHECK (estimated_budget_usd >= 0)
);
CREATE INDEX idx_decision_status ON decision_action (status, priority_score DESC);
