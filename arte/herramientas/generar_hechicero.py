# Genera 4 variantes nuevas (F, G, H, I) del hechicero que dispara bolas de magia, partiendo del
# mago B de generar_enemigos_nuevos.py (sombrero de punta, cara blanca, barba blanca, tunica negra, baston).
# Uso, desde la raiz del repositorio:  python arte/herramientas/generar_hechicero.py
# Necesita Pillow. Guarda arte/enemigos/hechicero_X_1.png y _2.png (X = f, g, h, i) y la hoja de vista
# previa arte/enemigos/hechicero_opciones.png. No toca source/: para usar una, copiala a mano a
# source/images/enemies/ con el nombre que use el juego.
#
# Los dibujos se escriben pixel a pixel como texto: '#' = negro, '.' = blanco, ' ' = transparente.
# Cada hechicero tiene capas: la parte de arriba (sombrero, cara, barba, torso) baja 1 px en el
# 2do cuadro; la orilla de la tunica y el baston quedan fijos, y el orbe/cristal cambia entre cuadros.
from PIL import Image, ImageDraw, ImageFilter

B = (0, 0, 0, 255); Wh = (255, 255, 255, 255); T = (0, 0, 0, 0)
W, H = 18, 24          # lienzo de cada dibujo antes del halo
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
    entre la tunica y el baston). Sin esto, el suelo se asoma por ahi como puntos sueltos."""
    a = [[img.getpixel((x, y))[3] > 0 for x in range(img.width)] for y in range(img.height)]
    for y in range(img.height):
        for x in range(img.width):
            if a[y][x]: continue
            left = any(a[y][x - k] for k in (1, 2) if x - k >= 0)
            right = any(a[y][x + k] for k in (1, 2) if x + k < img.width)
            if left and right: img.putpixel((x, y), Wh)
    return img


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
# F: el clasico. Tunica larga con ribete blanco en la orilla, estrella en el sombrero y baston con
# un orbe que se enciende (se pone negro con chispas) en el 2do cuadro.
F_TOP = [
    "      ##",
    "      ##",
    "     ####",
    "     #..#",
    "    #....#",
    "    ##..##",
    "   ########",
    "   ########",
    "##############",
    " ############",
    "  #........#",
    "  #.#....#.#",
    "  #........#",
    " ##...##...##",
    " ##........####",      # la manga derecha llega al baston
    "###........####",
    "####......####",
    "#####....#####",
    "######..######",
]
F_SKIRT = [
    " ############",
    "##############",
    "##############",
    "#............#",       # ribete de la orilla
    "##############",
]
F_STAFF = [" #"] * 17
F_ORB = [
    [" ### ",
     "#...#",
     "#...#",
     "#...#",
     " ### "],
    ["# # #",
     " ### ",
     "##.##",
     " ### ",
     "# # #"],
]


def hechicero_f(f):
    return compose([(F_SKIRT, 0, 19), (F_TOP, 0, f), (F_STAFF, 14, 7), (F_ORB[f], 13, 2)])


# ---------------------------------------------------------------------------------------------
# G: viejo encorvado. La cabeza va adelantada (hacia el baston), la punta del sombrero cae hacia
# atras, tiene joroba y nariz larga, y la capa ondea detras (cambia de forma). El cristal del
# baston parpadea: blanco en un cuadro y negro con brillo en el otro.
G_TOP = [
    "##",
    " ##",
    "  ###",
    "   ###",
    "   ####",
    "   #####",
    "   ######",
    "  ########",
    "  #########",
    " #############",
    "  ###......#",
    " ####.#..#.#",
    " ####.......#",        # nariz larga que sale de la cara
    "#####.##...#",         # bigote
    "#####.......###",      # manga hacia el baston
    "######.....###",
    "#######...###",
    "########..##",         # barba en punta, inclinada hacia adelante
    "#########.#",
]
# la capa: en un cuadro la orilla se levanta hacia atras y en el otro cae
G_CAPE = [
    ["############",
     "#############",
     "############",
     " ###########",
     "  ##########",
     "   #########"],
    [" ###########",
     "#############",
     "#############",
     "#############",
     "#############",
     " ############"],
]
G_STAFF = [" #"] * 15
G_GEM = [
    ["  #  ",
     " #.# ",
     "#...#",
     "#...#",
     " #.# ",
     "  #  "],
    ["  #  ",
     " ### ",
     "##.##",
     "#####",
     " ### ",
     "  #  "],
]


def hechicero_g(f):
    return compose([(G_CAPE[f], 0, 18), (G_TOP, 0, 1 + f), (G_STAFF, 14, 9), (G_GEM[f], 13, 2)])


# ---------------------------------------------------------------------------------------------
# H: enojado. Cejas en V, barba muy larga terminada en punta, baston simple en una mano y un orbe
# flotando sobre la otra mano (el orbe sube cuando el cuerpo baja, y se enciende).
H_TOP = [
    "        ##",
    "        ##",
    "       ####",
    "       ####",
    "      ######",
    "      ######",
    "     ########",
    "     ########",
    "     ##########",
    "    ############",
    "    #.#....#.#",        # cejas en V: la orilla de afuera arriba...
    "    #.##..##.#",        # ...y la de adentro abajo, junto al ojo
    "    #........#",
    "   ##..####..##",       # bigote con el ceno fruncido
    "   ##........####",
    "  ###........####",
    " .####......###",       # brazo izquierdo extendido y mano abierta (el '.')
    "    ###....###",
    "    ###....###",
    "    ####..####",
    "    ####..####",
    "    #####.####",
]
H_SKIRT = [
    "    ##########",
    "   ############",
    "   ############",
]
H_STAFF = ["##"] + [" #"] * 17
H_ORB = [
    [" ## ",
     "#..#",
     "#..#",
     " ## "],
    [" ## ",
     "##.#",
     "####",
     " ## "],
]


def hechicero_h(f):
    return compose([(H_SKIRT, 0, 21), (H_TOP, 0, f), (H_STAFF, 15, 6), (H_ORB[f], 0, 10 - f)])


# ---------------------------------------------------------------------------------------------
# I: sombrero torcido (la punta se dobla y cae hacia un lado), tunica con la orilla rota y baston con una
# calavera chica; en el 2do cuadro la calavera se enciende (negra con los ojos blancos).
I_TOP = [
    "",
    "  ###",
    " #####",
    "##  ###",
    "#    ###",
    "     ####",
    "    #####",
    "   #######",
    "##############",
    " ############",
    "  #........#",
    "  #.#....#.#",
    "  #........#",
    " ##...##...##",
    " ##........####",
    "###........####",
    "####......####",
    "#####....#####",
    "######..######",
]
I_SKIRT = [
    " ############",
    "##############",
    "##############",
    "##############",
    "# ### ## ### #",       # orilla gastada y rota
]
I_STAFF = [" #"] * 17
I_SKULL = [
    [" ### ",
     "#...#",
     "#.#.#",
     "#...#",
     " #.# "],
    [" ### ",
     "#####",
     "#.#.#",
     "#####",
     " ### "],
]


def hechicero_i(f):
    return compose([(I_SKIRT, 0, 19), (I_TOP, 0, f), (I_STAFF, 14, 7), (I_SKULL[f], 13, 2)])


# ---------------------------------------------------------------------------------------------
# HF: el H (enojado, con el orbe flotando en la mano) pero con el baston del F (orbe en la punta que se
# enciende en el 2do cuadro). "HF" es la que se eligio para el juego.
def hechicero_hf(f):
    return compose([(H_SKIRT, 0, 21), (H_TOP, 0, f), (F_STAFF, 14, 7), (F_ORB[f], 13, 2), (H_ORB[f], 0, 10 - f)])


VARIANTS = [('f', hechicero_f), ('g', hechicero_g), ('h', hechicero_h), ('i', hechicero_i), ('hf', hechicero_hf)]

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
            img = fn(f); img.save(f'{OUT}hechicero_{name}_{f + 1}.png')
            big = img.resize((img.width * Z, img.height * Z), Image.NEAREST)
            sheet.alpha_composite(big, (x0 + f * (cell_w + 6), top))
    sheet.save(OUT + 'hechicero_opciones.png')
    print('listo')
