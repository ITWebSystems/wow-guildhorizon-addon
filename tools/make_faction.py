"""Erzeugt die Farb-Texturen der Fraktions-Schemata Horde und Allianz (Workspace-Ordner assets/img/, nicht im Repo):
  Media/bg_horde.tga, Media/bg_allianz.tga      1024x1024, Fensterhintergrund (wie bg.tga gestaucht, Ecken ausmaskiert)
  Media/roll_horde.tga, Media/roll_allianz.tga  1024x256, Hintergrund der Wuerfel-Karten (400x112, Seitenverhaeltnis 3,57:1)
Anders als bg.tga/roll_frame.tga sind diese Bilder farbig; das Addon faerbt sie nicht ein.
Aufruf: python3 tools/make_faction.py [assets-ordner]   (braucht Pillow)"""
import sys

from PIL import Image, ImageDraw

base = sys.argv[1] if len(sys.argv) > 1 else "../assets/img"
SRC = {
    "horde": (f"{base}/horde/guild_bg_addon_horde.png", f"{base}/horde/guild_bg_addon_roll_horde.png"),
    "allianz": (f"{base}/allianz/guild_bg_addon_allianz.png", f"{base}/allianz/guild_bg_addon_roll_allianz.png"),
}


def rounded(im, radius_x, radius_y):
    w, h, ss = im.width, im.height, 4
    mask = Image.new("L", (w * ss, h * ss), 0)
    d = ImageDraw.Draw(mask)
    rx, ry = radius_x * ss, radius_y * ss
    d.rectangle([rx, 0, w * ss - rx, h * ss], fill=255)
    d.rectangle([0, ry, w * ss, h * ss - ry], fill=255)
    for x0 in (0, w * ss - 2 * rx):
        for y0 in (0, h * ss - 2 * ry):
            d.ellipse([x0, y0, x0 + 2 * rx, y0 + 2 * ry], fill=255)
    im = im.convert("RGBA")
    im.putalpha(mask.resize((w, h), Image.LANCZOS))
    return im


for name, (bg_src, roll_src) in SRC.items():
    # Fenster: 17:11, rechtsbuendig zugeschnitten (Wappen/Burg bleiben), auf 1024x1024 gestaucht
    im = Image.open(bg_src).convert("RGB")
    cw = round(im.height * 1018 / 658)
    im = im.crop((im.width - cw, 0, im.width, im.height)).resize((1024, 1024), Image.LANCZOS)
    rounded(im, 12 * 1024 / 1018, 12 * 1024 / 658).save(f"GuildHorizon/Media/bg_{name}.tga")
    # Karte: Rahmen des Originals weglassen, mittleres Band (Burg, Bruecke, Fluss) im Format 4:1
    im = Image.open(roll_src).convert("RGB")
    x0, x1 = 40, im.width - 40
    h = round((x1 - x0) / 4)
    y0 = 300
    im.crop((x0, y0, x1, y0 + h)).resize((1024, 256), Image.LANCZOS).convert("RGBA").save(f"GuildHorizon/Media/roll_{name}.tga")
    print("OK", name)
