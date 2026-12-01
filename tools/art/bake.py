"""Bake the 1.0.1 sprite set from the two master paintings and the original frame sheets."""
from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageOps, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "game/assets"
ART = Path(__file__).resolve().parent
NEAREST = Image.Resampling.NEAREST
painted = set()

def write(path, image):
    path = ASSETS / path
    image.save(path, optimize=True)
    painted.add(path)

def atlas(name):
    pixels = np.asarray(Image.open(ART / (name + ".png")).convert("RGB")).astype(int)
    r, g, b = pixels.transpose(2, 0, 1)
    transparent = (r > g + 45) & (b > g + 45) & (r > 120) & (b > 120)
    image = Image.fromarray(pixels.astype("uint8")).convert("RGBA")
    image.putalpha(Image.fromarray((~transparent).astype("uint8") * 255))
    return image

def extract(image, rect):
    bounds = tuple(round(v * (image.width if i % 2 == 0 else image.height)) for i, v in enumerate(rect))
    part = image.crop(bounds)
    return part.crop(part.getbbox())

def fit(image, size):
    image = image.resize(size, Image.Resampling.LANCZOS)
    alpha = image.getchannel("A").point(lambda v: 255 if v > 135 else 0)
    out = image.convert("RGB").quantize(80, dither=Image.Dither.NONE).convert("RGBA")
    out.putalpha(alpha)
    return out

def tint(image, factors):
    pixels = np.array(image)
    pixels[:,:,:3] = np.clip(pixels[:,:,:3] * np.asarray(factors), 0, 255)
    return Image.fromarray(pixels)

