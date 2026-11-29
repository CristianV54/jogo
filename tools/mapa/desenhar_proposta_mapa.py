"""Desenha a PROPOSTA do mapa aberto (só um conceito para aprovação; não mexe no jogo).

Uso:  python3 tools/mapa/desenhar_proposta_mapa.py <pasta_de_saida>
Gera proposta_mapa.jpg (mundo inteiro, 2,4 x 2,4 km).
Coordenadas em fração do mapa: u = oeste->leste, v = norte->sul.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

N = 1600                      # pixels do mapa (1 px = 1,5 m num mundo de 2,4 km)
METROS = 2400.0
rng = np.random.default_rng(2026)
U, V = np.meshgrid(np.linspace(0, 1, N), np.linspace(0, 1, N))

FONTE = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
FONTE_N = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"


def ruido(oitavas=5, base=6):
    soma = np.zeros((N, N))
    amp, total = 1.0, 0.0
    for o in range(oitavas):
        g = base * 2 ** o
        r = rng.random((g + 1, g + 1)).astype(np.float32)
        im = Image.fromarray(r, mode="F").resize((N, N), Image.BICUBIC)
        soma += amp * np.asarray(im)
        total += amp
        amp *= 0.5
    return soma / total


def dist_linha(pts):
    """Distância (em fração do mapa) de cada pixel à polilinha."""
    d = np.full((N, N), 9.0)
    for (a, b) in zip(pts[:-1], pts[1:]):
        ax, ay = a
        bx, by = b
        vx, vy = bx - ax, by - ay
        t = np.clip(((U - ax) * vx + (V - ay) * vy) / (vx * vx + vy * vy), 0, 1)
        d = np.minimum(d, np.hypot(U - (ax + t * vx), V - (ay + t * vy)))
    return d


def suave(pts, passos=12):
    """Curva Catmull-Rom pelos pontos (estrada e rio não são linhas retas)."""
    p = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]
        for s in range(passos):
            t = s / passos
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2 + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in range(2)))
    out.append(pts[-1])
    return out


# ---------------- desenho do mundo (dados da proposta) ----------------
REGIOES = {
    "Refúgio do Pinhal": (0.24, 0.72), "Pomar Alto": (0.12, 0.46), "Bosque Velado": (0.30, 0.25),
    "Mina das Correntes": (0.16, 0.13), "Acampamento da Ruptura": (0.52, 0.50),
    "Fortaleza de Ferrogris": (0.69, 0.56), "Cratera de Ignis": (0.86, 0.26),
    "Valdoria": (0.84, 0.66), "Castelo Imperial": (0.91, 0.81),
}
SERRA_FRONTEIRA = suave([(0.64, 1.02), (0.68, 0.88), (0.65, 0.74), (0.70, 0.62), (0.69, 0.50), (0.725, 0.40), (0.69, 0.28), (0.745, 0.16), (0.73, 0.0)])
SERRA_OESTE = suave([(-0.02, 0.02), (0.06, 0.10), (0.03, 0.22), (0.06, 0.34), (0.01, 0.48), (0.03, 0.62), (-0.03, 0.75)])
PASSOS = [((0.69, 0.56), 0.035, 0.85), ((0.705, 0.31), 0.02, 0.55)]   # vão de Ferrogris e passo alto (trilha)
VULCAO = (0.86, 0.26)
RIOS = [  # (nome, pontos, largura em px)
    ("Rio Cinzento", suave([(0.66, 0.40), (0.58, 0.385), (0.47, 0.42), (0.39, 0.52), (0.345, 0.63), (0.36, 0.78), (0.42, 0.90), (0.455, 1.01)]), 12),
    ("Riacho da Névoa", suave([(0.19, 0.19), (0.27, 0.33), (0.36, 0.40), (0.45, 0.425)]), 6),
    ("Riacho do Moinho", suave([(0.08, 0.38), (0.13, 0.58), (0.13, 0.80)]), 6),
    ("Riacho do Moinho", suave([(0.15, 0.87), (0.19, 0.94), (0.21, 1.01)]), 6),
    ("rio do Império (nome a definir)", suave([(0.80, 0.36), (0.815, 0.50), (0.865, 0.62), (0.97, 0.68)]), 9),
]
LAGO = (0.13, 0.84, 0.045, 0.03)
ESTRADAS = [  # (classe, nome, pontos)  1 = imperial de pedra, 2 = terra, 3 = trilha
    (1, "Estrada Imperial", [(0.69, 0.56), (0.76, 0.545), (0.80, 0.45), (0.835, 0.35)]),
    (1, "Estrada Imperial", [(0.69, 0.56), (0.77, 0.60), (0.84, 0.66), (0.875, 0.74), (0.905, 0.80)]),
    (2, "Estrada dos Campos Altos", [(0.24, 0.72), (0.31, 0.71), (0.40, 0.64), (0.47, 0.57), (0.52, 0.50)]),
    (2, "Estrada do Pomar", [(0.24, 0.72), (0.18, 0.64), (0.15, 0.55), (0.12, 0.46)]),
    (2, "Trilha do Bosque", [(0.12, 0.46), (0.17, 0.36), (0.30, 0.25)]),
    (2, "Estrada do Norte", [(0.24, 0.72), (0.27, 0.56), (0.30, 0.42), (0.30, 0.25)]),
    (2, "Caminho da Ruptura", [(0.52, 0.50), (0.60, 0.535), (0.69, 0.56)]),
    (2, "Estrada da Costa", [(0.24, 0.72), (0.29, 0.84), (0.40, 0.875), (0.55, 0.86), (0.60, 0.78), (0.52, 0.50)]),
    (2, "Estrada da Ruptura Norte", [(0.52, 0.50), (0.55, 0.36), (0.48, 0.24), (0.30, 0.25)]),
    (3, "trilha da mina", [(0.30, 0.25), (0.22, 0.19), (0.16, 0.13)]),
    (3, "passo alto (trilha secreta)", [(0.55, 0.36), (0.63, 0.32), (0.705, 0.31), (0.78, 0.30), (0.835, 0.30)]),
    (3, "trilha do lago", [(0.24, 0.72), (0.17, 0.78), (0.13, 0.84)]),
    (3, "trilha da velha", [(0.12, 0.46), (0.07, 0.36), (0.05, 0.29)]),
    (3, "trilha dos caçadores", [(0.30, 0.42), (0.38, 0.33), (0.48, 0.24)]),
]
POVOADOS = [
    ("Fazenda Campina", 0.17, 0.60), ("Cabana do Lenhador", 0.25, 0.48), ("Vila Campos Altos", 0.41, 0.645),
    ("Posto Rebelde", 0.60, 0.50), ("Aldeia Beira-Rio", 0.33, 0.82), ("Fazenda Rio Claro", 0.47, 0.80),
    ("Cabana do Pescador", 0.09, 0.81), ("Vila Pedras Altas", 0.075, 0.60), ("Posto de Caça", 0.39, 0.34),
    ("Aldeia Névoa Azul", 0.22, 0.31), ("Fazenda Brumosa", 0.42, 0.17), ("Acampamento dos Mineiros", 0.11, 0.21),
    ("Vila Pinhal Escuro", 0.31, 0.10), ("Fazenda do Vale Oculto", 0.56, 0.24), ("Cabana da Velha do Pinhal", 0.05, 0.29),
    ("Aldeia Ruptura Velha", 0.57, 0.70), ("Posto de Vigia Imperial", 0.64, 0.45), ("Posto da Estrada Imperial", 0.80, 0.49),
    ("Fazenda Imperial", 0.78, 0.62), ("Vila Ocre", 0.81, 0.75), ("Fazenda das Cinzas", 0.80, 0.38),
]
MARCOS = [("obelisco", 0.45, 0.30), ("obelisco", 0.62, 0.66), ("obelisco", 0.76, 0.44), ("ruína", 0.47, 0.72), ("ruína", 0.06, 0.50), ("ruína", 0.60, 0.15)]
BIOMAS = [  # (centro, raio de peso, cor)
    ((0.24, 0.72), 0.16, (62, 96, 58)),    # pinhal
    ((0.12, 0.47), 0.13, (128, 150, 74)),  # pomar
    ((0.28, 0.24), 0.17, (44, 82, 66)),    # bosque antigo
    ((0.47, 0.62), 0.18, (150, 156, 86)),  # campos do centro
    ((0.50, 0.85), 0.14, (142, 150, 88)),  # costa sul, fazendas
    ((0.50, 0.30), 0.12, (96, 120, 70)),   # matas do norte
    ((0.82, 0.62), 0.16, (128, 132, 104)), # terras do Império
    ((0.86, 0.27), 0.13, (78, 66, 60)),    # cinzas do vulcão
]

# ---------------- relevo ----------------
n1, n2 = ruido(6, 4), ruido(4, 10)
costa = np.minimum.reduce([V - 0.045 - 0.03 * n2, 0.965 - U - 0.03 * n2, 0.975 - V - 0.03 * n2,
                           np.hypot(U - 0.455, (V - 1.02) * 1.3) - 0.10 - 0.03 * n2])
altura = 12 + 50 * n1 + 25 * (n2 - 0.5)
crista = (1.0 - np.abs(2 * ruido(5, 8) - 1)) ** 2   # picos e vales ao longo da serra
largo = ruido(3, 3)
for serra, alt, larg in [(SERRA_FRONTEIRA, 220, 0.032), (SERRA_OESTE, 200, 0.045)]:
    d = dist_linha(serra)
    lv = larg * (0.6 + 0.9 * largo)
    altura += alt * np.exp(-(d / lv) ** 2) * (0.35 + 1.0 * crista) * (0.6 + 0.7 * n1)
# morros de tamanhos diferentes (regra do triângulo: escondem e revelam, e o caminho contorna)
pontos_estrada = [q for c, nm, pts in ESTRADAS for q in suave(pts, 8)]
for _ in range(70):
    x, y = rng.random(), rng.random()
    if min(math.dist((x, y), c) for c in REGIOES.values()) < 0.06 or min(math.dist((x, y), q) for q in pontos_estrada) < 0.03:
        continue
    r = rng.uniform(0.012, 0.045)
    altura += rng.uniform(15, 80) * np.exp(-((U - x) ** 2 + (V - y) ** 2) / (r * r))
for (c, r, f) in PASSOS:
    altura -= 230 * f * np.exp(-(np.hypot(U - c[0], V - c[1]) / r) ** 2)
rv = np.hypot(U - VULCAO[0], V - VULCAO[1])
altura += 300 * np.exp(-(rv / 0.075) ** 2) - 140 * np.exp(-(rv / 0.018) ** 2)
altura += 45 * np.exp(-(np.hypot(U - 0.91, V - 0.81) / 0.02) ** 2)            # rocha do castelo
altura += 30 * np.exp(-(np.hypot(U - 0.12, V - 0.46) / 0.09) ** 2)           # morros do pomar
for nome, pts, larg in RIOS:
    altura -= 18 * np.exp(-(dist_linha(pts) / 0.012) ** 2)
lago = ((U - LAGO[0]) / LAGO[2]) ** 2 + ((V - LAGO[1]) / LAGO[3]) ** 2 < 1.0
mar = costa < 0
altura[mar] = -5

# ---------------- cor ----------------
cor = np.zeros((N, N, 3))
peso_total = np.zeros((N, N))
for (c, r, rgb) in BIOMAS:
    w = np.exp(-((U - c[0]) ** 2 + (V - c[1]) ** 2) / (r * r))
    cor += w[..., None] * np.array(rgb)
    peso_total += w
cor /= peso_total[..., None] + 1e-6
rocha = np.clip((altura - 110) / 70, 0, 1)[..., None]
cor = cor * (1 - rocha) + np.array([118, 112, 104]) * rocha
neve = np.clip((altura - 250) / 40, 0, 1)[..., None]
cor = cor * (1 - neve) + np.array([235, 236, 238]) * neve
praia = (np.clip(1 - costa / 0.012, 0, 1) * (costa >= 0))[..., None]
cor = cor * (1 - praia) + np.array([214, 198, 150]) * praia
cor[mar] = np.array([70, 112, 140]) + 20 * n2[mar][..., None]
cor[lago] = np.array([74, 120, 146])
# mata: pontinhos escuros onde a floresta é densa
mata = (n1 > 0.48) & ~mar & ~lago & (altura < 150) & (rng.random((N, N)) < 0.35)
cor[mata] *= 0.72
# sombra do relevo (luz vindo do noroeste)
gy, gx = np.gradient(altura)
sombra = np.clip(1.0 + (gx + gy) * 0.11, 0.5, 1.3)
cor = np.clip(cor * sombra[..., None], 0, 255)
img = Image.fromarray(cor.astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))
dr = ImageDraw.Draw(img)


def px(p):
    return (p[0] * N, p[1] * N)


for nome, pts, larg in RIOS:
    dr.line([px(p) for p in pts], fill=(48, 86, 112), width=larg + 4, joint="curve")
    dr.line([px(p) for p in pts], fill=(88, 140, 172), width=larg, joint="curve")
ESTILO = {1: ((60, 52, 44), (222, 214, 194), 12), 2: ((92, 64, 36), (196, 160, 104), 8), 3: ((92, 64, 36), None, 3)}
for classe in (3, 2, 1):
    for c, nome, pts in ESTRADAS:
        if c != classe:
            continue
        curva = [px(p) for p in suave(pts)]
        borda, miolo, larg = ESTILO[c]
        if c == 3:   # trilha tracejada
            for i in range(0, len(curva) - 1, 2):
                dr.line([curva[i], curva[i + 1]], fill=borda, width=larg)
            continue
        dr.line(curva, fill=borda, width=larg + 4, joint="curve")
        dr.line(curva, fill=miolo, width=larg, joint="curve")
# pontes: onde estrada cruza rio
for c, nome, pts in ESTRADAS:
    if c == 3:
        continue
    for p in suave(pts, 40):
        for rn, rp, rl in RIOS:
            if min(math.dist(p, q) for q in rp) < 0.006:
                x, y = px(p)
                dr.rectangle([x - 9, y - 9, x + 9, y + 9], outline=(40, 30, 20), width=3)
                break

f_reg = ImageFont.truetype(FONTE, 26)
f_pov = ImageFont.truetype(FONTE_N, 15)
f_tit = ImageFont.truetype(FONTE, 40)
for nome, x, y in POVOADOS:
    X, Y = px((x, y))
    dr.rectangle([X - 6, Y - 6, X + 6, Y + 6], fill=(170, 60, 40), outline=(30, 20, 10), width=2)
    dr.text((X + 10, Y - 9), nome, font=f_pov, fill=(25, 20, 15), stroke_width=2, stroke_fill=(235, 225, 200))
for tipo, x, y in MARCOS:
    X, Y = px((x, y))
    if tipo == "obelisco":
        dr.polygon([(X, Y - 16), (X - 6, Y + 8), (X + 6, Y + 8)], fill=(25, 25, 30), outline=(200, 60, 40))
    else:
        dr.ellipse([X - 7, Y - 7, X + 7, Y + 7], outline=(60, 50, 40), width=3)
for nome, (x, y) in REGIOES.items():
    X, Y = px((x, y))
    dr.ellipse([X - 11, Y - 11, X + 11, Y + 11], fill=(230, 190, 70), outline=(40, 25, 10), width=3)
    w = dr.textlength(nome, font=f_reg)
    dr.text((X - w / 2, Y + 14), nome, font=f_reg, fill=(250, 240, 210), stroke_width=4, stroke_fill=(35, 25, 15))
# fumaça do vulcão (marco visto de longe)
X, Y = px(VULCAO)
for i in range(6):
    r = 14 + i * 7
    dr.ellipse([X - r + i * 10, Y - 40 - i * 26 - r, X + r + i * 10, Y - 40 - i * 26 + r], outline=(70, 60, 60), width=3)
# título, escala, rosa dos ventos, legenda
dr.text((30, 22), "Reino de Cinzas: proposta de mapa aberto", font=f_tit, fill=(250, 240, 210), stroke_width=4, stroke_fill=(30, 22, 14))
x0, y0 = 40, N - 60
dr.rectangle([x0, y0, x0 + 500 / METROS * N, y0 + 10], fill=(20, 20, 20))
dr.text((x0, y0 - 26), "500 m", font=f_pov, fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
dr.text((N - 70, 90), "N", font=f_tit, fill=(250, 240, 210), stroke_width=3, stroke_fill=(30, 22, 14))
dr.polygon([(N - 57, 140), (N - 67, 175), (N - 47, 175)], fill=(250, 240, 210), outline=(30, 22, 14))
leg = [("Estrada Imperial (pedra, larga)", 1), ("Estrada de terra", 2), ("Trilha", 3)]
lx, ly = N - 470, N - 210
dr.rectangle([lx - 14, ly - 14, N - 20, N - 20], fill=(235, 225, 200), outline=(40, 30, 20), width=3)
for i, (txt, c) in enumerate(leg):
    borda, miolo, larg = ESTILO[c]
    yy = ly + 10 + i * 34
    if miolo:
        dr.line([(lx, yy), (lx + 60, yy)], fill=borda, width=larg + 4)
        dr.line([(lx, yy), (lx + 60, yy)], fill=miolo, width=larg)
    else:
        for k in range(0, 60, 12):
            dr.line([(lx + k, yy), (lx + k + 6, yy)], fill=borda, width=larg)
    dr.text((lx + 75, yy - 10), txt, font=f_pov, fill=(25, 20, 15))
yy = ly + 112
dr.rectangle([lx + 24, yy - 6, lx + 36, yy + 6], fill=(170, 60, 40), outline=(30, 20, 10), width=2)
dr.text((lx + 75, yy - 10), "Povoado (os 21 de hoje)", font=f_pov, fill=(25, 20, 15))
dr.polygon([(lx + 30, yy + 22), (lx + 24, yy + 46), (lx + 36, yy + 46)], fill=(25, 25, 30), outline=(200, 60, 40))
dr.text((lx + 75, yy + 26), "Obelisco de ferro negro / ruína", font=f_pov, fill=(25, 20, 15))
dr.text((lx + 75, yy + 56), "Quadrado preto = ponte", font=f_pov, fill=(25, 20, 15))

saida = sys.argv[1] if len(sys.argv) > 1 else "."
os.makedirs(saida, exist_ok=True)
img.save(os.path.join(saida, "proposta_mapa.jpg"), quality=88)
print("ok", saida)
