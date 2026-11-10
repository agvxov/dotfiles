#!/usr/bin/env python3
"""
Overlay sampled image colors over arbitrary text and print a terminal preview.

Default output uses ANSI truecolor escape sequences. A second mode can emit
IRC/mIRC color codes instead. Colors can also be inverted so the sampled image
color is applied as a background instead of a foreground.
"""

from __future__ import annotations

import argparse
import math
import sys
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageColor

# -- Data
RGB  = tuple[int, int, int]
Grid = list[list[RGB]]

IRC_PALETTE: dict[int, RGB] = {
     0: (255, 255, 255), # white
     1: (  0,   0,   0), # black
     2: (  0,   0, 127), # blue / navy
     3: (  0, 147,   0), # green
     4: (255,   0,   0), # red
     5: (127,   0,   0), # brown / maroon
     6: (156,   0, 156), # purple
     7: (252, 127,   0), # orange / olive-ish
     8: (255, 255,   0), # yellow
     9: (  0, 252,   0), # light green / lime
    10: (  0, 147, 147), # teal / cyan
    11: (  0, 255, 255), # light cyan
    12: (  0,   0, 252), # light blue
    13: (255,   0, 255), # pink / magenta
    14: (127, 127, 127), # gray
    15: (210, 210, 210), # light gray
}

@dataclass(frozen=True)
class Config:
    image_file: Path
    text_file: Path | None
    grid_width: int = 10
    grid_height: int = 10
    cell_palette_size: int = 16
    cell_char: str = "█"
    background: RGB = (0, 0, 0)
    do_use_irc_colors: bool = False
    do_invert_colors: bool = False


EPILOG = """\
examples:
  Basic preview, default 10x10 sampling grid, ANSI truecolor output:
    %(prog)s --image-input flag.png --text-input banner.txt

  Preview just the sampled color grid, with no text overlay:
    %(prog)s --image-input flag.png --grid-width 40 --grid-height 12

  Finer color detail (the image is sampled on a 40x12 grid instead of 10x10):
    %(prog)s --image-input flag.png --text-input banner.txt \\
        --grid-width 40 --grid-height 12

  Flatter, more posterized colors (each cell reduced to its 4 most
  representative colors before the dominant one is picked):
    %(prog)s --image-input flag.png --text-input banner.txt \\
        --cell-palette-size 4

  Emit IRC color codes instead of ANSI, e.g. for pasting into a channel:
    %(prog)s --image-input flag.png --text-input banner.txt --irc-colors

  Apply the image colors as backgrounds, and composite transparent
  pixels onto white:
    %(prog)s --image-input flag.png --text-input banner.txt \\
        --invert-colors --background '#ffffff'

how sampling works:
  The image is divided into a grid of --grid-width x --grid-height cells.
  For each cell, one dominant color is chosen: the cell is quantized down
  to --cell-palette-size colors and the most common one wins. The text is
  then stretched over that grid, so the grid size is independent of the
  size of the text file. A grid smaller than the text makes blocky color
  regions; a grid at or above the text's dimensions gives roughly one
  sampled color per character.
"""

# -- Util
def slurp(filename: Path) -> str: return filename.read_text(encoding="utf-8", errors="replace")

# -- Cli
def positive_int(value: str) -> int:
    number = int(value)
    if number <= 0: raise argparse.ArgumentTypeError(f"must be positive integer, got {value}")
    return number

