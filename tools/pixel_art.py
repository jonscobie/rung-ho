"""Original pixel art, drawn from character grids and simple shapes."""

import math
import re
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageDraw

import pixel_font

PALETTE = {
    ".": (0, 0, 0, 0),
    "k": (20, 20, 43, 255),
    "w": (244, 244, 240, 255),
    "s": (242, 184, 136, 255),
    "h": (138, 75, 42, 255),
    "y": (255, 210, 63, 255),
    "o": (240, 138, 36, 255),
    "O": (190, 92, 20, 255),
    "r": (216, 58, 58, 255),
    "R": (140, 32, 48, 255),
    "t": (31, 158, 143, 255),
    "T": (20, 105, 95, 255),
    "b": (90, 170, 255, 255),
    "g": (154, 165, 184, 255),
    "G": (91, 101, 128, 255),
    "v": (150, 92, 214, 255),
    "n": (184, 112, 52, 255),
    "N": (112, 62, 30, 255),
}


@dataclass
class Strip:
    """Equal-sized animation frames, stored side by side."""

    frames: list[Image.Image]
    fps: float = 8.0

    def save(self, path: Path) -> None:
        width, height = self.frames[0].size
        sheet = Image.new("RGBA", (width * len(self.frames), height))
        for index, frame in enumerate(self.frames):
            sheet.paste(frame, (index * width, 0))
        sheet.save(path, optimize=True)


def grid(rows: list[str]) -> Image.Image:
    width = len(rows[0])
    assert all(len(row) == width for row in rows), f"Ragged grid: {rows}"
    image = Image.new("RGBA", (width, len(rows)))
    image.putdata([PALETTE[cell] for row in rows for cell in row])
    return image


