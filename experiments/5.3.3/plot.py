"""Draw the two 3 MiB scale sweeps on the same logarithmic axes."""
import csv
import math
from pathlib import Path
import sys
from xml.etree import ElementTree as ET


def draw(rows, path):
    rows = sorted(rows, key=lambda r: int(r["cards"]))
    assert [int(r["cards"]) for r in rows] == [32, 64, 128, 256, 512, 1024]
    svg = ET.Element("svg", xmlns="http://www.w3.org/2000/svg", width="990",
                     height="552", viewBox="0 0 990 552")
    ET.SubElement(svg, "title").text = "单卡输入 3 MiB 时的 AllReduce 完成时间"
    ET.SubElement(svg, "rect", width="100%", height="100%", fill="white")
    g = ET.SubElement(svg, "g", {"font-family": "Microsoft YaHei, SimHei, Noto Sans CJK SC, sans-serif",
                                 "font-size": "20", "fill": "#213342"})

    def add(kind, **attr):
        return ET.SubElement(g, kind, {k.replace("_", "-"): str(v) for k, v in attr.items()})

    def label(x, y, text, anchor="middle", **attr):
        add("text", x=x, y=y, text_anchor=anchor, **attr).text = str(text)

    def marker(x, y, color, kind):
        if kind == "tree":
            add("circle", cx=x, cy=y, r=6.6, fill=color, stroke="white", stroke_width=1.4)
        else:
            shape = "M-5,-5h10v10h-10Z" if kind == "ring" else "M0,-7L6.5,5H-6.5Z"
            add("path", d=shape, transform=f"translate({x},{y})", fill="white",
                stroke=color, stroke_width=2.8)

    def y(v):
        assert 0.5 <= v <= 128
        return round(461 - 48*(math.log2(v)+1), 2)

    for tick in (0.5, 1, 2, 4, 8, 16, 32, 64, 128):
        add("path", d=f"M110,{y(tick)}H834", stroke="#D5DEE3", stroke_width=1)
        label(96, y(tick)+7, tick, "end")
    add("path", d="M110,77V461H834", fill="none", stroke="#415363", stroke_width=1.6)
    label(0, 0, "完成时间（ms，对数刻度）", transform="translate(32,269) rotate(-90)")
    label(472, 535, "通信域规模（卡）")
    xs = [134 + 138*i for i in range(len(rows))]
    for x, row in zip(xs, rows):
        add("path", d=f"M{x},461v6", stroke="#415363", stroke_width=1.6)
        label(x, 491, row["cards"])
    ends = []
    for a, name, x, color, stroke in [
        ("ring", "Ring", 242, "#315E9E", {}),
        ("ahc", "AHC", 425, "#B34B21", {"stroke_dasharray":"10 5"}),
        ("tree", "分层多树", 603, "#006E5B", {"stroke_dasharray":"3 4"}),
    ]:
        add("path", d=f"M{x},32h58", stroke=color, stroke_width=3, **stroke)
        marker(x+29, 32, color, a)
        label(x+70, 39, name, "start")
        values = [float(row[a+"_ms"]) for row in rows]
        points = [(x,y(v)) for x,v in zip(xs, values)]
        add("polyline", points=" ".join(f"{x},{yy}" for x,yy in points), fill="none",
            stroke=color, stroke_width=3.2, **stroke)
        for x, yy in points:
            marker(x, yy, color, a)
        ends.append((points[-1][1], values[-1], color))
    last = 42
    for yy, value, color in sorted(ends):
        here = max(yy, last+29)
        add("path", d=f"M834,{yy}L853,{here}", stroke=color, stroke_width=1.5)
        label(861, here+7, f"{value:.3f}", "start", fill=color, font_weight="bold")
        last = here
    ET.indent(svg)
    ET.ElementTree(svg).write(path, encoding="utf-8", xml_declaration=False)


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    with (folder/"results.csv").open() as f:
        rows = list(csv.DictReader(f))
    for pattern in ("span","pair"):
        draw([r for r in rows if r["mib"] == "3" and r["pattern"] == pattern],
             folder/f"scale-{pattern}.svg")
