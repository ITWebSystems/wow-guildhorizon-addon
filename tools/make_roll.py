"""Erzeugt die Rahmen-Texturen der Wuerfel-Karten (Media/roll_l.tga, roll_m.tga, roll_r.tga, 32 Bit) aus
assets/img/guild_bg_addon_roll.png (Workspace-Ordner, nicht im Repo).
Der Rahmen (1839x855, transparente Mitte) wird in drei Streifen geschnitten: links (400 px Zierde), Mitte (nur Linie, wird
gedehnt) und rechts (400 px). Links/rechts liegen in 256x512-Texturen (Inhalt 239 px breit, UV 0..239/256), die Mitte ist 64x512.
Das Bild wird zu Helligkeit (grau) umgerechnet; das Addon faerbt es je Farbschema per Vertexfarbe ein (wie Media/bg.tga).
Aufruf: python3 tools/make_roll.py [quelle.png]   (braucht Pillow)"""
import sys
from PIL import Image

src = sys.argv[1] if len(sys.argv) > 1 else "../assets/img/guild_bg_addon_roll.png"
import numpy as np
im = Image.open(src).convert("RGBA")
_a = np.array(im).astype(float) / 255
_v = _a[:, :, :3].max(2)                                   # Helligkeit = hoechster Kanal
_v = np.clip(_v / np.percentile(_v[_a[:, :, 3] > 0.5], 99.5), 0, 1) ** 0.8
im = Image.fromarray((np.dstack([_v, _v, _v, _a[:, :, 3]]) * 255).astype("uint8"), "RGBA")
W, H, S, TH = im.width, im.height, 400, 512


def scaled(box, size):
    part = im.crop(box).convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")
    return part


cw = round(S * TH / H)                       # 239
for name, box in (("roll_l", (0, 0, S, H)), ("roll_r", (W - S, 0, W, H))):
    canvas = Image.new("RGBA", (256, TH), (0, 0, 0, 0))
    canvas.paste(scaled(box, (cw, TH)), (0, 0))
    canvas.save("GuildHorizon/Media/%s.tga" % name)
scaled((S, 0, W - S, H), (64, TH)).save("GuildHorizon/Media/roll_m.tga")
print("OK", cw)
