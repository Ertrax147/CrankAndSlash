# Genera 2 variantes (J y K) del toro que embiste, vistas de frente y simetricas, con 2 cuadros.
# Uso, desde la raiz del repositorio:  python arte/herramientas/generar_toro.py
# Necesita Pillow. Guarda arte/enemigos/toro_X_1.png y _2.png (X = j, k) y la hoja de vista previa
# arte/enemigos/toro_opciones.png. No toca source/: para usar una, copiala a mano a
# source/images/enemies/ con el nombre que use el juego.
#
# Mismo metodo que generar_hechicero.py: los dibujos se escriben pixel a pixel como texto
# ('#' = negro, '.' = blanco, ' ' = transparente) y se arman por capas, con un halo blanco de 1 px.
# Como el toro es simetrico, las capas se escriben solo con la MITAD IZQUIERDA (14 columnas) y la
# funcion sym() la copia en espejo: asi las dos mitades quedan siempre iguales.
from PIL import Image, ImageDraw, ImageFilter

B = (0, 0, 0, 255); Wh = (255, 255, 255, 255); T = (0, 0, 0, 0)
W, H = 28, 28          # lienzo de cada dibujo antes del halo
HALF = W // 2
OUT = 'arte/enemigos/'
COLORS = {'#': B, '.': Wh}


def halo(img):
    """Agrega 1 px de margen y un borde blanco de 1 px alrededor de todo lo dibujado."""
    pad = Image.new('RGBA', (img.width + 2, img.height + 2), T); pad.alpha_composite(img, (1, 1))
    big = pad.split()[3].filter(ImageFilter.MaxFilter(3))
    out = Image.new('RGBA', pad.size, T); out.paste(Wh, mask=big); out.alpha_composite(pad)
    return fill_gaps(out)


def fill_gaps(img):
    """Rellena de blanco los huecos transparentes de 1 a 2 px entre dos partes del dibujo (por ejemplo
    entre las patas). Sin esto, el suelo se asoma por ahi como puntos sueltos."""
    a = [[img.getpixel((x, y))[3] > 0 for x in range(img.width)] for y in range(img.height)]
    for y in range(img.height):
        for x in range(img.width):
            if a[y][x]: continue
            left = any(a[y][x - k] for k in (1, 2) if x - k >= 0)
            right = any(a[y][x + k] for k in (1, 2) if x + k < img.width)
            if left and right: img.putpixel((x, y), Wh)
    return img


def sym(rows):
    """Convierte filas escritas solo con la mitad izquierda (14 caracteres) en filas completas en espejo."""
    out = []
    for r in rows:
        r = r.ljust(HALF)[:HALF]
        out.append(r + r[::-1])
    return out


def lift_left(rows, n):
    """Copia de unas patas (ya en espejo) con la pata IZQUIERDA subida n px: sirve para el cuadro en
    que el toro raspa el suelo. La pata derecha queda igual."""
    empty = ' ' * HALF
    left = [r[:HALF] for r in rows][n:] + [empty] * n
    return [l + r[HALF:] for l, r in zip(left, rows)]


def compose(layers):
    """Arma un dibujo de W x H con capas (filas de texto, x, y); cada capa tapa a las anteriores.
    Los espacios son transparentes, asi que solo pintan los '#' y '.' de cada capa."""
    img = Image.new('RGBA', (W, H), T)
    for rows, x0, y0 in layers:
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch in COLORS and 0 <= x0 + x < W and 0 <= y0 + y < H:
                    img.putpixel((x0 + x, y0 + y), COLORS[ch])
    return halo(img)


