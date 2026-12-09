# Genera los dibujos del enemigo que carga (toro, jabali) vistos de frente, simetricos, con 2 cuadros.
# Uso, desde la raiz del repositorio:  python arte/herramientas/generar_carga.py
# Guarda las opciones en arte/enemigos/ y copia la A a source/images/enemies/toro_*.png.
from PIL import Image, ImageDraw, ImageFilter
B = (0, 0, 0, 255); Wh = (255, 255, 255, 255); T = (0, 0, 0, 0)

def halo(img):
    big = img.split()[3].filter(ImageFilter.MaxFilter(3))
    out = Image.new('RGBA', img.size, T); out.paste(Wh, mask=big); out.alpha_composite(img); return out

def mirror_left(img):
    left = img.crop((0, 0, (img.width + 1) // 2, img.height))
    flipped = left.transpose(Image.FLIP_LEFT_RIGHT)
    img.paste(flipped, (img.width - left.width, 0), flipped)
    return img

def px(img, pts, color):
    for (x, y) in pts:
        img.putpixel((x, y), color); img.putpixel((img.width - 1 - x, y), color)

# Toro A: cabeza grande negra con cuernos curvos, ojos blancos enojados y aro en la nariz. Cuadro 2: resopla (cuernos 1 px abajo)
def toro_a(f):
    s = Image.new('RGBA', (26, 24), T); d = ImageDraw.Draw(s)
    dy = f
    d.polygon([(0, 6 + dy), (5, 8 + dy), (6, 11 + dy), (2, 9 + dy)], fill=B)       # cuerno
    d.polygon([(0, 2 + dy), (2, 2 + dy), (6, 9 + dy), (4, 11 + dy)], fill=B)
    d.ellipse((5, 5, 20, 20), fill=B)                                              # cabeza
    d.ellipse((8, 14, 17, 22), fill=Wh, outline=B)                                 # hocico claro
    mirror_left(s)
    px(s, [(8, 10), (9, 10), (9, 11), (10, 11)], Wh)                               # ojos enojados
    px(s, [(10, 17), (10, 18)], B)                                                 # fosas nasales
    d.rectangle((11, 20 - dy, 14, 20 - dy), fill=B)                                # aro / baba
    return halo(s)

# Toro B: igual pero mas ancho, con las cejas marcadas y colmillos
def toro_b(f):
    s = Image.new('RGBA', (26, 24), T); d = ImageDraw.Draw(s)
    dy = f
    d.polygon([(0, 4 + dy), (3, 3 + dy), (7, 10 + dy), (4, 12 + dy)], fill=B)
    d.ellipse((4, 4, 21, 21), fill=Wh, outline=B)
    d.pieslice((4, 4, 21, 21), 180, 360, fill=B)                                   # frente negra
    d.ellipse((8, 14, 17, 21), fill=Wh, outline=B)
    mirror_left(s)
    px(s, [(8, 11), (9, 11), (10, 12)], Wh)
    px(s, [(10, 17), (10, 18)], B)
    px(s, [(9, 20 - dy)], B)
    return halo(s)

sheet = Image.new('RGBA', (4 * 34, 30), (200, 200, 190, 255))
for i, (name, fn) in enumerate([('toro_a', toro_a), ('toro_b', toro_b)]):
    for f in (0, 1):
        img = fn(f); img.save(f'arte/enemigos/{name}_{f + 1}.png')
        if name.endswith('_a'):
            img.save(f'source/images/enemies/toro_{f + 1}.png')
print('listo')
