#!/usr/bin/env python3
"""Genera la fuente pixelada del proyecto (arcade.ttf) desde los dibujos de abajo.

Uso: scripts/make-font.py   Escribe la copia del hub y la de cada juego.
Sin dependencias. Las minúsculas usan el dibujo de las mayúsculas.
"""
import struct
from pathlib import Path

# Cada letra: 7 filas de 5 píxeles, en binario.
G = {
 'A':'01110 10001 10001 11111 10001 10001 10001','B':'11110 10001 10001 11110 10001 10001 11110',
 'C':'01111 10000 10000 10000 10000 10000 01111','D':'11110 10001 10001 10001 10001 10001 11110',
 'E':'11111 10000 10000 11110 10000 10000 11111','F':'11111 10000 10000 11110 10000 10000 10000',
 'G':'01111 10000 10000 10011 10001 10001 01111','H':'10001 10001 10001 11111 10001 10001 10001',
 'I':'11111 00100 00100 00100 00100 00100 11111','J':'00111 00001 00001 00001 00001 10001 01110',
 'K':'10001 10010 10100 11000 10100 10010 10001','L':'10000 10000 10000 10000 10000 10000 11111',
 'M':'10001 11011 10101 10101 10001 10001 10001','N':'10001 11001 10101 10011 10001 10001 10001',
 'O':'01110 10001 10001 10001 10001 10001 01110','P':'11110 10001 10001 11110 10000 10000 10000',
 'Q':'01110 10001 10001 10001 10101 10010 01101','R':'11110 10001 10001 11110 10100 10010 10001',
 'S':'01111 10000 10000 01110 00001 00001 11110','T':'11111 00100 00100 00100 00100 00100 00100',
 'U':'10001 10001 10001 10001 10001 10001 01110','V':'10001 10001 10001 10001 10001 01010 00100',
 'W':'10001 10001 10001 10101 10101 11011 10001','X':'10001 10001 01010 00100 01010 10001 10001',
 'Y':'10001 10001 01010 00100 00100 00100 00100','Z':'11111 00001 00010 00100 01000 10000 11111',
 '0':'01110 10001 10011 10101 11001 10001 01110','1':'00100 01100 00100 00100 00100 00100 01110',
 '2':'01110 10001 00001 00110 01000 10000 11111','3':'11110 00001 00001 01110 00001 00001 11110',
 '4':'00010 00110 01010 10010 11111 00010 00010','5':'11111 10000 11110 00001 00001 10001 01110',
 '6':'01110 10000 10000 11110 10001 10001 01110','7':'11111 00001 00010 00100 01000 01000 01000',
 '8':'01110 10001 10001 01110 10001 10001 01110','9':'01110 10001 10001 01111 00001 00001 01110',
 ' ':'00000 '*7,'.':'00000 '*5+'01100 01100',',':'00000 '*4+'01100 00100 01000',':':'00000 01100 01100 00000 01100 01100 00000',
 ';':'00000 01100 01100 00000 01100 00100 01000','!':'00100 00100 00100 00100 00100 00000 00100','¡':'00100 00000 00100 00100 00100 00100 00100',
 '?':'01110 10001 00001 00110 00100 00000 00100','¿':'00100 00000 00100 01100 10000 10001 01110',
 '+':'00000 00100 00100 11111 00100 00100 00000','-':'00000 00000 00000 11111 00000 00000 00000',
 '/':'00001 00001 00010 00100 01000 10000 10000','(':'00010 00100 01000 01000 01000 00100 00010',')':'01000 00100 00010 00010 00010 00100 01000',
 '%':'11001 11001 00010 00100 01000 10011 10011',"'":'00100 00100 00000 00000 00000 00000 00000','"':'01010 01010 00000 00000 00000 00000 00000',
 '=':'00000 00000 11111 00000 11111 00000 00000','*':'00000 10101 01110 11111 01110 10101 00000','#':'01010 11111 01010 01010 01010 11111 01010',
 '&':'01100 10010 10100 01000 10101 10010 01101','<':'00010 00100 01000 10000 01000 00100 00010','>':'01000 00100 00010 00001 00010 00100 01000',
 '_':'00000 '*6+'11111','·':'00000 00000 00000 01100 01100 00000 00000','×':'00000 10001 01010 00100 01010 10001 00000',
 '©':'01110 10001 10111 10101 10111 10001 01110',
 '★':'00100 00100 11111 01110 01110 11011 10001','☆':'00000 00000 00100 01110 00100 00000 00000','♥':'01010 11111 11111 11111 01110 00100 00000',
 '←':'00000 00100 01000 11111 01000 00100 00000','→':'00000 00100 00010 11111 00010 00100 00000',
 '↑':'00100 01110 10101 00100 00100 00100 00000','↓':'00100 00100 00100 10101 01110 00100 00000',
 '▶':'01000 01100 01110 01111 01110 01100 01000','◀':'00010 00110 01110 11110 01110 00110 00010',
}
ACCENT = {'Á':('A','00010 00100'),'É':('E','00010 00100'),'Í':('I','00010 00100'),'Ó':('O','00010 00100'),
          'Ú':('U','00010 00100'),'Ü':('U','01010 00000'),'Ñ':('N','01101 10010')}
