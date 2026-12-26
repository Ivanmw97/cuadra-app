"""Compone docs/capturas/portada.png con cuatro capturas nativas de iOS.

Lee docs/capturas/ios/{claro,oscuro}, que solo existen en local (no se versionan),
y escribe una imagen con esquinas redondeadas y fondo transparente. No toca nada más.
"""
from pathlib import Path

from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]
CAPTURAS = RAIZ / "docs" / "capturas"
PANTALLAS = [
    ("claro", "03-resumen"),
    ("claro", "08-cuentas"),
    ("oscuro", "09-deudas"),
    ("oscuro", "03-resumen"),
]
ALTO = 960
HUECO = 28
MARGEN = 20
RADIO = 58


def pantalla(tema: str, nombre: str) -> Image.Image:
    imagen = Image.open(CAPTURAS / "ios" / tema / f"{nombre}.png").convert("RGBA")
    ancho = round(imagen.width * ALTO / imagen.height)
    imagen = imagen.resize((ancho, ALTO), Image.LANCZOS)
    mascara = Image.new("L", imagen.size, 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, ancho - 1, ALTO - 1), RADIO, fill=255)
    imagen.putalpha(mascara)
    borde = Image.new("RGBA", imagen.size, (0, 0, 0, 0))
    ImageDraw.Draw(borde).rounded_rectangle(
        (0, 0, ancho - 1, ALTO - 1), RADIO, outline=(128, 128, 128, 110), width=2
    )
    return Image.alpha_composite(imagen, borde)


def main() -> None:
    pantallas = [pantalla(tema, nombre) for tema, nombre in PANTALLAS]
    ancho = sum(p.width for p in pantallas) + HUECO * (len(pantallas) - 1) + 2 * MARGEN
    lienzo = Image.new("RGBA", (ancho, ALTO + 2 * MARGEN), (0, 0, 0, 0))
    x = MARGEN
    for p in pantallas:
        lienzo.alpha_composite(p, (x, MARGEN))
        x += p.width + HUECO
    lienzo = lienzo.quantize(colors=256, method=Image.FASTOCTREE, dither=Image.FLOYDSTEINBERG)
    lienzo.save(CAPTURAS / "portada.png", optimize=True)


if __name__ == "__main__":
    main()
