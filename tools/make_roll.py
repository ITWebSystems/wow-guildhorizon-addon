"""Erzeugt Media/roll_frame.tga (512x512, 32 Bit) aus assets/img/guild_bg_addon_roll.png (Workspace-Ordner, nicht im Repo).
Eine einzige Atlas-Textur fuer den Kartenrahmen der Wuerfel-Karten: Der Rahmen (1839x855, transparente Mitte) wird in drei
Streifen geschnitten - links (400 px Zierde) bei x 0-240, rechts (400 px) bei x 256-496, Mitte (nur Linie, wird gedehnt) bei x 496-512.
Das Bild wird zu Helligkeit (grau) umgerechnet; das Addon faerbt es je Farbschema per Vertexfarbe ein (wie Media/bg.tga).
Aufruf: python3 tools/make_roll.py [quelle.png]   (braucht Pillow, numpy)"""
import sys

import numpy as np
from PIL import Image

src = sys.argv[1] if len(sys.argv) > 1 else "../assets/img/guild_bg_addon_roll.png"
im = Image.open(src).convert("RGBA")
a = np.array(im).astype(float) / 255
v = a[:, :, :3].max(2)                                        # Helligkeit = hoechster Kanal
v = np.clip(v / np.percentile(v[a[:, :, 3] > 0.5], 99.5), 0, 1) ** 0.8
im = Image.fromarray((np.dstack([v, v, v, a[:, :, 3]]) * 255).astype("uint8"), "RGBA")
W, H, S, TH = im.width, im.height, 400, 512


def scaled(box, size):
    return im.crop(box).convert("RGBa").resize(size, Image.LANCZOS).convert("RGBA")


atlas = Image.new("RGBA", (512, TH), (0, 0, 0, 0))
atlas.paste(scaled((0, 0, S, H), (240, TH)), (0, 0))
atlas.paste(scaled((W - S, 0, W, H), (240, TH)), (256, 0))
atlas.paste(scaled((S, 0, W - S, H), (16, TH)), (496, 0))
atlas.save("GuildHorizon/Media/roll_frame.tga")
print("OK")
