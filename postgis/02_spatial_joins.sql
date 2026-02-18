-- =============================================================================
-- PostGIS Spatial Joins: Coffee Shops & Neighborhoods
-- Run AFTER 01_setup.sql
-- =============================================================================


-- ---------------------------------------------------------------------------
-- 1. INTERSECTS — which neighborhood does each shop fall in?
--    ST_Intersects(a, b) = TRUE when geometries share any point.
--    For points vs. polygons: same as ST_Within.
-- ---------------------------------------------------------------------------
\echo '=== INTERSECTS: Shop → Neighborhood ==='

SELECT
    s.name   AS shop,
    s.type,
    n.name   AS neighborhood
FROM
    coffee_shops   s
    JOIN neighborhoods n ON ST_Intersects(s.geom, n.geom)
ORDER BY
    n.name, s.name;

-- Shops with NO matching neighborhood (LEFT JOIN shows nulls)
\echo '--- Shops outside all neighborhoods ---'

SELECT
    s.name   AS shop,
    s.type
FROM
    coffee_shops   s
    LEFT JOIN neighborhoods n ON ST_Intersects(s.geom, n.geom)
WHERE
    n.id IS NULL;


-- ---------------------------------------------------------------------------
-- 2. WITHIN — shop point is completely inside a neighborhood polygon.
--    For simple polygons, ST_Within and ST_Intersects give the same result
--    for interior points. The edge-case difference: a point exactly ON a
--    polygon boundary ST_Intersects but does NOT ST_Within.
-- ---------------------------------------------------------------------------
\echo '=== WITHIN: Shops strictly inside a neighborhood ==='

SELECT
    s.name   AS shop,
    n.name   AS neighborhood
FROM
    coffee_shops   s
    JOIN neighborhoods n ON ST_Within(s.geom, n.geom)
ORDER BY
    neighborhood, shop;


-- ---------------------------------------------------------------------------
-- 3. CONTAINS — polygon contains the point (reverse of WITHIN).
--    Swap table roles: neighborhoods contain shops.
--    Use this when you start from the polygon side.
-- ---------------------------------------------------------------------------
\echo '=== CONTAINS: Shops per neighborhood ==='

SELECT
    n.name          AS neighborhood,
    COUNT(s.id)     AS shop_count,
    STRING_AGG(s.name, ', ' ORDER BY s.name) AS shops
FROM
    neighborhoods  n
    LEFT JOIN coffee_shops s ON ST_Contains(n.geom, s.geom)
GROUP BY
    n.name
ORDER BY
    shop_count DESC;


-- ---------------------------------------------------------------------------
-- 4. NEAREST — find the single closest neighborhood centroid for each shop.
--    Uses ST_Distance with ORDER BY / LIMIT 1 in a LATERAL join.
--    LATERAL lets us reference the outer row (s) inside the subquery.
-- ---------------------------------------------------------------------------
\echo '=== NEAREST: Closest neighborhood centroid to each shop ==='

SELECT
    s.name                      AS shop,
    nearest.name                AS nearest_neighborhood,
    ROUND(nearest.dist_m::numeric, 0)  AS distance_meters
FROM
    coffee_shops s
    CROSS JOIN LATERAL (
        SELECT
            n.name,
            -- ST_Distance on geography type returns meters
            ST_Distance(s.geom::geography, ST_Centroid(n.geom)::geography) AS dist_m
        FROM
            neighborhoods n
        ORDER BY
            dist_m
        LIMIT 1
    ) AS nearest
ORDER BY
    s.name;


-- ---------------------------------------------------------------------------
-- 5. WITHIN DISTANCE — shops within 500 metres of a specific point.
--    ST_DWithin on geography uses metres directly.
--    Useful for: "show me everything within a 500m walking radius"
-- ---------------------------------------------------------------------------
\echo '=== WITHIN DISTANCE: Shops within 800m of Civic Center (approx) ==='

-- Civic Center rough coordinates
WITH civic_center AS (
    SELECT ST_SetSRID(ST_MakePoint(-122.4193, 37.7793), 4326) AS geom
)
SELECT
    s.name   AS shop,
    s.type,
    ROUND(ST_Distance(s.geom::geography, c.geom::geography)::numeric, 0) AS dist_m
FROM
    coffee_shops s,
    civic_center c
WHERE
    ST_DWithin(s.geom::geography, c.geom::geography, 800)  -- 800 metres
ORDER BY
    dist_m;