HEAD = [
    "................",
    ".....yyyyy......",
    "....yywyyyy.....",
    "....yyyyyyyyy...",
    "....hhskssk.....",
    "....hhssssss....",
    ".....ssssss.....",
]
HEAD_BACK = [
    "................",
    ".....yyyyyy.....",
    "....yyyyyyyy....",
    "....yyyyyyyy....",
    "....hhhhhhhh....",
    "....hhhhhhhh....",
    ".....hhhhhh.....",
]
TORSO = [
    "....wtwwtw......",
    "...wwttttww.....",
    "...ssttttss.....",
    "....tttttt......",
]
TORSO_SWING = [
    "....wtwwtww.....",
    "...wwttttwwss...",
    "....sttttt......",
    "....tttttt......",
]
TORSO_HAMMER_UP = [
    "...wwtwwtww.....",
    "....wttttw......",
    "....tttttt......",
    "....tttttt......",
]
LEGS_IDLE = [
    "....tttttt......",
    "....tt..tt......",
    "....tt..tt......",
    "....TT..TT......",
    "....NNN.NNN.....",
]
LEGS_STRIDE = [
    "....tttttt......",
    "...ttt.ttt......",
    "..ttt...ttt.....",
    "..TT.....TT.....",
    ".NNN.....NNN....",
]
LEGS_PASS = [
    "....tttttt......",
    ".....tttt.......",
    ".....tttt.......",
    "....TTTT........",
    "....NNNNN.......",
]
LEGS_JUMP = [
    "...ttttttt......",
    "..ttt..tttt.....",
    "..TT.....TTN....",
    ".NN.......NN....",
    "................",
]
CLIMB_BODY = [
    "..s.tttttt......",
    "..wwttttttww....",
    "....ttttttsw....",
    "....tttttt.s....",
    "....tttttt......",
    "....tt..tt......",
    "....TT..tt......",
    "....NN..TT......",
    "........NN......",
]
DIE = [
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "................",
    "...........yy...",
    "..N.......yyyy..",
    "NNTtttttwhhsyy..",
    "NNTtttttwhksyy..",
    "..Ttttttwsssyy..",
    "NNTtttsswsss.y..",
]
ADA_HEAD = [
    ".....vvvvvv.....",
    "....vvvvvvvv....",
    "....vbbkkbbv....",
    "....vssssssv....",
    "....vskssksv....",
    "....vssssssv....",
    "....vvsrrsvv....",
]
ADA_ARMS_DOWN = [
    ".....vssssv.....",
    "....wwwttwww....",
    "...wwwwttwwww...",
    "...ww.wttw.ww...",
    "...ss.wttw.ss...",
]
ADA_ARMS_UP = [
    ".ss..vssssv..ss.",
    ".wwwwwwttwwwwww.",
    "..wwwwwttwwwww..",
    "......wttw......",
    "......wttw......",
]
ADA_LEGS = [
    ".....wwwwww.....",
    ".....wwwwww.....",
    ".....wwwwww.....",
    "......GG.GG.....",
    "......NN.NN.....",
]
HEART = [
    ".rr...rr.",
    "rwrr.rrrr",
    "rrrrrrrrr",
    "rrrrrrrrr",
    ".rrrrrrr.",
    "..rrrrr..",
    "...rrr...",
    "....r....",
]
STAR = [
    "....y....",
    "....y....",
    "...yyy...",
    "yyyywyyyy",
    ".yyyyyyy.",
    "..yyyyy..",
    "..yyyyy..",
    ".yyy.yyy.",
    ".o.....o.",
]
HAMMER = [
    "................",
    "................",
    "....gggggggg....",
    "...gwwggggggG...",
    "...ggggggggGG...",
    "...gggggggGGG...",
    "....GGGGGGGG....",
    ".......nN.......",
    ".......nN.......",
    ".......nN.......",
    ".......nN.......",
    ".......nN.......",
    ".......nN.......",
    ".......rR.......",
    ".......rR.......",
    "................",
]
LUNCHBOX = [
    "............",
    "....GGGG....",
    "...G....G...",
    ".rrrrrrrrrr.",
    ".rwrrrrrrrR.",
    ".rrrrrrrrrR.",
    ".yyyyggyyyy.",
    ".rrrrggrrrR.",
    ".rrrrrrrrrR.",
    ".rrrrrrrrrR.",
    ".RRRRRRRRRR.",
    "............",
]
FLAME = [
    "................",
    ".......r........",
    "......rr...r....",
    "...r..rrr.......",
    "...rr.rorr......",
    "....rrroorr.....",
    "...rrooooorr....",
    "..rrooyyoorr....",
    "..rooyyyyoorr...",
    "..rooykykyorr...",
    "..rooykykyoor...",
    "..rooyyyyyoor...",
    "..rrooywyoorr...",
    "...rrooooorr....",
    "....rrrrrrr.....",
    "................",
]
GIRDER = [
    "rrrrrrrr",
    "rrrrrrrr",
    "R..RR..R",
    "RRR..RRR",
    "rrrrrrrr",
    "RRRRRRRR",
]
BELT = [
    "gggggggg",
    "kkGGkkkk",
    "kkkGGkkk",
    "kkGGkkkk",
    "gggggggg",
    "GGGGGGGG",
]
CRUMBLING = [
    "nnnnnNnnnNnnnnnn",
    "nNnnnNnnNnnnnNnn",
    "nnNnNnnnNnnnNnnn",
    "NnnNnnnn.NnNnnNn",
    ".NNn.NnN..NN.nN.",
    "..N...N....N..N.",
]
ICON_SELECT = [
    "w.......",
    "ww......",
    "www.....",
    "wwww....",
    "wwwww...",
    "www.....",
    "w.ww....",
    "...w....",
]
ICON_ERASE = [
    "r......r",
    ".r....r.",
    "..r..r..",
    "...rr...",
    "...rr...",
    "..r..r..",
    ".r....r.",
    "r......r",
]
LIFT = [
    "y" * 32,
    "yyoo" * 8,
    "ooyy" * 8,
    "O" * 32,
    "GGG" + "." * 26 + "GGG",
    ".G" + "." * 28 + "G.",
]
LADDER = [
    "b........b",
    "b........b",
    "bbbbbbbbbb",
    "b........b",
]


def mirrored(image: Image.Image) -> Image.Image:
    return image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


@dataclass(frozen=True)
class BarrelLook:
    """Palette keys for one type of barrel."""

    fill: str
    rim: str
    hoop: str
    mark: str


