"""Builds charts.csv: fixed timezone/DST cases plus generated astro edge cases.
All births are synthetic (no real people)."""
import csv
import os
import sys
from datetime import datetime, timedelta, timezone

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import vedic_baseline as vb  # noqa: E402
swe = vb.swe

COLS = ["id", "category", "label", "date", "time", "place", "lat", "lon", "tz",
        "offset_override", "fold", "why"]

C = {  # place: lat, lon, tz
    "Mumbai": (18.9750, 72.8258, "Asia/Kolkata"), "Kolkata": (22.5726, 88.3639, "Asia/Kolkata"),
    "Delhi": (28.6139, 77.2090, "Asia/Kolkata"), "Chennai": (13.0827, 80.2707, "Asia/Kolkata"),
    "Lahore": (31.5204, 74.3587, "Asia/Karachi"), "Dhaka": (23.8103, 90.4125, "Asia/Dhaka"),
    "Hyderabad": (17.3850, 78.4867, "Asia/Kolkata"), "Pune": (18.5204, 73.8567, "Asia/Kolkata"),
    "Varanasi": (25.3176, 82.9739, "Asia/Kolkata"), "Bengaluru": (12.9716, 77.5946, "Asia/Kolkata"),
    "Kochi": (9.9312, 76.2673, "Asia/Kolkata"),
    "London": (51.5074, -0.1278, "Europe/London"), "Manchester": (53.4808, -2.2426, "Europe/London"),
    "Edinburgh": (55.9533, -3.1883, "Europe/London"), "Leicester": (52.6369, -1.1398, "Europe/London"),
    "Birmingham": (52.4862, -1.8904, "Europe/London"),
    "New York": (40.7128, -74.0060, "America/New_York"), "Phoenix": (33.4484, -112.0740, "America/Phoenix"),
    "Indianapolis": (39.7684, -86.1581, "America/Indiana/Indianapolis"),
    "Chicago": (41.8781, -87.6298, "America/Chicago"), "Los Angeles": (34.0522, -118.2437, "America/Los_Angeles"),
    "Honolulu": (21.3069, -157.8583, "Pacific/Honolulu"), "San Jose": (37.3382, -121.8863, "America/Los_Angeles"),
    "Houston": (29.7604, -95.3698, "America/Chicago"), "Anchorage": (61.2181, -149.9003, "America/Anchorage"),
    "Edison NJ": (40.5187, -74.4121, "America/New_York"),
    "Sydney": (-33.8688, 151.2093, "Australia/Sydney"), "Dubai": (25.2048, 55.2708, "Asia/Dubai"),
    "Singapore": (1.3521, 103.8198, "Asia/Singapore"), "Kathmandu": (27.7172, 85.3240, "Asia/Kathmandu"),
    "Toronto": (43.6532, -79.3832, "America/Toronto"), "Tromso": (69.6496, 18.9560, "Europe/Oslo"),
    "Nairobi": (-1.2921, 36.8219, "Africa/Nairobi"), "Auckland": (-36.8485, 174.7633, "Pacific/Auckland"),
}

