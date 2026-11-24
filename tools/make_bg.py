"""Erzeugt Media/bg.tga (1024x1024, 32 Bit) aus assets/img/guild_bg_addon.png (Workspace-Ordner, nicht im Repo).
Das Fenster ist 1020x660 Einheiten (17:11). Quelle (2:1) wird rechtsbuendig auf 17:11 zugeschnitten (Burg/Fels bleiben) und
horizontal auf 1024x1024 gestaucht; im Fenster wird die Textur wieder auf 1020x660 gedehnt, das Bild ist dann unverzerrt.
Die Ecken sind mit Radius 12 Einheiten (Fenster-Eckenradius 14 minus 2) ausmaskiert, damit nichts ueber die Rundung ragt.
Aufruf: python3 tools/make_bg.py [quelle.png]   (braucht Pillow)"""
import sys
from PIL import Image, ImageDraw

src = sys.argv[1] if len(sys.argv) > 1 else "../assets/img/guild_bg_addon.png"
W, H, T = 1018, 658, 1024          # Anzeigegroesse (Fenster minus 1 Einheit Rand je Seite), Texturkante
im = Image.open(src).convert("RGB")
cw = round(im.height * W / H)
im = im.crop((im.width - cw, 0, im.width, im.height)).resize((T, T), Image.LANCZOS)
SS, R = 4, 12
sx, sy = T / W, T / H              # Texel je Einheit
# Rechteck mit elliptischen Ecken: Mitte + vier Ellipsen
mask = Image.new("L", (T * SS, T * SS), 0)
d = ImageDraw.Draw(mask)
rx, ry = R * sx * SS, R * sy * SS
d.rectangle([rx, 0, T * SS - rx, T * SS], fill=255)
d.rectangle([0, ry, T * SS, T * SS - ry], fill=255)
for x0 in (0, T * SS - 2 * rx):
    for y0 in (0, T * SS - 2 * ry):
        d.ellipse([x0, y0, x0 + 2 * rx, y0 + 2 * ry], fill=255)
mask = mask.resize((T, T), Image.LANCZOS)
im = im.convert("RGBA")
im.putalpha(mask)
im.save("GuildHorizon/Media/bg.tga")
print("OK", im.size)
