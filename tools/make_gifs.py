#!/usr/bin/env python3
"""Gera assets/demo.gif e assets/print.png (820x460) a partir da
saída REAL de `./bin/ara371 demo`, desenhada como bilhete de trem
perfurado: papel creme, faixa verde da companhia, canhoto com
picote e código de barras, carimbo vermelho "CORRIGIDO".
Só PIL + fontes DejaVu do sistema.
"""
import os
import subprocess

from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LARGURA, ALTURA = 820, 460
PAPEL = (243, 234, 211)
PAPEL_ESCURO = (231, 220, 192)
VERDE = (31, 77, 58)
TINTA = (38, 48, 31)
CINZA = (92, 102, 80)
PICOTE = (138, 122, 82)
VERMELHO = (163, 51, 39)
PRETO = (34, 39, 31)

FONTE_MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
FONTE_MONO_NEGRITO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
FONTE_SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"

# palavra-código do Golay para a mensagem 101101011011 (a da demo);
# o código de barras do canhoto é desenhado a partir dela
PALAVRA_GOLAY = "10110101101101100100010"


def carimbo():
    """Carimbo vermelho CORRIGIDO, inclinado, com transparência."""
    img = Image.new("RGBA", (190, 58), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([3, 3, 186, 54], outline=VERMELHO + (255,), width=4)
    fonte = ImageFont.truetype(FONTE_MONO_NEGRITO, 27)
    texto = "CORRIGIDO"
    caixa = d.textbbox((0, 0), texto, font=fonte)
    d.text(((190 - (caixa[2] - caixa[0])) / 2 - caixa[0],
            (58 - (caixa[3] - caixa[1])) / 2 - caixa[1]),
           texto, font=fonte, fill=VERMELHO + (255,))
    return img.rotate(8, expand=True, resample=Image.BICUBIC)


CARIMBO = carimbo()


def bilhete():
    img = Image.new("RGB", (LARGURA, ALTURA), PAPEL)
    d = ImageDraw.Draw(img)
    # faixa verde da companhia
    d.rectangle([0, 0, LARGURA, 54], fill=VERDE)
    fonte = ImageFont.truetype(FONTE_SERIF, 23)
    d.text((36, 14), "ARA 371 — BILHETE Nº 371", font=fonte, fill=PAPEL)
    fonte2 = ImageFont.truetype(FONTE_MONO, 14)
    d.text((596, 20), "1ª CLASSE", font=fonte2, fill=PAPEL)
    # canhoto perfurado à direita: picote tracejado + furos
    for y in range(62, ALTURA, 18):
        d.line([(668, y), (668, y + 9)], fill=PICOTE, width=2)
    for y in range(76, ALTURA, 34):
        d.ellipse([663, y - 5, 673, y + 5], fill=PAPEL_ESCURO,
                  outline=PICOTE, width=1)
    fonte3 = ImageFont.truetype(FONTE_SERIF, 16)
    d.text((744, 76), "CANHOTO", font=fonte3, fill=TINTA, anchor="ma")
    d.text((744, 104), "0110011", font=fonte2, fill=TINTA, anchor="ma")
    d.text((744, 126), "1011 ok", font=fonte2, fill=TINTA, anchor="ma")
    # código de barras a partir da palavra do Golay
    x = 692
    for bit in PALAVRA_GOLAY:
        w = 3 if bit == "1" else 1
        d.rectangle([x, 160, x + w, 232], fill=PRETO)
        x += w + 3
    fonte4 = ImageFont.truetype(FONTE_MONO, 12)
    d.text((744, 240), "101101011011", font=fonte4, fill=CINZA, anchor="ma")
    d.text((744, 404), "guichê 3710", font=fonte4, fill=CINZA, anchor="ma")
    d.text((744, 422), "só localhost", font=fonte4, fill=CINZA, anchor="ma")
    # comando, como impresso no bilhete
    d.text((36, 64), "$ ./bin/ara371 demo", font=fonte4, fill=CINZA)
    return img


def desenha_linhas(img, linhas, y0, passo, tamanho):
    d = ImageDraw.Draw(img)
    fonte = ImageFont.truetype(FONTE_MONO, tamanho)
    for i, linha in enumerate(linhas):
        d.text((36, y0 + i * passo), linha, font=fonte, fill=TINTA)


def main():
    demo = subprocess.run([os.path.join(RAIZ, "bin", "ara371"), "demo"],
                          capture_output=True, text=True,
                          encoding="utf-8", check=True).stdout
    linhas = demo.rstrip("\n").split("\n")

    # print.png: a demo inteira no bilhete, com carimbo no canhoto
    img = bilhete()
    desenha_linhas(img, linhas, y0=88, passo=12.5, tamanho=12)
    img.paste(CARIMBO, (600, 292), CARIMBO)
    img.save(os.path.join(RAIZ, "assets", "print.png"))

    # demo.gif: as linhas vão sendo impressas no bilhete (janela
    # rolante de 21 linhas) e o carimbo entra no fim; ~15 s no total.
    visiveis = 21
    quadros = []
    reveladas = list(range(2, len(linhas) + 1, 2))
    if reveladas[-1] != len(linhas):
        reveladas.append(len(linhas))
    for n in reveladas:
        img = bilhete()
        janela = linhas[max(0, n - visiveis):n]
        desenha_linhas(img, janela, y0=92, passo=15, tamanho=13)
        quadros.append(img)
    for _ in range(4):
        img = bilhete()
        desenha_linhas(img, linhas[-visiveis:], y0=92, passo=15,
                       tamanho=13)
        img.paste(CARIMBO, (600, 292), CARIMBO)
        quadros.append(img)
    duracao = round(15000 / len(quadros))
    quadros[0].save(os.path.join(RAIZ, "assets", "demo.gif"),
                    save_all=True, append_images=quadros[1:],
                    duration=duracao, loop=0)
    print("demo.gif: %d quadros de %d ms (%.1f s); print.png ok"
          % (len(quadros), duracao, len(quadros) * duracao / 1000))


if __name__ == "__main__":
    main()
