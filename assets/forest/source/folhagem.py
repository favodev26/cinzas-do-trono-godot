"""Paint four foliage sprays. The stem base in each tile is bottom-centre."""
from math import cos, sin
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw

SIZE = 512
atlas = Image.new("RGBA", (SIZE * 2, SIZE * 2))

for tile in range(4):
    rng = Random(2245 + tile)
    patch = Image.new("RGBA", (SIZE, SIZE))
    draw = ImageDraw.Draw(patch)

    def xy(p):
        return (round(p.real * SIZE), round(p.imag * SIZE))

    def line(points, tint, width):
        draw.line([xy(p) for p in points], fill=tint, width=max(1, round(SIZE * width)), joint="curve")

    def polygon(points, tint):
        draw.polygon([xy(p) for p in points], fill=tint)

    def leaf(p, v, width, sun):
        normal = v / abs(v) * 1j * width
        spine = p + v * .52
        tone = rng.uniform(-12, 12) + sun
        base = (97, 130, 60) if tile == 0 else (115, 139, 67)
        rgb = tuple(round(x + tone) for x in base)
        polygon([p, p+v*.25+normal*.78, spine+normal, p+v,
                 spine-normal*.7, p+v*.22-normal*.62], rgb)
        polygon([p, spine+normal*.68, p+v, spine+v*.06],
                tuple(round(x + tone + k) for x,k in zip(base, (16,15,4))))

    base = .51 + .975j
    tip = (.45 if tile % 2 else .55) + .055j
    stem = tip - base
    pine = tile >= 2
    line([base, base+stem*.46+.021, tip], (96, 87, 53), .014 if pine else .010)
    for row in range(13 if pine else 8):
        t = .08 + row * (.065 if pine else .104)
        for side in [-1, 1]:
            root = base + stem * (t+rng.uniform(-.025,.025))
            length = (.085+.26*sin((t+.07)*2.95)) * rng.uniform(.83,1.09)
            twig = complex(side*length, -length*rng.uniform(.33,.71))
            mid = root + twig*.55 + .022j
            end = root + twig
            line([root, mid, end], (93,101,63) if pine else (110,98,52), .009)
            for j in range(6):
                q = j/6
                origin = root + twig*q
                for fork in [-1,1]:
                    if pine:
                        blade = complex(side*rng.uniform(.043,.087), fork*rng.uniform(.034,.090)-.024)
                        n = blade/abs(blade)*1j*rng.uniform(.009,.017)
                        tone = rng.randint(-13,17)+round(13*q)
                        rgb = (51+tone, 98+tone, 76+tone) if tile==2 else (62+tone, 105+tone, 81+tone)
                        polygon([origin-n, origin+blade*.53+n*.8, origin+blade, origin+blade*.48-n], rgb)
                    else:
                        axis = twig/abs(twig)*complex(.65, fork*.9)
                        leaf(origin, axis*rng.uniform(.046,.083), rng.uniform(.014,.024), 11*q)
            if not pine:
                leaf(end,twig/abs(twig)*.062,.021,14)
    atlas.alpha_composite(patch, ((tile % 2)*SIZE, (tile//2)*SIZE))
atlas.save(Path(__file__).resolve().parents[1] / "folhagem.png", optimize=True)
