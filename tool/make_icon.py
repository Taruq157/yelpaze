"""Yelpaze için minimalist ikon: koyu zemin üzerinde 5 renkli dilimden oluşan yelpaze."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)

BG = (30, 27, 58)  # ink
COLORS = [(77, 168, 255), (31, 181, 168), (255, 201, 60), (255, 90, 54), (255, 111, 181)]  # sky→pink
SS = 4  # supersampling
N = 1024


def fan(img_size, r, bg_for_hub, transparent=False):
    s = img_size * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0) if transparent else BG + (255,))
    d = ImageDraw.Draw(img)
    R = r * SS
    cx, cy = s / 2, s / 2 + R * 0.42
    box = [cx - R, cy - R, cx + R, cy + R]
    gap = 2.5  # yalnızca dilimler arasında; taban düz kalır
    n = len(COLORS)
    width = (180 - gap * (n - 1)) / n
    for i, col in enumerate(COLORS):
        start = 180 + i * (width + gap)
        d.pieslice(box, start, start + width, fill=col + (255,))
    # göbek: dilimleri ortada keserek yelpaze kaburgası etkisi verir
    hr = R * 0.26
    if transparent:
        hole = Image.new("L", (s, s), 0)
        ImageDraw.Draw(hole).ellipse([cx - hr, cy - hr, cx + hr, cy + hr], fill=255)
        img.putalpha(Image.eval(Image.composite(Image.new("L", (s, s), 0), img.getchannel("A"), hole), lambda v: v))
    else:
        d.ellipse([cx - hr, cy - hr, cx + hr, cy + hr], fill=bg_for_hub + (255,))
    # küçük mihver noktası
    pr = R * 0.09
    d.ellipse([cx - pr, cy - pr, cx + pr, cy + pr], fill=(255, 244, 224, 255))
    return img.resize((img_size, img_size), Image.LANCZOS)


# Tam ikon (iOS, web, eski Android): yelpaze ikonun ~%66'sı genişliğinde
fan(N, 340, BG).convert("RGB").save(out / "icon.png")
# Uyarlanabilir ikon ön planı: güvenli alan (%66) içinde kalacak şekilde daha küçük
fan(N, 250, BG, transparent=True).save(out / "foreground.png")
print("ok")
