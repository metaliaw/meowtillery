"""Genera los sprites de tanques en pixel art (vista lateral, mirando a la derecha).

Escala realista: 1 px = 0,13 m, a partir de las medidas reales de cada tanque.
Referencias usadas (solo para proporciones; el dibujo es propio):
  - M4 Sherman: TM 9-731B "Medium Tank M4A2" (1943), US War Department, dominio público.
    https://commons.wikimedia.org/wiki/File:TM_9-731B_Medium_Tank_M4A2_(1943).djvu
  - Centurion: foto "Centurion Mk VII (Panzer 57) pic05.JPG", CC0 (casco y tren de rodaje
    iguales al Mk1; el cañón se dibuja como el 17 libras del Mk1).
    https://commons.wikimedia.org/wiki/File:Centurion_Mk_VII_(Panzer_57)_pic05.JPG
  - Carro Armato P26/40: foto "Ansaldo P40 01.jpg", dominio público.
    https://commons.wikimedia.org/wiki/File:Ansaldo_P40_01.jpg
  - M13/40 y Semovente da 75/18: medidas públicas generales (largo ~4,9-5,0 m, alto
    2,4 m y 1,85 m); el dibujo es propio, sin calcar fotos ni planos.
  - BT-42, StuG III G, KV-1, Strv m/42, L-60 (Strv m/40), Sav m/43 y M24 Chaffee: largo y
    alto públicos de cada uno y su tren de rodaje (cuántas ruedas y rodillos); el dibujo
    es propio, sin calcar fotos ni planos. Sin insignias nacionales.
  - Sentinel AC3, Ram II y Bob Semple (Mancomunidad) y el avión CAC Boomerang: igual, largo
    y alto públicos y su tren de rodaje; dibujo propio, sin insignias.

Uso (desde la raíz del proyecto):  python tools/generar_sprites.py
Escribe assets/<tanque>.png, assets/<tanque>_enemigo.png y tools/vista_previa.png.
Sin dependencias: escribe los PNG a mano con zlib.
"""

import os
import struct
import zlib

ANCHO, ALTO = 80, 28  # lienzo simétrico: el casco queda centrado en x = 40
SUELO = ALTO - 1

# Paletas: mismas claves para todos, así el bando enemigo es un cambio de colores.
COMUNES = {
    "tdk": (34, 34, 32), "t": (62, 62, 58), "tlt": (98, 98, 92),
    "goma": (40, 40, 38), "sombra": (26, 26, 24), "borde": (20, 20, 16),
    "estrella": (222, 222, 210),
    "vidrio": (150, 196, 214), "helice": (150, 150, 140),
}
PALETAS = {
    "verde_oliva": {"dk": (52, 58, 33), "b": (86, 92, 52), "lt": (118, 124, 74), "hl": (152, 158, 100)},
    "verde_britanico": {"dk": (40, 50, 36), "b": (64, 78, 54), "lt": (92, 108, 76), "hl": (126, 142, 104)},
    "arena": {"dk": (138, 116, 76), "b": (184, 160, 108), "lt": (210, 190, 138), "hl": (232, 216, 170)},
    "verde_sovietico": {"dk": (56, 70, 40), "b": (90, 110, 62), "lt": (122, 142, 88), "hl": (160, 178, 120)},
    "gris_enemigo": {"dk": (50, 52, 58), "b": (82, 86, 94), "lt": (116, 120, 130), "hl": (154, 158, 168)},
    # Encalado de invierno soviético: cal blanca gastada sobre el verde 4BO.
    "invierno": {"dk": (138, 144, 146), "b": (196, 202, 204), "lt": (220, 224, 226), "hl": (240, 242, 244),
                 "parche": (84, 96, 54)},
    # Verde finlandés de la Guerra de Continuación (sin las manchas, que a este tamaño no se leen).
    "verde_finlandes": {"dk": (46, 60, 42), "b": (78, 98, 66), "lt": (108, 128, 92), "hl": (144, 162, 122)},
    # Verde oliva sueco, más pardo.
    "verde_sueco": {"dk": (62, 64, 40), "b": (100, 102, 66), "lt": (132, 134, 92), "hl": (168, 168, 122)},
    # Pardo caqui de la Mancomunidad (el «SCC 2» británico que usaban Canadá y Australia).
    "caqui": {"dk": (74, 62, 42), "b": (114, 100, 68), "lt": (146, 132, 94), "hl": (182, 168, 126)},
}


