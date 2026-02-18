# DuckDB Spatial — Spatial Joins

DuckDB is an in-process analytical database (like SQLite but column-oriented).
Its `spatial` extension adds full GIS support: it can read GeoParquet, GeoJSON, CSV,
and Shapefile natively, and provides all standard ST_* functions.

## Why DuckDB for GIS?
- **Zero setup** — no server, no PostGIS installation
- **Reads GeoParquet directly** — first-class support, no conversion needed
- **Very fast** for analytical queries (columnar, vectorized execution)
- **Standard SQL** — same ST_* functions as PostGIS

## Install

```bash
pip install duckdb        # Python driver
# or just download the CLI: https://duckdb.org/docs/installation/
```

The spatial extension is bundled with DuckDB — no extra install needed.

## Files

| File | What it does |
|------|-------------|
| `spatial_joins.sql` | All join examples — run in DuckDB CLI or Python |

## Run

```bash
# Option A: DuckDB CLI (interactive)
duckdb
.read duckdb/spatial_joins.sql

# Option B: DuckDB CLI (batch)
duckdb < duckdb/spatial_joins.sql

# Option C: Python
python -c "import duckdb; duckdb.sql(open('duckdb/spatial_joins.sql').read())"
```

## Key functions

| Function | Description |
|----------|-------------|
| `ST_Intersects(a, b)` | Any shared point |
| `ST_Within(a, b)` | A is completely inside B |
| `ST_Contains(a, b)` | A completely contains B |
| `ST_Distance(a, b)` | Distance (same CRS units) |
| `ST_DWithin(a, b, d)` | True if within distance d |
| `ST_GeomFromText(wkt)` | Parse WKT string |
| `ST_Point(lon, lat)` | Create point |

## Reading spatial files

```sql
INSTALL spatial;
LOAD spatial;

-- GeoParquet (geometry auto-detected)
SELECT * FROM read_parquet('data/coffee_shops.parquet');

-- GeoJSON
SELECT * FROM ST_Read('data/neighborhoods.geojson');

-- CSV (create geometry from columns)
SELECT *, ST_Point(lon, lat) AS geom
FROM read_csv('data/coffee_shops.csv');
```
