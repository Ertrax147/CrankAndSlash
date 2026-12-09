# Genera la pistola que se ve junto al personaje, ya girada en 32 angulos (1-bit, con borde blanco).
# Uso, desde la raiz del repositorio:  python arte/herramientas/generar_pistola.py
# Necesita Pillow (pip install Pillow).
#
# Por que asi: girar un dibujo chico de 1-bit mientras se juega (drawRotated) lo deja con pixeles
# rotos. Lo recomendado en Playdate es dibujarlo de antemano en cada angulo. Aqui la pistola se
# define con figuras (rectangulos y poligonos), se dibuja 8 veces mas grande en cada angulo y se
# achica: asi cada angulo queda nitido. Al apuntar hacia la izquierda se dibuja volteada, para que
# la empunadura quede siempre hacia abajo.
#
# Guarda source/images/weapons/pistola-table-25-25.png: una grilla de 32 cuadros de 25x25. Ese
# nombre ("-table-ancho-alto") es el que el compilador de Playdate reconoce como tabla de imagenes;
# el juego la carga con gfx.imagetable.new("images/weapons/pistola").
# El cuadro 1 apunta a la derecha y los siguientes giran en el sentido del reloj.
import math
from PIL import Image, ImageDraw, ImageFilter

FRAMES = 32   # cuantos angulos (cada 11,25 grados)
SIZE = 25     # tamano de cada cuadro, en pixeles
SS = 8        # cuantas veces mas grande se dibuja antes de achicar
COLS = 8      # cuadros por fila en la grilla
CENTER = (2.5, 0.8)  # punto de la pistola que queda en el centro del cuadro (sobre el se gira)

# La pistola apuntando a la derecha, en pixeles. x crece hacia la punta del canon, y hacia abajo.
BLACK_SHAPES = [
    [(-4, -3.5), (9, -3.5), (9, 0), (-4, 0)],            # corredera
    [(9, -3), (10.5, -3), (10.5, -0.8), (9, -0.8)],      # punta del canon
    [(7.8, -4.6), (9, -4.6), (9, -3.5), (7.8, -3.5)],    # mira de adelante
    [(-4, -4.4), (-2.8, -4.4), (-2.8, -3.5), (-4, -3.5)],  # mira de atras
    [(-4, 0), (0.6, 0), (-0.4, 6.6), (-5, 6.6)],         # empunadura
    [(0.6, 0), (4.2, 0), (4.2, 2.6), (0.2, 2.6)],        # guardamonte
]
# Detalles blancos: pocos y grandes. Con mas detalle (por ejemplo rayas en la empunadura), en los
# angulos diagonales se convertian en puntos sueltos.
WHITE_SHAPES = [
    [(0.5, -2.7), (6, -2.7), (6, -1.3), (0.5, -1.3)],    # ventana de expulsion
    [(1.3, 0.5), (3.3, 0.5), (3.3, 1.8), (1.1, 1.8)],    # hueco del guardamonte
]


def transform(points, angle, flipped):
    """Lleva los puntos de la pistola al cuadro grande: centra, voltea si apunta a la izquierda y gira."""
    out = []
    for (x, y) in points:
        x, y = x - CENTER[0], y - CENTER[1]
        if flipped:
            y = -y
        rx = x * math.cos(angle) - y * math.sin(angle)
        ry = x * math.sin(angle) + y * math.cos(angle)
        out.append(((rx + SIZE / 2) * SS, (ry + SIZE / 2) * SS))
    return out


def layer(shapes, angle, flipped):
    """Dibuja las figuras en grande y devuelve, achicado, cuanto cubre cada pixel (0 a 255)."""
    big = Image.new('L', (SIZE * SS, SIZE * SS), 0)
    d = ImageDraw.Draw(big)
    for shape in shapes:
        d.polygon(transform(shape, angle, flipped), fill=255)
    return big.resize((SIZE, SIZE), Image.BOX)


def frame(index):
    angle = index * 2 * math.pi / FRAMES
    flipped = math.cos(angle) < -1e-9  # apunta hacia la izquierda
    black = layer(BLACK_SHAPES, angle, flipped)
    white = layer(WHITE_SHAPES, angle, flipped)
    img = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
    for y in range(SIZE):
        for x in range(SIZE):
            if white.getpixel((x, y)) >= 165:      # un detalle blanco cubre casi todo el pixel
                img.putpixel((x, y), (255, 255, 255, 255))
            elif black.getpixel((x, y)) >= 110:    # la pistola cubre cerca de la mitad del pixel
                img.putpixel((x, y), (0, 0, 0, 255))
    # borde blanco de 1 pixel alrededor, para que se vea sobre cualquier fondo
    grown = img.split()[3].filter(ImageFilter.MaxFilter(3))
    out = Image.new('RGBA', img.size, (0, 0, 0, 0))
    out.paste((255, 255, 255, 255), mask=grown)
    out.alpha_composite(img)
    return out


rows = (FRAMES + COLS - 1) // COLS
sheet = Image.new('RGBA', (COLS * SIZE, rows * SIZE), (0, 0, 0, 0))
for i in range(FRAMES):
    sheet.paste(frame(i), ((i % COLS) * SIZE, (i // COLS) * SIZE))
path = f'source/images/weapons/pistola-table-{SIZE}-{SIZE}.png'
sheet.save(path)
print(f'{FRAMES} cuadros guardados en {path}')
