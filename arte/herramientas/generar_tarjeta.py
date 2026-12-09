# Genera la tarjeta (350x155) y el icono (32x32) que muestra el menu de Playdate para el juego.
# Uso, desde la raiz del repositorio:  python arte/herramientas/generar_tarjeta.py
# Guarda source/launcher/card.png e icon.png (1-bit: blanco y negro puro).
import os
from PIL import Image, ImageDraw, ImageFont
os.makedirs('source/launcher', exist_ok=True)

def hero(n=1, scale=1):
    im = Image.open(f'source/images/player/cientifico_{n}.png').convert('RGBA')
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)

def to_1bit(img):
    return img.convert('L').point(lambda v: 255 if v > 127 else 0).convert('1')

# ---- tarjeta: fondo de pasto ralo, el cientifico grande a la izquierda y el nombre a la derecha
card = Image.new('RGB', (350, 155), (255, 255, 255))
d = ImageDraw.Draw(card)
for gy in range(6, 155, 18):
    for gx in range(4 + (gy // 18 % 2) * 9, 350, 18):
        d.line([(gx, gy), (gx + 1, gy + 1)], fill=(0, 0, 0)); d.point((gx + 2, gy), fill=(0, 0, 0))
d.rectangle((14, 14, 335, 140), fill=(255, 255, 255), outline=(0, 0, 0)); d.rectangle((17, 17, 332, 137), outline=(0, 0, 0))
h = hero(1, 3)
card.paste(h, (36, 155 // 2 - h.height // 2), h)
font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 30)
small = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 12)
d.text((140, 42), 'CRANK', fill=(0, 0, 0), font=font)
d.text((140, 76), '& SLASH', fill=(0, 0, 0), font=font)
d.text((141, 116), 'arena survival con manivela', fill=(0, 0, 0), font=small)
to_1bit(card).save('source/launcher/card.png')

# ---- icono: la cara del cientifico (arriba del sprite) sobre fondo blanco
icon = Image.new('RGB', (32, 32), (255, 255, 255))
h = hero(1, 1)
icon.paste(h.crop((0, 0, 28, 28)), (2, 2), h.crop((0, 0, 28, 28)))
to_1bit(icon).save('source/launcher/icon.png')
print('listo')