def parse_args() -> Config:
    parser = argparse.ArgumentParser(
        description="Overlay sampled image colors over text and print a terminal preview.",
        epilog=EPILOG,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )

    io_group = parser.add_argument_group("input")
    io_group.add_argument(
        "--image-input",
        type=Path,
        required=True,
        metavar="FILE",
        help="Image to sample colors from (e.g. flag.png).",
    )
    io_group.add_argument(
        "--text-input",
        type=Path,
        default=None,
        metavar="FILE",
        help=(
            "Text file to colorize (e.g. banner.txt). "
            "If omitted the sampled color grid over blocks is printed instead."
        ),
    )

    sampling = parser.add_argument_group("sampling")
    sampling.add_argument(
        "--grid-width",
        type=positive_int,
        default=10,
        metavar="N",
        help="Number of sampling cells across the image (default: %(default)s).",
    )
    sampling.add_argument(
        "--grid-height",
        type=positive_int,
        default=10,
        metavar="N",
        help="Number of sampling cells down the image (default: %(default)s).",
    )
    sampling.add_argument(
        "--cell-palette-size",
        type=positive_int,
        default=16,
        metavar="N",
        help=(
            "Colors each cell is quantized to before its dominant color is chosen. "
            "Lower = flatter, more posterized; "
            "higher = more faithful to subtle shading (default: %(default)s)."
        ),
    )

    output = parser.add_argument_group("output")
    output.add_argument(
        "--background",
        type=ImageColor.getrgb,
        default="#000000",
        metavar="COLOR",
        help=(
            "Color transparent pixels are composited onto, "
            "and used for empty cells (default: %(default)s)."
        ),
    )
    output.add_argument(
        "--irc-colors",
        action="store_true",
        help=(
            "Emit WeeChat '/input insert' command instead of ANSI truecolor escapes. "
            "Pasting raw IRC colors proved to be unreliable, hence the /input work-around."
        ),
    )
    output.add_argument(
        "--invert-colors",
        action="store_true",
        help="Apply sampled colors as backgrounds instead of foregrounds.",
    )

    ns = parser.parse_args()

    return Config(
        image_file        = ns.image_input,
        text_file         = ns.text_input,
        grid_width        = ns.grid_width,
        grid_height       = ns.grid_height,
        cell_palette_size = ns.cell_palette_size,
        background        = ns.background,
        do_use_irc_colors = ns.irc_colors,
        do_invert_colors  = ns.invert_colors,
    )

# -- Image/Colors
def load_image(path: Path, background: RGB) -> Image.Image:
    # Composite transparency onto a solid background so every cell has RGB data.
    rgba   = Image.open(path).convert("RGBA")
    canvas = Image.new("RGBA", rgba.size, background + (255,))
    return Image.alpha_composite(canvas, rgba).convert("RGB")

def cell_box(
    image_width: int,
    image_height: int,
    grid_width: int,
    grid_height: int,
    gx: int,
    gy: int,
) -> tuple[int, int, int, int]:
    left   = round(gx       * image_width  / grid_width)
    right  = round((gx + 1) * image_width  / grid_width)
    top    = round(gy       * image_height / grid_height)
    bottom = round((gy + 1) * image_height / grid_height)

    # Ensure the last cell reaches the image boundary even after rounding.
    if gx == grid_width  - 1: right = image_width
    if gy == grid_height - 1: bottom = image_height

    return left, top, right, bottom

def most_common_color_in_cell(
    image: Image.Image,
    gx: int,
    gy: int,
    grid_width: int,
    grid_height: int,
    cell_palette_size: int,
    background: RGB,
) -> RGB:
    box = cell_box(image.width, image.height, grid_width, grid_height, gx, gy)
    cell = image.crop(box)

    if cell.width == 0 or cell.height == 0: return background

    # Quantize the crop to a small palette and take the most common palette entry.
    # This is more stable than exact per-pixel mode for anti-aliased images.
    quantized = cell.quantize(colors=cell_palette_size, method=Image.Quantize.MEDIANCUT)
    _, color = max(quantized.convert("RGB").getcolors())
    return color

def sample_image_to_grid(
    image: Image.Image,
    grid_width: int,
    grid_height: int,
    cell_palette_size: int,
    background: RGB,
) -> Grid:
    return [
        [
            most_common_color_in_cell(
                image, gx, gy, grid_width, grid_height, cell_palette_size, background
            )
            for gx in range(grid_width)
        ]
        for gy in range(grid_height)
    ]

def pad_lines(lines: list[str]) -> list[str]:
    width = max(map(len, lines), default=0)
    return [line.ljust(width) for line in lines]

