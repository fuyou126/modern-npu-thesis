"""Plot per-port inter-server payloads from verified rank logs."""
import csv
from pathlib import Path
import sys
import xml.etree.ElementTree as ET


def draw(folder):
    with (folder / "ports.csv").open() as f:
        rows = list(csv.DictReader(f))

    def counts(algo, label):
        data = {int(r["sent_B"]): int(r["ports"]) for r in rows
                if (r["algo"], r["label"]) == (algo, label)}
        assert sum(data.values()) == 1024
        return data

    series = [(f"AHC（{k}）", counts("ahc", k)) for k in "ABCD"]
    trees = [counts("tree", k) for k in "ABCD"]
    if not all(row == trees[0] for row in trees):
        raise ValueError("Tree distributions differ. Plot the four cases separately.")
    series.append(("分层多树（A～D）", trees[0]))
    amounts = sorted({v for _, hist in series for v in hist}, reverse=True)
    palette = ["#27486A", "#7EA8C5", "#C0D7E3", "#EDF1F4"]
    colors = dict(zip(amounts, palette, strict=True))
    svg = ET.Element("svg", xmlns="http://www.w3.org/2000/svg", width="1000",
                     height="400", viewBox="0 0 1000 400")
    ET.SubElement(svg, "title").text = "各拓扑下一次 AllReduce 的跨机有效发送量分布"
    ET.SubElement(svg, "rect", width="100%", height="100%", fill="white")
    g = ET.SubElement(svg, "g", {"font-family": "Microsoft YaHei, SimHei, Noto Sans CJK SC, sans-serif",
                                 "font-size": "22", "fill": "#182937"})

    def element(tag, **attrs):
        return ET.SubElement(g, tag, {k.replace("_", "-"): str(v) for k, v in attrs.items()})

    def label(x, y, text, anchor="middle", **attrs):
        element("text", x=x, y=y, text_anchor=anchor, **attrs).text = str(text)

    label(260, 34, "单端口发送量（MiB）", "end")
    for i, amount in enumerate(amounts):
        x = 290 + i * 163
        element("rect", x=x, y=15, width=35, height=21, fill=colors[amount],
                stroke="#516777", stroke_width=0.8)
        label(x + 46, 34, f"{amount / 2**20:.3f}", "start")

    left, width = 216, 752
    for i, (title, hist) in enumerate(series):
        y = 60 + i * 52
        label(left - 14, y + 26, title, "end")
        x = left
        for amount in amounts:
            if amount not in hist:
                continue
            count = hist[amount]
            w = width * count / 1024
            element("rect", x=x, y=y, width=w, height=37, fill=colors[amount],
                    stroke="white", stroke_width=1.6)
            label(x + w / 2, y + 26, count,
                  fill="white" if amount == amounts[0] else "#102433")
            x += w
        element("rect", x=left, y=y, width=width, height=37, fill="none",
                stroke="#516777", stroke_width=0.8)
    element("path", d=f"M{left} 322h{width}", stroke="#475665", stroke_width=1.2)
    for tick in range(0, 1025, 128):
        x = left + width * tick / 1024
        element("path", d=f"M{x} 322v6", stroke="#475665", stroke_width=1.2)
        label(x, 351, tick)
    label(left + width / 2, 388, "端口数（个）")
    ET.indent(svg)
    ET.ElementTree(svg).write(folder / "ch5-tree-ports.svg", encoding="utf-8")


if __name__ == "__main__":
    draw(Path(sys.argv[1]))
