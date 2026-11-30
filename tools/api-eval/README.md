# Astrology API accuracy kit

Built 30 Nov 2026 for "Pick an accurate astrology API". All test births are synthetic.

## Files
- `charts.csv`: 53 test charts. India pre-1955 (Bombay Time, war time, pre-partition), modern India,
  UK (double summer time, 1968-71 all-year BST, fall-back and spring-forward hours), US (war time,
  Arizona, Indiana, ambiguous hours, old Hawaii offset), global (Sydney, Dubai, Singapore 1943,
  Kathmandu pre-1986, Tromso polar night), and generated astro edges (Moon on a nakshatra edge,
  lagna on a cusp, Moon changes sign that day, birth 1 min either side of sunrise, sankranti).
  The `why` column says what each case tests.
- `vedic_baseline.py`: Swiss Ephemeris reference. Lahiri, mean node, whole-sign lagna, Vimshottari
  maha and antar with 365.25-day years, tithi, yoga, karana, Vedic weekday by sunrise (disc centre,
  with refraction), hora at birth, Moon-sign-change flag, and margins (how many minutes of clock error
  would flip the Moon's nakshatra).
- `baseline.json`: its output for all 53 charts.
- `compare.py`: diffs a vendor's output (mapped into the same JSON shape) against the baseline, with
  tolerances and a likely-cause column. Exit code 1 if any user-visible field flips.
- `simulate_vendor.py`: self-test with four fake vendors (true Chitrapaksha ayanamsa, true node,
  360-day dasha year, IANA-only timezone).

## Run
```
pip install pyswisseph   # if the wheel fails to build: python3 setup.py build_ext --inplace in its sdist
# put sepl_18.se1, semo_18.se1, seas_18.se1 (and _12 files for pre-1800) in ./ephe
python3 make_testset.py charts.csv
python3 vedic_baseline.py charts.csv baseline.json
python3 compare.py baseline.json vendor_divineapi.json report_divineapi.csv
```

## Vendor test protocol
1. Resolve the timezone ourselves (GeoNames + IANA, plus our override table) and send the vendor a
   numeric UTC offset. That isolates their maths from their atlas.
2. Run a second pass sending only the place (or IANA name) to see what their atlas does. Only
   useful as information; we never rely on it.
3. Set ayanamsa = Lahiri, node = mean (or match whatever Jagannatha Hora is set to), and check the
   vendor's dasha year length in their docs.

pyswisseph is AGPL. Using it here for internal validation is fine. Shipping it in the app or a
public backend needs the AGPL route or the CHF 700 Professional License (decisions log D7).

## App mock data (chart contract v1)
`make_mocks.py OUTDIR 2026-12-01 7` writes `natal_<user>.json` and `daily_<user>_<date>.json` for 5
synthetic users (one with unknown birth time on a Moon-sign-change day). Values are real Swiss Ephemeris
output. Shapes follow the contract in the "Astrology API pick" doc. `mocks/` holds 1 to 7 Dec 2026.
