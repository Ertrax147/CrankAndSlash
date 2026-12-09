# Genera los dibujos de los enemigos (fantasma, murcielago, oso, golem, arana) con 2 cuadros cada uno.
# Uso, desde la raiz del repositorio:  python arte/herramientas/generar_enemigos.py
# Necesita Pillow (pip install Pillow). Los elegidos se copian a source/images/enemies/ (sin el numero de candidato).
from PIL import Image, ImageDraw, ImageFilter
SCR = "arte/enemigos/"  # aqui se guarda la vista previa
B=(0,0,0,255); Wh=(255,255,255,255); T=(0,0,0,0)
def halo(img, r=1):
    a = img.split()[3]; big = a.filter(ImageFilter.MaxFilter(2*r+1))
    out = Image.new('RGBA', img.size, T); out.paste(Wh, mask=big); out.alpha_composite(img); return out
def pad(img, p=1):
    o = Image.new('RGBA',(img.width+2*p,img.height+2*p),T); o.alpha_composite(img,(p,p)); return o
def blob(d, prims):
    for kind,box in prims: (d.ellipse if kind=='e' else d.rectangle)(box, fill=B)
    for kind,(x0,y0,x1,y1) in prims: (d.ellipse if kind=='e' else d.rectangle)((x0+1,y0+1,x1-1,y1-1), fill=Wh)
def shade(img, fn):
    for x in range(img.width):
        for y in range(img.height):
            if img.getpixel((x,y))==Wh and fn(x,y) and (x+y)%2==0: img.putpixel((x,y),B)
def shift(img, dx, dy):
    o=Image.new('RGBA',img.size,T); o.alpha_composite(img,(dx,dy)) if dx>=0 and dy>=0 else o.paste(img,(dx,dy)); return o

