-- =============================================================================
-- DuckDB Spatial Joins: Coffee Shops & Neighborhoods
-- =============================================================================
-- Run with:
--   duckdb < duckdb/spatial_joins.sql
--   OR:  duckdb -c ".read duckdb/spatial_joins.sql"
--   OR:  import duckdb; duckdb.sql(open('duckdb/spatial_joins.sql').read())
-- =============================================================================

INSTALL spatial;
LOAD spatial;

-- ---------------------------------------------------------------------------
-- 1. Load data into CTEs (no tables needed — DuckDB reads files directly)
-- ---------------------------------------------------------------------------

-- Coffee shops from GeoParquet
-- The geometry column is stored as WKB binary in the parquet file.
-- DuckDB spatial reads it automatically when you use ST_Read or read_parquet
-- with the spatial extension loaded.
CREATE OR REPLACE TABLE shops AS
    SELECT
        id,
        name,
        type,
        lat,
        lon,
        -- GeoParquet geometry column is named "geometry" (WKB)
        -- Cast it to DuckDB's GEOMETRY type:
        ST_GeomFromWKB(geometry) AS geom
    FROM read_parquet('../data/coffee_shops.parquet');

-- Neighborhoods from GeoJSON via ST_Read (GDAL-backed reader)
CREATE OR REPLACE TABLE neighborhoods AS
    SELECT
        name,
        population,
        avg_income,
        geom
    FROM ST_Read('../data/neighborhoods.geojson');

-- Quick peek
SELECT '-- shops --' AS label, COUNT(*) AS n FROM shops
UNION ALL
SELECT '-- neighborhoods --', COUNT(*) FROM neighborhoods;


-- ---------------------------------------------------------------------------
-- 2. INTERSECTS — which neighborhood does each shop fall in?
--    ST_Intersects(a, b): true when geometries share ANY point.
-- ---------------------------------------------------------------------------
SELECT '=== INTERSECTS: shop → neighborhood ===' AS section;

SELECT
    s.name   AS shop,
    s.type,
    n.name   AS neighborhood
FROM
    shops s
    JOIN neighborhoods n
        ON ST_Intersects(s.geom, n.geom)
ORDER BY
    neighborhood, shop;

-- Shops NOT in any neighborhood (LEFT JOIN + IS NULL filter)
SELECT '--- Shops outside all neighborhoods ---' AS section;

SELECT
    s.name  AS shop,
    s.type
FROM
    shops s
    LEFT JOIN neighborhoods n
        ON ST_Intersects(s.geom, n.geom)
WHERE
    n.name IS NULL;


-- ---------------------------------------------------------------------------
-- 3. WITHIN — shop point is completely inside a neighborhood polygon.
--    Identical to ST_Intersects for interior points;
--    differs for points exactly ON a polygon edge.
-- ---------------------------------------------------------------------------
SELECT '=== WITHIN: shops strictly inside a neighborhood ===' AS section;

SELECT
    s.name  AS shop,
    n.name  AS neighborhood
FROM
    shops s
    JOIN neighborhoods n
        ON ST_Within(s.geom, n.geom)
ORDER BY
    neighborhood, shop;


-- ---------------------------------------------------------------------------
-- 4. CONTAINS — neighborhood contains the shop (reverse of WITHIN).
--    Use when you start from the polygon and want to enumerate its points.
-- ---------------------------------------------------------------------------
SELECT '=== CONTAINS: shops per neighborhood ===' AS section;

SELECT
    n.name              AS neighborhood,
    COUNT(s.name)       AS shop_count,
    STRING_AGG(s.name, ', ' ORDER BY s.name) AS shops
FROM
    neighborhoods n
    LEFT JOIN shops s
        ON ST_Contains(n.geom, s.geom)
GROUP BY
    n.name
ORDER BY
    shop_count DESC;


-- ---------------------------------------------------------------------------
-- 5. NEAREST — find the single closest neighborhood centroid for each shop.
--    Uses a LATERAL join (or subquery with QUALIFY) + ST_Distance + ORDER BY.
--    DuckDB supports QUALIFY to filter window function results inline.
-- ---------------------------------------------------------------------------
SELECT '=== NEAREST: closest neighborhood centroid to each shop ===' AS section;

WITH distances AS (
    SELECT
        s.name                              AS shop,
        n.name                              AS neighborhood,
        ST_Distance(s.geom, ST_Centroid(n.geom)) AS dist_deg,
        -- dist in degrees; convert to approx metres: * 111000
        ROUND(ST_Distance(s.geom, ST_Centroid(n.geom)) * 111000, 0) AS dist_m,
        ROW_NUMBER() OVER (
            PARTITION BY s.name
            ORDER BY ST_Distance(s.geom, ST_Centroid(n.geom))
        ) AS rn
    FROM
        shops s
        CROSS JOIN neighborhoods n
)
SELECT shop, neighborhood AS nearest_neighborhood, dist_m AS approx_dist_m
FROM distances
WHERE rn = 1
ORDER BY shop;


-- ---------------------------------------------------------------------------
-- 6. WITHIN DISTANCE — shops within 800 metres of a reference point.
--    ST_DWithin(a, b, dist) — dist is in the same units as the CRS.
--    For EPSG:4326 (degrees), 0.008 degrees ≈ 800 metres at this latitude.
--
--    NOTE: For accurate metre-based distance in DuckDB, reproject to a
--    metre-based CRS (e.g. EPSG:32610 for UTM zone 10N covering SF).
-- ---------------------------------------------------------------------------
SELECT '=== WITHIN DISTANCE: shops within ~800m of Civic Center ===' AS section;

-- Civic Center, San Francisco (approx): lon=-122.4193, lat=37.7793
WITH civic_center AS (
    SELECT ST_Point(-122.4193, 37.7793) AS geom
)
SELECT
    s.name  AS shop,
    s.type,
    ROUND(ST_Distance(s.geom, c.geom) * 111000, 0) AS approx_dist_m
FROM
    shops s,
    civic_center c
WHERE
    ST_DWithin(s.geom, c.geom, 0.0072)  -- 0.0072 degrees ≈ 800m at lat 37.7°
ORDER BY
    approx_dist_m;


-- Cleanup (optional — tables are in-memory for this session)
-- DROP TABLE shops;
-- DROP TABLE neighborhoods;
