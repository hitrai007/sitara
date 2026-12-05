#!/usr/bin/env python3
"""Builds app/config/firebase.json (the daily note's build values) from the two files Firebase gives
you: app/config/google-services.json (Android) and app/config/GoogleService-Info.plist (iPhone).
Run from the repo root: python3 tools/make_firebase_config.py
The values are not secret (they ship inside every app), but firebase.json stays out of git.
See docs/daily-note.md, section 6."""
import json, plistlib, pathlib, sys

cfg = pathlib.Path(__file__).resolve().parent.parent / "app" / "config"
try:
    g = json.loads((cfg / "google-services.json").read_text())
    ios = plistlib.loads((cfg / "GoogleService-Info.plist").read_bytes())
except FileNotFoundError as e:
    sys.exit(f"Missing {e.filename}. Download it from the Firebase console first (docs/daily-note.md, section 6).")
client = next(c for c in g["client"] if c["client_info"]["android_client_info"]["package_name"] == "today.sitara.app")
out = {
    "FIREBASE_API_KEY": client["api_key"][0]["current_key"],
    "FIREBASE_PROJECT_ID": g["project_info"]["project_id"],
    "FIREBASE_SENDER_ID": g["project_info"]["project_number"],
    "FIREBASE_ANDROID_APP_ID": client["client_info"]["mobilesdk_app_id"],
    "FIREBASE_IOS_APP_ID": ios["GOOGLE_APP_ID"],
    # iPhone uses its own API key; Firebase accepts the Android one for messaging, but keep it exact.
    "FIREBASE_IOS_API_KEY": ios["API_KEY"],
}
if ios.get("BUNDLE_ID") != "today.sitara.app":
    sys.exit(f"GoogleService-Info.plist is for {ios.get('BUNDLE_ID')}, expected today.sitara.app")
(cfg / "firebase.json").write_text(json.dumps(out, indent=2) + "\n")
print(f"Wrote {cfg / 'firebase.json'}")
