# Genera los dibujos de la gema de experiencia (1-bit, con borde blanco).
# Uso, desde la raiz del repositorio:  python arte/herramientas/generar_gema.py
# Necesita Pillow (pip install Pillow). Guarda:
#   source/images/gems/diamante.png   la gema que usa el juego (corte brillante, 19x15)
#   arte/gemas/gem_brillante.png      copia de esa misma
#   arte/gemas/gem_simple.png         el diseno simple, guardado por si se quiere volver a usar
#   source/images/gems/corazon.png    el corazon que cura (lo sueltan algunos enemigos)
#
# Las dos son gemas geometricas vistas de frente: una corona plana arriba, la cintura (la linea
# horizontal mas ancha) y facetas que bajan hasta la punta. Solo se dibuja la mitad izquierda y se
# refleja, asi quedan exactamente simetricas. Casi todos los bordes son horizontales o diagonales de
# 45 grados, que en pixeles salen limpios.
from PIL import Image, ImageDraw, ImageFilter

B = (0, 0, 0, 255)
W = (255, 255, 255, 255)
T = (0, 0, 0, 0)


def line(pixels, start, end):
    """Agrega a "pixels" los puntos de una linea recta de pixeles entre start y end (Bresenham)."""
    (x0, y0), (x1, y1) = start, end
    dx, dy = abs(x1 - x0), abs(y1 - y0)
    step_x = 1 if x0 < x1 else -1
    step_y = 1 if y0 < y1 else -1
    error = dx - dy
    while True:
        pixels.add((x0, y0))
        if (x0, y0) == (x1, y1):
            break
        doubled = 2 * error
        if doubled > -dy:
            error -= dy
            x0 += step_x
        if doubled < dx:
            error += dx
            y0 += step_y


def build(width, height, hull, left_lines):
    """Arma una gema: rellena de blanco la silueta (hull), dibuja en negro las lineas de la mitad
    izquierda y su reflejo, y le agrega un borde blanco de 1 pixel."""
    img = Image.new('RGBA', (width, height), T)
    ImageDraw.Draw(img).polygon(hull, fill=W)
    left = set()
    for start, end in left_lines:
        line(left, start, end)
    for (x, y) in left:
        img.putpixel((x, y), B)
        img.putpixel((width - 1 - x, y), B)  # la mitad derecha es el reflejo
    padded = Image.new('RGBA', (width + 2, height + 2), T)
    padded.alpha_composite(img, (1, 1))
    grown = padded.split()[3].filter(ImageFilter.MaxFilter(3))
    out = Image.new('RGBA', padded.size, T)
    out.paste(W, mask=grown)
    out.alpha_composite(padded)
    return out


def simple_gem():
    """El diseno simple (15x11 sin el borde): una faceta en la corona y otra abajo, a cada lado."""
    width, height, center = 15, 11, 7
    top_left, waist_left, facet, tip = (3, 0), (0, 3), (4, 3), (center, 10)
    mirror = lambda p: (width - 1 - p[0], p[1])
    hull = [top_left, mirror(top_left), mirror(waist_left), tip, waist_left]
    return build(width, height, hull, [
        (top_left, (center, 0)),      # borde de arriba
        (top_left, waist_left),       # bisel de la corona
        (waist_left, (center, 3)),    # cintura
        (waist_left, tip),            # lado de abajo, hasta la punta
        (top_left, facet),            # faceta de la corona
        (facet, tip),                 # faceta de abajo
    ])


def brilliant_gem(crown=4):
    """Corte brillante: en la corona dos diagonales que se cruzan forman rombos. Todo sale de un solo
    numero, "crown" (el alto de la corona): la gema mide (4*crown+1) x (3*crown+1) sin el borde.
    Con crown=4 mide 17x13; con 5 queda mas grande (21x16), pero tapaba mucho en el juego."""
    width, height = 4 * crown + 1, 3 * crown + 1
    top_left, top_center = (crown, 0), (2 * crown, 0)
    waist_left, waist_facet, waist_center = (0, crown), (crown, crown), (2 * crown, crown)
    tip = (2 * crown, 3 * crown)
    mirror = lambda p: (width - 1 - p[0], p[1])
    hull = [top_left, mirror(top_left), mirror(waist_left), tip, waist_left]
    return build(width, height, hull, [
        (top_left, top_center),       # borde de arriba
        (top_left, waist_left),       # bisel de la corona
        (waist_left, waist_center),   # cintura
        (waist_left, tip),            # lado de abajo, hasta la punta
        (top_left, waist_center),     # las dos diagonales de la corona, que se cruzan
        (top_center, waist_facet),
        (waist_facet, tip),           # faceta de abajo
    ])


def heart():
    """El corazon que sueltan algunos enemigos (cura 1 de vida): negro, con un brillo blanco. 15x13 sin el borde."""
    img = Image.new('RGBA', (15, 13), T)
    d = ImageDraw.Draw(img)
    d.ellipse((0, 0, 7, 7), fill=B)
    d.ellipse((7, 0, 14, 7), fill=B)
    d.polygon([(0, 4), (14, 4), (7, 12)], fill=B)
    for p in ((2, 2), (3, 2), (2, 3)):    # brillo
        img.putpixel(p, W)
    padded = Image.new('RGBA', (17, 15), T)
    padded.alpha_composite(img, (1, 1))
    grown = padded.split()[3].filter(ImageFilter.MaxFilter(3))
    out = Image.new('RGBA', padded.size, T)
    out.paste(W, mask=grown)
    out.alpha_composite(padded)
    return out


simple_gem().save('arte/gemas/gem_simple.png')
brilliant = brilliant_gem()
brilliant.save('arte/gemas/gem_brillante.png')
brilliant.save('source/images/gems/diamante.png')
heart().save('source/images/gems/corazon.png')
print(f'gema del juego: {brilliant.size[0]}x{brilliant.size[1]} (source/images/gems/diamante.png) y corazon (corazon.png)')
