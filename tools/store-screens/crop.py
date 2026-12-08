"""Cut the 960 px wide raw captures into the screens that frame.js puts in a card (7 Dec 2026 layout).

Usage (from this folder, after capture.js): python3 crop.py  -> crops/ios/1..8.png (960x1840) and
crops/play/1..8.png (960x1520). Offsets are in logical px (412 wide) for the v0.9.7 layout and the
engine's preview readings; re-check by eye if the layout or the readings change. Painted areas hide
not-live features: the paid "How you two really are together" door and Ask Sitara."""
import os,sys
from PIL import Image, ImageDraw
PAPER=(0xF6,0xF2,0xEC); k=960/412
def crop(src,y,hpx,paint=None):
    im=Image.open('raw/'+src).convert('RGB'); Y=round(y*k)
    c=im.crop((0,Y,960,Y+hpx))
    if paint is not None and round(paint*k)-Y < hpx:
        ImageDraw.Draw(c).rectangle((0,round(paint*k)-Y,960,hpx),fill=PAPER)
    return c
def run(preset,h,shots):
    os.makedirs('crops/'+preset,exist_ok=True)
    for i,(src,y,paint) in enumerate(shots,1): crop(src,y,h,paint).save(f'crops/{preset}/{i}.png')
IOS=[('f_jtall.png',0,None),('f_friend.png',0,470),('f_mtall.png',0,None),('f_mtall.png',612,None),
     ('f_jtall.png',852,1592),('f_why.png',1290,2048),('f_yest.png',0,680),('f_share.png',0,None)]
PLAY=[('f_jtall.png',0,None),('f_mtall.png',0,None),('f_mtall.png',612,None),('f_jtall.png',990,1592),
      ('f_why.png',1490,2048),('f_friend.png',0,470),('f_yest.png',0,640),('f_share.png',120,None)]
run('ios',1840,IOS); run('play',1520,PLAY); print('ok')
