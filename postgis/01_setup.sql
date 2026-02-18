-- =============================================================================
-- PostGIS Setup: Coffee Shops & Neighborhoods
-- Run this first to create tables and load data.
-- =============================================================================

-- Drop tables if re-running
DROP TABLE IF EXISTS coffee_shops;
DROP TABLE IF EXISTS neighborhoods;

-- ---------------------------------------------------------------------------
-- Coffee Shops (POINT)
-- ---------------------------------------------------------------------------
CREATE TABLE coffee_shops (
    id       SERIAL PRIMARY KEY,
    name     TEXT NOT NULL,
    type     TEXT,
    lat      NUMERIC(9, 6),
    lon      NUMERIC(9, 6),
    geom     GEOMETRY(Point, 4326)  -- 4326 = WGS84 (lat/lon)
);

-- ST_SetSRID(ST_MakePoint(lon, lat), 4326)
-- Note: ST_MakePoint takes (x=lon, y=lat) — longitude FIRST
INSERT INTO coffee_shops (name, type, lat, lon, geom) VALUES
  ('Blue Bottle Espresso', 'espresso_bar', 37.7749, -122.4194, ST_SetSRID(ST_MakePoint(-122.4194, 37.7749), 4326)),
  ('Sightglass Coffee',    'roastery',     37.7751, -122.4100, ST_SetSRID(ST_MakePoint(-122.4100, 37.7751), 4326)),
  ('Ritual Coffee',        'cafe',         37.7830, -122.4089, ST_SetSRID(ST_MakePoint(-122.4089, 37.7830), 4326)),
  ('Four Barrel',          'roastery',     37.7680, -122.4213, ST_SetSRID(ST_MakePoint(-122.4213, 37.7680), 4326)),
  ('Verve Coffee',         'espresso_bar', 37.7775, -122.4300, ST_SetSRID(ST_MakePoint(-122.4300, 37.7775), 4326)),
  ('Philz Coffee',         'cafe',         37.7690, -122.4150, ST_SetSRID(ST_MakePoint(-122.4150, 37.7690), 4326)),
  ('Equator Coffees',      'roastery',     37.7820, -122.4220, ST_SetSRID(ST_MakePoint(-122.4220, 37.7820), 4326)),
  ('Sextant Coffee',       'espresso_bar', 37.7760, -122.4050, ST_SetSRID(ST_MakePoint(-122.4050, 37.7760), 4326)),
  ('Contraband Coffee',    'cafe',         37.7710, -122.4270, ST_SetSRID(ST_MakePoint(-122.4270, 37.7710), 4326)),
  ('Linea Caffe',          'espresso_bar', 37.7800, -122.4180, ST_SetSRID(ST_MakePoint(-122.4180, 37.7800), 4326)),
  ('Outside Roasters',     'roastery',     37.7640, -122.4350, ST_SetSRID(ST_MakePoint(-122.4350, 37.7640), 4326));

-- Spatial index (GIST) — always create this before running spatial joins!
CREATE INDEX idx_shops_geom ON coffee_shops USING GIST (geom);

-- ---------------------------------------------------------------------------
-- Neighborhoods (POLYGON)
-- ---------------------------------------------------------------------------
CREATE TABLE neighborhoods (
    id          SERIAL PRIMARY KEY,
    name        TEXT NOT NULL,
    population  INT,
    avg_income  INT,
    geom        GEOMETRY(Polygon, 4326)
);

-- ST_GeomFromText('POLYGON(( lon lat, ... ))', srid)
-- Coordinates: lon lat (x y order) — don't mix these up!
INSERT INTO neighborhoods (name, population, avg_income, geom) VALUES
  ('Downtown',        12000, 95000,
   ST_GeomFromText('POLYGON((-122.425 37.772, -122.410 37.772, -122.410 37.780, -122.425 37.780, -122.425 37.772))', 4326)),

  ('Mission District', 54000, 72000,
   ST_GeomFromText('POLYGON((-122.425 37.762, -122.405 37.762, -122.405 37.772, -122.425 37.772, -122.425 37.762))', 4326)),

  ('SoMa',            28000, 110000,
   ST_GeomFromText('POLYGON((-122.410 37.762, -122.395 37.762, -122.395 37.780, -122.410 37.780, -122.410 37.762))', 4326)),

  ('Castro',          21000, 88000,
   ST_GeomFromText('POLYGON((-122.442 37.762, -122.425 37.762, -122.425 37.775, -122.442 37.775, -122.442 37.762))', 4326)),

  ('Noe Valley',      17000, 130000,
   ST_GeomFromText('POLYGON((-122.442 37.748, -122.405 37.748, -122.405 37.762, -122.442 37.762, -122.442 37.748))', 4326));

CREATE INDEX idx_neighborhoods_geom ON neighborhoods USING GIST (geom);

-- Verify
SELECT 'coffee_shops' AS table_name, COUNT(*) AS rows FROM coffee_shops
UNION ALL
SELECT 'neighborhoods', COUNT(*) FROM neighborhoods;
