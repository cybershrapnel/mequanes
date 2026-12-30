#!/usr/bin/env python3
"""eve_anim.py — preview of Eve as a game character: she walks across a
sky+grass scene with an animated stride, as a looping GIF.  Composites the same
ASCII art the CHR pipeline uses (no emulator needed) so we can SEE progress.
"""
from PIL import Image

PAL = {
    'R': (219, 40, 0), 'S': (255, 190, 178), 'W': (255, 255, 255),
    'B': (0, 113, 239), 'P': (130, 0, 243), 'G': (0, 170, 0), '.': None,
}
SKY = (93, 150, 255)
GRASS = (0, 170, 0)
GRASS_DARK = (0, 110, 0)

# upper body (rows 0-16): head + torso + skirt top — constant
UPPER = [
    "....RRRRRRRR....",
    "...RRRRRRRRRR...",
    "..RRRRRRRRRRRR..",
    ".RRR.SSSSSS.RRR.",
    ".RR.SSSSSSSS.RR.",
    ".RR.SSRSSRSS.RR.",
    ".RR.SSSSSSSS.RR.",
    "..R...SSSS...R..",
    "....PPPPPPPP....",
    "...PPPPPPPPPP...",
    "...PPPPPPPPPP...",
    "...PPPPPPPPPP...",
    "....PPPPPPPP....",
    "...BBBBBBBBBB...",
    "..BBBBBBBBBBBB..",
    "..BBBBBBBBBBBB..",
    "..BBBBBBBBBBBB..",
]
# two stride frames for the legs (rows 17-23)
LEGS_A = [  # legs together (idle)
    "...GG......GG...",
    "...GG......GG...",
    "...GG......GG...",
    "...GG......GG...",
    "..GGGG....GGGG..",
    "..GGGG....GGGG..",
    "................",
]
LEGS_B = [  # stride (legs apart, moderate)
    "...GG......GG...",
    "...GG......GG...",
    "..GG........GG..",
    "..GG........GG..",
    ".GG..........GG.",
    ".GG..........GG.",
    "................",
]

SW, SH = 256, 80          # scene size (game px)
GROUND_Y = 60             # top of grass
SCALE = 3


def draw_sprite(img, rows, ox, oy):
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            c = PAL.get(ch)
            if c:
                img.putpixel((ox + x, oy + y), c)


def scene(eve_x, legs):
    img = Image.new("RGB", (SW, SH), SKY)
    # grass + darker top edge
    for y in range(GROUND_Y, SH):
        for x in range(SW):
            img.putpixel((x, y), GRASS_DARK if y == GROUND_Y else GRASS)
    # a few grass tufts
    for x in range(8, SW, 24):
        img.putpixel((x, GROUND_Y - 1), GRASS_DARK)
    # Eve: feet on the grass. sprite is 24 tall, boots at rows 21-22.
    draw_sprite(img, UPPER + legs, eve_x, GROUND_Y - 23)
    return img


def main():
    frames = []
    x = 16
    for i in range(9):
        legs = LEGS_A if i % 2 == 0 else LEGS_B
        frames.append(scene(x, legs))
        x += 26
    big = [f.resize((SW * SCALE, SH * SCALE), Image.NEAREST) for f in frames]
    out = "rom/build/eve_walk.gif"
    big[0].save(out, save_all=True, append_images=big[1:], duration=130, loop=0)
    print("wrote", out, "(%d frames)" % len(big))


if __name__ == "__main__":
    main()