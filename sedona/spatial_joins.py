"""
Apache Sedona Spatial Joins — Coffee Shops & Neighborhoods
===========================================================
Demonstrates: intersects, within, contains, nearest (via ST_Distance + window)

Prerequisites:
    pip install apache-sedona pyspark geopandas pyarrow

    # Generate GeoParquet first (one time):
    python data/generate_geoparquet.py

Run:
    python sedona/spatial_joins.py
"""

from pathlib import Path
from pyspark.sql import SparkSession
from pyspark.sql import functions as F
from pyspark.sql.window import Window
from sedona.spark import SedonaContext

DATA = Path(__file__).parent.parent / "data"

# ---------------------------------------------------------------------------
# 1. Bootstrap Spark + Sedona
# ---------------------------------------------------------------------------

# SedonaContext.create() wraps SparkSession and registers all ST_ functions
config = (
    SedonaContext.builder()
    .master("local[*]")                      # local mode — uses all CPU cores
    .appName("SpatialJoinsLearning")
    .getOrCreate()
)
spark = SedonaContext.create(config)
spark.sparkContext.setLogLevel("ERROR")      # suppress verbose Spark logs

print("Sedona version:", spark.conf.get("spark.sedona.version", "check jar"))


# ---------------------------------------------------------------------------
# 2. Load data
# ---------------------------------------------------------------------------

# --- Coffee shops from GeoParquet ---
# GeoParquet stores geometry as WKB in a binary column named "geometry"
shops = spark.read.parquet(str(DATA / "coffee_shops.parquet"))

# Register as a temporary SQL view for SQL-style queries
shops.createOrReplaceTempView("coffee_shops")

print("\n=== Schema: coffee_shops ===")
shops.printSchema()

# --- Neighborhoods from GeoJSON ---
# Sedona can read GeoJSON directly; geometry lands in a column called "geometry"
neighborhoods = (
    spark.read
    .format("geojson")
    .option("multiLine", "true")
    .load(str(DATA / "neighborhoods.geojson"))
)

# Rename geometry column so SQL is unambiguous
neighborhoods = neighborhoods.withColumnRenamed("geometry", "geom_n")
neighborhoods.createOrReplaceTempView("neighborhoods")

print("\n=== Schema: neighborhoods ===")
neighborhoods.printSchema()

# For coffee shops, the GeoParquet geometry column is binary WKB — tell Sedona
# to interpret it as a geometry:
spark.sql("""
    CREATE OR REPLACE TEMP VIEW shops_geo AS
    SELECT id, name, type,
           ST_GeomFromWKB(geometry) AS geom_s
    FROM coffee_shops
""")


# ---------------------------------------------------------------------------
# 3. INTERSECTS — which neighborhood does each shop fall in?
# ---------------------------------------------------------------------------
print("\n" + "=" * 60)
print("PREDICATE: ST_Intersects")
print("Question: Which neighborhood is each shop in?")
print("=" * 60)

spark.sql("""
    SELECT
        s.name  AS shop,
        s.type,
        n.name  AS neighborhood
    FROM
        shops_geo s
        JOIN neighborhoods n
            ON ST_Intersects(s.geom_s, n.geom_n)
    ORDER BY neighborhood, shop
""").show(truncate=False)

# Shops with NO neighborhood (LEFT JOIN + null filter)
print("--- Shops outside all neighborhoods ---")
spark.sql("""
    SELECT s.name AS shop
    FROM
        shops_geo s
        LEFT JOIN neighborhoods n
            ON ST_Intersects(s.geom_s, n.geom_n)
    WHERE n.name IS NULL
""").show(truncate=False)


# ---------------------------------------------------------------------------
# 4. WITHIN — shop is strictly inside a neighborhood polygon
# ---------------------------------------------------------------------------
print("=" * 60)
print("PREDICATE: ST_Within")
print("Question: Which shops are strictly inside (not on boundary of) a neighborhood?")
print("=" * 60)

spark.sql("""
    SELECT
        s.name  AS shop,
        n.name  AS neighborhood
    FROM
        shops_geo s
        JOIN neighborhoods n
            ON ST_Within(s.geom_s, n.geom_n)
    ORDER BY neighborhood, shop
""").show(truncate=False)


# ---------------------------------------------------------------------------
# 5. CONTAINS — neighborhood contains the shop (reverse of WITHIN)
# ---------------------------------------------------------------------------
print("=" * 60)
print("PREDICATE: ST_Contains  (neighborhood contains shop)")
print("Question: How many shops are in each neighborhood?")
print("=" * 60)

spark.sql("""
    SELECT
        n.name          AS neighborhood,
        COUNT(s.name)   AS shop_count
    FROM
        neighborhoods n
        LEFT JOIN shops_geo s
            ON ST_Contains(n.geom_n, s.geom_s)
    GROUP BY n.name
    ORDER BY shop_count DESC
""").show(truncate=False)


# ---------------------------------------------------------------------------
# 6. NEAREST — for each shop, find the closest neighborhood centroid
#    Strategy: cross-join + ST_Distance + ROW_NUMBER window function
#    (For production/large data, use Sedona's KNN join which is optimized)
# ---------------------------------------------------------------------------
print("=" * 60)
print("NEAREST NEIGHBOR via ST_Distance + Window function")
print("Question: Which neighborhood centroid is closest to each shop?")
print("=" * 60)

spark.sql("""
    WITH distances AS (
        SELECT
            s.name                              AS shop,
            n.name                              AS neighborhood,
            ST_Distance(s.geom_s, ST_Centroid(n.geom_n)) AS dist,
            ROW_NUMBER() OVER (
                PARTITION BY s.name
                ORDER BY ST_Distance(s.geom_s, ST_Centroid(n.geom_n))
            ) AS rn
        FROM
            shops_geo s
            CROSS JOIN neighborhoods n
    )
    SELECT shop, neighborhood AS nearest_neighborhood, ROUND(dist, 6) AS dist_degrees
    FROM distances
    WHERE rn = 1
    ORDER BY shop
""").show(truncate=False)

print("Note: dist_degrees is in CRS units (degrees). Multiply by ~111,000 for metres.")

spark.stop()