# ---------------------------------------------------------------------------------------------
# J: toro realista y robusto, todo negro como un toro de lidia. Cuernos gruesos que salen a los lados
# y suben con la punta blanca, orejas bajo los cuernos, ojos blancos enojados (ceja inclinada hacia el
# centro), hocico negro con fosas blancas y aro colgando. Detras, hombros anchos con una linea blanca
# que marca el musculo. 2do cuadro: cabeza y hombros bajan 1 px (resopla), las fosas se abren y la
# pata izquierda se levanta para raspar el suelo.
J_BODY = sym([
    "   ###########",
    "  ############",
    " #############",
    " #############",
    "##############",
    "##.###########",
    "##.###########",
    "###.##########",
    "##############",
    " #############",
    "  ######      ",
])
J_HEAD = sym([
    " #            ",
    "#.#           ",
    "#.#           ",
    "#..#          ",
    "##.#          ",
    "####          ",
    " ####   ######",
    "  ############",
    "   ###########",
    "     #########",
    "     ##.######",
    " ####.##..####",
    "  ###.##...###",
    "     .########",
    "     .########",
    "      .#######",
    "      .#######",
    "       .######",
    "       .######",
    "      .#######",
    "      .#.#####",
    "      .#..####",
    "       .######",
    "        ######",
    "           #  ",
    "           #  ",
    "            ##",
])
# fosas del 2do cuadro: mas abiertas (se dibujan encima del hocico)
J_NOSTRILS_OPEN = sym([
    "      .#..####",
    "      .#..####",
])
J_LEGS = sym(["   #####     ",
              "   #####     ",
              "    ####     ",
              "    ####     ",
              "    ####     ",
              "   ##.##     "])


def toro_j(f):
    if f == 0:
        return compose([(J_BODY, 0, 12), (J_LEGS, 0, 22), (J_HEAD, 0, 0)])
    return compose([(J_BODY, 0, 13), (lift_left(J_LEGS, 2), 0, 22), (J_HEAD, 0, 1),
                    (J_NOSTRILS_OPEN, 0, 21)])


# ---------------------------------------------------------------------------------------------
# K: toro caricaturesco y amenazante, "toro demonio". Cuernos enormes en forma de media luna con la
# punta blanca; ojos como rendijas blancas inclinadas; cuerpo escondido detras de la cabeza y patas
# cortas y gruesas. 2do cuadro: la cabeza baja 1 px y le sale una nube de vapor de la nariz a cada lado.
K_BODY = sym([
    "   ###########",
    "  ############",
    " #############",
    " #############",
    "  ############",
    "      ########",
    "       #######",
    "       #######",
    "       #######",
    "     #########",
    "    ##########",
])
K_HEAD = sym([
    " ##           ",
    "#..#          ",
    "#..#          ",
    "#.#           ",
    "#.#           ",
    "##            ",
    "###           ",
    "####          ",
    " ######  #####",
    "   ###########",
    "    ##########",
    "  ###.#..#####",
    "   ##.##...###",
    "     .########",
    "     .########",
    "      .#######",
    "      .#######",
    "      .#######",
    "     .##.#####",
    "     .##..####",
    "      .#######",
    "       .######",
    "        ######",
    "           #  ",
    "           #  ",
    "            ##",
])
K_STEAM = sym([
    " ### ",
    "#...#",
    " ### ",
])
K_LEGS = sym(["   ######    ",
              "   #####     ",
              "   #####     ",
              "   #####     ",
              "  ###.##     "])


def toro_k(f):
    layers = [(K_BODY, 0, 12 + f), (K_LEGS, 0, 23), (K_HEAD, 0, f)]
    if f == 1:
        layers.append((K_STEAM, 0, 19))
    return compose(layers)


VARIANTS = [('j', toro_j), ('k', toro_k)]

if __name__ == '__main__':
    Z = 4                                   # aumento de la vista previa
    cell_w, top = (W + 2) * Z, 40           # ancho de cada cuadro ampliado y espacio para la letra
    gap = 12
    group = cell_w * 2 + 6 + gap
    sheet = Image.new('RGBA', (gap + group * len(VARIANTS), top + (H + 2) * Z + gap), Wh)
    for i, (name, fn) in enumerate(VARIANTS):
        x0 = gap + i * group
        # la letra se escribe chica y se amplia 3x para que se lea bien
        tag = Image.new('RGBA', (8, 11), Wh); ImageDraw.Draw(tag).text((1, 0), name.upper(), fill=B)
        sheet.alpha_composite(tag.resize((24, 33), Image.NEAREST), (x0 + cell_w - 9, 4))
        for f in (0, 1):
            img = fn(f); img.save(f'{OUT}toro_{name}_{f + 1}.png')
            big = img.resize((img.width * Z, img.height * Z), Image.NEAREST)
            sheet.alpha_composite(big, (x0 + f * (cell_w + 6), top))
    sheet.save(OUT + 'toro_opciones.png')
    print('listo')
