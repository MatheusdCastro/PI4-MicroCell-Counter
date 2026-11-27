#!/usr/bin/env python3
"""Gera imagens sintéticas parecidas com epiderme de cebola, com o número de
células conhecido (gabarito), em 4 densidades e 3 variações cada.

Cada imagem é um mosaico de Voronoi: N pontos aleatórios, cada pixel pertence
ao ponto mais próximo, e as fronteiras viram paredes escuras. Depois entram
núcleos, variação de cor, iluminação irregular, desfoque e ruído.

Saída: dados/sinteticas/*.png e dados/sinteticas/gabarito.csv
(gabarito = número de células que não tocam a borda da imagem).
"""
import csv
import os

import cv2
import numpy as np

LARGURA, ALTURA = 1024, 768
DENSIDADES = {"baixa": 20, "media": 60, "alta": 150, "muito_alta": 300}
PASTA = "dados/sinteticas"


def pontos_espalhados(n, rng):
    """n pontos aleatórios com uma distância mínima entre eles."""
    dist_min = 0.6 * np.sqrt(LARGURA * ALTURA / n)
    pts = []
    while len(pts) < n:
        p = rng.uniform([0, 0], [LARGURA, ALTURA])
        if all(np.hypot(*(p - q)) >= dist_min for q in pts):
            pts.append(p)
    return np.array(pts)


def gerar(n, rng):
    pts = pontos_espalhados(n, rng)

    # Cada pixel recebe o rótulo do ponto mais próximo (mosaico de Voronoi).
    yy, xx = np.mgrid[0:ALTURA, 0:LARGURA]
    rotulo = np.zeros((ALTURA, LARGURA), np.int32)
    menor = np.full((ALTURA, LARGURA), np.inf)
    for i, (px, py) in enumerate(pts):
        d = (xx - px) ** 2 + (yy - py) ** 2
        rotulo[d < menor] = i
        menor = np.minimum(menor, d)

    # Paredes = pixels cujo vizinho tem outro rótulo, engrossadas para 3-5 px.
    fronteira = np.zeros((ALTURA, LARGURA), np.uint8)
    fronteira[:, :-1] |= rotulo[:, :-1] != rotulo[:, 1:]
    fronteira[:-1, :] |= rotulo[:-1, :] != rotulo[1:, :]
    e = int(rng.integers(3, 6))
    parede = cv2.dilate(fronteira, np.ones((e, e), np.uint8)) > 0

    img = np.zeros((ALTURA, LARGURA, 3), np.float32)
    img[:] = (235, 205, 200)                            # fundo lilás claro (BGR)
    img += rng.uniform(-18, 18, (n, 1))[rotulo]         # cada célula com um tom
    img[parede] = (150, 60, 70)                         # paredes escuras
    raio = max(3, int(0.08 * np.sqrt(LARGURA * ALTURA / n)))
    for px, py in pts:                                  # um núcleo por célula
        centro = (int(px + rng.uniform(-raio, raio)), int(py + rng.uniform(-raio, raio)))
        cv2.ellipse(img, centro, (raio, int(0.8 * raio)), rng.uniform(0, 180),
                    0, 360, (140, 70, 120), -1)

    # Iluminação irregular, desfoque e ruído.
    cx, cy = rng.uniform(0.3, 0.7) * LARGURA, rng.uniform(0.3, 0.7) * ALTURA
    vinheta = 1 - 0.35 * np.hypot(xx - cx, yy - cy) / np.hypot(LARGURA, ALTURA)
    img = cv2.GaussianBlur(img * vinheta[..., None], (0, 0), 1.0)
    img = np.clip(img + rng.normal(0, 7, img.shape), 0, 255).astype(np.uint8)

    # Gabarito: células que não tocam a borda.
    na_borda = set(rotulo[0]) | set(rotulo[-1]) | set(rotulo[:, 0]) | set(rotulo[:, -1])
    return img, n - len(na_borda)


def main():
    os.makedirs(PASTA, exist_ok=True)
    with open(os.path.join(PASTA, "gabarito.csv"), "w", newline="") as f:
        saida = csv.writer(f)
        saida.writerow(["imagem", "densidade", "celulas", "gabarito_inteiras"])
        for nome, n in DENSIDADES.items():
            for semente in (1, 2, 3):
                rng = np.random.default_rng(1000 * semente + n)
                img, inteiras = gerar(n, rng)
                arquivo = f"{nome}_{semente}.png"
                cv2.imwrite(os.path.join(PASTA, arquivo), img)
                saida.writerow([arquivo, nome, n, inteiras])
                print(f"{arquivo}: {n} celulas, {inteiras} inteiras")


if __name__ == "__main__":
    main()
