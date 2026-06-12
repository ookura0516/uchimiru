from PIL import Image, ImageDraw
import math

S = 1024
img = Image.new("RGB", (S, S), (27, 110, 107))
d = ImageDraw.Draw(img, "RGBA")

# 背景: 斜めの淡いグラデーション風（重ねた半透明の帯）
for i in range(S):
    t = i / S
    r = int(27 + 18 * t)
    g = int(110 + 22 * t)
    b = int(107 + 20 * t)
    d.line([(0, i), (S, i)], fill=(r, g, b))

cx, cy = S * 0.46, S * 0.44
# 家のシルエット（白）
roof = [(cx, cy - 250), (cx - 290, cy + 10), (cx + 290, cy + 10)]
d.polygon(roof, fill=(255, 255, 255, 255))
# 本体
bw = 200
d.rounded_rectangle([cx - bw, cy + 10, cx + bw, cy + 250], radius=24,
                    fill=(255, 255, 255, 255))
# ドア（背景色）
d.rounded_rectangle([cx - 55, cy + 110, cx + 55, cy + 250], radius=16,
                    fill=(27, 110, 107, 255))
# 窓（背景色）
d.rectangle([cx - 150, cy + 60, cx - 95, cy + 115], fill=(27, 110, 107, 255))
d.rectangle([cx + 95, cy + 60, cx + 150, cy + 115], fill=(27, 110, 107, 255))

# 虫めがね（内見＝見る）右下に重ねる
gx, gy, gr = S * 0.66, S * 0.66, 150
# リング
d.ellipse([gx - gr, gy - gr, gx + gr, gy + gr], outline=(255, 200, 60, 255), width=46)
# レンズ（半透明）
d.ellipse([gx - gr + 23, gy - gr + 23, gx + gr - 23, gy + gr - 23],
          fill=(255, 255, 255, 60))
# 取っ手
ang = math.radians(45)
hx0 = gx + gr * math.cos(ang)
hy0 = gy + gr * math.sin(ang)
hx1 = gx + (gr + 130) * math.cos(ang)
hy1 = gy + (gr + 130) * math.sin(ang)
d.line([(hx0, hy0), (hx1, hy1)], fill=(255, 200, 60, 255), width=58)

img.save("/Users/ookura/uchimiru/assets/icon/icon.png")
print("icon written")
