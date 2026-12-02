"""Losslessly unpack the loading GIF into a Godot-compatible horizontal atlas.

Pillow is an offline dependency only. Preserve transparency exactly; the loading
sprite shader restores the enclosed eye highlight without modifying source art.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/extras/pikachurunning.gif"
OUTPUT = ROOT / "assets/ui/loading/pikachu_running.png"


def main():
    with Image.open(SOURCE) as gif:
        assert gif.size == (450, 321) and gif.n_frames == 4
        atlas = Image.new("RGBA", (gif.width * gif.n_frames, gif.height))
        for index in range(gif.n_frames):
            gif.seek(index)
            assert gif.info["duration"] == 70
            atlas.paste(gif.convert("RGBA"), (index * gif.width, 0))
        OUTPUT.parent.mkdir(parents=True, exist_ok=True)
        atlas.save(OUTPUT)
    print(OUTPUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
