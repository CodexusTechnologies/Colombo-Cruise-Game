"""Puts a picture of the national flag of Sri Lanka, two units wide and one unit high, into the game.
The picture in use was supplied by Codexus Technologies.
python tools/build_flag.py path/to/flag.png"""
import os, sys
from PIL import Image
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "textures", "flag_lk.png")
im = Image.open(sys.argv[1]).convert("RGB"); assert im.width == im.height * 2, "the flag is twice as wide as it is high"
im.save(OUT, optimize=True); print("flag", im.size)
