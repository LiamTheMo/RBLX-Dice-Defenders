"""From a painted menu icon to the pictures the game needs. The icons themselves are painted in ChatGPT, never rendered
(Assets/UI/icons/dice/STYLE_GUIDE.md, DICE_ICON_PROMPTS.md, URUK_ICON_PROMPTS.md).

python tools/dice_props/icons.py C21 S08 ...     Assets/UI/icons/dice/<ID>_*.png -> Assets/Models/Dice/_overhaul_v3/embedded_icons/<ID>.png,
                                                 the engraved top in the body colour of tools/build_dice_assets.py TINT
python tools/dice_props/icons.py RelicL14 ...    Assets/UI/icons/materials/<name>.png -> materials/export/<name>.png, 512 px, trimmed"""
import glob, os, sys

from PIL import Image, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools"))
N = 1024


def fit(im, size, inner):
    """The drawing without its empty border, centred in a square."""
    im = im.crop(im.getbbox())
    k = inner / max(im.size)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", (size, size))
    out.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2))
    return out


def engrave(did):
    import build_dice_assets as assets
    icon = Image.open(glob.glob(os.path.join(ROOT, "Assets/UI/icons/dice", did + "_*.png"))[0]).convert("RGBA")
    body = assets.TINT[did][1]["Body"]
    rgb = tuple(int(body[i:i + 2], 16) for i in (1, 3, 5))
    tone = lambda k: tuple(round(v + (255 - v) * k) if k > 0 else round(v * (1 + k)) for v in rgb)
    face, edge = (tone(0.36), tone(-0.45)) if sum(rgb) < 300 else (tone(-0.34), tone(0.3))
    ic = fit(icon, 780, 760)
    a = Image.new("L", (N, N))
    a.paste(ic.getchannel("A"), (122, 122))
    lum = Image.new("L", (N, N), 128)
    lum.paste(ic.convert("RGB").convert("L"), (122, 122))
    img = Image.new("RGB", (N, N), rgb)
    img.paste(Image.new("RGB", (N, N), edge), (0, 0), ImageChops.offset(a, 7, 7))
    shade = Image.merge("RGB", [lum.point(lambda v, f=f: min(255, round(f * (0.8 + 0.36 * v / 255)))) for f in face])
    img.paste(shade, (0, 0), a)
    img.save(os.path.join(ROOT, f"Assets/Models/Dice/_overhaul_v3/embedded_icons/{did}.png"))


for name in sys.argv[1:]:
    if name.startswith("Relic"):
        folder = os.path.join(ROOT, "Assets/UI/icons/materials")
        fit(Image.open(os.path.join(folder, name + ".png")).convert("RGBA"), 512, 496).save(os.path.join(folder, "export", name + ".png"))
    else:
        engrave(name)
    print(name)
