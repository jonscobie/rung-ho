"""A 5x7 upper-case pixel font, written as a BMFont file that Godot can import."""

from pathlib import Path

from PIL import Image

WIDTH, HEIGHT, COLUMNS = 5, 7, 16

# Seven rows per glyph, top to bottom; five bits per row, leftmost pixel highest.
GLYPHS = {
    " ": "00 00 00 00 00 00 00",
    "!": "04 04 04 04 04 00 04",
    '"': "0A 0A 0A 00 00 00 00",
    "#": "0A 0A 1F 0A 1F 0A 0A",
    "$": "04 0F 14 0E 05 1E 04",
    "%": "18 19 02 04 08 13 03",
    "&": "0C 12 14 08 15 12 0D",
    "'": "04 04 08 00 00 00 00",
    "(": "02 04 08 08 08 04 02",
    ")": "08 04 02 02 02 04 08",
    "*": "00 04 15 0E 15 04 00",
    "+": "00 04 04 1F 04 04 00",
    ",": "00 00 00 00 0C 04 08",
    "-": "00 00 00 1F 00 00 00",
    ".": "00 00 00 00 00 0C 0C",
    "/": "00 01 02 04 08 10 00",
    "0": "0E 11 13 15 19 11 0E",
    "1": "04 0C 04 04 04 04 0E",
    "2": "0E 11 01 02 04 08 1F",
    "3": "1F 02 04 02 01 11 0E",
    "4": "02 06 0A 12 1F 02 02",
    "5": "1F 10 1E 01 01 11 0E",
    "6": "06 08 10 1E 11 11 0E",
    "7": "1F 01 02 04 08 08 08",
    "8": "0E 11 11 0E 11 11 0E",
    "9": "0E 11 11 0F 01 02 0C",
    ":": "00 0C 0C 00 0C 0C 00",
    ";": "00 0C 0C 00 0C 04 08",
    "<": "02 04 08 10 08 04 02",
    "=": "00 00 1F 00 1F 00 00",
    ">": "08 04 02 01 02 04 08",
    "?": "0E 11 01 02 04 00 04",
    "@": "0E 11 01 0D 15 15 0E",
    "A": "0E 11 11 11 1F 11 11",
    "B": "1E 11 11 1E 11 11 1E",
    "C": "0E 11 10 10 10 11 0E",
    "D": "1C 12 11 11 11 12 1C",
    "E": "1F 10 10 1E 10 10 1F",
    "F": "1F 10 10 1E 10 10 10",
    "G": "0E 11 10 17 11 11 0F",
    "H": "11 11 11 1F 11 11 11",
    "I": "0E 04 04 04 04 04 0E",
    "J": "07 02 02 02 02 12 0C",
    "K": "11 12 14 18 14 12 11",
    "L": "10 10 10 10 10 10 1F",
    "M": "11 1B 15 15 11 11 11",
    "N": "11 11 19 15 13 11 11",
    "O": "0E 11 11 11 11 11 0E",
    "P": "1E 11 11 1E 10 10 10",
    "Q": "0E 11 11 11 15 12 0D",
    "R": "1E 11 11 1E 14 12 11",
    "S": "0F 10 10 0E 01 01 1E",
    "T": "1F 04 04 04 04 04 04",
    "U": "11 11 11 11 11 11 0E",
    "V": "11 11 11 11 11 0A 04",
    "W": "11 11 11 15 15 15 0A",
    "X": "11 11 0A 04 0A 11 11",
    "Y": "11 11 11 0A 04 04 04",
    "Z": "1F 01 02 04 08 10 1F",
    "[": "0E 08 08 08 08 08 0E",
    "\\": "00 10 08 04 02 01 00",
    "]": "0E 02 02 02 02 02 0E",
    "^": "04 0A 11 00 00 00 00",
    "_": "00 00 00 00 00 00 1F",
}


def pixels(character: str) -> list[tuple[int, int]]:
    """Coordinates of the lit pixels in a glyph."""
    return [
        (column, row)
        for row, bits in enumerate(int(value, 16) for value in GLYPHS[character].split())
        for column in range(WIDTH)
        if bits >> (WIDTH - 1 - column) & 1
    ]


def save(directory: Path) -> None:
    rows = -(-len(GLYPHS) // COLUMNS)
    size = (COLUMNS * (WIDTH + 1), rows * (HEIGHT + 1))
    sheet = Image.new("RGBA", size, (255, 255, 255, 0))
    characters = []
    for index, character in enumerate(GLYPHS):
        x = index % COLUMNS * (WIDTH + 1)
        y = index // COLUMNS * (HEIGHT + 1)
        for column, row in pixels(character):
            sheet.putpixel((x + column, y + row), (255, 255, 255, 255))
        for code in {ord(character), ord(character.lower())}:
            characters.append((code, x, y))
    sheet.save(directory / "font.png", optimize=True)

    lines = [
        'info face="GirderPixel" size=8 bold=0 italic=0 charset="" unicode=1 stretchH=100 '
        "smooth=0 aa=1 padding=0,0,0,0 spacing=0,0 outline=0",
        f"common lineHeight=10 base=8 scaleW={size[0]} scaleH={size[1]} pages=1 packed=0 "
        "alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4",
        'page id=0 file="font.png"',
        f"chars count={len(characters)}",
    ]
    for code, x, y in sorted(characters):
        lines.append(
            f"char id={code} x={x} y={y} width={WIDTH} height={HEIGHT} "
            f"xoffset=0 yoffset=1 xadvance={WIDTH + 1} page=0 chnl=15"
        )
    (directory / "font.fnt").write_text("\n".join(lines) + "\n")
