# Apache Sedona — Spatial Joins

Apache Sedona is a cluster-computing system for processing large-scale spatial data with
Apache Spark. It adds spatial SQL functions (ST_*) and spatial join optimizations on top
of Spark DataFrames.

## When to use Sedona vs. GeoPandas
- **GeoPandas**: single machine, fits in RAM, great for exploration
- **Sedona**: distributed cluster, data too big for one machine, production pipelines

## Install

```bash
pip install apache-sedona pyspark geopandas pyarrow
```

You also need a running Spark environment (local mode works fine for learning).

## Files

| File | What it does |
|------|-------------|
| `spatial_joins.py` | All join examples using PySpark SQL + Sedona ST_ functions |

## Data used

| File | Format | What it is |
|------|--------|------------|
| `../data/coffee_shops.parquet` | GeoParquet | Coffee shop points (generate with `python data/generate_geoparquet.py`) |
| `../data/neighborhoods.geojson` | GeoJSON | Neighborhood polygons |

## Run

```bash
# First generate the GeoParquet file (one time):
python data/generate_geoparquet.py

# Then run the Sedona examples:
python sedona/spatial_joins.py
```

## Key functions

| Function | Description |
|----------|-------------|
| `ST_Intersects(a, b)` | Any shared point |
| `ST_Within(a, b)` | A is inside B |
| `ST_Contains(a, b)` | A contains B |
| `ST_Distance(a, b)` | Distance between geometries |
| `ST_Point(lon, lat)` | Create point from coordinates |

## How Sedona optimizes spatial joins

Sedona uses **spatial partitioning** (a form of bucketing by location) so that only
geometries in nearby partitions need to be compared — avoiding an expensive full
cross-join between millions of records.

The optimizer kicks in automatically when you write:
```sql
JOIN ... ON ST_Intersects(a.geom, b.geom)
```
