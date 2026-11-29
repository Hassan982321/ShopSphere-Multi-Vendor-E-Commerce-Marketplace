"""Checks the official payment logos in packages/shopsphere_core/assets/payment_logos.

Usage:  python tools/check_payment_logos.py            (report)
        python tools/check_payment_logos.py --fix      (also pads to a square 512 px PNG with clear space)

Rules: PNG, square, at least 256 px, transparent or white background, under 200 KB.
Missing files are fine: the app shows a branded badge instead.
"""
import os
import re
import sys

try:
    from PIL import Image
except ImportError:  # pragma: no cover
    sys.exit("Install Pillow first: pip install pillow")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CORE = os.path.join(ROOT, "packages", "shopsphere_core")
DIR = os.path.join(CORE, "assets", "payment_logos")
SRC = os.path.join(CORE, "lib", "src", "models", "pk_payments.dart")


def codes():
    text = open(SRC, encoding="utf-8").read()
    return list(dict.fromkeys(re.findall(r"PkProvider\('([A-Z]+)'", text)))


def corner_is_clean(im):
    rgba = im.convert("RGBA")
    w, h = rgba.size
    for x, y in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        r, g, b, a = rgba.getpixel((x, y))
        if a > 10 and min(r, g, b) < 235:
            return False
    return True


def fix(path):
    im = Image.open(path).convert("RGBA")
    side = int(max(im.size) * 1.2)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(im, ((side - im.width) // 2, (side - im.height) // 2), im)
    canvas = canvas.resize((512, 512), Image.LANCZOS)
    canvas.save(path, optimize=True)


def main():
    do_fix = "--fix" in sys.argv
    present, problems = [], []
    for code in codes():
        path = os.path.join(DIR, code.lower() + ".png")
        if not os.path.exists(path):
            continue
        if do_fix:
            fix(path)
        im = Image.open(path)
        issues = []
        if im.format != "PNG":
            issues.append("not a PNG")
        if abs(im.width - im.height) > 2:
            issues.append(f"not square ({im.width}x{im.height}); run with --fix")
        if min(im.size) < 256:
            issues.append(f"too small ({im.width}x{im.height}); need 256+ px")
        if not corner_is_clean(im):
            issues.append("background is not transparent or white")
        if os.path.getsize(path) > 200 * 1024:
            issues.append("larger than 200 KB")
        (problems if issues else present).append((code, issues))
    missing = [c for c in codes() if not os.path.exists(os.path.join(DIR, c.lower() + ".png"))]
    print(f"Official logos OK: {len(present)}")
    for code, _ in present:
        print(f"  OK   {code}")
    for code, issues in problems:
        print(f"  FIX  {code}: {'; '.join(issues)}")
    print(f"Using branded badge (no file yet): {len(missing)}")
    print("  " + ", ".join(missing))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
