"""Turns the layers from art3d_render.py into the game's sprites (game/art3d) and game/art3d.gd.
Run: python scripts/art3d_pack.py <render dir>   (needs Pillow)"""
import colorsys, glob, os, sys
from PIL import Image, ImageFilter, ImageEnhance, ImageOps

src = sys.argv[1]
game = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'game')
out = os.path.join(game, 'art3d')
os.makedirs(out, exist_ok=True)
PX = 4.0  # render pixels per drawing unit
OUTLINE = (28, 26, 32)
# Elements whose abdomen or wings lie over the thorax; the others tuck under it.
OVER = ['plasma', 'beetle', 'grass', 'firefly', 'air', 'wasp']
cells = {}


def finish(im):
    """A little brighter, with the game's dark outline, so small bugs read."""
    alpha = im.getchannel('A')
    rgb = ImageEnhance.Brightness(im.convert('RGB')).enhance(1.15)
    im = Image.merge('RGBA', (*rgb.split(), alpha))
    rim = alpha.point(lambda a: 255 if a > 96 else 0).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(0.6))
    base = Image.new('RGBA', im.size, OUTLINE + (0,))
    base.putalpha(rim)
    base.alpha_composite(im)
    return base


# Borrowed pieces are dyed the enemy's own colour: shadow, middle, highlight.
DYES = {
    'cricket': ((45, 26, 14), (150, 101, 58), (245, 208, 150)),
    'lacewing': ((20, 60, 45), (106, 200, 138), (232, 255, 240)),
    'clicker': ((14, 18, 44), (66, 78, 132), (205, 214, 255)),
    'tumbler': ((70, 26, 10), (222, 122, 50), (255, 224, 160)),
    'marshal': ((70, 46, 6), (224, 176, 48), (255, 244, 180)),
    'needlewing': ((48, 14, 70), (166, 86, 204), (245, 210, 255)),
    'fiddler': ((66, 12, 10), (226, 66, 44), (255, 196, 150)),
    'hermit': ((70, 24, 16), (214, 92, 62), (255, 214, 170)),
    'trapdoor': ((34, 24, 58), (118, 92, 164), (232, 214, 255)),
    'lure': ((28, 14, 52), (108, 72, 150), (240, 190, 226)),
}


def dye(im, dark, mid, light):
    alpha = im.getchannel('A')
    lum = ImageEnhance.Brightness(im.convert('L')).enhance(1.2)
    im = ImageOps.colorize(lum, dark, light, mid=mid, midpoint=105).convert('RGBA')
    im.putalpha(alpha)
    return im


def save(key, im):
    box = im.getchannel('A').point(lambda a: 255 if a > 8 else 0).getbbox()
    if box is None:
        return
    box = (box[0] // 4 * 4, box[1] // 4 * 4, -(-box[2] // 4) * 4, -(-box[3] // 4) * 4)
    name = key.replace('/', '__') + '.png'
    im.crop(box).save(os.path.join(out, name), optimize=True)
    half = im.width / 2
    cells[key] = ((box[0] - half) / PX, (box[1] - half) / PX, (box[2] - box[0]) / PX, (box[3] - box[1]) / PX)


def split_band(im):
    """The thorax's blue band becomes a white mask the game tints with the team colour."""
    px = im.load()
    mask = Image.new('RGBA', im.size, (255, 255, 255, 0))
    mp = mask.load()
    found = 0
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 64:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if 0.53 < h < 0.64 and s > 0.6 and v > 0.55:
                shade = int(150 + 105 * v)
                mp[x, y] = (shade, shade, shade, a)
                grey = int(70 * v)
                px[x, y] = (grey, grey, grey + 6, a)
                found += 1
    return mask if found > 250 else None


for path in sorted(glob.glob(os.path.join(src, '*__*.png'))):
    key = os.path.basename(path)[:-4].replace('__', '/')
    im = Image.open(path).convert('RGBA')
    if key == 'warden/legs':  # the Stag's legs in the Scorpion's red
        alpha = im.getchannel('A')
        lum = ImageEnhance.Contrast(im.convert('L')).enhance(1.2)
        im = Image.merge('RGBA', (lum.point(lambda v: min(255, int(v * 1.7))), lum.point(lambda v: int(v * 0.42)), lum.point(lambda v: int(v * 0.3)), alpha))
    el = key.split('/')[0]
    if el in ('kit', 'critter_ant'):  # pale grey, so the game can tint it with the world's or the colony's colour
        alpha = im.getchannel('A')
        lum = im.convert('L')
        solid = sorted(v for v, a_ in zip(lum.getdata(), alpha.getdata()) if a_ > 200)
        gain = 215.0 / max(1, solid[len(solid) * 3 // 4])
        lum = lum.point(lambda v: min(255, int(v * gain)))
        im = Image.merge('RGBA', (lum, lum, lum, alpha))
    if el == 'orchid':  # white and pink, like the flower she hides as
        alpha = im.getchannel('A')
        im = ImageOps.colorize(ImageEnhance.Brightness(im.convert('L')).enhance(1.3), (105, 28, 68), (255, 240, 246), mid=(232, 128, 178), midpoint=110).convert('RGBA')
        im.putalpha(alpha)
    elif el == 'thunder':  # storm blue
        r, g, b, al = im.split()
        im = Image.merge('RGBA', (r.point(lambda v: int(v * 0.62)), g.point(lambda v: int(v * 0.85)), b.point(lambda v: min(255, int(v * 1.12))), al))
    elif el == 'emperor' and not key.endswith('wing'):  # the grey plates turn gold
        px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, al = px[x, y]
                if al and max(r, g, b) - min(r, g, b) < 40 and max(r, g, b) > 40:
                    v = (r + g + b) / 3
                    px[x, y] = (min(255, int(v * 1.7)), min(255, int(v * 1.3)), int(v * 0.5), al)
    if el in DYES:
        im = dye(im, *DYES[el])
        if key == 'clicker/ready':  # it lights up before it clicks
            alpha = im.getchannel('A')
            im = ImageEnhance.Brightness(im.convert('RGB')).enhance(1.45).convert('RGBA')
            im.putalpha(alpha)
    if key == 'boss_islander/island':  # its greens come out dim
        alpha = im.getchannel('A')
        im = ImageEnhance.Brightness(im.convert('RGB')).enhance(1.3).convert('RGBA')
        im.putalpha(alpha)
    if key.endswith('/body'):
        band = split_band(im)
        if band:
            save(el + '/stripe', band)
    save(key, finish(im))

with open(os.path.join(game, 'art3d.gd'), 'w', newline='\n') as f:
    f.write('extends RefCounted\n## Generated by scripts/art3d_pack.py: the sprites rendered from the 3D models.\n')
    f.write('## Each cell is the area its picture covers, in drawing units.\n\n')
    f.write('const OVER := [%s]  # abdomen or wings drawn over the thorax\n' % ', '.join('"%s"' % e for e in OVER))
    f.write('const CELLS := {\n')
    for key, r in sorted(cells.items()):
        f.write('\t"%s": Rect2(%g, %g, %g, %g),\n' % (key, *r))
    f.write('}\n\n\nstatic func picture(key: String) -> Texture2D:\n\treturn load("res://art3d/%s.png" % key.replace("/", "__"))\n')
print('cells', len(cells), 'bands', sorted(k for k in cells if k.endswith('/stripe')))
