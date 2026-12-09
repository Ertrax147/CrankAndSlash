# Genera los dibujos de los enemigos que atacan a distancia: el mago (dispara bolas) y el ojo (lanza rayos).
# Uso, desde la raiz del repositorio:  python arte/herramientas/generar_enemigos_nuevos.py
# Necesita Pillow. Guarda las opciones (A y B de cada uno) en arte/enemigos/ y copia la A a source/images/enemies/.
# Para usar la B, copia su dibujo a source/images/enemies/ con el nombre mago_1/mago_2 u ojo_1/ojo_2.
import sys
sys.path.insert(0, 'arte/herramientas')
from PIL import Image, ImageDraw, ImageFilter
B = (0, 0, 0, 255); Wh = (255, 255, 255, 255); T = (0, 0, 0, 0)

def halo(img):
    big = img.split()[3].filter(ImageFilter.MaxFilter(3))
    out = Image.new('RGBA', img.size, T); out.paste(Wh, mask=big); out.alpha_composite(img); return out

def canvas(w, h): return Image.new('RGBA', (w + 2, h + 2), T)

# ---- mago A: tunica negra con capucha, cara en sombra con ojos blancos, y una bola de luz en la mano
def mago_a(f):
    s = Image.new('RGBA', (18, 22), T); d = ImageDraw.Draw(s)
    dy = f
    d.polygon([(9, 7 + dy), (1, 21), (17, 21)], fill=B)             # tunica
    d.ellipse((4, 0 + dy, 14, 10 + dy), fill=B)                     # capucha
    d.rectangle((6, 4 + dy, 12, 7 + dy), fill=Wh)                   # cara (franja clara)
    for p in ((7, 5 + dy), (10, 5 + dy)): s.putpixel(p, B)          # ojos
    for x in (4, 7, 10, 13): s.putpixel((x, 20), Wh)                # orilla de la tunica
    d.ellipse((14, 12 - dy, 17, 15 - dy), fill=Wh, outline=B)       # bola de luz
    return halo(s)

# ---- mago B: sombrero de punta, barba blanca y baston
def mago_b(f):
    s = Image.new('RGBA', (18, 24), T); d = ImageDraw.Draw(s)
    dy = f
    d.polygon([(9, 0 + dy), (4, 8 + dy), (14, 8 + dy)], fill=B)     # sombrero
    d.rectangle((2, 8 + dy, 16, 9 + dy), fill=B)                    # ala
    d.ellipse((5, 9 + dy, 13, 16 + dy), fill=Wh, outline=B)         # cara
    for p in ((7, 11 + dy), (10, 11 + dy)): s.putpixel(p, B)
    d.polygon([(6, 14 + dy), (12, 14 + dy), (9, 20 + dy)], fill=Wh, outline=B)   # barba
    d.polygon([(9, 15 + dy), (3, 23), (15, 23)], fill=B)            # tunica
    d.line((16, 8, 16, 23), fill=B); d.ellipse((14, 5, 17, 8), fill=Wh, outline=B)  # baston
    return halo(s)

# ---- ojo A: ojo grande flotante con iris negro y parpadeo
def ojo_a(f):
    s = Image.new('RGBA', (20, 16), T); d = ImageDraw.Draw(s)
    if f == 0:
        d.ellipse((0, 1, 19, 14), fill=Wh, outline=B)
        d.ellipse((6, 3, 13, 12), fill=B); d.rectangle((9, 5, 10, 7), fill=Wh)
    else:
        d.ellipse((0, 4, 19, 11), fill=Wh, outline=B)               # medio cerrado
        d.ellipse((7, 5, 12, 10), fill=B)
    return halo(s)

# ---- ojo B: ojo con rayitas alrededor (como si cargara energia)
def ojo_b(f):
    s = Image.new('RGBA', (22, 18), T); d = ImageDraw.Draw(s)
    d.ellipse((3, 3, 18, 14), fill=Wh, outline=B)
    d.ellipse((7, 5, 14, 12), fill=B); d.rectangle((9, 6, 10, 7), fill=Wh)
    rays = [(1, 1, 3, 3), (20, 1, 18, 3), (1, 16, 3, 14), (20, 16, 18, 14)] if f == 0 else [(10, 0, 10, 2), (10, 17, 10, 15), (0, 8, 2, 8), (21, 8, 19, 8)]
    for r in rays: d.line(r, fill=B)
    return halo(s)


