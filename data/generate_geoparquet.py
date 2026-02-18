"""
Generate coffee_shops.parquet (GeoParquet) from coffee_shops.csv.

Run once:
    pip install geopandas pyarrow
    python data/generate_geoparquet.py
"""
import geopandas as gpd
import pandas as pd
from pathlib import Path

DATA_DIR = Path(__file__).parent

# Load CSV and convert to GeoDataFrame
df = pd.read_csv(DATA_DIR / "coffee_shops.csv")
gdf = gpd.GeoDataFrame(
    df,
    geometry=gpd.points_from_xy(df["lon"], df["lat"]),
    crs="EPSG:4326",
)

# Write as GeoParquet (uses pyarrow under the hood)
out = DATA_DIR / "coffee_shops.parquet"
gdf.to_parquet(out, index=False)
print(f"Written: {out}")
print(gdf[["id", "name", "type", "geometry"]].to_string())