def mirror_left(img):
    """Copia la mitad izquierda del dibujo, reflejada, sobre la derecha: asi queda simetrico exacto."""
    left = img.crop((0, 0, (img.width + 1) // 2, img.height))
    flipped = left.transpose(Image.FLIP_LEFT_RIGHT)
    img.paste(flipped, (img.width - left.width, 0), flipped)
    return img
def px(img, points, color):
    """Pinta pixeles sueltos y tambien su reflejo al otro lado."""
    for (x, y) in points:
        img.putpixel((x, y), color); img.putpixel((img.width - 1 - x, y), color)

# ---------- fantasma (2 cuadros: sube y baja 1 px, y la orilla cambia). Blanco y enojado: ojos
# inclinados y boca en zigzag. (El primero tenia ojos cuadrados y un sombreado tramado que de cerca
# se veia como ruido.)
def ghost(f):
    s=Image.new('RGBA',(17,20),T); d=ImageDraw.Draw(s)
    dy = 0 if f==0 else 1
    bumps = [('e',(1,13+dy,5,18+dy)),('e',(6,13+dy,10,18+dy)),('e',(11,13+dy,15,18+dy))] if f==0 else \
            [('e',(1,14,5,19)),('e',(6,13,10,18)),('e',(11,14,15,19))]
    blob(d,[('e',(1,dy,15,13+dy)),('r',(1,7+dy,15,16+dy))]+bumps)
    px(s,[(4,5+dy),(4,6+dy),(5,6+dy),(4,7+dy),(5,7+dy),(6,7+dy),(5,8+dy),(6,8+dy)],B)   # ojos inclinados
    px(s,[(5,12+dy),(6,11+dy),(7,12+dy),(8,11+dy)],B)                                   # boca en zigzag
    return s
# ---------- murcielago (2 cuadros: alas arriba / abajo)
def bat(f):
    s=Image.new('RGBA',(20,14),T); d=ImageDraw.Draw(s)
    if f==0:   # alas arriba
        d.polygon([(9,6),(0,0),(1,6),(3,4),(4,8),(6,6),(9,9)],fill=B)
        d.polygon([(10,6),(19,0),(18,6),(16,4),(15,8),(13,6),(10,9)],fill=B)
    else:      # alas abajo
        d.polygon([(9,5),(0,8),(2,13),(4,10),(5,13),(7,10),(9,9)],fill=B)
        d.polygon([(10,5),(19,8),(17,13),(15,10),(14,13),(12,10),(10,9)],fill=B)
    d.ellipse((7,3,12,11),fill=B)
    d.polygon([(7,4),(7,0),(9,3)],fill=B); d.polygon([(12,4),(12,0),(10,3)],fill=B)
    s.putpixel((8,6),Wh); s.putpixel((11,6),Wh)
    return s
# ---------- oso (2 cuadros: rebota 1 px: la cabeza baja y los brazos suben). De cuerpo entero, con la
# cabeza grande para que la cara se lea: cejas enojadas, hocico y garras. Cada parte es blanca con
# contorno negro y se dibuja encima de la anterior. Se dibuja la mitad izquierda y se refleja.
def bear(f):
    s=Image.new('RGBA',(24,28),T); d=ImageDraw.Draw(s)
    dy = 0 if f==0 else 1
    part = lambda box: d.ellipse(box,fill=Wh,outline=B)
    part((4,22,10,27))                               # pata
    part((0,14-dy,6,23-dy))                          # brazo
    part((3,13,20,26))                               # cuerpo
    part((2,0+dy,8,6+dy)); d.ellipse((4,2+dy,6,4+dy),fill=B)   # oreja y su interior
    part((2,2+dy,21,16+dy))                          # cabeza
    part((8,8+dy,15,15+dy))                          # hocico
    d.ellipse((8,18,15,25),outline=B)                # panza
    mirror_left(s)
    px(s,[(6,7+dy),(7,7+dy),(6,8+dy),(7,8+dy)],B)    # ojos
    px(s,[(4,4+dy),(5,4+dy),(6,5+dy),(7,5+dy)],B)    # cejas enojadas
    px(s,[(10,9+dy),(11,9+dy),(11,10+dy)],B)         # nariz
    px(s,[(11,12+dy),(10,13+dy),(9,13+dy)],B)        # boca
    px(s,[(1,22-dy),(2,23-dy),(4,23-dy)],B)          # garras
    return s
# ---------- golem (2 cuadros: brazos suben / bajan)
def golem(f):
    s=Image.new('RGBA',(24,22),T); d=ImageDraw.Draw(s)
    a = 0 if f==0 else 2
    blob(d,[('r',(6,7,17,17)),('r',(8,1,15,8)),('r',(0,6+a,5,14+a)),('r',(18,6+a,23,14+a)),('r',(6,16,10,21)),('r',(13,16,17,21))])
    d.rectangle((9,3,10,4),fill=B); d.rectangle((13,3,14,4),fill=B)                  # ojos
    d.line([(10,6),(13,6)],fill=B)
    d.line([(10,10),(12,13)],fill=B); d.line([(12,13),(11,15)],fill=B)               # grieta
    d.point((15,9),fill=B); d.point((8,14),fill=B)
    shade(s, lambda x,y: x>=12 and 8<=y<=19)
    return s
# ---------- arana (2 cuadros: las rodillas suben y bajan). Patas largas y finas, con las rodillas
# arriba, y cuerpo chico. Se dibuja la mitad izquierda y se refleja.
def spider(f):
    s=Image.new('RGBA',(22,17),T); d=ImageDraw.Draw(s)
    k = 0 if f==0 else 1
    legs=[[(9,8),(5,1+k),(1,8)],[(9,9),(4,4-k),(0,11)],[(9,10),(4,9+k),(1,15)],[(9,11),(6,12-k),(5,16)]]
    for leg in legs: d.line(leg,fill=B)
    d.ellipse((7,7,14,12),fill=B)                    # abdomen
    d.ellipse((8,4,13,8),fill=B)                     # cabeza
    mirror_left(s)
    px(s,[(9,6)],Wh)                                 # ojos
    return s

# ---------- jefe: un murcielago grande dibujado a su tamano (2 cuadros: alas arriba / abajo). Alas
# anchas con festones y una garra en el borde, orejas redondas grandes, ojos inclinados y colmillos.
# (Antes era el murcielago comun agrandado al doble.) Se dibuja la mitad izquierda y se refleja.
def boss(f):
    s=Image.new('RGBA',(40,28),T); d=ImageDraw.Draw(s)
    if f==0:   # alas arriba
        wing=[(17,12),(8,6),(6,2),(5,7),(0,9),(2,18),(5,14),(8,21),(11,16),(14,23),(17,19)]
    else:      # alas abajo
        wing=[(17,12),(9,10),(6,7),(6,11),(0,14),(3,24),(6,19),(9,26),(12,20),(15,27),(17,21)]
    d.polygon(wing,fill=B)
    d.ellipse((12,0,17,8),fill=B)                    # oreja
    d.ellipse((14,5,25,16),fill=B)                   # cabeza
    d.ellipse((15,10,24,25),fill=B)                  # cuerpo
    mirror_left(s)
    px(s,[(14,3),(14,4),(15,4)],Wh)                                   # interior de la oreja
    px(s,[(16,9),(17,9),(16,10),(17,10),(15,9)],Wh)                   # ojos inclinados
    px(s,[(17,13),(18,13),(17,14),(17,15)],Wh)                        # boca y colmillos
    return s

designs=[("fantasma",ghost),("murcielago",bat),("oso",bear),("golem",golem),("arana",spider),("jefe",boss)]
rows=[]
for n,fn in designs:
    for f in (0,1):
        sp=halo(pad(fn(f),1),1); sp.save(f"arte/enemigos/{n}_{f+1}.png"); rows.append((n,f,sp))
grass = Image.open('source/images/map/grass_tile.png').convert('RGBA').resize((32,32),Image.NEAREST)
W=len(designs)*58+16; H=44
bg=Image.new('RGBA',(W,H),Wh)
for x in range(0,W,32):
    for y in range(0,H,32): bg.alpha_composite(grass,(x,y))
dd=ImageDraw.Draw(bg)
for i,(n,fn) in enumerate(designs):
    x0=8+i*58
    for f in (0,1):
        sp=rows[i*2+f][2]
        bg.alpha_composite(sp,(x0+f*27+(26-sp.width)//2, 8))
    dd.text((x0+22,34),str(i+1),fill=B)
bg.convert('RGB').resize((W*5,H*5),Image.NEAREST).save(SCR+"enemies2_preview.png")
print([(n,f,sp.size) for n,f,sp in rows][::2])
