# Membuat ikon HUD: APAR dan papan kayu (ikon alat lain memakai sprite yang sudah ada).
import os, sys
from PIL import Image, ImageDraw
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/ui"
os.makedirs(OUT, exist_ok=True)
OL = (28, 24, 40, 255)
def C(h): h=h.lstrip('#'); return (int(h[0:2],16),int(h[2:4],16),int(h[4:6],16),255)
def outline(im):
    w,h = im.size; src = im.copy(); sp = src.load(); px = im.load()
    for y in range(h):
        for x in range(w):
            if sp[x,y][3]==0:
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    nx,ny=x+dx,y+dy
                    if 0<=nx<w and 0<=ny<h and sp[nx,ny][3]>0 and sp[nx,ny]!=OL:
                        px[x,y]=OL; break
    return im
# APAR 32x32
im = Image.new('RGBA',(32,32),(0,0,0,0)); d = ImageDraw.Draw(im)
d.rectangle((9,10,21,29), fill=C('d6252a')); d.rectangle((9,10,12,29), fill=C('f0504f')); d.rectangle((19,10,21,29), fill=C('a31a1f'))
d.rectangle((9,16,21,22), fill=C('f2f2f2')); d.rectangle((13,17,17,21), fill=C('d6252a'))
d.rectangle((12,6,18,10), fill=C('3c4254')); d.rectangle((14,3,17,6), fill=C('8a93a8'))
d.rectangle((17,2,25,4), fill=C('3c4254'))
d.line((24,4,27,10), fill=C('3c4254'), width=1); d.line((27,10,27,24), fill=C('3c4254'), width=1)
d.rectangle((10,28,20,30), fill=C('3c4254'))
outline(im).save(os.path.join(OUT,'icon_apar.png'))
# papan kayu 32x32 (diagonal)
im = Image.new('RGBA',(32,32),(0,0,0,0)); d = ImageDraw.Draw(im)
d.polygon([(3,24),(7,28),(29,8),(25,4)], fill=C('8b5a2b'))
d.polygon([(3,24),(25,4),(26,6),(5,25)], fill=C('a8743e'))
d.polygon([(7,28),(29,8),(28,7),(6,26)], fill=C('6a4220'))
d.rectangle((9,22,10,23), fill=C('3c4254')); d.rectangle((22,10,23,11), fill=C('3c4254'))
d.point((15,18), fill=C('6a4220')); d.point((17,16), fill=C('6a4220'))
outline(im).save(os.path.join(OUT,'icon_papan.png'))
print('ok')