FIXED = [
    # id, category, label, date, time, place, override, fold, why
    ("IN01", "India pre-1955", "Mumbai 1940, IANA offset", "1940-03-15", "06:20", "Mumbai", "", 0,
     "Mumbai clocks ran on Bombay Time (+04:51) until 1955; IANA says +05:30. Tests vendor atlas."),
    ("IN01b", "India pre-1955", "Mumbai 1940, Bombay Time", "1940-03-15", "06:20", "Mumbai", "+04:51", 0,
     "Same birth with Bombay Time. Shows how far the chart moves."),
    ("IN02", "India pre-1955", "Kolkata 1944 war time", "1944-11-02", "21:45", "Kolkata", "", 0,
     "IANA applies war time +06:30. Calcutta local time practice differs in some atlases."),
    ("IN03", "India pre-1955", "Delhi 1943 war time", "1943-08-15", "10:10", "Delhi", "", 0,
     "War time +06:30 (Sep 1942 to Oct 1945)."),
    ("IN04", "India pre-1955", "Chennai 1935 pre-dawn", "1935-01-26", "04:30", "Chennai", "", 0,
     "Before sunrise: Vedic weekday and hora belong to the previous day."),
    ("IN05", "India pre-1955", "Lahore 1946 pre-partition", "1946-07-08", "14:00", "Lahore", "", 0,
     "Pre-partition city now in Pakistan; needs Asia/Karachi history."),
    ("IN06", "India pre-1955", "Dhaka 1931", "1931-12-01", "18:40", "Dhaka", "", 0,
     "Pre-partition Bengal; Asia/Dhaka history."),
    ("IN07", "India pre-1955", "Hyderabad 1920", "1920-05-10", "11:00", "Hyderabad", "", 0,
     "Princely state; local time practice uncertain, IANA gives IST."),
    ("IN08", "India pre-1955", "Mumbai 1952 near midnight", "1952-09-09", "23:50", "Mumbai", "", 0,
     "Bombay Time still in use; 39 min error crosses midnight and changes the date."),
    ("IN09", "India pre-1955", "Pune 1948", "1948-02-01", "08:15", "Pune", "", 0,
     "Bombay Presidency; likely Bombay Time, IANA says IST."),
    ("IN10", "India pre-1955", "Varanasi 1900", "1900-04-14", "07:00", "Varanasi", "", 0,
     "Before IST (1906). IANA uses Madras Time +05:21:10; local mean time was about +05:32."),
    ("IN11", "India pre-1955", "Kolkata 1947 just after midnight", "1947-08-15", "00:05", "Kolkata", "", 0,
     "Midnight date boundary plus Calcutta Time question."),
    ("IN12", "India modern", "Delhi 1985", "1985-10-21", "13:20", "Delhi", "", 0, "Plain control case."),
    ("IN13", "India modern", "Bengaluru leap day near sunrise", "1992-02-29", "05:55", "Bengaluru", "", 0,
     "Leap day and close to sunrise."),
    ("IN14", "India modern", "Mumbai exact midnight", "2001-01-01", "00:00", "Mumbai", "", 0,
     "00:00 exactly; date handling."),
    ("IN15", "India modern", "Kochi 2010", "2010-07-20", "16:45", "Kochi", "", 0, "Plain control, south India."),
    ("IN16", "India modern", "Pune time unknown", "1995-06-01", "", "Pune", "", 0,
     "No birth time: Moon sign only path (D9, D31)."),
    ("IN17", "India modern", "Delhi 1971 war", "1971-12-10", "20:30", "Delhi", "", 0,
     "Some astrologers apply war time in 1962, 1965, 1971; IANA does not."),
    ("UK01", "UK", "London 1944 double summer time", "1944-06-06", "03:00", "London", "", 0,
     "British Double Summer Time, UTC+2."),
    ("UK02", "UK", "London 1969 winter on BST", "1969-12-20", "10:00", "London", "", 0,
     "British Standard Time experiment, UTC+1 all year 1968 to 1971."),
    ("UK03", "UK", "Manchester fall-back hour, first", "1990-10-28", "01:30", "Manchester", "", 0,
     "Clock time happens twice. First occurrence (BST)."),
    ("UK03b", "UK", "Manchester fall-back hour, second", "1990-10-28", "01:30", "Manchester", "", 1,
     "Second occurrence (GMT). Must ask the user or flag."),
    ("UK04", "UK", "Edinburgh spring-forward gap", "2001-03-25", "01:30", "Edinburgh", "", 0,
     "Clock time that never existed. App must catch it."),
    ("UK05", "UK", "Leicester 1988", "1988-08-12", "19:20", "Leicester", "", 0, "Plain BST case."),
    ("UK06", "UK", "London 2015 GMT", "2015-02-14", "08:00", "London", "", 0, "Plain GMT control."),
    ("UK07", "UK", "Birmingham 1947 double summer", "1947-04-20", "12:00", "Birmingham", "", 0,
     "1947 Double Summer Time."),
    ("US01", "US", "New York 1943 war time", "1943-02-10", "07:00", "New York", "", 0,
     "Eastern War Time, UTC-4 in winter."),
    ("US02", "US", "Phoenix no DST", "1990-07-01", "12:00", "Phoenix", "", 0,
     "Arizona skips DST. A naive DST rule breaks this."),
    ("US03", "US", "Indianapolis 1975", "1975-06-15", "09:00", "Indianapolis", "", 0,
     "Indiana did not observe DST then."),
    ("US04", "US", "Chicago fall-back hour, first", "2007-11-04", "01:30", "Chicago", "", 0,
     "Ambiguous hour, CDT occurrence."),
    ("US04b", "US", "Chicago fall-back hour, second", "2007-11-04", "01:30", "Chicago", "", 1,
     "Ambiguous hour, CST occurrence."),
    ("US05", "US", "Los Angeles spring-forward gap", "2006-04-02", "02:30", "Los Angeles", "", 0,
     "Nonexistent local time."),
    ("US06", "US", "Honolulu 1940", "1940-01-15", "14:00", "Honolulu", "", 0, "Old UTC-10:30 offset."),
    ("US07", "US", "San Jose 1998", "1998-09-01", "22:15", "San Jose", "", 0, "Plain PDT case."),
    ("US08", "US", "Houston 1983", "1983-03-03", "03:03", "Houston", "", 0, "Pre-dawn, CST."),
    ("US09", "US", "Anchorage 1965", "1965-05-05", "12:00", "Anchorage", "", 0,
     "Alaska used UTC-10 then."),
    ("US10", "US", "Edison NJ 2012", "2012-12-21", "06:30", "Edison NJ", "", 0, "Plain EST, pre-dawn."),
    ("GL01", "Global", "Sydney southern DST", "1999-01-10", "09:00", "Sydney", "", 0, "DST in January."),
    ("GL02", "Global", "Dubai 1988", "1988-04-04", "04:44", "Dubai", "", 0, "Gulf diaspora, no DST."),
    ("GL03", "Global", "Singapore 1943 occupation", "1943-05-01", "10:00", "Singapore", "", 0,
     "Tokyo time (+09:00) during occupation."),
    ("GL04", "Global", "Kathmandu 1980", "1980-01-15", "12:00", "Kathmandu", "", 0,
     "Nepal was +05:30 before 1986, +05:45 after."),
    ("GL05", "Global", "Toronto 1974", "1974-01-20", "08:00", "Toronto", "", 0,
     "US had emergency winter DST in Jan 1974; Toronto did too. Tests zone history."),
    ("GL06", "Global", "Tromso polar night", "1990-12-21", "12:00", "Tromso", "", 0,
     "No sunrise: panchang day, hora and Rahu Kaal undefined."),
    ("GL07", "Global", "Nairobi equator", "1970-07-07", "07:07", "Nairobi", "", 0, "Equator control."),
    ("GL08", "Global", "Auckland 2020", "2020-03-01", "20:00", "Auckland", "", 0, "NZ DST, far east."),
]


