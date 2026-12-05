"""Cut the 960 px wide raw captures into the screens that frame.js puts in a card.

Usage (from this folder, after capture.js):
  python3 crop.py play   -> crops/play/1..8.png, 960x1520 (Google Play, 1080x1920 frames)
  python3 crop.py ios    -> crops/ios/1..8.png,  960x1840 (App Store, 1320x2868 frames)

Pixel offsets fit the 1 to 7 Dec 2026 mocks; re-check by eye if the mocks or the layout change.
Crops stop short of features that are not live (Ask Sitara answers, paid fake doors)."""
import os
import sys
from PIL import Image, ImageDraw

PAPER = (0xF6, 0xF2, 0xEC)
preset = sys.argv[1] if len(sys.argv) > 1 else "play"

# (output number, raw file, top offset) per preset. Order is the store order.
PLAY = dict(h=1520, shots=[
    ("1", "jtall.png", 0),        # Today, a strong day (James, London)
    ("2", "mtall.png", 0),        # A hard day said kindly (Meera, Delhi)
    ("3", "mtall.png", 1160),     # The day in parts (stops above Ask Sitara)
    ("4", "mtall.png", 3140),     # What moved today + a small thing for today
    ("5", "mwhy.png", 4480),      # Why this reading, opened
    ("6", "friend.png", 0),       # You and Riya
    ("7", "yesterday.png", 0),    # Yesterday check-in
    ("8", "share.png", 0),        # Share card
])
# App Store: lead with what is distinct (guideline 4.3(b)): the good hour, then the shared hour.
IOS = dict(h=1840, shots=[
    ("1", "jtall.png", 0),
    ("2", "friend.png", 0),
    ("3", "mtall.png", 0),
    ("4", "mtall.png", 850),
    ("5", "mtall.png", 3140),
    ("6", "mwhy.png", 4400),
    ("7", "yesterday.png", 0),
    ("8", "share.png", 0),
])
cfg = {"play": PLAY, "ios": IOS}[preset]
H = cfg["h"]
out_dir = f"crops/{preset}"
os.makedirs(out_dir, exist_ok=True)
for num, src, y in cfg["shots"]:
    im = Image.open(f"raw/{src}").convert("RGB").crop((0, y, 960, y + H))
    if src == "friend.png":
        # Paint out "How you two really are together": a paid fake door (Phase 2), not a live feature.
        ImageDraw.Draw(im).rectangle((0, 950, 960, H), fill=PAPER)
    im.save(f"{out_dir}/{num}.png")
print("cropped", preset)