PX, UPM, ADV = 100, 1000, 600

def rects(bits, top):
    rows = [r for r in bits.split()]
    on = lambda x, y: 0 <= y < len(rows) and 0 <= x < 5 and rows[y][x] == '1'
    out = []
    # Tiras horizontales y verticales que se traslapan: así no quedan rendijas entre píxeles.
    for y in range(len(rows)):
        x = 0
        while x < 5:
            if on(x, y):
                e = x
                while on(e, y): e += 1
                out.append((x, y, e, y + 1)); x = e
            else: x += 1
    for x in range(5):
        y = 0
        while y < len(rows):
            if on(x, y):
                e = y
                while on(x, e): e += 1
                if e - y > 1: out.append((x, y, x + 1, e))
                y = e
            else: y += 1
    return [(a * PX, (top - d) * PX, c * PX, (top - b) * PX) for a, b, c, d in out]

def glyph(rs):
    if not rs: return b''
    xs = [v for r in rs for v in (r[0], r[2])]; ys = [v for r in rs for v in (r[1], r[3])]
    out = struct.pack('>hhhhh', len(rs), min(xs), min(ys), max(xs), max(ys))
    out += b''.join(struct.pack('>H', i * 4 + 3) for i in range(len(rs))) + struct.pack('>H', 0)
    pts = [p for x0, y0, x1, y1 in rs for p in ((x0, y0), (x0, y1), (x1, y1), (x1, y0))]
    out += b'\x01' * len(pts)
    for axis in (0, 1):
        prev = 0
        for p in pts:
            out += struct.pack('>h', p[axis] - prev); prev = p[axis]
    return out + b'\0' * (-len(out) % 4)

