"""Builds app/assets/content/cities.tsv from GeoNames (cities with 15,000+ people).

GeoNames data is CC BY 4.0: https://www.geonames.org (credit shown in the app's Licences).

Usage: download cities15000.zip, admin1CodesASCII.txt and countryInfo.txt from
https://download.geonames.org/export/dump/ into one folder, unzip the cities file, then:

    python3 -I tools/make_cities.py <that folder>

Output: one city per line, biggest first, tab separated:
    name  ascii_name  region  country  lat  lon  tz_index
Line 1 is the timezone table (tab separated), so each city stores a small index instead of the
full zone name. Coordinates are rounded to 4 decimals (about 11 m), plenty for a birth chart.
"""

import os
import sys


def main(src: str) -> None:
    countries = {}
    with open(os.path.join(src, "countryInfo.txt"), encoding="utf-8") as f:
        for line in f:
            if line.startswith("#"):
                continue
            c = line.rstrip("\n").split("\t")
            countries[c[0]] = c[4]

    regions = {}
    with open(os.path.join(src, "admin1CodesASCII.txt"), encoding="utf-8") as f:
        for line in f:
            c = line.rstrip("\n").split("\t")
            regions[c[0]] = c[1]

    rows = []
    with open(os.path.join(src, "cities15000.txt"), encoding="utf-8") as f:
        for line in f:
            c = line.rstrip("\n").split("\t")
            name, ascii_name, lat, lon, cc, a1, pop, tz = c[1], c[2], c[4], c[5], c[8], c[10], c[14], c[17]
            if not tz or cc not in countries:
                continue
            rows.append((int(pop or 0), name, ascii_name, regions.get(f"{cc}.{a1}", ""), countries[cc],
                         round(float(lat), 4), round(float(lon), 4), tz))

    rows.sort(key=lambda r: -r[0])
    zones = sorted({r[7] for r in rows})
    zi = {z: i for i, z in enumerate(zones)}
    out = os.path.join(os.path.dirname(__file__), "..", "app", "assets", "content", "cities.tsv")
    with open(out, "w", encoding="utf-8") as f:
        f.write("\t".join(zones) + "\n")
        for _, name, ascii_name, region, country, lat, lon, tz in rows:
            a = "" if ascii_name == name else ascii_name
            f.write(f"{name}\t{a}\t{region}\t{country}\t{lat}\t{lon}\t{zi[tz]}\n")
    print(f"{len(rows)} cities, {len(zones)} zones -> {os.path.normpath(out)}")


if __name__ == "__main__":
    main(sys.argv[1])
