import sys, random, os
from PIL import Image, ImageDraw
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rnd = random.Random(7)
OL = (28, 24, 40, 255)
def C(h, a=255):
    h = h.lstrip('#'); return (int(h[0:2],16), int(h[2:4],16), int(h[4:6],16), a)
CON = [C('9aa0a8'), C('7d838c'), C('5c626b'), C('b8bec6')]
BRICK = [C('b5654a'), C('8f4a38'), C('d08a6a')]
WOOD = [C('8b5a2b'), C('6a4220'), C('a8743e')]
def new(w, h): 
    im = Image.new('RGBA', (w, h), (0,0,0,0)); return im, ImageDraw.Draw(im)
def save(im, name): im.save(os.path.join(OUT, name))
def outline(im):
    w,h = im.size; px = im.load(); src = im.copy(); sp = src.load()
    for y in range(h):
        for x in range(w):
            if sp[x,y][3] == 0:
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    nx,ny = x+dx,y+dy
                    if 0<=nx<w and 0<=ny<h and sp[nx,ny][3] > 0 and sp[nx,ny] != OL:
                        px[x,y] = OL; break
    return im
def speckle(d, box, cols, n):
    x0,y0,x1,y1 = box
    for _ in range(n):
        d.point((rnd.randint(x0,x1), rnd.randint(y0,y1)), fill=rnd.choice(cols))

# ---- rubble piles (3 variants) 32x28
for i,(w,h) in enumerate([(32,24),(32,30),(32,18)]):
    im,d = new(w,h)
    pts = [(0,h-1),(3,h-8-i*2),(9,h-14-i*3),(16,2+ (2-i)*2),(23,h-13-i*2),(29,h-7),(w-1,h-1)]
    d.polygon(pts, fill=CON[0])
    d.polygon([(8,h-1),(12,h-10),(19,h-12),(24,h-1)], fill=CON[1])
    d.rectangle((2,h-5,12,h-1), fill=CON[2]); d.rectangle((18,h-6,28,h-1), fill=BRICK[1])
    d.rectangle((20,h-9,26,h-6), fill=BRICK[0]); d.rectangle((5,h-10,9,h-8), fill=CON[3])
    d.line((14,3+(2-i)*2,22,h-6), fill=C('5b3a29'), width=1)   # rebar
    d.line((10,h-12,5,h-20 if h>20 else h-16), fill=C('7b4a2c'), width=1)
    speckle(d,(2,h-12,w-3,h-2),[CON[3],CON[2]],14)
    save(outline(im), f'rubble_{i}.png')

# ---- concrete slab with rebar 64x20
im,d = new(64,20)
d.rectangle((0,4,63,16), fill=CON[0]); d.rectangle((0,4,63,6), fill=CON[3]); d.rectangle((0,14,63,16), fill=CON[2])
for x in (10,22,36,50): d.line((x,6,x-4,14), fill=CON[2])
for x in (-2,6,14): d.line((x+60,8,x+66,2), fill=C('7b4a2c'))
d.line((0,10,6,10), fill=C('7b4a2c')); d.line((58,12,63,12), fill=C('7b4a2c'))
speckle(d,(1,5,62,15),[CON[1],CON[3]],30)
save(outline(im),'slab.png')

# ---- tall slab (blocks tunnel, heavy) 32x48
im,d = new(32,48)
d.rectangle((2,0,29,47), fill=CON[0]); d.rectangle((2,0,6,47), fill=CON[3]); d.rectangle((26,0,29,47), fill=CON[2])
d.line((10,0,18,20), fill=CON[2]); d.line((18,20,12,34), fill=CON[2]); d.line((12,34,20,47), fill=CON[2])
d.line((20,2,28,-1), fill=C('7b4a2c')); d.line((8,44,14,47), fill=C('7b4a2c'))
speckle(d,(7,1,25,46),[CON[1],CON[3]],40)
save(outline(im),'slab_tall.png')

# ---- ground tiles 32x32: asphalt/floor chunk top, and crack/edge
im,d = new(32,32)
d.rectangle((0,0,31,31), fill=C('6b6f78')); d.rectangle((0,0,31,3), fill=C('8d929b')); d.rectangle((0,4,31,4), fill=C('4d5058'))
speckle(d,(0,6,31,31),[C('5e626b'),C('7a7f88'),C('565a62')],70)
save(im,'ground_tile.png')
im,d = new(32,32)
d.rectangle((0,0,31,31), fill=C('6b6f78')); d.rectangle((0,0,31,3), fill=C('8d929b'))
speckle(d,(0,6,31,31),[C('5e626b'),C('7a7f88')],50)
pts=[(14,0),(17,6),(13,12),(18,19),(14,25),(17,31)]
d.line(pts, fill=C('15121c'), width=2)
d.line([(16,8),(24,12),(27,18)], fill=C('15121c')); d.line([(14,18),(7,22)], fill=C('15121c'))
save(im,'ground_cracked.png')
# gap edge (broken chunk hanging) 32x32
im,d = new(32,32)
d.polygon([(0,0),(31,0),(31,10),(24,16),(26,24),(14,31),(8,22),(0,18)], fill=C('6b6f78'))
d.rectangle((0,0,31,3), fill=C('8d929b'))
speckle(d,(0,5,30,28),[C('5e626b'),C('4d5058')],30)
save(outline(im),'ground_broken.png')

