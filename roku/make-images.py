#!/usr/bin/env python3
"""Draw the WallFrames Roku icons and splash (roku/images) in headless Chromium: there is no image library on
claude-dev. Three tilted white frames on black, holding colour washes rather than pictures, so no family picture
is ever in an icon (the store shows icons to everyone), and the name under them.

Run with mission-control's venv, which has Playwright:  ~/projects/mission-control/.venv/bin/python roku/make-images.py
After mission-control's roku/make-images.py. (Claude Sonnet 5.5, 2026-12-03)"""
import glob
import os
from pathlib import Path

from playwright.sync_api import sync_playwright

HERE = Path(__file__).resolve().parent
SIZES = (("icon-fhd.png", 540, 405), ("icon-hd.png", 290, 218), ("splash-fhd.png", 1920, 1080))
WASHES = ("linear-gradient(160deg,#f6c177,#c4607a)", "linear-gradient(200deg,#7fb8d8,#3d5a80)",
          "linear-gradient(140deg,#a3c48d,#4f7a5a)")


def chromium() -> tuple[str | None, dict[str, str]]:
    """The headless shell Playwright installed, and the libraries it needs on claude-dev (as board-shots finds them)."""
    exe = next(iter(sorted(glob.glob(os.path.expanduser(
        "~/.cache/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-linux64/chrome-headless-shell")),
        reverse=True)), None)
    env = dict(os.environ)
    libs = os.path.expanduser("~/.local/share/chromium-libs/root/usr/lib/x86_64-linux-gnu")
    if os.path.isdir(libs):
        env["LD_LIBRARY_PATH"] = ":".join(p for p in (libs, env.get("LD_LIBRARY_PATH", "")) if p)
    return exe, env


def html(w: int, h: int) -> str:
    u = h / 100                         # everything in hundredths of the height
    frames = ""
    for (x, y, fw, fh, tilt), wash in zip(((-26, -4, 44, 33, -9), (26, -8, 40, 30, 8), (0, 2, 46, 34, -2)), WASHES):
        frames += (f"<div style='position:absolute;left:50%;top:43%;width:{fw * u:.0f}px;height:{fh * u:.0f}px;"
                   f"transform:translate(-50%,-50%) translate({x * u:.0f}px,{y * u:.0f}px) rotate({tilt}deg);"
                   f"background:{wash};border:{max(2, 1.6 * u):.0f}px solid #fff;box-shadow:0 {2 * u:.0f}px {5 * u:.0f}px rgba(0,0,0,.8)'></div>")
    return (f"<body style='margin:0;width:{w}px;height:{h}px;background:#000;overflow:hidden;position:relative'>{frames}"
            f"<div style='position:absolute;left:0;right:0;top:{76 * u:.0f}px;text-align:center;"
            f"font:700 {13 * u:.0f}px \"Helvetica Neue\",Arial,\"DejaVu Sans\",sans-serif;color:#f1efe8;letter-spacing:-0.01em'>"
            "WallFrames</div></body>")


def main() -> None:
    exe, env = chromium()
    with sync_playwright() as p:
        browser = p.chromium.launch(executable_path=exe, env=env, args=["--no-sandbox"])
        for name, w, h in SIZES:
            page = browser.new_page(viewport={"width": w, "height": h})
            page.set_content(html(w, h))
            page.screenshot(path=str(HERE / "images" / name))
            page.close()
        browser.close()


if __name__ == "__main__":
    main()
