"""Compare a vendor's normalized output against the Swiss Ephemeris baseline.

Usage: python3 compare.py baseline.json vendor.json [report.csv]

vendor.json uses the same shape as baseline.json, with only the fields the vendor
returns: {"vendor": "...", "charts": [{"id": "IN01", "planets": {"Moon": {"lon": 47.12}},
"lagna": {"lon": 312.4}, "dasha": {"maha": [{"lord": "Sun", "start": "1938-10-01",
"antar": [...]}]}, "panchang": {"tithi": "...", "yoga": "...", "karana": "...",
"vara": "..."}, "sunrise_local": "06:48:22", "hora_at_birth": "Sun"}]}
Write one small adapter per vendor (adapters.py) that maps its JSON into this shape.

Tolerances are deliberately tight. A miss is not automatically the vendor's fault:
check the "likely cause" column (ayanamsa variant, node type, dasha year length,
sunrise definition, timezone) before judging.
"""
import csv
import json
import sys
from datetime import date

TOL = {
    "planet_deg": 0.01,   # 36 arcsec. Lahiri variants differ by up to ~0.01 to 0.02 deg.
    "lagna_deg": 0.05,    # 3 arcmin, about 12 s of clock time
    "dasha_days": 2,      # 365.25 vs 365.2422 day years drift ~1 day per 40 years
    "sunrise_min": 2,     # disc centre vs upper limb, refraction model
}


def angdiff(a, b):
    d = abs(a - b) % 360
    return min(d, 360 - d)


def mins(t):
    h, m, *s = [float(x) for x in t.split(":")]
    return h * 60 + m + (s[0] / 60 if s else 0)


def cause(field, diff, base):
    if field.startswith("planet") and diff < 0.03:
        return "ayanamsa variant (Lahiri vs Chitrapaksha/ICRC) or ephemeris"
    if field == "planet:Rahu" or field == "planet:Ketu":
        return "mean vs true node" if diff < 2 else "timezone or bug"
    if field.startswith("planet") or field == "lagna":
        if diff > 0.2:
            return "timezone/offset resolved differently (check offset_used: %s)" % base.get("offset_used")
        return "ayanamsa or house method"
    if field.startswith("dasha"):
        return "dasha year length (360 / 365.2422 / 365.25) or Moon longitude"
    if field == "sunrise":
        return "sunrise definition (disc centre vs limb) or timezone"
    return "check definition"


def compare(base, vend):
    rows = []
    bmap = {c["id"]: c for c in base["charts"]}
    for v in vend["charts"]:
        b = bmap.get(v["id"])
        if not b:
            continue
        def add(field, bval, vval, ok, diff=None):
            rows.append({"id": v["id"], "category": b["category"], "field": field, "baseline": bval,
                         "vendor": vval, "diff": diff, "ok": ok,
                         "likely_cause": "" if ok else cause(field, diff or 0, b)})
        for name, pv in v.get("planets", {}).items():
            bp = b["planets"].get(name)
            if bp and "lon" in pv:
                d = angdiff(bp["lon"], pv["lon"])
                add(f"planet:{name}", bp["lon"], pv["lon"], d <= TOL["planet_deg"], round(d, 4))
            if bp and "nakshatra" in pv:
                add(f"nakshatra:{name}", bp["nakshatra"], pv["nakshatra"], bp["nakshatra"] == pv["nakshatra"])
        if "lagna" in v and "lagna" in b:
            d = angdiff(b["lagna"]["lon"], v["lagna"]["lon"])
            add("lagna", b["lagna"]["lon"], v["lagna"]["lon"], d <= TOL["lagna_deg"], round(d, 4))
            add("lagna_sign", b["lagna"]["sign"], v["lagna"].get("sign", ""),
                b["lagna"]["sign"] == v["lagna"].get("sign", b["lagna"]["sign"]))
        if "dasha" in v:
            bm = b["dasha"]["maha"]
            for i, vm in enumerate(v["dasha"].get("maha", [])[:3]):
                if i >= len(bm):
                    break
                add(f"dasha:maha{i}:lord", bm[i]["lord"], vm["lord"], bm[i]["lord"] == vm["lord"])
                if "start" in vm:
                    dd = abs((date.fromisoformat(bm[i]["start"]) - date.fromisoformat(vm["start"])).days)
                    add(f"dasha:maha{i}:start", bm[i]["start"], vm["start"], dd <= TOL["dasha_days"], dd)
                for j, va in enumerate(vm.get("antar", [])[:9]):
                    ba = bm[i]["antar"][j]
                    if "start" in va:
                        dd = abs((date.fromisoformat(ba["start"]) - date.fromisoformat(va["start"])).days)
                        add(f"dasha:maha{i}:antar{j}", ba["start"], va["start"],
                            dd <= TOL["dasha_days"] and ba["lord"] == va.get("lord", ba["lord"]), dd)
        for k in ["tithi", "yoga", "karana", "vara"]:
            if k in v.get("panchang", {}) and k in b["panchang"]:
                add(f"panchang:{k}", b["panchang"][k], v["panchang"][k],
                    b["panchang"][k].lower() == v["panchang"][k].lower())
        if v.get("sunrise_local") and b.get("sunrise_local"):
            d = abs(mins(b["sunrise_local"]) - mins(v["sunrise_local"]))
            add("sunrise", b["sunrise_local"], v["sunrise_local"], d <= TOL["sunrise_min"], round(d, 2))
        if v.get("hora_at_birth") and b.get("hora_at_birth"):
            add("hora", b["hora_at_birth"], v["hora_at_birth"], b["hora_at_birth"] == v["hora_at_birth"])
    return rows


def main():
    base = json.load(open(sys.argv[1]))
    vend = json.load(open(sys.argv[2]))
    rows = compare(base, vend)
    out = sys.argv[3] if len(sys.argv) > 3 else "report.csv"
    with open(out, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()) if rows else ["id"])
        w.writeheader()
        w.writerows(rows)
    fails = [r for r in rows if not r["ok"]]
    print(f"{vend.get('vendor', 'vendor')}: {len(rows) - len(fails)}/{len(rows)} checks passed")
    by = {}
    for r in fails:
        by.setdefault(r["category"], []).append(r)
    for cat, rs in by.items():
        print(f"\n{cat}: {len(rs)} misses")
        for r in rs[:15]:
            print(f"  {r['id']:6} {r['field']:22} base={r['baseline']} vendor={r['vendor']} "
                  f"diff={r['diff']}  -> {r['likely_cause']}")
    sys.exit(1 if any(r["field"].startswith(("nakshatra", "dasha:maha0:lord", "lagna_sign")) for r in fails) else 0)


if __name__ == "__main__":
    main()