# ---- crowbar 32x32
im,d = new(32,32)
d.line((8,26,22,8), fill=C('3c4254'), width=3); d.line((9,25,22,9), fill=C('8a93a8'), width=1)
d.line((22,8,27,10), fill=C('3c4254'), width=3); d.line((22,8,26,5), fill=C('3c4254'), width=2)
d.rectangle((7,25,9,27), fill=C('c9382e'))
save(outline(im),'crowbar.png')
# ---- hydraulic jack 32x32
im,d = new(32,32)
d.rectangle((6,24,26,28), fill=C('3c4254')); d.rectangle((10,10,22,24), fill=C('d6572a')); d.rectangle((10,10,12,24), fill=C('f08a4b'))
d.rectangle((14,4,18,10), fill=C('aab2c4')); d.rectangle((8,2,24,5), fill=C('3c4254'))
d.line((22,18,29,12), fill=C('3c4254'), width=2); d.rectangle((13,15,19,17), fill=C('28303f'))
save(outline(im),'jack.png')
# ---- plank / papan 40x12
im,d = new(40,12)
d.rectangle((0,3,39,9), fill=WOOD[0]); d.rectangle((0,3,39,4), fill=WOOD[2]); d.rectangle((0,8,39,9), fill=WOOD[1])
for x in (4,14,26,35): d.point((x,6), fill=WOOD[1])
d.rectangle((2,3,3,9), fill=C('3c4254')); d.rectangle((36,3,37,9), fill=C('3c4254'))
save(outline(im),'plank.png')
# ---- stretcher 40x14
im,d = new(40,14)
d.rectangle((1,5,38,10), fill=C('e8c25a')); d.rectangle((1,5,38,6), fill=C('f5dc8a'))
d.rectangle((0,3,2,12), fill=C('3c4254')); d.rectangle((37,3,39,12), fill=C('3c4254'))
d.rectangle((6,2,14,5), fill=C('f2f2f2'))
save(outline(im),'stretcher.png')

# ---- falling rock sheet 4x(16x16)
sh,_ = new(64,16)
for i in range(4):
    im,d = new(16,16)
    pts=[(8,1),(14,5),(13,12),(7,15),(2,11),(2,5)]
    d.polygon(pts, fill=CON[0]); d.polygon([(8,1),(14,5),(8,8)], fill=CON[3]); d.polygon([(7,15),(13,12),(8,8),(2,11)], fill=CON[2])
    if i%2: d.line((4,5,10,10), fill=CON[2])
    sh.paste(outline(im),(i*16,0))
