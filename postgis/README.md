# PostGIS — Spatial Joins

PostGIS adds spatial types and functions to PostgreSQL. Spatial joins are written
as regular SQL `JOIN` statements using PostGIS predicate functions in the `ON` clause.

## Prerequisites

1. **PostgreSQL + PostGIS** installed (e.g. via Homebrew, Docker, or Postgres.app)
2. A database with the PostGIS extension enabled

```bash
# Quick start with Docker
docker run -d \
  --name postgis \
  -e POSTGRES_PASSWORD=postgres \
  -p 5432:5432 \
  postgis/postgis:15-3.4

# Connect
psql -h localhost -U postgres
```

```sql
-- Inside psql, create a database and enable PostGIS
CREATE DATABASE gis_learning;
\c gis_learning
CREATE EXTENSION postgis;
```

## Files

| File | What it does |
|------|-------------|
| `01_setup.sql` | Creates tables, inserts data, builds spatial indexes |
| `02_spatial_joins.sql` | All the join examples (run this after setup) |

## Run

```bash
psql -h localhost -U postgres -d gis_learning -f postgis/01_setup.sql
psql -h localhost -U postgres -d gis_learning -f postgis/02_spatial_joins.sql
```

## Key functions

| Function | Predicate | Description |
|----------|-----------|-------------|
| `ST_Intersects(a, b)` | intersects | True if geometries share any space |
| `ST_Within(a, b)` | within | True if A is completely inside B |
| `ST_Contains(a, b)` | contains | True if A completely contains B |
| `ST_DWithin(a, b, dist)` | within distance | True if A is within `dist` of B |
| `ST_Distance(a, b)` | — | Returns distance between geometries |

## Index tip

Always create a **GIST index** on geometry columns before running spatial joins:
```sql
CREATE INDEX idx_shops_geom ON coffee_shops USING GIST (geom);
```
Without it, PostGIS does a full sequential scan — fine for small data, slow for millions of rows.
