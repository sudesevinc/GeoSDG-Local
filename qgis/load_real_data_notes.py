"""Download optional current source data for GeoSDG-Local.

This script is designed to be run on a computer with internet access.
It downloads the official Natural Earth Admin-0 countries GeoJSON and a
World Bank urban-population time series. The bundled low-resolution
Natural Earth extract remains available offline as a QGIS reference layer.

The World Bank national urban-population series is contextual data only;
it is NOT a city-level population series and cannot by itself calculate
UN SDG 11.3.1.
"""
from pathlib import Path
import csv
import json
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "external"
OUT.mkdir(parents=True, exist_ok=True)

SOURCES = {
    "natural_earth": "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_110m_admin_0_countries.geojson",
    "world_bank_api": "https://api.worldbank.org/v2/country/all/indicator/SP.URB.TOTL?format=json&per_page=20000&date=2015:2024",
}


def download(url: str, destination: Path) -> None:
    request = urllib.request.Request(url, headers={"User-Agent": "GeoSDG-Local-student-project/1.0"})
    with urllib.request.urlopen(request, timeout=90) as response:
        destination.write_bytes(response.read())
    print(f"Saved: {destination} ({destination.stat().st_size:,} bytes)")


def world_bank_to_csv(source_json: Path, destination_csv: Path) -> None:
    payload = json.loads(source_json.read_text(encoding="utf-8"))
    if not isinstance(payload, list) or len(payload) < 2 or not isinstance(payload[1], list):
        raise ValueError("Unexpected World Bank API response format.")
    fields = ["country_name", "country_iso3", "year", "urban_population", "indicator_code", "source_url"]
    with destination_csv.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        for item in payload[1]:
            country = item.get("country") or {}
            if item.get("value") is None or not country.get("id"):
                continue
            writer.writerow({
                "country_name": country.get("value"),
                "country_iso3": country.get("id"),
                "year": item.get("date"),
                "urban_population": item.get("value"),
                "indicator_code": "SP.URB.TOTL",
                "source_url": "https://data.worldbank.org/indicator/SP.URB.TOTL",
            })


if __name__ == "__main__":
    ne = OUT / "naturalearth_admin0_countries.geojson"
    wb_json = OUT / "world_bank_urban_population.json"
    wb_csv = OUT / "world_bank_urban_population_2015_2024.csv"
    download(SOURCES["natural_earth"], ne)
    download(SOURCES["world_bank_api"], wb_json)
    world_bank_to_csv(wb_json, wb_csv)
    print("Downloads complete. See data/REAL_DATA_SOURCES.md before analytical use.")
