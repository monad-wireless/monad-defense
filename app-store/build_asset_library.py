"""Build the App Store Connect screenshot library from app-store/screenshots/.

Writes app-store/asset-library/en-US/ in the folder shape fastlane `deliver` reads
(`--screenshots_path app-store/asset-library`): one flat folder per locale, files sorted by
name, display type detected from pixel size. Same method as repos/monad-app/app-store/.

Three sets, each at the simulator's or the window's native size, so nothing is rescaled:
  iPhone63  1206 x 2622  iPhone 18 Pro simulator (iOS 27.0), "iPhone with Dynamic Island
                         (medium display)", the one iPhone size App Store Connect requires
  iPad13    2064 x 2752  iPad Pro 13-inch (M5) simulator (iOS 27.0), "iPad 13-inch display"
  Mac       2880 x 1800  Mac window at 1440 x 900 points, scale 2 (capture_mac.sh)

Every file is a JPEG: the captures carry an alpha channel and App Store Connect refuses
screenshots with transparency.

Run: python3 app-store/build_asset_library.py   (macOS, uses `sips`)
"""

import shutil
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
SOURCE = HERE / "screenshots"
OUT = HERE / "asset-library" / "en-US"

# Store order, at most 10 per set. The first three can appear in search results, so they
# show what no other app does: a thesis figure walked panel by panel, an equation built
# stage by stage, a foundation widget to play with.
ORDER = [
    "03-figure-walk",
    "04-formula-build",
    "05-widget",
    "01-today",
    "06-card",
    "02-course",
    "09-dark",
    "08-decks",
    "07-progress",
]

SETS = {
    "iPhone63": ("iphone", (1206, 2622)),
    "iPad13": ("ipad", (2064, 2752)),
    "Mac": ("mac", (2880, 1800)),
}

# The Mac set follows the Mac's appearance (dark when captured), so its ninth screen is the
# same step without the forced dark mode of the simulator sets.
MAC_NAMES = {"09-dark": "09-whole-days"}


def sips(*args: str) -> None:
    subprocess.run(["sips", *args], check=True, stdout=subprocess.DEVNULL)


def size(path: Path) -> tuple[int, int]:
    out = subprocess.run(
        ["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(path)], check=True, capture_output=True, text=True
    ).stdout
    values = [int(line.split(":")[1]) for line in out.splitlines() if "pixel" in line]
    return values[0], values[1]


def main() -> None:
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    for label, (folder, expected) in SETS.items():
        for position, stem in enumerate(ORDER, start=1):
            name = MAC_NAMES.get(stem, stem) if folder == "mac" else stem
            src = SOURCE / folder / f"{name}.png"
            got = size(src)
            if got != expected:
                raise SystemExit(f"{src}: {got[0]}x{got[1]}, expected {expected[0]}x{expected[1]}")
            dst = OUT / f"{label}_{position:02d}_{name[3:]}.jpg"
            sips("-s", "format", "jpeg", "-s", "formatOptions", "92", str(src), "--out", str(dst))
    print(f"wrote {len(list(OUT.iterdir()))} files to {OUT}")


if __name__ == "__main__":
    main()
