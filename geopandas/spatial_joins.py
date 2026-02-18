"""
GeoPandas Spatial Joins — Coffee Shops & Neighborhoods
=======================================================
Demonstrates: intersects, within, contains, nearest

Run:
    pip install geopandas pyarrow
    python geopandas/spatial_joins.py
"""

import geopandas as gpd
import pandas as pd
from pathlib import Path

DATA = Path(__file__).parent.parent / "data"

# ---------------------------------------------------------------------------
# 1. Load data
# ---------------------------------------------------------------------------

# Load CSV and convert lat/lon to geometry (Point)
shops_df = pd.read_csv(DATA / "coffee_shops.csv")
shops = gpd.GeoDataFrame(
    shops_df,
    geometry=gpd.points_from_xy(shops_df["lon"], shops_df["lat"]),
    crs="EPSG:4326",
)

# Load neighborhood polygons from GeoJSON
neighborhoods = gpd.read_file(DATA / "neighborhoods.geojson")

print("=== Coffee Shops ===")
print(shops[["id", "name", "type"]].to_string(index=False))

print("\n=== Neighborhoods ===")
print(neighborhoods[["id", "name"]].to_string(index=False))


# ---------------------------------------------------------------------------
# 2. INTERSECTS  (point touches or is inside a polygon)
#    For points vs polygons, intersects == within. The difference shows up
#    when geometries share boundaries (a point ON an edge intersects both
#    neighboring polygons but is "within" neither).
# ---------------------------------------------------------------------------
print("\n" + "=" * 60)
print("PREDICATE: intersects")
print("Question: Which neighborhood does each coffee shop fall in?")
print("=" * 60)

joined_intersects = gpd.sjoin(
    shops,
    neighborhoods[["id", "name", "geometry"]],
    how="left",              # keep all shops, even unmatched ones
    predicate="intersects",
)

print(joined_intersects[["name_left", "type", "name_right"]].rename(
    columns={"name_left": "shop", "name_right": "neighborhood"}
).to_string(index=False))

unmatched = joined_intersects[joined_intersects["name_right"].isna()]
print(f"\n  Shops outside all neighborhoods: {len(unmatched)}")
for _, row in unmatched.iterrows():
    print(f"    - {row['name_left']} (id={int(row['id'])})")


# ---------------------------------------------------------------------------
# 3. WITHIN  (geometry is completely inside another geometry)
#    Same result as intersects for points vs. simple polygons,
#    but stricter: a point exactly ON an edge is NOT within.
# ---------------------------------------------------------------------------
print("\n" + "=" * 60)
print("PREDICATE: within")
print("Question: Which shops are strictly inside (not on the edge of) a neighborhood?")
print("=" * 60)

joined_within = gpd.sjoin(
    shops,
    neighborhoods[["id", "name", "geometry"]],
    how="inner",             # only matched rows
    predicate="within",
)

print(joined_within[["name_left", "name_right"]].rename(
    columns={"name_left": "shop", "name_right": "neighborhood"}
).to_string(index=False))


# ---------------------------------------------------------------------------
# 4. CONTAINS  (left geometry contains right geometry)
#    Swap the roles: now ask "which neighborhoods contain at least one shop?"
#    Left = neighborhoods, Right = shops
# ---------------------------------------------------------------------------
print("\n" + "=" * 60)
print("PREDICATE: contains  (neighborhoods contain shops)")
print("Question: How many coffee shops does each neighborhood have?")
print("=" * 60)

joined_contains = gpd.sjoin(
    neighborhoods[["id", "name", "geometry"]],
    shops[["name", "type", "geometry"]],
    how="left",
    predicate="contains",
)

shop_counts = (
    joined_contains.groupby("name_left")["name_right"]
    .count()
    .reset_index()
    .rename(columns={"name_left": "neighborhood", "name_right": "shop_count"})
    .sort_values("shop_count", ascending=False)
)
print(shop_counts.to_string(index=False))


# ---------------------------------------------------------------------------
# 5. NEAREST  (find the closest geometry regardless of overlap)
#    Useful when a point is NOT inside any polygon — find the nearest one.
#    Also great for: "which hospital is closest to this address?"
# ---------------------------------------------------------------------------
print("\n" + "=" * 60)
print("NEAREST NEIGHBOR  (sjoin_nearest)")
print("Question: For each shop, what is the nearest neighborhood centroid?")
print("=" * 60)

# Use neighborhood centroids as points so nearest makes intuitive sense
neighborhood_centroids = neighborhoods.copy()
neighborhood_centroids["geometry"] = neighborhoods.geometry.centroid

joined_nearest = gpd.sjoin_nearest(
    shops,
    neighborhood_centroids[["name", "geometry"]],
    how="left",
    distance_col="dist_degrees",   # distance in CRS units (degrees here)
)

print(joined_nearest[["name_left", "name_right", "dist_degrees"]].rename(
    columns={"name_left": "shop", "name_right": "nearest_neighborhood"}
).to_string(index=False))

print("\nNote: dist_degrees is in degrees. Multiply by ~111,000 to get meters (approx).")

# Show the shop that is outside all neighborhoods finding its nearest one
outside = joined_nearest[joined_nearest["name_left"] == "Outside Roasters"]
if not outside.empty:
    row = outside.iloc[0]
    dist_m = row["dist_degrees"] * 111_000
    print(f"\n'Outside Roasters' is outside all neighborhoods.")
    print(f"  Nearest neighborhood: {row['name_right']}  (~{dist_m:.0f} m away)")