WOOD = BarrelLook("n", "N", "g", "y")
BOUNCY = BarrelLook("t", "T", "y", "w")
BURNING = BarrelLook("r", "R", "o", "y")
STEEL = BarrelLook("g", "G", "w", "b")


def barrel_side(angle: float, look: BarrelLook, dented: bool = False) -> Image.Image:
    """A barrel seen end-on, with a plank mark that shows it rolling."""
    image = Image.new("RGBA", (12, 12))
    draw = ImageDraw.Draw(image)
    draw.ellipse((0, 0, 11, 11), fill=PALETTE[look.fill], outline=PALETTE[look.rim])
    dx, dy = 3.2 * math.cos(angle), 3.2 * math.sin(angle)
    draw.line((5.5 - dx, 5.5 - dy, 5.5 + dx, 5.5 + dy), fill=PALETTE[look.rim], width=2)
    draw.point((round(5.5 + dy), round(5.5 - dx)), fill=PALETTE[look.mark])
    if dented:
        x, y = 5.5 + 5.0 * math.cos(angle + 0.8), 5.5 + 5.0 * math.sin(angle + 0.8)
        draw.ellipse((x - 2, y - 2, x + 2, y + 2), fill=PALETTE["k"])
    return image


def barrel_front(offset: int, look: BarrelLook, dented: bool = False) -> Image.Image:
    """A barrel seen from the side, as it slides down a ladder."""
    image = Image.new("RGBA", (12, 12))
    draw = ImageDraw.Draw(image)
    box = (0, 1, 11, 10)
    draw.rounded_rectangle(box, 2, fill=PALETTE[look.fill], outline=PALETTE[look.rim])
    draw.line((2, 1, 2, 10), fill=PALETTE[look.hoop])
    draw.line((9, 1, 9, 10), fill=PALETTE[look.hoop])
    for y in (3 + offset, 7 + offset):
        draw.line((3, y, 8, y), fill=PALETTE[look.rim])
    if dented:
        draw.ellipse((4, 0, 8, 3), fill=PALETTE["k"])
    return image


def barrel_strips(name: str, look: BarrelLook, dented: bool = False) -> dict[str, Strip]:
    rolling = [barrel_side(i * math.pi / 4, look, dented) for i in range(8)]
    return {
        f"{name}_roll": Strip(rolling, 16),
        f"{name}_drop": Strip([barrel_front(offset, look, dented) for offset in (0, 1)], 8),
    }


def switch(is_lit: bool) -> Image.Image:
    """The off switch on the boss, shown once Ada has opened its cover."""
    image = Image.new("RGBA", (14, 12))
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, 13, 11), fill=PALETTE["w"], outline=PALETTE["k"])
    fill = PALETTE["y" if is_lit else "r"]
    draw.ellipse((3, 2, 10, 9), fill=fill, outline=PALETTE["R"])
    return image


def boss(arm: str, blink: bool = False, is_off: bool = False) -> Image.Image:
    """Old Clanker: a bad-tempered walking boiler."""
    image = Image.new("RGBA", (48, 40))
    draw = ImageDraw.Draw(image)
    steel, dark, ink = PALETTE["g"], PALETTE["G"], PALETTE["k"]
    draw.rectangle((21, 0, 26, 8), fill=dark)  # chimney
    draw.rectangle((19, 0, 28, 2), fill=steel)
    draw.rounded_rectangle((10, 6, 37, 33), 7, fill=PALETTE["O"], outline=ink)
    draw.rounded_rectangle((12, 8, 31, 31), 6, fill=PALETTE["o"])
    draw.rectangle((11, 19, 36, 20), fill=PALETTE["O"])  # seam
    for x in range(13, 36, 5):
        draw.point((x, 21), fill=PALETTE["y"])
    for x in (16, 26):  # eyes under heavy brows
        draw.rectangle((x, 11, x + 6, 16), fill=ink if blink or is_off else PALETTE["w"])
        draw.rectangle((x + 2, 13, x + 4, 16), fill=ink)
    draw.line((14, 9, 22, 12), fill=ink, width=2)
    draw.line((34, 9, 26, 12), fill=ink, width=2)
    draw.rectangle((16, 24, 32, 29), fill=ink)  # furnace grille
    for x in range(17, 32, 3):
        draw.rectangle((x, 25, x + 1, 28), fill=dark if is_off else PALETTE["y"])
    for x in (13, 28):  # legs
        draw.rectangle((x, 33, x + 6, 37), fill=dark)
        draw.rectangle((x - 2, 37, x + 8, 39), fill=steel)
    left, right = {
        "rest": ((4, 30), (43, 30)),
        "up": ((4, 6), (43, 6)),
        "throw": ((4, 30), (43, 34)),
    }[arm]
    for shoulder, hand in (((10, 18), left), ((37, 18), right)):
        draw.line((*shoulder, *hand), fill=dark, width=4)
        x, y = hand
        draw.ellipse((x - 4, y - 4, x + 4, y + 4), fill=steel, outline=ink)
    return image