def stretch_index(position: int, output_size: int, input_size: int) -> int:
    return position * input_size // output_size

def truecolor_to_ansi(color: RGB, do_invert_colors: bool = False) -> str:
    r, g, b = color
    if do_invert_colors: return f"\033[48;2;{r};{g};{b}m"
    else:                return f"\033[38;2;{r};{g};{b}m"

def rgb_to_irc_color_code(color: RGB, do_invert_colors: bool = False) -> str:
    """Return the closest IRC color code as a foreground or background escape."""
    nearest_code = min(IRC_PALETTE, key=lambda code: math.dist(color, IRC_PALETTE[code]))
    # Literal text "\x03", expanded by WeeChat's /input insert, not a raw byte.
    prefix = "\\x03," if do_invert_colors else "\\x03"
    return f"{prefix}{nearest_code:02d}"

def format_color_escape(
    color: RGB, do_use_irc_colors: bool, do_invert_colors: bool = False
) -> str:
    if do_use_irc_colors: return rgb_to_irc_color_code(color, do_invert_colors=do_invert_colors)
    else:                 return truecolor_to_ansi(color, do_invert_colors=do_invert_colors)

def overlay_colors_over_text(
    color_samples: Grid,
    text_lines: list[str],
    do_use_irc_colors: bool = False,
    do_invert_colors: bool = False,
) -> None:
    sample_height = len(color_samples)
    sample_width  = len(color_samples[0])
    text_height   = len(text_lines)
    text_width    = len(text_lines[0])

    if do_use_irc_colors: print("/input insert ", end="")

    for ty, line in enumerate(text_lines):
        sample_y = stretch_index(ty, text_height, sample_height)
        previous_escape = None
        for tx, char in enumerate(line):
            sample_x = stretch_index(tx, text_width, sample_width)
            color = color_samples[sample_y][sample_x]
            escape = format_color_escape(
                color, do_use_irc_colors, do_invert_colors=do_invert_colors
            )
            if escape != previous_escape:
                print(escape, end="")
                previous_escape = escape
            # /input insert interprets backslash escapes, so a literal
            # backslash in the text has to be doubled.
            print(char.replace("\\", "\\\\") if do_use_irc_colors else char, end="")
        if do_use_irc_colors:
            print("\\x0f")  # IRC reset, per line
        else:
            print()

    reset = "\x0f" if do_use_irc_colors else "\033[0m"
    print(reset)

def debug_print_samples(
    color_samples: Grid,
    cell_char: str = "█",
    do_use_irc_colors: bool = False,
    do_invert_colors: bool = False,
) -> None:
    # A text overlay made of cell_char, the same size as the grid, so each
    # sampled color maps to exactly one character.
    blocks = [cell_char * len(color_samples[0])] * len(color_samples)
    overlay_colors_over_text(
        color_samples,
        blocks,
        do_use_irc_colors=do_use_irc_colors,
        do_invert_colors=do_invert_colors,
    )

# -- Core
def main() -> None:
    config = parse_args()

    if config.text_file is None:
        print(
            "warning: no --text-input given; previewing the sampled color "
            "grid instead of a text overlay",
            file=sys.stderr,
        )

    image = load_image(config.image_file, config.background)
    color_samples = sample_image_to_grid(
        image=image,
        grid_width=config.grid_width,
        grid_height=config.grid_height,
        cell_palette_size=config.cell_palette_size,
        background=config.background,
    )

    if config.text_file is None:
        debug_print_samples(
            color_samples,
            cell_char=config.cell_char,
            do_use_irc_colors=config.do_use_irc_colors,
            do_invert_colors=config.do_invert_colors,
        )
        return

    text_lines = pad_lines(slurp(config.text_file).splitlines())
    overlay_colors_over_text(
        color_samples,
        text_lines,
        do_use_irc_colors=config.do_use_irc_colors,
        do_invert_colors=config.do_invert_colors,
    )

if __name__ == "__main__": main()