def build():
    shapes, cmap = [rects('11111 10001 10001 10001 10001 10001 11111', 7)], {}
    for ch, bits in G.items():
        cmap[ord(ch)] = len(shapes); shapes.append(rects(bits, 7))
    for ch, (base, mark) in ACCENT.items():
        cmap[ord(ch)] = len(shapes); shapes.append(rects(G[base], 7) + rects(mark, 10 if mark[-5:] != '00000' else 10))
    for code in list(cmap):
        low = chr(code).lower()
        if len(low) == 1 and ord(low) not in cmap: cmap[ord(low)] = cmap[code]
    cmap[0x2022] = cmap[ord('·')]
    glyf, loca = b'', [0]
    for s in shapes:
        glyf += glyph(s); loca.append(len(glyf))
    n = len(shapes); codes = sorted(cmap)
    segs = [(c, c, (cmap[c] - c) & 0xFFFF) for c in codes] + [(0xFFFF, 0xFFFF, 1)]
    k = len(segs); p = 1
    while p * 2 <= k: p *= 2
    sub = struct.pack('>HHHHHHH', 4, 16 + 8 * k, 0, k * 2, p * 2, p.bit_length() - 1, k * 2 - p * 2)
    sub += b''.join(struct.pack('>H', s[1]) for s in segs) + b'\0\0' + b''.join(struct.pack('>H', s[0]) for s in segs)
    sub += b''.join(struct.pack('>H', s[2]) for s in segs) + b'\0\0' * k
    names = {1: 'Noctambulo Arcade', 2: 'Regular', 3: 'NoctambuloArcade-1', 4: 'Noctambulo Arcade', 5: 'Version 1.0', 6: 'NoctambuloArcade'}
    recs, text = b'', b''
    for i, v in names.items():
        e = v.encode('utf-16-be'); recs += struct.pack('>HHHHHH', 3, 1, 0x409, i, len(e), len(text)); text += e
    asc, desc = 1000, -200
    most = max(len(s) for s in shapes)
    T = {
     b'OS/2': struct.pack('>HhHHHhhhhhhhhhhh', 4, ADV, 400, 5, 0, 600, 600, 0, 100, 600, 600, 0, 300, 50, 300, 0) + b'\0' * 10 + b'\0' * 16 + b'NOCT'
              + struct.pack('>HHHhhhHH', 0x40, codes[0], 0xFFFF, asc, desc, 0, asc, -desc) + b'\0' * 8 + struct.pack('>hhHHH', 500, 700, 0, 32, 1),
     b'cmap': struct.pack('>HHHHI', 0, 1, 3, 1, 12) + sub,
     b'glyf': glyf,
     b'head': struct.pack('>IIIIHHqqhhhhHHhhh', 0x10000, 0x10000, 0, 0x5F0F3CF5, 3, UPM, 0, 0, 0, 0, 500, 1000, 0, 8, 2, 1, 0),
     b'hhea': struct.pack('>IhhhHhhhhhhhhhhhH', 0x10000, asc, desc, 0, ADV, 0, 100, 500, 1, 0, 0, 0, 0, 0, 0, 0, n),
     b'hmtx': b''.join(struct.pack('>Hh', ADV, min((r[0] for r in s), default=0)) for s in shapes),
     b'loca': b''.join(struct.pack('>I', x) for x in loca),
     b'maxp': struct.pack('>IHHHHHHHHHHHHHH', 0x10000, n, most * 4, most, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0),
     b'name': struct.pack('>HHH', 0, len(names), 6 + 12 * len(names)) + recs + text,
     b'post': struct.pack('>IIhhIIIII', 0x30000, 0, -100, 50, 1, 0, 0, 0, 0),
    }
    def csum(b):
        b += b'\0' * (-len(b) % 4); return sum(struct.unpack('>%dI' % (len(b) // 4), b)) & 0xFFFFFFFF
    m = len(T); q = 1
    while q * 2 <= m: q *= 2
    head = struct.pack('>IHHHH', 0x10000, m, q * 16, q.bit_length() - 1, (m - q) * 16)
    off, dirs, body = 12 + 16 * m, b'', b''
    for tag in sorted(T):
        d = T[tag]; dirs += tag + struct.pack('>III', csum(d), off + len(body), len(d)); body += d + b'\0' * (-len(d) % 4)
    font = bytearray(head + dirs + body)
    at = font.index(struct.pack('>I', 0x5F0F3CF5)) - 4
    font[at:at + 4] = struct.pack('>I', (0xB1B0AFBA - csum(bytes(font))) & 0xFFFFFFFF)
    return bytes(font)

if __name__ == '__main__':
    root = Path(__file__).resolve().parent.parent
    font = build()
    for target in [root / 'web-hub'] + [p.parent / 'fonts' for p in sorted(root.glob('workspace/*/project.godot'))]:
        target.mkdir(exist_ok=True)
        (target / 'arcade.ttf').write_bytes(font)
        print(target / 'arcade.ttf', len(font))