save(sh,'falling_rock.png')
# ---- dust puff sheet 4 frames 32x32
sh,_ = new(128,32)
for i in range(4):
    im,d = new(32,32)
    r = 6+i*3; a = 200-i*45
    for (cx,cy,rr) in [(16,20,r),(10,22,r-3),(22,22,r-2),(16,14,r-4)]:
        d.ellipse((cx-rr,cy-rr//1.5,cx+rr,cy+rr//1.5), fill=(190,175,150,max(a,30)))
    sh.paste(im,(i*32,0))
save(sh,'dust.png')
# ---- warning marker (red triangle) 16x16 x2 frames
sh,_ = new(32,16)
for i,col in enumerate([C('e83a3a'),C('ffd166')]):
    im,d = new(16,16)
    d.polygon([(8,1),(15,14),(1,14)], fill=col); d.rectangle((7,5,8,10), fill=OL); d.rectangle((7,12,8,13), fill=OL)
    sh.paste(outline(im),(i*16,0))
save(sh,'warning.png')

# ---- tent posko 96x64
im,d = new(96,64)
d.polygon([(0,26),(48,2),(95,26)], fill=C('e8ebf0')); d.polygon([(0,26),(48,2),(48,26)], fill=C('d6dae2'))
for x in range(6,96,16): d.polygon([(x,25),(x+8,25),(48,2)], fill=C('d6552a')) if False else None
d.polygon([(8,25),(48,2),(60,8),(24,25)], fill=C('d6552a'))
d.polygon([(48,2),(95,26),(78,26),(48,10)], fill=C('d6552a'))
d.rectangle((6,26,89,60), fill=C('f4f4f6')); d.rectangle((6,26,89,29), fill=C('d6552a'))
d.rectangle((12,32,24,60), fill=C('3c4254')); d.rectangle((72,32,84,60), fill=C('3c4254'))
d.rectangle((36,36,58,52), fill=C('ffffff')); d.rectangle((45,38,49,50), fill=C('d6252a')); d.rectangle((40,42,54,46), fill=C('d6252a'))
d.rectangle((6,60,89,63), fill=C('8d929b'))
save(outline(im),'tent.png')
# ---- flag pole 16x48
im,d = new(16,48)
d.rectangle((2,2,3,47), fill=C('8a93a8')); d.polygon([(4,3),(15,6),(4,12)], fill=C('d6252a'))
save(outline(im),'flag.png')
# ---- evacuation sign 32x32 (EVAKUASI hijau)
im,d = new(32,32)
d.rectangle((2,2,29,22), fill=C('2e9a52')); d.rectangle((2,2,29,4), fill=C('4ac777'))
d.rectangle((14,22,17,31), fill=C('8a93a8'))
d.rectangle((6,10,22,12), fill=C('ffffff')); d.polygon([(20,7),(27,11),(20,16)], fill=C('ffffff'))
save(outline(im),'sign_evac.png')
# ---- stars 32x32
for name,fill,hi in (('star_full',C('ffc83d'),C('fff0a8')),('star_empty',C('3b4256'),C('4d556c'))):
    im,d = new(32,32)
    import math
    pts=[]
    for k in range(10):
        ang = -math.pi/2 + k*math.pi/5; r = 14 if k%2==0 else 6
        pts.append((16+r*math.cos(ang), 17+r*math.sin(ang)))
    d.polygon(pts, fill=fill); d.polygon([pts[0],pts[1],(16,17),pts[9]], fill=hi)
    save(outline(im),name+'.png')
# ---- radio 16x24 (2 frames blinking)
sh,_ = new(32,24)
for i in range(2):
    im,d = new(16,24)
    d.line((11,0,11,5), fill=C('3c4254')); d.rectangle((3,5,13,23), fill=C('2b3a6b')); d.rectangle((5,7,11,12), fill=C('7fd3ff'))
    d.rectangle((5,15,6,16), fill=C('e83a3a') if i else C('5a2a2a')); d.rectangle((9,15,10,16), fill=C('ffd166'))
    d.rectangle((5,19,11,21), fill=C('1a2342'))
    sh.paste(outline(im),(i*16,0))
save(sh,'radio.png')

# ================= classroom (cutscene) =================
# blackboard 96x48
im,d = new(96,48)
d.rectangle((0,0,95,47), fill=WOOD[1]); d.rectangle((3,3,92,41), fill=C('2f5a46')); d.rectangle((3,3,92,5), fill=C('3d7058'))
d.line((12,14,50,14), fill=(235,235,235,255)); d.line((12,22,64,22), fill=(235,235,235,255)); d.line((12,30,40,30), fill=(235,235,235,255))
d.rectangle((6,42,90,46), fill=WOOD[0]); d.rectangle((60,41,66,43), fill=(240,240,240,255))
save(outline(im),'blackboard.png')
# desk (with chair) 40x32
im,d = new(40,32)
d.rectangle((2,10,30,14), fill=WOOD[2]); d.rectangle((2,13,30,14), fill=WOOD[1]); d.rectangle((4,14,5,28), fill=C('4a4a56')); d.rectangle((27,14,28,28), fill=C('4a4a56'))
d.rectangle((32,12,34,26), fill=WOOD[1]); d.rectangle((24,18,34,20), fill=WOOD[0]); d.rectangle((24,20,25,28), fill=WOOD[1]); d.rectangle((33,20,34,28), fill=WOOD[1])
d.rectangle((8,8,14,10), fill=C('4a7fd6')); d.rectangle((16,7,20,10), fill=C('ffffff'))
save(outline(im),'desk.png')
# teacher desk 56x34
im,d = new(56,34)
d.rectangle((1,8,54,14), fill=WOOD[0]); d.rectangle((1,8,54,9), fill=WOOD[2]); d.rectangle((3,14,10,31), fill=WOOD[1]); d.rectangle((45,14,52,31), fill=WOOD[1])
d.rectangle((14,4,24,8), fill=C('c9382e')); d.rectangle((30,2,38,8), fill=C('f2f2f2'))
save(outline(im),'teacher_desk.png')
# window 48x56 (day sky)
im,d = new(48,56)
d.rectangle((0,0,47,55), fill=C('8f6a45')); d.rectangle((4,4,43,51), fill=C('9fd8ff'))
d.rectangle((4,4,43,12), fill=C('c7ecff')); d.rectangle((22,4,25,51), fill=C('8f6a45')); d.rectangle((4,26,43,29), fill=C('8f6a45'))
d.ellipse((30,10,38,18), fill=C('fff3a0'))
save(outline(im),'window.png')
# clock 16x16
im,d = new(16,16)
d.ellipse((0,0,15,15), fill=C('f2f2f2')); d.ellipse((1,1,14,14), outline=C('3c4254')); d.line((8,8,8,3), fill=OL); d.line((8,8,12,8), fill=OL)
save(outline(im),'clock.png')
# lamp 24x16
im,d = new(24,16)
d.line((12,0,12,5), fill=C('3c4254')); d.polygon([(2,14),(6,5),(18,5),(22,14)], fill=C('e8e8ee')); d.rectangle((6,13,18,15), fill=C('fff3a0'))
save(outline(im),'lamp.png')
# bookshelf 40x64
im,d = new(40,64)
d.rectangle((0,0,39,63), fill=WOOD[1])
for r in range(4):
    y=3+r*15; d.rectangle((3,y,36,y+12), fill=C('4a3320'))
    x=4
    while x<34:
        w=rnd.randint(3,5); col=rnd.choice([C('d6552a'),C('4a7fd6'),C('2e9a52'),C('e8c25a'),C('9b5fc0')])
        d.rectangle((x,y+2+rnd.randint(0,2),x+w,y+12), fill=col); x+=w+1
save(outline(im),'bookshelf.png')
# ceiling chunk 3 variants
for i,(w,h) in enumerate([(40,24),(28,20),(20,16)]):
    im,d = new(w,h)
    d.polygon([(0,h//3),(w//3,0),(w-4,3),(w-1,h-6),(w//2,h-1),(3,h-4)], fill=C('d9d6cf'))
    d.polygon([(w//2,h-1),(w-1,h-6),(w-4,3),(w//2,h//2)], fill=C('b4b0a8'))
    d.line((4,h//2,w//2,h//3), fill=C('8d8a82')); speckle(d,(3,3,w-4,h-4),[C('b4b0a8'),C('ffffff')],10)
    save(outline(im),f'ceiling_chunk_{i}.png')
# big fallen concrete beam 72x28 (cutscene: menimpa siswa)
im,d = new(72,28)
d.polygon([(0,14),(10,2),(66,4),(71,16),(60,27),(6,26)], fill=CON[0]); d.polygon([(0,14),(10,2),(66,4),(30,12)], fill=CON[3])
d.polygon([(6,26),(60,27),(71,16),(40,18)], fill=CON[2]); d.line((20,6,26,24), fill=CON[2]); d.line((44,6,38,22), fill=CON[2])
d.line((62,10,71,4), fill=C('7b4a2c'), width=2); d.line((0,20,-3,22), fill=C('7b4a2c'))
speckle(d,(4,5,66,24),[CON[1],CON[3]],40)
save(outline(im),'beam_fallen.png')
# wall crack overlay 48x64
im,d = new(48,64)
pts=[(24,0),(20,10),(27,20),(18,30),(25,42),(19,52),(23,63)]
d.line(pts, fill=C('2a2330'), width=2)
for p,q in (((27,20),(38,26)),((18,30),(8,36)),((25,42),(36,48))): d.line((p,q), fill=C('2a2330'))
save(im,'wall_crack.png')
# school facade tile 64x96 (outdoor, level backdrop) + ruined variant
def facade(ruined):
    im,d = new(64,96)
    d.rectangle((0,0,63,95), fill=C('e6dcc4')); d.rectangle((0,0,63,5), fill=C('b5654a')); d.rectangle((0,88,63,95), fill=C('8d929b'))
    for (x,y) in ((6,14),(36,14),(6,52),(36,52)):
        d.rectangle((x,y,x+21,y+28), fill=C('3c4254')); d.rectangle((x+2,y+2,x+19,y+26), fill=C('7fb4d8'))
        d.line((x+10,y+2,x+10,y+26), fill=C('3c4254')); d.line((x+2,y+14,x+19,y+14), fill=C('3c4254'))
    if ruined:
        d.polygon([(0,0),(63,0),(63,14),(44,24),(50,40),(30,48),(34,60),(14,64),(0,50)], fill=(0,0,0,0))
        d.line([(44,24),(50,40),(30,48),(34,60),(14,64)], fill=C('2a2330'), width=1)
        d.line([(10,70),(24,88)], fill=C('2a2330')); d.line([(52,60),(58,92)], fill=C('2a2330'))
        d.rectangle((6,52,27,80), fill=C('241e2c')) if False else None
    return outline(im)
save(facade(False),'school_wall.png'); save(facade(True),'school_wall_ruined.png')
# sun/sky not needed. Done.
print('ok', len(os.listdir(OUT)))
