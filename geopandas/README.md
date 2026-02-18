# GeoPandas — Spatial Joins

GeoPandas extends pandas with geometry support. Spatial joins work just like a pandas merge,
but instead of matching on column values you match on **spatial relationships**.

## Install

```bash
pip install geopandas pyarrow matplotlib
```

## Data used

| File | What it is |
|------|------------|
| `../data/coffee_shops.csv` | Point locations (lat, lon) of 11 coffee shops |
| `../data/neighborhoods.geojson` | 5 polygon neighborhoods (Downtown, Mission, SoMa, Castro, Noe Valley) |

Shop #11 ("Outside Roasters") is intentionally placed outside all neighborhoods to show how
unmatched rows behave.

## Key functions

| Function | When to use |
|----------|-------------|
| `gpd.sjoin(left, right, predicate='intersects')` | General point-in-polygon (most common) |
| `gpd.sjoin(left, right, predicate='within')` | Points fully inside polygons |
| `gpd.sjoin(left, right, predicate='contains')` | Left geometry contains right geometry |
| `gpd.sjoin_nearest(left, right)` | Find closest geometry regardless of overlap |

## `how` parameter (mirrors pandas merge)

| `how=` | Keeps |
|--------|-------|
| `'inner'` | Only rows that matched |
| `'left'` | All left rows; unmatched get NaN |
| `'right'` | All right rows; unmatched get NaN |

## Run

```bash
cd geopandas/
python spatial_joins.py
```