# ---- mago C: arquero encapuchado con arco (el arco se tensa en el 2do cuadro)
def mago_c(f):
    s = Image.new('RGBA', (20, 22), T); d = ImageDraw.Draw(s)
    d.polygon([(8, 7), (2, 21), (14, 21)], fill=B)                  # capa
    d.ellipse((4, 0, 12, 9), fill=B)                                # capucha
    d.rectangle((6, 4, 10, 6), fill=Wh)                             # cara
    s.putpixel((7, 5), B); s.putpixel((9, 5), B)
    d.arc((11, 3, 19, 19), 270, 90, fill=B, width=2)                # arco
    d.line((15, 3, 15, 19) if f == 0 else (12, 11, 15, 3), fill=B)  # cuerda
    if f == 1: d.line((12, 11, 15, 19), fill=B)
    d.line((8, 11, 17, 11), fill=B)                                 # flecha
    return halo(s)

# ---- mago D: calavera flotante con capucha y un orbe
def mago_d(f):
    s = Image.new('RGBA', (18, 22), T); d = ImageDraw.Draw(s)
    dy = f
    d.polygon([(9, 10 + dy), (1, 20 + dy), (17, 20 + dy)], fill=B)  # tunica sin cuerpo
    d.ellipse((3, 0 + dy, 15, 12 + dy), fill=B)                     # capucha
    d.ellipse((5, 2 + dy, 13, 10 + dy), fill=Wh)                    # calavera
    d.rectangle((6, 5 + dy, 7, 6 + dy), fill=B); d.rectangle((10, 5 + dy, 11, 6 + dy), fill=B)
    s.putpixel((9, 8 + dy), B); d.line((6, 10 + dy, 12, 10 + dy), fill=B)
    d.ellipse((1, 13 - dy, 4, 16 - dy), fill=Wh, outline=B)         # orbe
    return halo(s)

# ---- mago E: diablillo con cuernos y cola, lanza fuego con la mano
def mago_e(f):
    s = Image.new('RGBA', (20, 20), T); d = ImageDraw.Draw(s)
    dy = f
    d.polygon([(4, 3 + dy), (3, 0 + dy), (6, 2 + dy)], fill=B); d.polygon([(14, 3 + dy), (15, 0 + dy), (12, 2 + dy)], fill=B)   # cuernos
    d.ellipse((4, 2 + dy, 14, 11 + dy), fill=B)                     # cabeza
    d.rectangle((6, 5 + dy, 7, 6 + dy), fill=Wh); d.rectangle((11, 5 + dy, 12, 6 + dy), fill=Wh)
    d.line((7, 9 + dy, 11, 9 + dy), fill=Wh)
    d.ellipse((5, 11 + dy, 13, 18 + dy), fill=B)                    # cuerpo
    d.line((13, 16 + dy, 18, 14 - dy), fill=B, width=1)             # cola
    d.ellipse((15, 8 - dy, 19, 12 - dy), fill=Wh, outline=B)        # bola de fuego
    return halo(s)

sheet = Image.new('RGBA', (4 * 60, 70), (200, 200, 190, 255))
for i, (name, fn) in enumerate([('mago_a', mago_a), ('mago_b', mago_b), ('mago_c', mago_c), ('mago_d', mago_d), ('mago_e', mago_e), ('ojo_a', ojo_a), ('ojo_b', ojo_b)]):
    for f in (0, 1):
        img = fn(f); img.save(f'arte/enemigos/{name}_{f + 1}.png')
        sheet.alpha_composite(img.resize((img.width * 2, img.height * 2), Image.NEAREST), (i * 60 + f * 28 - (14 if f else 0) + 4, 6 + f * 0))
        if name.endswith('_a'):
            img.save(f"source/images/enemies/{name[:-2]}_{f + 1}.png")
sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save('arte/enemigos/nuevos_opciones.png')
print('listo')