class Lienzo:
    def __init__(self, paleta, con_estrella=True):
        self.px = {}
        self.pal = {**COMUNES, **PALETAS[paleta]}
        self.con_estrella = con_estrella

    def poner(self, x, y, c):
        if 0 <= x < ANCHO and 0 <= y < ALTO:
            self.px[(x, y)] = self.pal[c]

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.poner(x, y, c)

    def poligono(self, puntos, c):
        """Rellena los píxeles cuyo centro cae dentro del polígono."""
        xs = [p[0] for p in puntos]
        ys = [p[1] for p in puntos]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            for x in range(int(min(xs)), int(max(xs)) + 1):
                if _dentro(x + 0.5, y + 0.5, puntos):
                    self.poner(x, y, c)

    def circulo(self, cx, cy, r, c):
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    self.poner(x, y, c)

    def linea_h(self, x0, x1, y, c, paso=1):
        for x in range(x0, x1 + 1, paso):
            self.poner(x, y, c)

    def linea_v(self, x, y0, y1, c):
        for y in range(y0, y1 + 1):
            self.poner(x, y, c)

    def contorno(self):
        """Borde oscuro de 1 px alrededor de la silueta, para que se lea sobre cualquier terreno."""
        borde = set()
        for (x, y) in self.px:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                v = (x + dx, y + dy)
                if v not in self.px and 0 <= v[0] < ANCHO and 0 <= v[1] < ALTO:
                    borde.add(v)
        for (x, y) in borde:
            self.px[(x, y)] = self.pal["borde"]

    def rueda(self, cx, cy, r):
        self.circulo(cx, cy, r, "goma")
        self.circulo(cx, cy, r - 0.9, "b")
        self.circulo(cx, cy, 0.7, "hl")

    def piñon(self, cx, cy, r):
        self.circulo(cx, cy, r, "t")
        for i, (dx, dy) in enumerate(((0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1))):
            if i % 2 == 0:
                self.poner(int(cx + dx * r), int(cy + dy * r), "tlt")
        self.circulo(cx, cy, r - 1.4, "dk")
        self.circulo(cx, cy, 0.8, "lt")

    def oruga(self, contorno, interior):
        self.poligono(contorno, "tdk")
        self.poligono(interior, "sombra")
        # Eslabones: puntos claros en el tramo que apoya en el suelo.
        xs = [p[0] for p in contorno]
        self.linea_h(int(min(xs)) + 4, int(max(xs)) - 4, SUELO, "t", 2)

    def estrella(self, cx, cy):
        """Estrella aliada de 5×3 px."""
        if self.con_estrella:
            for dx, dy in ((0, -1), (-2, 0), (-1, 0), (0, 0), (1, 0), (2, 0), (-1, 1), (1, 1)):
                self.poner(cx + dx, cy + dy, "estrella")

    def desgaste(self):
        """Manchas de verde donde la cal se gastó (solo paletas con "parche")."""
        if "parche" not in self.pal:
            return
        base = self.pal["b"]
        for (x, y), c in list(self.px.items()):
            if c == base and ((x // 3) * 3 + (y // 2) * 5) % 13 == 0:
                self.px[(x, y)] = self.pal["parche"]

    def png(self, ruta, escala=1, fondo=None):
        filas = []
        for y in range(ALTO):
            fila = b""
            for x in range(ANCHO):
                c = self.px.get((x, y))
                rgba = bytes((*c, 255)) if c else (bytes((*fondo, 255)) if fondo else b"\0\0\0\0")
                fila += rgba * escala
            filas += [fila] * escala
        _escribir_png(ruta, filas, ANCHO * escala, ALTO * escala)


def _dentro(x, y, pts):
    dentro = False
    j = len(pts) - 1
    for i in range(len(pts)):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            dentro = not dentro
        j = i
    return dentro


def _escribir_png(ruta, filas, w, h):
    crudo = b"".join(b"\0" + f for f in filas)

    def bloque(tipo, datos):
        return (struct.pack(">I", len(datos)) + tipo + datos
                + struct.pack(">I", zlib.crc32(tipo + datos) & 0xFFFFFFFF))

    with open(ruta, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        f.write(bloque(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)))
        f.write(bloque(b"IDAT", zlib.compress(crudo, 9)))
        f.write(bloque(b"IEND", b""))


# ---------------------------------------------------------------------------
# M4 Sherman temprano: 5,84 m de largo, 2,74 m de alto. Casco x 18-62.
# Suspensión VVSS: 3 bogies de 2 ruedas con rodillo de retorno encima.
# Piñón de tracción adelante (alto), rueda tensora atrás. Torreta fundida redondeada.
# ---------------------------------------------------------------------------
def sherman(l):
    l.oruga([(17, 23), (20, 20), (57, 19), (60, 17), (63, 19), (63, 23), (59, 27), (21, 27), (17, 25)],
            [(21, 22), (57, 21), (60, 20), (61, 23), (58, 25), (22, 25)])
    for c in (28, 39, 50):
        l.rect(c - 3, 21, c + 3, 22, "dk")
        l.rueda(c - 2.5, 24.5, 2.4)
        l.rueda(c + 2.5, 24.5, 2.4)
        l.circulo(c + 0.5, 20.5, 1.1, "tlt")
    l.circulo(20.5, 23.5, 2.6, "t")
    l.circulo(20.5, 23.5, 1.0, "dk")
    # Casco: cubierta plana, glacis inclinado y caja de transmisión redondeada al frente.
    l.poligono([(17, 12), (49, 12), (60, 17), (60, 20), (17, 20)], "b")
    l.poligono([(56, 16), (61, 17), (63, 19), (62, 21), (58, 21)], "b")
    l.linea_h(17, 49, 12, "hl")
    for i in range(11):
        l.poner(49 + i, 12 + i // 2, "lt")
    l.linea_h(17, 58, 19, "dk")
    l.linea_v(17, 12, 19, "dk")
    l.poligono([(50, 11), (54, 11), (56, 13), (50, 13)], "lt")  # capota del conductor
    l.linea_h(22, 40, 15, "dk")  # herramientas en el costado
    l.estrella(29, 16)
    l.piñon(59.5, 21, 3.2)
    # Torreta fundida, mantelete y cañón M3 de 75 mm (L/40).
    for y in range(6, 12):
        for x in range(28, 47):
            if ((x + 0.5 - 37) / 8.5) ** 2 + ((y + 0.5 - 11.5) / 5.6) ** 2 <= 1:
                l.poner(x, y, "b")
    l.linea_h(31, 42, 6, "hl")
    l.linea_h(29, 45, 11, "dk")
    l.rect(32, 5, 35, 5, "dk")  # escotilla del comandante
    l.rect(44, 8, 46, 11, "lt")
    l.linea_v(46, 8, 11, "dk")
    l.linea_h(47, 66, 8, "lt")
    l.linea_h(47, 66, 9, "dk")


# ---------------------------------------------------------------------------
# Centurion Mk1: casco 7,6 m, alto 3,0 m. Casco x 11-68.
# Faldones laterales sobre la oruga, 6 ruedas grandes (Horstmann, en pares).
# Tracción atrás, rueda tensora adelante. Torreta larga y baja; cañón de 17 libras con freno de boca.
# ---------------------------------------------------------------------------
def centurion(l):
    l.oruga([(10, 21), (14, 17), (64, 17), (68, 20), (66, 24), (62, 27), (16, 27), (10, 24)],
            [(13, 21), (64, 21), (63, 24), (17, 25)])
    for x in (21, 27, 35, 41, 49, 55):
        l.rueda(x, 24, 2.8)
    l.piñon(14, 21.5, 3.2)
    l.circulo(64.5, 21.5, 2.8, "t")
    l.circulo(64.5, 21.5, 1.0, "dk")
    # Casco con glacis largo.
    l.poligono([(9, 11), (55, 11), (69, 17), (69, 19), (9, 19)], "b")
    l.linea_h(9, 55, 11, "hl")
    for i in range(14):
        l.poner(55 + i, 11 + (i * 6) // 14, "lt")
    l.rect(8, 9, 14, 11, "dk")  # cajón trasero
    # Faldones (bazooka plates) en paneles.
    l.poligono([(12, 13), (65, 13), (67, 17), (67, 20), (12, 20)], "b")
    l.linea_h(12, 65, 13, "lt")
    l.linea_h(12, 67, 20, "dk")
    for x in range(21, 66, 9):
        l.linea_v(x, 14, 19, "dk")
    # Torreta: frente redondeado, bustle trasero con cajones.
    l.poligono([(22, 11), (23, 8), (27, 5), (46, 5), (51, 7), (53, 10), (53, 11)], "b")
    l.linea_h(27, 46, 5, "hl")
    l.linea_h(23, 53, 11, "dk")
    l.rect(25, 8, 33, 9, "dk")  # cajones de la torreta
    l.linea_h(26, 32, 8, "lt", 2)
    l.rect(30, 3, 34, 4, "lt")  # cúpula
    l.rect(52, 6, 55, 10, "lt")
    l.linea_v(55, 6, 10, "dk")
    # 17 libras: largo, con freno de boca.
    l.linea_h(56, 77, 7, "lt")
    l.linea_h(56, 77, 8, "dk")
    l.rect(77, 6, 79, 9, "b")
    l.linea_v(79, 6, 9, "dk")


# ---------------------------------------------------------------------------
# Carro Armato P26/40: 5,8 m de largo, 2,5 m de alto. Casco x 20-59.
# 8 ruedas chicas en 4 bogies con ballestas, 3 rodillos de retorno.
# Tracción adelante. Superestructura remachada, torreta facetada, cañón 75/34.
# ---------------------------------------------------------------------------
def p40(l):
    l.oruga([(20, 22), (23, 19), (54, 18), (57, 17), (60, 19), (60, 23), (56, 27), (23, 27), (20, 25)],
            [(23, 21), (55, 20), (57, 22), (55, 25), (24, 25)])
    for a in (27, 34, 41, 48):
        l.rect(a - 1, 22, a + 4, 23, "dk")
        for x in (a + 0.5, a + 3.5):  # ruedas chicas: goma y centro oscuro
            l.circulo(x, 25, 2.0, "goma")
            l.circulo(x, 25, 1.0, "dk")
    for x in (31, 39, 47):
        l.circulo(x, 19.5, 1.0, "tlt")
    l.circulo(22.5, 22.5, 2.5, "t")
    l.circulo(22.5, 22.5, 0.9, "dk")
    # Guardabarros y superestructura.
    l.poligono([(20, 14), (51, 14), (58, 17), (58, 19), (20, 19)], "b")
    l.linea_h(19, 60, 19, "dk")
    l.linea_h(20, 51, 14, "hl")
    for i in range(8):
        l.poner(51 + i, 14 + (i * 3) // 8, "lt")
    l.linea_h(22, 50, 16, "dk", 3)  # remaches
    l.linea_h(21, 29, 15, "dk", 2)  # rejillas del motor
    l.piñon(56, 20.5, 3.0)
    # Torreta facetada y 75/34.
    l.poligono([(31, 14), (33, 10), (36, 8), (46, 8), (49, 10), (50, 14)], "b")
    l.linea_h(36, 46, 8, "hl")
    l.linea_h(32, 49, 13, "dk")
    l.poner(35, 11, "dk")
    l.poner(41, 11, "dk")
    l.rect(49, 10, 51, 13, "lt")
    l.linea_v(51, 10, 13, "dk")
    l.linea_h(52, 66, 11, "lt")
    l.linea_h(52, 66, 12, "dk")


# ---------------------------------------------------------------------------
# Tren de rodaje italiano (M13/40 y sus semoventi): dos bogies de 4 ruedas chicas
# con ballestas encima, piñón adelante, rueda tensora atrás y 3 rodillos de retorno.
# Casco x 21-59 (4,9 m).
# ---------------------------------------------------------------------------
def _tren_m13(l):
    l.oruga([(21, 22), (24, 19), (55, 19), (58, 20), (59, 22), (56, 27), (24, 27), (21, 25)],
            [(24, 21), (55, 21), (56, 23), (55, 25), (25, 25)])
    for x0 in (27, 41):
        l.rect(x0, 22, x0 + 10, 23, "dk")  # ballesta
        for x in (x0 + 1, x0 + 4, x0 + 7, x0 + 10):
            l.circulo(x, 25, 1.6, "goma")
            l.circulo(x, 25, 0.7, "dk")
    for x in (31, 40, 49):
        l.circulo(x, 20, 0.9, "tlt")
    l.circulo(23.5, 23, 2.2, "t")
    l.circulo(23.5, 23, 0.8, "dk")
    l.piñon(56, 21.5, 2.6)


# ---------------------------------------------------------------------------
# Carro Armato M13/40: casco remachado de caja con el frente inclinado, torreta chica
# para dos con el cañón de 47/32 (corto y fino).
# ---------------------------------------------------------------------------
def m13_40(l):
    _tren_m13(l)
    l.poligono([(22, 13), (46, 13), (52, 15), (57, 18), (57, 19), (22, 19)], "b")
    l.linea_h(22, 46, 13, "hl")
    for i in range(6):
        l.poner(46 + i, 13 + i // 3, "lt")
    l.linea_h(23, 45, 15, "dk", 3)  # remaches
    l.linea_h(23, 31, 17, "dk", 2)  # rejillas del motor
    l.linea_h(22, 57, 19, "dk")
    # Torreta remachada y 47/32 con su máscara.
    l.poligono([(32, 13), (33, 9), (43, 9), (45, 11), (45, 13)], "b")
    l.linea_h(34, 42, 9, "hl")
    l.linea_h(33, 44, 12, "dk", 2)
    l.rect(45, 9, 46, 12, "lt")
    l.linea_v(46, 9, 12, "dk")
    l.linea_h(47, 57, 10, "lt")
    l.linea_h(47, 57, 11, "dk")


# ---------------------------------------------------------------------------
# Semovente da 75/18: el mismo chasis sin torreta, con una casamata baja (1,85 m)
# y el obús corto de 75/18 montado en la plancha delantera, un poco a un costado.
# ---------------------------------------------------------------------------
def semovente(l):
    _tren_m13(l)
    l.poligono([(22, 15), (26, 13), (45, 13), (54, 17), (57, 19), (22, 19)], "b")
    l.linea_h(26, 45, 13, "hl")
    for i in range(9):
        l.poner(45 + i, 13 + (i * 4) // 9, "lt")  # plancha delantera inclinada
    l.linea_h(24, 44, 16, "dk", 3)  # remaches
    l.linea_h(23, 29, 18, "dk", 2)
    l.linea_h(22, 57, 19, "dk")
    l.rect(33, 12, 38, 12, "dk")  # escotilla del jefe
    l.circulo(50.5, 15.5, 1.6, "lt")  # máscara del obús
    l.linea_h(52, 61, 15, "lt")
    l.linea_h(52, 61, 16, "dk")
    l.rect(61, 14, 62, 16, "b")  # boca


# ---------------------------------------------------------------------------
# Sherman Firefly (británico): el mismo casco del Sherman con el 17 libras,
# mucho más largo y con freno de boca, y la caja de la radio atrás de la torreta.
# ---------------------------------------------------------------------------
def firefly(l):
    sherman(l)
    l.rect(25, 7, 28, 10, "b")  # caja de la radio (bustle)
    l.linea_v(25, 7, 10, "dk")
    l.linea_h(25, 28, 7, "hl")
    l.linea_h(47, 76, 8, "lt")
    l.linea_h(47, 76, 9, "dk")
    l.rect(76, 7, 78, 10, "b")
    l.linea_v(78, 7, 10, "dk")


# ---------------------------------------------------------------------------
# Churchill Mk VII: 7,4 m de largo, 2,5 m de alto. Casco x 11-68.
# La oruga envuelve todo el costado (sube hasta el techo), 11 bogies de ruedas chicas,
# cajones con salidas de barro y puerta lateral. Torreta fundida y 75 mm corto.
# ---------------------------------------------------------------------------
def churchill(l):
    l.poligono([(10, 14), (13, 11), (66, 11), (69, 14), (69, 21), (65, 27), (15, 27), (10, 22)], "tdk")
    l.linea_h(14, 65, 11, "t", 2)  # eslabones del tramo superior
    l.linea_h(16, 64, SUELO, "t", 2)
    for i in range(11):
        l.circulo(16.5 + i * 4.6, 25, 1.7, "goma")
        l.circulo(16.5 + i * 4.6, 25, 0.7, "dk")
    l.piñon(13.5, 18.5, 2.8)  # tracción atrás, en alto
    l.circulo(66, 18.5, 2.4, "t")
    l.circulo(66, 18.5, 0.9, "dk")
    # Cajón lateral entre los tramos de oruga.
    l.rect(16, 13, 63, 22, "b")
    l.linea_h(16, 63, 13, "lt")
    l.linea_h(16, 63, 22, "dk")
    for x in range(19, 62, 6):
        l.rect(x, 20, x + 2, 21, "sombra")  # salidas de barro
    l.rect(37, 14, 42, 19, "lt")  # puerta de escape
    l.rect(38, 15, 41, 18, "b")
    # Techo y torreta.
    l.rect(15, 10, 64, 10, "b")
    l.linea_h(15, 64, 10, "hl")
    l.rect(58, 9, 63, 10, "lt")  # visor del conductor
    l.poligono([(32, 10), (33, 7), (36, 5), (47, 5), (50, 7), (51, 10)], "b")
    l.linea_h(36, 47, 5, "hl")
    l.linea_h(33, 50, 9, "dk")
    l.rect(37, 3, 41, 4, "lt")  # cúpula
    l.rect(50, 6, 52, 9, "lt")
    l.linea_v(52, 6, 9, "dk")
    l.linea_h(53, 63, 7, "lt")
    l.linea_h(53, 63, 8, "dk")


# ---------------------------------------------------------------------------
# T-34-85: casco 6,1 m, alto 2,7 m. Casco x 16-64.
# Suspensión Christie: 5 ruedas grandes sin rodillos de retorno, con hueco entre la 2ª
# y la 3ª. Tracción atrás. Planchas inclinadas, torreta grande y 85 mm largo.
# ---------------------------------------------------------------------------
def t34_85(l):
    l.oruga([(14, 22), (17, 19), (61, 19), (65, 21), (64, 24), (60, 27), (18, 27), (14, 24)],
            [(18, 22), (61, 21), (61, 24), (19, 25)])
    for x in (24, 31, 40, 47, 54):
        l.rueda(x, 23.6, 3.0)
    l.piñon(18, 22.5, 3.0)
    l.circulo(61, 22.5, 2.4, "t")
    l.circulo(61, 22.5, 0.9, "dk")
    l.poligono([(14, 19), (17, 13), (51, 13), (64, 19), (64, 20), (14, 20)], "b")
    l.linea_h(17, 51, 13, "hl")
    for i in range(13):
        l.poner(51 + i, 13 + (i * 6) // 13, "lt")
    l.linea_h(14, 64, 19, "dk")
    l.rect(21, 15, 25, 17, "lt")  # tanques de combustible externos
    l.linea_v(23, 15, 17, "dk")
    l.linea_h(28, 48, 16, "dk", 4)
    l.poligono([(27, 13), (28, 9), (31, 6), (48, 6), (51, 8), (52, 13)], "b")
    l.linea_h(31, 48, 6, "hl")
    l.linea_h(28, 51, 12, "dk")
    l.rect(31, 4, 35, 5, "lt")  # cúpula del comandante
    l.rect(51, 8, 53, 11, "lt")
    l.linea_v(53, 8, 11, "dk")
    l.linea_h(54, 79, 9, "lt")
    l.linea_h(54, 79, 10, "dk")
    l.desgaste()


# ---------------------------------------------------------------------------
# IS-2: casco 6,8 m, alto 2,7 m. Casco x 13-66.
# 6 ruedas por lado, 3 rodillos de retorno, tracción atrás. Glacis escalonado,
# torreta fundida enorme y cañón de 122 mm con freno de boca de doble cámara.
# ---------------------------------------------------------------------------
def is2(l):
    l.oruga([(12, 22), (15, 19), (63, 19), (67, 21), (66, 24), (62, 27), (16, 27), (12, 24)],
            [(16, 22), (63, 21), (63, 24), (17, 25)])
    for x in (21, 28, 35, 42, 49, 56):
        l.rueda(x, 24.4, 2.4)
    for x in (26, 38, 50):
        l.circulo(x, 20.5, 1.0, "tlt")
    l.piñon(15.5, 22, 2.8)
    l.circulo(63.5, 22, 2.4, "t")
    l.circulo(63.5, 22, 0.9, "dk")
    l.poligono([(12, 19), (14, 14), (55, 14), (60, 16), (61, 16), (66, 19), (66, 20), (12, 20)], "b")
    l.linea_h(14, 55, 14, "hl")
    for x in range(55, 61):
        l.poner(x, 14 + (x - 55) // 3, "lt")
    l.linea_h(60, 61, 16, "lt")
    for i in range(6):
        l.poner(61 + i, 16 + i // 2, "lt")
    l.linea_h(12, 66, 19, "dk")
    l.rect(18, 15, 22, 17, "lt")
    l.linea_v(20, 15, 17, "dk")
    l.poligono([(24, 14), (25, 10), (29, 6), (46, 6), (51, 9), (53, 14)], "b")
    l.linea_h(29, 46, 6, "hl")
    l.linea_h(25, 52, 13, "dk")
    l.rect(28, 4, 32, 5, "lt")
    l.rect(52, 8, 56, 12, "lt")  # mantelete grande
    l.linea_v(56, 8, 12, "dk")
    l.linea_h(57, 74, 9, "lt")
    l.linea_h(57, 74, 10, "dk")
    l.rect(75, 7, 79, 12, "b")  # freno de boca de doble cámara
    l.linea_v(77, 7, 12, "sombra")
    l.linea_v(79, 7, 12, "dk")
    l.desgaste()


# ---------------------------------------------------------------------------
# M18 Hellcat: cazatanques estadounidense, 5,4 m, muy bajo y el más rápido de la guerra.
# Casco x 19-61. 5 ruedas por lado con 4 rodillos de retorno, tracción adelante.
# Torreta abierta arriba y cañón de 76 mm largo con freno de boca.
# ---------------------------------------------------------------------------
def hellcat(l):
    l.oruga([(17, 22), (20, 19), (57, 19), (61, 20), (63, 22), (60, 27), (21, 27), (17, 25)],
            [(21, 22), (58, 21), (60, 23), (22, 25)])
    for x in (26, 32, 38, 44, 50):
        l.rueda(x, 24.4, 2.4)
    for x in (29, 35, 41, 47):
        l.circulo(x, 20.4, 0.9, "tlt")
    l.circulo(21, 22.5, 2.2, "t")
    l.circulo(21, 22.5, 0.8, "dk")
    l.piñon(58.5, 21.5, 2.8)
    # Casco bajo con glacis muy inclinado y costados en pendiente.
    l.poligono([(17, 19), (19, 15), (49, 15), (61, 18), (61, 20), (17, 20)], "b")
    l.linea_h(19, 49, 15, "hl")
    for i in range(12):
        l.poner(49 + i, 15 + (i * 3) // 12, "lt")
    l.linea_h(17, 61, 19, "dk")
    l.linea_h(21, 29, 17, "dk", 2)  # rejillas del motor (atrás)
    l.estrella(39, 17)
    # Torreta abierta: borde alto, sin techo (se ve el hueco oscuro).
    l.poligono([(30, 15), (31, 11), (34, 10), (45, 10), (47, 12), (48, 15)], "b")
    l.linea_h(34, 45, 10, "hl")
    l.rect(34, 11, 44, 11, "sombra")  # torreta abierta
    l.linea_h(31, 47, 14, "dk")
    l.rect(47, 11, 49, 14, "lt")
    l.linea_v(49, 11, 14, "dk")
    l.linea_h(50, 73, 12, "lt")
    l.linea_h(50, 73, 13, "dk")
    l.rect(73, 11, 75, 14, "b")  # freno de boca
    l.linea_v(75, 11, 14, "dk")


# ---------------------------------------------------------------------------
# M26 Pershing: tanque pesado estadounidense de 1945, 6,3 m. Casco x 15-64.
# 6 ruedas con 5 rodillos de retorno, tracción atrás. Torreta grande y cañón de 90 mm
# con freno de boca.
# ---------------------------------------------------------------------------
def pershing(l):
    l.oruga([(13, 22), (16, 19), (61, 19), (65, 21), (64, 24), (60, 27), (17, 27), (13, 24)],
            [(17, 22), (61, 21), (61, 24), (18, 25)])
    for x in (21, 28, 35, 42, 49, 56):
        l.rueda(x, 24.4, 2.5)
    for x in (24, 31, 38, 45, 52):
        l.circulo(x, 20.4, 0.9, "tlt")
    l.piñon(16.5, 22, 2.8)
    l.circulo(61.5, 22, 2.4, "t")
    l.circulo(61.5, 22, 0.9, "dk")
    l.poligono([(13, 19), (15, 14), (52, 14), (64, 18), (64, 20), (13, 20)], "b")
    l.linea_h(15, 52, 14, "hl")
    for i in range(12):
        l.poner(52 + i, 14 + (i * 4) // 12, "lt")
    l.linea_h(13, 64, 19, "dk")
    l.linea_h(17, 27, 16, "dk", 2)
    l.estrella(40, 16)
    l.poligono([(24, 14), (25, 10), (29, 7), (46, 7), (50, 9), (52, 14)], "b")
    l.linea_h(29, 46, 7, "hl")
    l.linea_h(25, 51, 13, "dk")
    l.rect(29, 5, 33, 6, "lt")  # cúpula
    l.rect(51, 8, 54, 12, "lt")
    l.linea_v(54, 8, 12, "dk")
    l.linea_h(55, 76, 10, "lt")
    l.linea_h(55, 76, 11, "dk")
    l.rect(76, 8, 79, 12, "b")  # freno de boca
    l.linea_v(79, 8, 12, "dk")


# ---------------------------------------------------------------------------
# BT-42 (Finlandia): chasis de BT-7 capturado (5,7 m, Christie: 4 ruedas grandes sin
# rodillos de retorno, morro en punta) con una torreta alta de caja y el obús británico
# de 114 mm, corto y grueso. Casco x 18-62. Sin insignias.
# ---------------------------------------------------------------------------
def bt42(l):
    l.oruga([(17, 22), (20, 19), (59, 19), (63, 21), (62, 24), (59, 27), (20, 27), (17, 24)],
            [(20, 22), (59, 21), (60, 24), (21, 25)])
    for x in (25, 34, 43, 52):
        l.rueda(x, 23.6, 3.2)
    l.piñon(20.5, 22.5, 2.6)
    l.circulo(59.5, 22.5, 2.2, "t")
    l.circulo(59.5, 22.5, 0.8, "dk")
    l.poligono([(17, 19), (18, 15), (52, 15), (59, 17), (63, 19), (63, 20), (17, 20)], "b")
    l.linea_h(18, 52, 15, "hl")
    for i in range(7):
        l.poner(52 + i, 15 + (i * 2) // 7, "lt")
    l.linea_h(17, 62, 19, "dk")
    l.linea_h(20, 28, 17, "dk", 2)  # rejillas del motor
    # Torreta grande de caja con la parte de atrás que sobresale (la del BT-42 era enorme).
    l.poligono([(22, 13), (23, 8), (44, 8), (48, 10), (49, 15), (27, 15), (27, 13)], "b")
    l.linea_h(23, 44, 8, "hl")
    l.linea_h(23, 48, 12, "dk")
    l.linea_v(27, 13, 15, "dk")
    l.rect(30, 7, 34, 7, "lt")  # escotilla
    # Obús de 114 mm: mantelete ancho y caño corto y gordo.
    l.rect(49, 9, 51, 13, "lt")
    l.linea_v(51, 9, 13, "dk")
    l.rect(52, 10, 61, 11, "lt")
    l.linea_h(52, 61, 12, "dk")
    l.rect(62, 9, 63, 12, "b")  # boca


# ---------------------------------------------------------------------------
# StuG III Ausf. G «Sturmi» (Finlandia): sin torreta, casamata baja (2,2 m), 6 ruedas
# chicas con 3 rodillos de retorno, faldones sobre la oruga y el 75 mm largo con freno
# de boca y mantelete redondo. Casco x 19-60.
# ---------------------------------------------------------------------------
def stug(l):
    l.oruga([(17, 22), (20, 20), (57, 20), (61, 21), (62, 23), (59, 27), (20, 27), (17, 25)],
            [(20, 22), (58, 22), (59, 24), (21, 25)])
    for x in (24, 30, 36, 42, 48, 54):
        l.circulo(x, 24.6, 2.1, "goma")
        l.circulo(x, 24.6, 1.2, "b")
        l.circulo(x, 24.6, 0.5, "hl")
    l.circulo(20.5, 23, 2.0, "t")
    l.piñon(58.5, 22.5, 2.6)
    # Casco bajo y casamata con el frente inclinado.
    l.poligono([(18, 20), (18, 16), (52, 16), (60, 18), (60, 20)], "b")
    l.linea_h(18, 60, 20, "dk")
    l.poligono([(27, 16), (28, 11), (48, 11), (53, 15), (53, 16)], "b")
    l.linea_h(28, 48, 11, "hl")
    for i in range(5):
        l.poner(48 + i, 11 + i, "lt")
    l.rect(31, 10, 35, 10, "lt")  # cúpula del jefe
    # Faldones (Schürzen): planchas sueltas sobre la parte de arriba de la oruga.
    l.rect(20, 18, 56, 20, "lt")
    for x in range(20, 57, 7):
        l.linea_v(x, 18, 20, "dk")
    l.linea_h(20, 56, 18, "hl")
    # Mantelete redondo («cabeza de cerdo») y 75 mm L/48 con freno de boca.
    l.circulo(54, 13.5, 2.0, "lt")
    l.linea_h(56, 74, 13, "lt")
    l.linea_h(56, 74, 14, "dk")
    l.rect(75, 12, 77, 15, "b")
    l.linea_v(77, 12, 15, "dk")


# ---------------------------------------------------------------------------
# KV-1 capturado (Finlandia): tanque pesado soviético, 6,8 m y 2,7 m. 6 ruedas con
# 3 rodillos de retorno, tracción atrás, casco de caja y torreta soldada grande con el
# 76 mm. Casco x 14-66.
# ---------------------------------------------------------------------------
def kv1(l):
    l.oruga([(12, 22), (15, 19), (63, 19), (67, 21), (66, 24), (62, 27), (16, 27), (12, 24)],
            [(16, 22), (63, 21), (63, 24), (17, 25)])
    for x in (21, 28, 35, 42, 49, 56):
        l.rueda(x, 24.4, 2.5)
    for x in (27, 39, 51):
        l.circulo(x, 20.4, 1.0, "tlt")
    l.piñon(15.5, 22, 2.8)
    l.circulo(63.5, 22, 2.4, "t")
    l.circulo(63.5, 22, 0.9, "dk")
    l.poligono([(13, 19), (14, 13), (56, 13), (66, 18), (66, 20), (13, 20)], "b")
    l.linea_h(14, 56, 13, "hl")
    for i in range(10):
        l.poner(56 + i, 13 + i // 2, "lt")
    l.linea_h(13, 66, 19, "dk")
    l.linea_h(16, 26, 15, "dk", 2)  # rejillas del motor
    l.rect(30, 15, 40, 17, "lt")  # cajón de herramientas
    l.linea_v(35, 15, 17, "dk")
    # Torreta soldada de caja, con la parte de atrás inclinada.
    l.poligono([(25, 13), (27, 7), (46, 7), (50, 9), (51, 13)], "b")
    l.linea_h(27, 46, 7, "hl")
    l.linea_h(26, 50, 12, "dk")
    l.rect(30, 6, 34, 6, "lt")  # escotilla
    l.rect(51, 8, 53, 11, "lt")
    l.linea_v(53, 8, 11, "dk")
    l.linea_h(54, 71, 9, "lt")
    l.linea_h(54, 71, 10, "dk")


# ---------------------------------------------------------------------------
# Stridsvagn m/42 (Suecia): 6,2 m y 2,6 m. 6 ruedas por lado en bogies con 3 rodillos de
# retorno, casco alto con el frente escalonado, torreta larga y el 75 mm corto. Casco x 16-64.
# ---------------------------------------------------------------------------
def strv42(l):
    l.oruga([(14, 22), (17, 19), (61, 19), (65, 21), (64, 24), (60, 27), (18, 27), (14, 24)],
            [(18, 22), (61, 21), (61, 24), (19, 25)])
    for a in (23, 36, 49):
        l.rect(a - 2, 22, a + 5, 23, "dk")
        for x in (a, a + 4):
            l.circulo(x, 25, 2.1, "goma")
            l.circulo(x, 25, 1.1, "b")
            l.circulo(x, 25, 0.5, "hl")
    for x in (29, 42, 55):
        l.circulo(x, 20.4, 0.9, "tlt")
    l.piñon(61.5, 22, 2.8)
    l.circulo(17.5, 22.5, 2.2, "t")
    l.circulo(17.5, 22.5, 0.8, "dk")
    l.poligono([(15, 19), (16, 13), (52, 13), (57, 15), (64, 18), (64, 20), (15, 20)], "b")
    l.linea_h(16, 52, 13, "hl")
    l.linea_h(52, 56, 14, "lt")
    for i in range(8):
        l.poner(56 + i, 15 + (i * 3) // 8, "lt")
    l.linea_h(15, 64, 19, "dk")
    l.linea_h(18, 26, 15, "dk", 2)
    l.linea_h(28, 50, 17, "dk", 5)  # remaches del faldón
    # Torreta larga y baja, frente inclinado.
    l.poligono([(24, 13), (25, 9), (29, 7), (47, 7), (51, 10), (52, 13)], "b")
    l.linea_h(29, 47, 7, "hl")
    l.linea_h(25, 51, 12, "dk")
    l.rect(31, 6, 35, 6, "lt")  # cúpula
    l.rect(52, 9, 54, 12, "lt")
    l.linea_v(54, 9, 12, "dk")
    l.linea_h(55, 68, 10, "lt")
    l.linea_h(55, 68, 11, "dk")


# ---------------------------------------------------------------------------
# Landsverk L-60 / Strv m/40 (Suecia): tanque ligero de 4,9 m y 2,1 m, de los primeros con
# barras de torsión: 4 ruedas medianas sin bogies y 2 rodillos de retorno, tracción
# adelante. Torreta chica corrida a un lado y el cañón Bofors de 37 mm. Casco x 21-59.
# ---------------------------------------------------------------------------
def l60(l):
    l.oruga([(19, 22), (22, 20), (55, 20), (59, 21), (60, 23), (57, 27), (22, 27), (19, 25)],
            [(22, 22), (56, 22), (57, 24), (23, 25)])
    for x in (27, 35, 43, 51):
        l.rueda(x, 24.4, 2.6)
    for x in (31, 47):
        l.circulo(x, 21.0, 0.9, "tlt")
    l.circulo(22.5, 23, 2.1, "t")
    l.circulo(22.5, 23, 0.8, "dk")
    l.piñon(56.5, 22.5, 2.5)
    l.poligono([(20, 20), (20, 16), (48, 16), (59, 19), (59, 21), (20, 21)], "b")
    l.linea_h(20, 48, 16, "hl")
    for i in range(10):
        l.poner(48 + i, 16 + (i * 3) // 10, "lt")
    l.linea_h(20, 59, 20, "dk")
    l.linea_h(22, 30, 18, "dk", 2)
    # Torreta chica con el frente redondeado y el 37 mm fino y largo.
    l.poligono([(31, 16), (32, 12), (35, 11), (43, 11), (46, 13), (46, 16)], "b")
    l.linea_h(35, 43, 11, "hl")
    l.linea_h(32, 45, 15, "dk")
    l.rect(35, 10, 38, 10, "lt")  # escotilla
    l.rect(46, 12, 47, 14, "lt")
    l.linea_h(48, 62, 13, "lt")
    l.linea_h(48, 62, 14, "dk")


# ---------------------------------------------------------------------------
# Stormartillerivagn m/43 (Suecia): chasis del Strv m/41 (el LT vz. 38 checo hecho en Suecia
# con licencia), 4 ruedas grandes y 2 rodillos de retorno; casamata alta y el obús
# de 105 mm, corto y grueso. Casco x 21-58.
# ---------------------------------------------------------------------------
def savm43(l):
    l.oruga([(19, 22), (22, 19), (55, 19), (59, 21), (59, 23), (56, 27), (22, 27), (19, 25)],
            [(22, 22), (56, 21), (57, 24), (23, 25)])
    for x in (27, 35, 43, 51):
        l.rueda(x, 24.0, 3.0)
    for x in (31, 47):
        l.circulo(x, 20.4, 0.9, "tlt")
    l.circulo(22, 22.5, 2.2, "t")
    l.circulo(22, 22.5, 0.8, "dk")
    l.piñon(56, 22, 2.6)
    l.poligono([(20, 20), (20, 16), (55, 16), (58, 18), (58, 20)], "b")
    l.linea_h(20, 58, 20, "dk")
    l.linea_h(22, 28, 18, "dk", 2)
    # Casamata alta con el frente inclinado y remaches.
    l.poligono([(28, 16), (29, 10), (47, 10), (52, 14), (53, 16)], "b")
    l.linea_h(29, 47, 10, "hl")
    for i in range(5):
        l.poner(47 + i, 10 + i, "lt")
    l.linea_h(30, 46, 12, "dk", 3)  # remaches
    l.rect(34, 9, 38, 9, "lt")  # escotilla del jefe
    # Obús de 105: mantelete y caño gordo y corto.
    l.rect(51, 11, 53, 14, "lt")
    l.linea_v(53, 11, 14, "dk")
    l.rect(54, 12, 63, 12, "lt")
    l.linea_h(54, 63, 13, "dk")
    l.rect(64, 11, 65, 14, "b")


# ---------------------------------------------------------------------------
# M24 Chaffee (EE. UU.): tanque ligero de 1944, 5,5 m. 5 ruedas con barras de torsión y
# 3 rodillos de retorno, tracción adelante, glacis muy inclinado y torreta redonda con el
# 75 mm M6 (fino y largo). Casco x 19-61. Sin estrella: es el que llega perdido.
# ---------------------------------------------------------------------------
def chaffee(l):
    l.oruga([(17, 22), (20, 19), (57, 19), (61, 20), (63, 22), (60, 27), (21, 27), (17, 25)],
            [(21, 22), (58, 21), (60, 23), (22, 25)])
    for x in (26, 33, 40, 47, 54):
        l.rueda(x, 24.4, 2.5)
    for x in (30, 40, 50):
        l.circulo(x, 20.4, 0.9, "tlt")
    l.circulo(21, 22.5, 2.2, "t")
    l.circulo(21, 22.5, 0.8, "dk")
    l.piñon(58.5, 21.5, 2.8)
    l.poligono([(17, 19), (18, 14), (48, 14), (61, 18), (61, 20), (17, 20)], "b")
    l.linea_h(18, 48, 14, "hl")
    for i in range(13):
        l.poner(48 + i, 14 + (i * 4) // 13, "lt")
    l.linea_h(17, 61, 19, "dk")
    l.linea_h(20, 28, 16, "dk", 2)
    # Torreta redonda y 75 mm M6.
    for y in range(8, 15):
        for x in range(28, 50):
            if ((x + 0.5 - 39) / 10.0) ** 2 + ((y + 0.5 - 14) / 6.2) ** 2 <= 1:
                l.poner(x, y, "b")
    l.linea_h(33, 45, 8, "hl")
    l.linea_h(29, 49, 13, "dk")
    l.rect(33, 7, 37, 7, "lt")  # cúpula
    l.rect(48, 10, 50, 13, "lt")
    l.linea_v(50, 10, 13, "dk")
    l.linea_h(51, 72, 11, "lt")
    l.linea_h(51, 72, 12, "dk")


# ---------------------------------------------------------------------------
# Sentinel AC3 «Thunderbolt» (Australia): 6,3 m y 2,6 m. Casco y torreta fundidos de una
# pieza (todo redondeado), 3 bogies de 2 ruedas con 3 rodillos de retorno, tracción
# adelante y el 25 libras, corto y gordo, con el mantelete redondo. Casco x 15-64.
# ---------------------------------------------------------------------------
def sentinel(l):
    l.oruga([(13, 22), (16, 19), (61, 19), (65, 21), (64, 24), (60, 27), (17, 27), (13, 24)],
            [(17, 22), (61, 21), (61, 24), (18, 25)])
    for a in (21, 34, 47):
        l.rect(a - 1, 21, a + 6, 22, "dk")  # bogie
        for x in (a, a + 5):
            l.circulo(x, 24.8, 2.2, "goma")
            l.circulo(x, 24.8, 1.2, "b")
            l.circulo(x, 24.8, 0.5, "hl")
        l.circulo(a + 2.5, 20.2, 0.9, "tlt")
    l.piñon(61.5, 22, 2.8)
    l.circulo(17, 22.5, 2.2, "t")
    l.circulo(17, 22.5, 0.8, "dk")
    # Casco fundido: lomo redondeado de punta a punta, sin esquinas.
    for y in range(12, 21):
        for x in range(14, 66):
            if ((x + 0.5 - 39.5) / 26.0) ** 2 + ((y + 0.5 - 20.5) / 8.0) ** 2 <= 1:
                l.poner(x, y, "b")
    l.linea_h(26, 52, 12, "hl")
    l.linea_h(15, 64, 19, "dk")
    l.linea_h(18, 26, 16, "dk", 2)  # rejillas del motor
    # Torreta fundida redonda.
    for y in range(6, 13):
        for x in range(25, 52):
            if ((x + 0.5 - 38) / 13.0) ** 2 + ((y + 0.5 - 12.5) / 6.4) ** 2 <= 1:
                l.poner(x, y, "b")
    l.linea_h(32, 44, 6, "hl")
    l.linea_h(26, 50, 11, "dk")
    l.rect(31, 5, 35, 5, "lt")  # cúpula
    # 25 libras: mantelete redondo, caño corto y freno de boca.
    l.circulo(51, 9.5, 2.1, "lt")
    l.linea_h(53, 66, 9, "lt")
    l.linea_h(53, 66, 10, "dk")
    l.rect(67, 8, 69, 11, "b")
    l.linea_v(69, 8, 11, "dk")


# ---------------------------------------------------------------------------
# Ram II (Canadá): 5,8 m y 2,7 m, sobre el tren del M3 Lee: 3 bogies de 2 ruedas con el
# rodillo de retorno arriba de cada uno, tracción adelante. Casco alto fundido con la
# puerta lateral y torreta fundida con el 6 libras largo y fino. Casco x 17-62.
# ---------------------------------------------------------------------------
def ram(l):
    l.oruga([(15, 22), (18, 19), (59, 19), (63, 21), (62, 24), (58, 27), (19, 27), (15, 24)],
            [(19, 22), (59, 21), (59, 24), (20, 25)])
    for a in (22, 34, 46):
        l.poligono([(a - 1, 20), (a + 7, 20), (a + 8, 23), (a - 2, 23)], "dk")  # bogie VVSS
        for x in (a, a + 6):
            l.circulo(x, 25, 2.1, "goma")
            l.circulo(x, 25, 1.1, "b")
            l.circulo(x, 25, 0.5, "hl")
        l.circulo(a + 3, 19.6, 0.9, "tlt")
    l.piñon(59.5, 22, 2.8)
    l.circulo(18.5, 22.5, 2.2, "t")
    l.circulo(18.5, 22.5, 0.8, "dk")
    # Casco alto: los lados rectos y el frente redondeado del fundido.
    l.poligono([(16, 19), (16, 12), (50, 12), (56, 13), (60, 15), (62, 18), (62, 20), (16, 20)], "b")
    l.linea_h(16, 50, 12, "hl")
    for i in range(10):
        l.poner(52 + i, 12 + (i * 6) // 10, "lt")
    l.linea_h(16, 62, 19, "dk")
    l.linea_h(18, 26, 14, "dk", 2)
    l.rect(37, 14, 42, 17, "lt")  # puerta lateral
    l.linea_v(42, 14, 17, "dk")
    # Torreta fundida, redondeada.
    for y in range(6, 13):
        for x in range(26, 50):
            if ((x + 0.5 - 37.5) / 11.5) ** 2 + ((y + 0.5 - 12.5) / 6.2) ** 2 <= 1:
                l.poner(x, y, "b")
    l.linea_h(33, 42, 6, "hl")
    l.linea_h(27, 48, 11, "dk")
    l.rect(32, 5, 36, 5, "lt")  # cúpula
    l.rect(48, 8, 50, 11, "lt")
    l.linea_v(50, 8, 11, "dk")
    l.linea_h(51, 71, 9, "lt")
    l.linea_h(51, 71, 10, "dk")


# ---------------------------------------------------------------------------
# Bob Semple (Nueva Zelanda): un tractor de oruga Caterpillar forrado en planchas de acero
# corrugado. Unos 4,6 m de largo y muy alto (~3,5 m): una caja con las ondas verticales,
# troneras para las Bren, una torretita arriba y la oruga chica de tractor. Casco x 22-58.
# ---------------------------------------------------------------------------
def bob_semple(l):
    l.oruga([(21, 23), (23, 21), (57, 21), (60, 23), (59, 26), (57, 27), (23, 27), (21, 26)],
            [(23, 23), (57, 23), (57, 25), (23, 25)])
    for x in range(27, 54, 5):
        l.circulo(x, 25.2, 1.3, "goma")  # rodillos chicos de tractor
    l.circulo(24, 24, 2.0, "t")
    l.circulo(24, 24, 0.7, "dk")
    l.piñon(56.5, 23.5, 2.2)
    # La caja: alta, con el frente apenas inclinado.
    l.poligono([(22, 21), (22, 6), (52, 6), (57, 9), (58, 21)], "b")
    # Acero corrugado: ondas verticales.
    for x in range(23, 57, 2):
        l.linea_v(x, 7, 19, "lt")
    l.linea_h(22, 52, 6, "hl")
    for i in range(5):
        l.poner(52 + i, 6 + (i * 3) // 5, "hl")
    l.linea_h(22, 58, 20, "dk")
    l.linea_h(22, 58, 13, "dk")  # unión de las planchas
    # Troneras para las ametralladoras.
    for x in (28, 38, 48):
        l.rect(x, 10, x + 2, 11, "sombra")
        l.linea_h(x + 2, x + 4, 10, "tdk")  # caño de la Bren asomando
    l.rect(54, 15, 55, 16, "sombra")
    l.linea_h(56, 59, 15, "tdk")
    # Torretita arriba con su ametralladora.
    l.poligono([(32, 6), (33, 2), (43, 2), (44, 6)], "b")
    l.linea_h(33, 43, 2, "hl")
    l.rect(37, 1, 39, 1, "lt")
    l.linea_h(44, 48, 4, "tdk")


# nombre: (función, paleta, con estrella, genera variante gris _enemigo)
TANQUES = {
    "sherman": (sherman, "verde_oliva", True, True),
    "centurion": (centurion, "verde_britanico", True, True),
    "p40": (p40, "arena", False, True),
    "m13_40": (m13_40, "arena", False, False),
    "semovente": (semovente, "arena", False, False),
    "firefly": (firefly, "verde_britanico", False, False),
    "churchill": (churchill, "verde_britanico", False, False),
    "t34_85": (t34_85, "invierno", False, False),
    "is2": (is2, "invierno", False, False),
    "hellcat": (hellcat, "verde_oliva", True, False),
    "pershing": (pershing, "verde_oliva", True, False),
    "bt42": (bt42, "verde_finlandes", False, False),
    "stug": (stug, "verde_finlandes", False, False),
    "kv1": (kv1, "verde_finlandes", False, False),
    "strv42": (strv42, "verde_sueco", False, False),
    "l60": (l60, "verde_sueco", False, False),
    "savm43": (savm43, "verde_sueco", False, False),
    "chaffee": (chaffee, "verde_oliva", False, False),
    "sentinel": (sentinel, "caqui", False, False),
    "ram": (ram, "caqui", False, False),
    "bob_semple": (bob_semple, "caqui", False, False),
}


# ===========================================================================
# Aviones de apoyo (vista lateral, mirando a la derecha). No van a escala: se ajustan
# al mismo lienzo de 80x28 que los tanques. Sin insignias. Dibujo propio a partir de
# medidas y siluetas generales públicas.
# ===========================================================================
def _helice(l, x, cy):
    l.circulo(x - 1, cy, 2.0, "tdk")  # buje
    for y in range(cy - 9, cy + 10, 2):  # hélice girando: borrosa
        l.poner(x + 1, y, "helice")


def _cola(l, x0, cy):
    l.poligono([(x0, cy - 1), (x0 + 1, cy - 9), (x0 + 5, cy - 9), (x0 + 10, cy - 2)], "b")
    l.linea_h(x0 + 1, x0 + 5, cy - 9, "hl")
    l.linea_h(x0 - 1, x0 + 11, cy + 1, "dk")  # estabilizador horizontal


# Hawker Typhoon: radiador grande bajo el morro, cabina de burbuja y cohetes RP-3.
def typhoon(l):
    cy = 12
    l.poligono([(4, 11), (12, 10), (56, 9), (68, 10), (74, 12), (72, 16), (64, 17), (48, 17), (28, 15), (10, 14), (4, 13)], "b")
    l.linea_h(12, 56, 9, "hl")
    l.poligono([(58, 15), (68, 15), (68, 20), (60, 20)], "dk")  # radiador bajo el morro
    l.poligono([(45, 9), (48, 5), (54, 5), (57, 9)], "vidrio")
    l.linea_v(51, 5, 8, "dk")
    _cola(l, 4, cy - 1)
    l.poligono([(32, 15), (58, 15), (60, 17), (34, 17)], "lt")  # ala
    for y in (18, 20):  # cohetes RP-3 bajo el ala
        l.linea_h(38, 54, y, "tlt")
        l.poner(55, y, "estrella")
    _helice(l, 75, cy + 1)


# Ilyushin Il-2 Shturmovik: biplaza blindado, cabina alta y larga, ala gruesa y bombas.
def il2(l):
    cy = 12
    l.poligono([(4, 12), (12, 11), (40, 9), (64, 9), (72, 11), (74, 13), (72, 16), (60, 18), (30, 17), (10, 15), (4, 14)], "b")
    l.linea_h(40, 64, 9, "hl")
    l.poligono([(40, 9), (43, 5), (57, 5), (60, 9)], "vidrio")
    for x in (46, 51, 55):
        l.linea_v(x, 5, 8, "dk")
    l.linea_h(62, 72, 13, "dk", 2)  # escapes del motor
    _cola(l, 4, cy)
    l.poligono([(30, 15), (58, 15), (62, 18), (34, 19)], "lt")  # ala gruesa
    for x in (42, 50):  # contenedores de bombas PTAB
        l.poligono([(x - 3, 20), (x + 3, 20), (x + 4, 21), (x + 3, 22), (x - 3, 22)], "tdk")
    _helice(l, 75, cy + 1)


# Republic P-47 Thunderbolt: morro redondo enorme (motor radial), burbuja y una bomba.
def p47(l):
    cy = 13
    l.poligono([(4, 12), (12, 11), (40, 9), (56, 8), (68, 7), (73, 9), (74, 13), (73, 18), (68, 20), (56, 19), (30, 17), (10, 15), (4, 14)], "b")
    l.linea_h(40, 68, 8, "hl")
    l.linea_v(67, 8, 19, "dk")  # anillo del capó
    l.poligono([(42, 8), (44, 4), (52, 4), (55, 8)], "vidrio")
    _cola(l, 4, cy - 1)
    l.poligono([(34, 16), (60, 16), (62, 18), (36, 19)], "lt")
    l.poligono([(44, 21), (56, 21), (58, 22), (56, 23), (44, 23)], "tdk")  # bomba
    l.linea_v(45, 20, 23, "t")
    _helice(l, 76, cy)


# Fiat CR.42 Falco: biplano con motor radial, cabina abierta y tren fijo carenado.
def cr42(l):
    cy = 12
    l.poligono([(10, 12), (18, 11), (50, 10), (64, 10), (70, 11), (72, 13), (70, 16), (64, 17), (40, 16), (18, 14), (10, 14)], "b")
    l.linea_h(18, 64, 10, "hl")
    l.rect(66, 10, 70, 16, "dk")  # capó del radial
    l.linea_h(42, 46, 9, "vidrio")  # parabrisas de la cabina abierta
    l.rect(38, 3, 62, 4, "lt")  # ala de arriba
    l.linea_h(38, 62, 3, "hl")
    for x in (44, 56):
        l.linea_v(x, 5, 9, "t")  # montantes
    l.rect(40, 15, 60, 16, "lt")  # ala de abajo
    l.poligono([(55, 17), (60, 17), (60, 22), (55, 22)], "b")  # tren carenado
    l.circulo(57.5, 23.5, 2.0, "goma")
    _cola(l, 10, cy)
    _helice(l, 73, cy + 1)


# Brewster B-239 «Buffalo» (Finlandia): caza rechoncho con motor radial, ala media y
# cabina alta y larga. Sin la insignia finlandesa de la época (una esvástica azul): no se dibuja.
def brewster(l):
    cy = 12
    l.poligono([(8, 12), (16, 11), (40, 8), (60, 7), (70, 8), (73, 11), (73, 16), (70, 19), (58, 19), (34, 17), (14, 15), (8, 14)], "b")
    l.linea_h(40, 60, 7, "hl")
    l.linea_v(67, 8, 18, "dk")  # anillo del capó del radial
    l.poligono([(40, 8), (43, 4), (55, 4), (58, 8)], "vidrio")
    for x in (47, 52):
        l.linea_v(x, 4, 7, "dk")
    _cola(l, 8, cy)
    l.poligono([(36, 14), (60, 14), (62, 16), (38, 17)], "lt")  # ala media
    l.poligono([(54, 18), (58, 18), (58, 21), (55, 21)], "dk")  # pata del tren
    l.circulo(56, 22.5, 1.8, "goma")
    _helice(l, 76, cy + 1)


# Saab 17 (Suecia): bombardero en picada biplaza, ala baja, cabina larga, tren fijo con
# carenados grandes y una bomba bajo el fuselaje.
def saab17(l):
    cy = 12
    l.poligono([(4, 12), (12, 11), (38, 9), (62, 9), (70, 10), (73, 12), (72, 15), (64, 17), (32, 16), (10, 14), (4, 14)], "b")
    l.linea_h(38, 62, 9, "hl")
    l.poligono([(36, 9), (39, 5), (58, 5), (61, 9)], "vidrio")
    for x in (44, 50, 55):
        l.linea_v(x, 5, 8, "dk")
    l.linea_h(64, 70, 13, "dk", 2)  # escapes
    _cola(l, 4, cy)
    l.poligono([(34, 15), (60, 15), (62, 17), (36, 18)], "lt")  # ala baja
    l.poligono([(52, 17), (58, 17), (59, 22), (53, 22)], "b")  # carenado del tren
    l.circulo(56, 23, 1.8, "goma")
    l.poligono([(40, 19), (50, 19), (51, 20), (50, 21), (40, 21)], "tdk")  # bomba
    l.linea_v(41, 18, 21, "t")
    _helice(l, 75, cy + 1)


# CAC Boomerang (Australia): caza chico y rechoncho con motor radial, cabina con marco
# detrás del ala baja y cañones de 20 mm en el ala.
def boomerang(l):
    cy = 12
    l.poligono([(6, 12), (14, 11), (36, 9), (58, 8), (69, 8), (73, 11), (73, 16), (69, 18), (56, 18), (32, 16), (12, 14), (6, 14)], "b")
    l.linea_h(36, 58, 8, "hl")
    l.linea_v(66, 9, 17, "dk")  # anillo del capó del radial
    l.poligono([(38, 9), (41, 5), (52, 5), (55, 9)], "vidrio")
    for x in (44, 49):
        l.linea_v(x, 5, 8, "dk")
    _cola(l, 6, cy)
    l.poligono([(38, 15), (62, 15), (64, 17), (40, 18)], "lt")  # ala baja
    l.linea_h(58, 67, 17, "tdk")  # cañón de 20 mm del ala
    _helice(l, 76, cy + 1)


AVIONES = {
    "typhoon": (typhoon, "verde_britanico"),
    "il2": (il2, "verde_sovietico"),
    "p47": (p47, "verde_oliva"),
    "cr42": (cr42, "arena"),
    "brewster": (brewster, "verde_finlandes"),
    "saab17": (saab17, "verde_sueco"),
    "boomerang": (boomerang, "caqui"),
}


def generar(raiz):
    assets = os.path.join(raiz, "assets")
    hojas = []
    for nombre, (dibujar, paleta, estrella, con_enemigo) in TANQUES.items():
        variantes = [("", paleta, estrella)]
        if con_enemigo:
            variantes.append(("_enemigo", "gris_enemigo", False))
        for sufijo, pal, est in variantes:
            l = Lienzo(pal, est)
            dibujar(l)
            l.contorno()
            l.png(os.path.join(assets, f"{nombre}{sufijo}.png"))
            if not sufijo:
                hojas.append(l)
    for nombre, (dibujar, paleta) in AVIONES.items():
        l = Lienzo(paleta, False)
        dibujar(l)
        l.contorno()
        l.png(os.path.join(assets, "aviones", f"{nombre}.png"))
        hojas.append(l)
    # Vista previa ×6, de a 4 tanques por fila.
    esc, fondo, por_fila = 6, (214, 222, 200), 4
    filas = []
    for i in range(0, len(hojas), por_fila):
        fila = hojas[i:i + por_fila]
        fila += [Lienzo("arena")] * (por_fila - len(fila))
        for y in range(ALTO):
            linea = b""
            for l in fila:
                for x in range(ANCHO):
                    c = l.px.get((x, y), fondo)
                    linea += bytes((*c, 255)) * esc
            filas += [linea] * esc
    _escribir_png(os.path.join(raiz, "tools", "vista_previa.png"), filas,
                  ANCHO * esc * por_fila, len(filas))


if __name__ == "__main__":
    generar(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
