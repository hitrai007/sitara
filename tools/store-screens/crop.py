"""Cut the 960 px wide raw captures into the screens that frame.js puts in a card.

Usage (from this folder, after capture.js):
  python3 crop.py play   -> crops/play/1..8.png, 960x1520 (Google Play, 1080x1920 frames)
  python3 crop.py ios    -> crops/ios/1..8.png,  960x1840 (App Store, 1320x2868 frames)

Pixel offsets fit 1.0.4 and the 3 to 5 Dec 2026 days from make_data.ts; re-check by eye if the mocks or the layout change.
Crops stop short of features that are not live (Ask Sitara answers, paid fake doors)."""
import os
import sys
from PIL import Image, ImageDraw

PAPER = (0xF6, 0xF2, 0xEC)
preset = sys.argv[1] if len(sys.argv) > 1 else "play"

# (output number, raw file, top offset, paper from) per preset. Order is the store order.
# "paper from": a raw y below which the crop is plain paper, so nothing is cut in half at the bottom
# edge and features that are not live stay out (Ask Sitara, "How you two really are together").
PLAY = dict(h=1520, shots=[
    ("1", "jtall.png", 0, 1450),         # Today, a good day (James, London)
    ("2", "mtall.png", 0, None),         # A hard day said kindly (Meera, Delhi)
    ("3", "mtall.png", 1480, 2790),      # The day in parts
    ("4", "jtall.png", 2380, 3850),      # What moved today + one small thing
    ("5", "jwhy.png", 3640, 5060),       # Why this reading, opened
    ("6", "friend.png", 250, None),      # You and Riya: the hour and the day together
    ("7", "yesterday.png", 0, None),     # Yesterday check-in
    ("8", "share_play.png", 0, None),    # Share card
])
# App Store: lead with what is distinct (guideline 4.3(b)): the good hour, then the shared hour.
IOS = dict(h=1840, shots=[
    ("1", "jtall.png", -30, None),
    ("2", "friend.png", 0, 1750),
    ("3", "mtall.png", 0, None),
    ("4", "mtall.png", 1445, 3090),
    ("5", "jtall.png", 2085, 3850),
    ("6", "jwhy.png", 3130, 4870),
    ("7", "yesterday.png", 0, 1820),
    ("8", "share.png", 0, None),
])
cfg = {"play": PLAY, "ios": IOS}[preset]
H = cfg["h"]
out_dir = f"crops/{preset}"
os.makedirs(out_dir, exist_ok=True)
for num, src, y, paper in cfg["shots"]:
    im = Image.open(f"raw/{src}").convert("RGB").crop((0, y, 960, y + H))
    if y < 0:  # a little extra paper on top, so the bottom edge falls between two lines
        ImageDraw.Draw(im).rectangle((0, 0, 960, -y), fill=PAPER)
    if paper is not None and paper - y < H:
        ImageDraw.Draw(im).rectangle((0, paper - y, 960, H), fill=PAPER)
    im.save(f"{out_dir}/{num}.png")
print("cropped", preset)