def horse_frame(sprite, direction, phase, grazing=False):
    cell = Image.new("RGBA", (128,128))
    w,h = sprite.size
    for y in range(h):
        joint = max(0, (y / h - .60) / .40)
        for half in range(2):
            x0,x1 = w*half//2,w*(half+1)//2
            stride = phase if half else -phase
            dx = round(joint * stride * (5 if direction % 2 else 1))
            dy = round(joint * min(stride,0) * 3)
            dip = int(grazing and y < h*.54)
            cell.alpha_composite(sprite.crop((x0,y,x1,y+1)), (64-w//2+x0+dx,98-h+y+dy+dip))
    return cell

def bake_horses(art):
    side = fit(extract(art,(0,.51,.333,1)),(82,68))
    front = fit(extract(art,(.34,.51,.66,1)),(39,70))
    rear = fit(extract(art,(.67,.51,1,1)),(39,70))
    for color, factors in {"brown":(1,1,1),"black":(.52,.63,.74),"golden":(1.38,1.3,1.03),"gray":(.88,1.18,1.38),"white":(1.48,1.62,1.75)}.items():
        mount = Image.new("RGBA",(512,1664))
        wild = Image.new("RGBA",(512,512))
        for direction, base in enumerate((rear,side,front,ImageOps.mirror(side))):
            sprite = tint(base,factors)
            for col,stride in enumerate((0,1,0,-1)):
                for row in (direction,4+direction,9+direction):
                    frame = horse_frame(sprite,direction,stride if row<4 else 0,row>=9 and col in (1,2))
                    mount.paste(frame,(col*128,row*128))
                    if row<4:
                        wild.paste(frame.crop((0,0,128,98)),(col*128,row*128+30))
        write(f"mount/horse_{color}.png",mount)
        write(f"mon/horse_{color}.png",wild)

def ground_animals():
    for name in ("chicken","cow","sheep","pig","llama"):
        p=ASSETS/f"mon/{name}.png"
        src=Image.open(p).convert("RGBA")
        sheet=Image.new("RGBA",src.size)
        w,h=src.width//4,src.height//4
        for row in range(4):
            for col in range(4):
                cell=src.crop((col*w,row*h,(col+1)*w,(row+1)*h))
                end=cell.getchannel("A").point(lambda v:255 if v>35 else 0).getbbox()[3]
                sheet.alpha_composite(cell.crop((0,0,w,end)),(col*w,(row+1)*h-end))
        sheet.save(p)

def village():
    master=atlas("village")
    def cell(i):
        x,y=i%4,i//4
        return extract(master,(x/4+.004,y/3+.005,(x+1)/4-.004,(y+1)/3-.005))
    for i, name in enumerate(("b_brickhouse","b_inn","b_castle","b_church","b_well","b_lamp","b_statue","b_stall_a"),4):
        path=f"obj/{name}.png"
        sprite=fit(cell(i),Image.open(ASSETS/path).size)
        write(path,sprite)
        if name=="b_stall_a":
            write("obj/b_stall_b.png",tint(ImageOps.mirror(sprite),(.71,1,1.18)))
    for p in (ASSETS/"obj").glob("*.png"):
        stem=p.stem
        if not (stem.startswith("tree_") or stem in ("pine1","smalltree")): continue
        i=3 if "dead" in stem else (1 if "pine" in stem else (2 if "thin" in stem or "pale" in stem else 0))
        color=(1.13,.77,.71) if "orange" in stem else ((.72,1.04,.81) if "green" in stem or "round" in stem else (1,1,1))
        variant=cell(i)
        if sum(stem.encode())%2: variant=ImageOps.mirror(variant)
        write(p,tint(fit(variant,Image.open(p).size),color))

def palette(path):
    im=Image.open(path).convert("RGBA")
    pixels=np.array(im)
    rgb=pixels[:,:,:3].astype(float)/255
    opaque=pixels[:,:,3]>0
    lum=rgb@np.array([.30,.58,.12])
    value=(np.clip(lum*1.10-.045,0,1)*18).round()/18
    color=(value[:,:,None]+(rgb-lum[:,:,None])*.84)*np.array([1,.95,.87])
    color+=(1-value[:,:,None])**2*np.array([.074,.070,.105])
    above=np.zeros_like(opaque); above[1:]=opaque[:-1]
    color+=(opaque & ~above & (lum>.22))[:,:,None]*np.array([.055,.042,.023])
    if path.parent.name=="lpc" and path.name.startswith(("shirt_","tunic_","robe_","vest_","cape_","armor_","jacket_")):
        for y in range(0,im.height,64):
            for x in range(0,im.width,64):
                yy,xx=np.where(opaque[y:y+64,x:x+64])
                if not len(yy) or np.ptp(yy)<5 or np.ptp(xx)<4:continue
                ry=(yy-yy.min())/np.ptp(yy);rx=(xx-xx.min())/np.ptp(xx)
                trim=((ry>.72)&(ry<.84))|((abs(rx-(.30+.42*ry))<.055)&(ry<.64)&(ry>.18))
                sy,sx=yy[trim]+y,xx[trim]+x
                color[sy,sx]=color[sy,sx]*.52+[.48,.395,.268]
    pixels[:,:,:3]=np.uint8(np.clip(color*255,0,255));pixels[~opaque]=0
    Image.fromarray(pixels).save(path,optimize=True)

def walls():
    names=("wall_wood","wall_stone","wall_brick","wall_log","wall_dark","wall_marble","wall_plaster","wall_window","wall_brick_window","fence_stone")
    for name in names:
        face=Image.open(ASSETS/f"obj/{name}.png").convert("RGBA")
        wall=Image.new("RGBA",(32,face.height+24))
        side=tint(face.resize((12,face.height),NEAREST),(.76,.8,.86))
        wall.paste(side,(10,24))
        cap=face.crop((0,0,face.width,min(8,face.height))).transpose(Image.Transpose.ROTATE_90).resize((12,32),NEAREST)
        wall.paste(cap,(10,0))
        write(f"obj/{name}_1.png",wall)

def main():
    marker=ASSETS/".frontier-art-101"
    if marker.exists(): return
    art=atlas("art")
    write("obj/b_alchemy.png",fit(extract(art,(0,0,.323,.5)),(200,221)))
    write("obj/cave.png",fit(extract(art,(.328,0,.685,.5)),(124,86)))
    write("icons/plank.png",fit(extract(art,(.695,0,1,.5)),(32,27)))
    logs=Image.new("RGBA",(32,32))
    d=ImageDraw.Draw(logs)
    for x,y in [(2,17),(10,22),(6,12)]:
        d.polygon([(x,y),(x+14,y-9),(x+19,y-7),(x+19,y-2),(x+5,y+7),(x,y+5)],fill="#58382d",outline="#33262a")
        d.line([(x+3,y+1),(x+16,y-7)],fill="#c18e55",width=2)
        d.ellipse((x,y,x+7,y+7),fill="#d4a266",outline="#53382b")
        d.point((x+3,y+4),fill="#8b5638")
    write("icons/wood.png",logs)
    bake_horses(art)
    ground_animals()
    village()
    for folder in ("lpc","mon","obj","crops","terrain"):
        for path in (ASSETS/folder).glob("*.png"):
            if path not in painted: palette(path)
    walls()
    marker.write_text("1.0.1\n")

if __name__=="__main__":
    main()