def carrying(image: Image.Image) -> Image.Image:
    """The player with an unused hammer slung over the shoulder, on a wider frame."""
    result = Image.new("RGBA", (24, 16))
    result.alpha_composite(image, (4, 0))
    draw = ImageDraw.Draw(result)
    draw.line((6, 7, 14, 11), fill=PALETTE["n"])
    draw.line((6, 8, 13, 11), fill=PALETTE["N"])
    draw.rectangle((3, 3, 6, 9), fill=PALETTE["g"], outline=PALETTE["G"])
    draw.line((4, 4, 4, 7), fill=PALETTE["w"])
    draw.point((14, 11), fill=PALETTE["s"])
    return result


def carrying_on_back(image: Image.Image) -> Image.Image:
    """The same hammer seen from behind, while climbing."""
    result = Image.new("RGBA", (24, 16))
    result.alpha_composite(image, (4, 0))
    draw = ImageDraw.Draw(result)
    draw.line((11, 9, 11, 14), fill=PALETTE["N"], width=2)
    draw.rectangle((7, 6, 15, 9), fill=PALETTE["g"], outline=PALETTE["G"])
    return result


def help_bubble() -> Image.Image:
    text = "HELP!"
    width = len(text) * 6 + 5
    image = Image.new("RGBA", (width, 15))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle((0, 0, width - 1, 10), 2, fill=PALETTE["w"])
    draw.polygon(((width // 2 - 2, 11), (width // 2 + 2, 11), (width // 2, 14)), fill=PALETTE["w"])
    for index, character in enumerate(text):
        for x, y in pixel_font.pixels(character):
            image.putpixel((3 + index * 6 + x, 2 + y), PALETTE["R"])
    return image


def ladder_icon(kind: str) -> Image.Image:
    """A short ladder for the editor's toolbar."""
    color = PALETTE["y" if kind == "moving" else "b"]
    image = Image.new("RGBA", (12, 12))
    draw = ImageDraw.Draw(image)
    draw.line((2, 0, 2, 11), fill=color)
    draw.line((9, 0, 9, 11), fill=color)
    for y in (1, 4, 7, 10):
        draw.line((2, y, 9, y), fill=color)
    if kind == "broken":
        draw.rectangle((0, 4, 11, 7), fill=(0, 0, 0, 0))
    elif kind == "moving":
        draw.rectangle((0, 0, 11, 4), fill=(0, 0, 0, 0))
        draw.polygon(((3, 3), (8, 3), (5, 0)), fill=PALETTE["w"])
    return image


def poof(radius: int) -> Image.Image:
    image = Image.new("RGBA", (16, 16))
    draw = ImageDraw.Draw(image)
    for step in range(8):
        angle = step * math.pi / 4
        x, y = 7.5 + radius * math.cos(angle), 7.5 + radius * math.sin(angle)
        draw.ellipse((x - 1, y - 1, x + 1, y + 1), fill=PALETTE["y" if step % 2 else "w"])
    return image


def build_strips() -> dict[str, Strip]:
    stand = grid(HEAD + TORSO + LEGS_IDLE)
    stride = grid(HEAD + TORSO + LEGS_STRIDE)
    passing = grid(HEAD + TORSO_SWING + LEGS_PASS)
    climb = grid(HEAD_BACK + CLIMB_BODY)
    jump = grid(HEAD + TORSO_SWING + LEGS_JUMP)
    ada = grid(ADA_HEAD + ADA_ARMS_DOWN + ADA_LEGS)
    ada_waving = grid(ADA_HEAD + ADA_ARMS_UP + ADA_LEGS)
    bubble = help_bubble()
    no_bubble = Image.new("RGBA", bubble.size)
    hammer = grid(HAMMER)
    flame = grid(FLAME)
    return {
        "player_idle": Strip([stand]),
        "player_walk": Strip([stride, passing, stand, passing], 12),
        "player_jump": Strip([jump]),
        "player_climb": Strip([climb, mirrored(climb)], 6),
        "player_hammer_up": Strip(
            [grid(HEAD + TORSO_HAMMER_UP + LEGS_IDLE), grid(HEAD + TORSO_HAMMER_UP + LEGS_STRIDE)]
        ),
        "player_hammer_down": Strip(
            [grid(HEAD + TORSO_SWING + LEGS_IDLE), grid(HEAD + TORSO_SWING + LEGS_STRIDE)]
        ),
        "player_die": Strip([grid(DIE)]),
        "player_carry_idle": Strip([carrying(stand)]),
        "player_carry_walk": Strip([carrying(f) for f in (stride, passing, stand, passing)], 12),
        "player_carry_jump": Strip([carrying(jump)]),
        "player_carry_climb": Strip(
            [carrying_on_back(climb), carrying_on_back(mirrored(climb))], 6
        ),
        "goal": Strip([ada, ada, ada_waving, ada, ada_waving, ada], 4),
        "help": Strip([no_bubble, bubble, bubble], 1),
        "heart": Strip([grid(HEART)]),
        "star": Strip([grid(STAR)]),
        "star_empty": Strip([grid([re.sub("[^.]", "G", row) for row in STAR])]),
        "boss_idle": Strip([boss("rest")] * 5 + [boss("rest", blink=True)], 5),
        "boss_lift": Strip([boss("up")]),
        "boss_throw": Strip([boss("throw")]),
        "boss_off": Strip([boss("rest", is_off=True)]),
        "switch": Strip([switch(True), switch(False)], 6),
        **barrel_strips("barrel", WOOD),
        **barrel_strips("bouncy", BOUNCY),
        **barrel_strips("burning", BURNING),
        **barrel_strips("steel", STEEL),
        **barrel_strips("dented", STEEL, dented=True),
        "fireball": Strip([flame, mirrored(flame)], 6),
        "hammer": Strip([hammer]),
        "hammer_swing": Strip([hammer.rotate(-90)]),
        "pickup": Strip([grid(LUNCHBOX)]),
        "poof": Strip([poof(2), poof(4), poof(6)], 12),
        "girder": Strip([grid(GIRDER)]),
        "lift": Strip([grid(LIFT)]),
        "belt": Strip([grid(BELT)]),
        "belt_left": Strip([mirrored(grid(BELT))]),
        "crumbling": Strip([grid(CRUMBLING)]),
        "icon_select": Strip([grid(ICON_SELECT)]),
        "icon_erase": Strip([grid(ICON_ERASE)]),
        "icon_ladder": Strip([ladder_icon("whole")]),
        "icon_broken": Strip([ladder_icon("broken")]),
        "icon_moving": Strip([ladder_icon("moving")]),
        "ladder": Strip([grid(LADDER)]),
        "ladder_moving": Strip([grid([row.replace("b", "y") for row in LADDER])]),
    }


def build_icon(strips: dict[str, Strip]) -> Image.Image:
    icon = Image.new("RGBA", (32, 32), PALETTE["k"])
    icon.paste(strips["girder"].frames[0].resize((32, 6)), (0, 26))
    for source, position in ((strips["player_jump"], (2, 2)), (strips["barrel_roll"], (18, 14))):
        frame = source.frames[0]
        icon.paste(frame, position, frame)
    return icon.resize((256, 256), Image.Resampling.NEAREST)


def save_windows_icon(source: Path, target: Path) -> None:
    sizes = [16, 24, 32, 48, 64, 128, 256]
    with Image.open(source) as icon:
        frames = [icon.resize((size, size), Image.Resampling.BOX) for size in sizes]
    frames[-1].save(target, sizes=[(s, s) for s in sizes], append_images=frames[:-1])
