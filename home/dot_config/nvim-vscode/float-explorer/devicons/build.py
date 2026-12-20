"""Write theme.json and devicons.woff from the dumped icons and a Nerd Font."""
import json
import sys

from fontTools import subset
from fontTools.colorLib.builder import buildCOLR, buildCPAL
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

FILE = {"dark": ("\uf15b", "#6d8086"), "light": ("\uf15b", "#526064")}
FOLDER = {"dark": "#7a93a8", "light": "#5a7184"}
FOLDER_GLYPHS = {"folder": "\uf07b", "folderExpanded": "\uf07c"}
# Glyphs drawn in several colors, because their details get lost in a single one. The shapes are on a
# 100 x 100 grid, from the top left, that is fitted to the box of the original glyph.
LAYERS = {
    "\ue794": [  # CMake
        ("#3f7fd0", [(49, 0), (0, 100), (56, 53)]),
        ("#e0473e", [(49, 0), (59, 84), (100, 100)]),
        ("#4fa64f", [(0, 100), (100, 100), (31, 73)]),
        ("#a9b4bd", [(31, 73), (56, 53), (59, 84)]),
    ],
}

icons = json.load(open(sys.argv[1]))
font = TTFont(sys.argv[2])
known = font.getBestCmap()
definitions, used, missing = {}, set(), set()


def define(glyph, color):
    name = f"_{ord(glyph):x}_{color.lstrip('#').lower()}"
    definitions[name] = {"fontCharacter": f"\\{ord(glyph):x}", "fontColor": color}
    used.add(ord(glyph))
    return name


def add_layers(font):
    """Add the colors of LAYERS as COLR/CPAL tables, which keep the size and baseline of the glyph."""
    cmap, glyphs, palette, layers = font.getBestCmap(), font["glyf"], [], {}
    for glyph, shapes in LAYERS.items():
        base = cmap[ord(glyph)]
        box = glyphs[base]
        width, height = box.xMax - box.xMin, box.yMax - box.yMin
        layers[base] = []
        for i, (color, points) in enumerate(shapes):
            pen = TTGlyphPen(None)
            for j, (x, y) in enumerate(points):
                point = (round(box.xMin + x * width / 100), round(box.yMax - y * height / 100))
                (pen.lineTo if j else pen.moveTo)(point)
            pen.closePath()
            name = f"{base}.color{i}"
            glyphs[name] = pen.glyph()
            glyphs[name].recalcBounds(glyphs)
            font["hmtx"][name] = (font["hmtx"][base][0], glyphs[name].xMin)
            layers[base].append((name, len(palette)))
            palette.append(tuple(int(color[k : k + 2], 16) / 255 for k in (1, 3, 5)) + (1.0,))
    font["COLR"] = buildCOLR(layers, version=0, glyphMap=font.getReverseGlyphMap(rebuild=True))
    font["CPAL"] = buildCPAL([palette])


def associations(kind):
    part = {"file": define(*FILE[kind])}
    for key, glyph in FOLDER_GLYPHS.items():
        part[key] = define(glyph, FOLDER[kind])
    part["rootFolder"], part["rootFolderExpanded"] = part["folder"], part["folderExpanded"]
    for key, source in (("fileNames", "names"), ("fileExtensions", "extensions")):
        part[key] = {}
        for name, icon in sorted(icons[kind][source].items()):
            if len(icon["icon"]) != 1 or ord(icon["icon"]) not in known:
                missing.add(name)
                continue
            part[key][name.lower()] = define(icon["icon"], icon["color"])
    return part


dark, light = associations("dark"), associations("light")
theme = {
    "fonts": [{"id": "devicons", "src": [{"path": "./devicons.woff", "format": "woff"}], "weight": "normal", "style": "normal", "size": "110%"}],
    "hidesExplorerArrows": True,
    "iconDefinitions": definitions,
    **dark,
    "light": light,
}
json.dump(theme, open("theme.json", "w"), indent=1)

options = subset.Options(flavor="woff", layout_features=[], name_IDs=[], notdef_outline=True, hinting=False)
subsetter = subset.Subsetter(options)
subsetter.populate(unicodes=used)
subsetter.subset(font)
add_layers(font)
font.flavor = "woff"
font.save("devicons.woff")
print(f"{len(definitions)} icons, {len(used)} glyphs, not in this font: {sorted(missing) or 'none'}")
