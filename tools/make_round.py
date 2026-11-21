"""Erzeugt Media/r2.tga .. r15.tga: abgerundete Rechtecke (64x64, 32 Bit, weiss mit Alpha) fuer die 9-Teile-Flaechen der GUI.
Je Radius R (in WoW-Einheiten) ein eigener Eckanteil von 2R Texeln (2 Texel je Einheit): so wird jede Ecke beim Anzeigen
2:1 verkleinert statt 3:1+ ohne Mipmaps (sauberere Raender). Aufruf: python3 tools/make_round.py (braucht Pillow)."""
from PIL import Image, ImageDraw
SS = 8
for R in range(2, 16):
    C = 2 * R
    big = Image.new("L", (64 * SS, 64 * SS), 0)
    ImageDraw.Draw(big).rounded_rectangle([0, 0, 64 * SS - 1, 64 * SS - 1], radius=C * SS, fill=255)
    a = big.resize((64, 64), Image.LANCZOS)
    im = Image.new("RGBA", (64, 64), (255, 255, 255, 0))
    im.putalpha(a)
    try:
        im.save(f"GuildHorizon/Media/r{R}.tga", compression=None)
    except TypeError:
        im.save(f"GuildHorizon/Media/r{R}.tga", rle=False)
print("ok")
