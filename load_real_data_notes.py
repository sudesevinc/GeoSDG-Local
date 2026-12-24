"""
Fetch & Load Real-Life Global Datasets into GeoSDG-Local (PostgreSQL/PostGIS)
Sources:
  1. Natural Earth 1:110m Admin-0 Countries (Public Domain):
     https://github.com/nvkelso/natural-earth-vector/blob/master/geojson/ne_110m_admin_0_countries.geojson
  2. UN SDG Global Database API (Indicator 11.3.1 - Series EN_LND_CNSPOP):
     https://unstats.un.org/sdgapi/v1/sdg/Indicator/List
  3. World Bank Open Data (Urban Population - SP.URB.TOTL):
     https://data.worldbank.org/indicator/SP.URB.TOTL

Usage (requires psycopg2 / ogr2ogr on local machine with internet):
  ogr2ogr -f "PostgreSQL" PG:"dbname=geosdg user=postgres" \
      ne_110m_admin_0_countries.geojson -nln real_ne_countries -t_srs EPSG:4326
"""
import json
import urllib.request

UN_SDG_URL = "https://unstats.un.org/sdgapi/v1/sdg/Indicator/List"
print("Run this script locally with internet access to fetch official UN SDG metadata:")
print("Endpoint:", UN_SDG_URL)
