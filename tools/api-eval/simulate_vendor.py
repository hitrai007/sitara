"""Self-test for compare.py: fake vendors that differ from the baseline in known ways."""
import csv, json, sys
import os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vedic_baseline as vb
rows = list(csv.DictReader(open("charts.csv")))
def run(name, sid=None, node="mean", year=365.25, drop_override=False):
    vb.swe.set_sid_mode(sid if sid is not None else vb.swe.SIDM_LAHIRI)
    vb.YEAR_DAYS = year
    out = []
    for r in rows:
        r = dict(r)
        if drop_override: r["offset_override"] = ""
        out.append(vb.compute(r, node))
    json.dump({"vendor": name, "charts": out}, open(f"sim_{name}.json", "w"))
    vb.swe.set_sid_mode(vb.swe.SIDM_LAHIRI); vb.YEAR_DAYS = 365.25
run("true_chitrapaksha", sid=vb.swe.SIDM_TRUE_CITRA)
run("true_node", node="true")
run("year360", year=360)
run("iana_only", drop_override=True)