def row(id_, cat, label, date, time, place, override="", fold=0, why=""):
    lat, lon, tz = C[place]
    return dict(id=id_, category=cat, label=label, date=date, time=time, place=place, lat=lat,
                lon=lon, tz=tz, offset_override=override, fold=fold, why=why)


def to_local(utc, place):
    from zoneinfo import ZoneInfo
    return utc.astimezone(ZoneInfo(C[place][2]))


def find_crossing(f, t0, t1, step_min=10):
    """First UTC time in [t0, t1] where f(jd) jumps (integer-valued)."""
    t = t0
    prev = f(vb.jd_from_utc(t))
    while t < t1:
        t2 = t + timedelta(minutes=step_min)
        cur = f(vb.jd_from_utc(t2))
        if cur != prev:
            lo, hi = t, t2
            while (hi - lo).total_seconds() > 1:
                mid = lo + (hi - lo) / 2
                if f(vb.jd_from_utc(mid)) == prev:
                    lo = mid
                else:
                    hi = mid
            return hi
        t, prev = t2, cur
    return None


def moon_nak(jd):
    return int(vb.sid_lon(jd, swe.MOON)[0] // vb.NAK)


def moon_sign(jd):
    return int(vb.sid_lon(jd, swe.MOON)[0] // 30)


def sun_sign(jd):
    return int(vb.sid_lon(jd, swe.SUN)[0] // 30)


def generated():
    out = []
    utc = timezone.utc
    # ED01/02: Moon nakshatra boundary in Delhi, 2 min either side.
    x = find_crossing(moon_nak, datetime(1996, 8, 1, tzinfo=utc), datetime(1996, 8, 3, tzinfo=utc))
    for id_, d, txt in [("ED01", 2, "2 min after"), ("ED02", -2, "2 min before")]:
        lt = to_local(x + timedelta(minutes=d), "Delhi")
        out.append(row(id_, "Edge", f"Moon nakshatra boundary, {txt}", lt.date().isoformat(),
                       lt.strftime("%H:%M"), "Delhi",
                       why="Moon sits on a nakshatra edge: mahadasha lord flips with tiny time or ayanamsa error."))
    # ED03: Lagna sign cusp, London.
    lat, lon, _ = C["London"]
    def lagna_sign(jd):
        return int((swe.houses_ex(jd, lat, lon, b"W", swe.FLG_SIDEREAL)[1][0] % 360) // 30)
    x = find_crossing(lagna_sign, datetime(2003, 5, 5, 8, tzinfo=utc), datetime(2003, 5, 5, 12, tzinfo=utc), 5)
    lt = to_local(x + timedelta(minutes=1), "London")
    out.append(row("ED03", "Edge", "Lagna on sign cusp, 1 min after", lt.date().isoformat(),
                   lt.strftime("%H:%M"), "London", why="Ascendant 0.25 deg into a sign."))
    # ED04/05: Moon changes sign that local day (Mumbai).
    x = find_crossing(moon_sign, datetime(1999, 3, 10, tzinfo=utc), datetime(1999, 3, 14, tzinfo=utc))
    lt = to_local(x, "Mumbai")
    out.append(row("ED04", "Edge", "Moon changes sign today, time unknown", lt.date().isoformat(), "",
                   "Mumbai", why="Unknown time on a sign-change day (D43): app must offer both Moon signs."))
    lt5 = to_local(x + timedelta(minutes=5), "Mumbai")
    out.append(row("ED05", "Edge", "Born 5 min after Moon changed sign", lt5.date().isoformat(),
                   lt5.strftime("%H:%M"), "Mumbai", why="Moon sign flips with 5 min clock error."))
    # ED06/07: Sunrise boundary in Delhi.
    from zoneinfo import ZoneInfo
    mid = datetime(2005, 9, 9, tzinfo=ZoneInfo("Asia/Kolkata")).astimezone(utc)
    rise, _ = vb.sun_events(vb.jd_from_utc(mid), *C["Delhi"][:2])
    r = vb.utc_from_jd(rise)
    for id_, d, txt in [("ED06", 1, "1 min after"), ("ED07", -1, "1 min before")]:
        lt = to_local(r + timedelta(minutes=d), "Delhi")
        out.append(row(id_, "Edge", f"Sunrise, {txt}", lt.date().isoformat(), lt.strftime("%H:%M"),
                       "Delhi", why="Vedic weekday and hora flip at sunrise; sunrise definition matters."))
    # ED08: Sun sign change (sankranti) Chennai.
    x = find_crossing(sun_sign, datetime(2000, 4, 12, tzinfo=utc), datetime(2000, 4, 15, tzinfo=utc))
    lt = to_local(x + timedelta(minutes=20), "Chennai")
    out.append(row("ED08", "Edge", "Sun just entered a sign (sankranti)", lt.date().isoformat(),
                   lt.strftime("%H:%M"), "Chennai", why="Sun 0.01 deg into a sign; ayanamsa variant sensitive."))
    return out


def main():
    rows = [row(*r[:6], override=r[6], fold=r[7], why=r[8]) for r in FIXED] + generated()
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "charts.csv")
    with open(path, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=COLS)
        w.writeheader()
        w.writerows(rows)
    print(f"wrote {len(rows)} charts to {path}")


if __name__ == "__main__":
    main()
