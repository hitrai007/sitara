"""Cut the 960 px wide raw captures into the eight 960x1520 screens that frame.js puts in a card.
Run from this folder after capture.js. Pixel offsets fit the 1 to 7 Dec 2026 mocks; re-check them
by eye if the mocks or the layout change."""
import os
from PIL import Image, ImageDraw

PAPER = (0xF6, 0xF2, 0xEC)
H = 1520
os.makedirs("crops", exist_ok=True)

def crop(src, y, out):
    im = Image.open(f"raw/{src}").convert("RGB").crop((0, y, 960, y + H))
    im.save(f"crops/{out}.png")
    return im

crop("jtall.png", 0, "1")        # Today, James, a strong day
crop("mtall.png", 0, "2")        # Meera, a hard day said kindly
crop("mtall.png", 1160, "3")     # The day in parts (stops above Ask Sitara, which is not live yet)
crop("mtall.png", 3140, "4")     # What moved today + a small thing for today
crop("mwhy.png", 4480, "5")      # Why this reading, opened
f = crop("friend.png", 0, "6")   # You and Riya
# Paint out the "How you two really are together" card: a paid fake door (Phase 2), not a live feature.
ImageDraw.Draw(f).rectangle((0, 950, 960, H), fill=PAPER)
f.save("crops/6.png")
crop("yesterday.png", 0, "7")    # Yesterday check-in
crop("share.png", 0, "8")        # Share card
