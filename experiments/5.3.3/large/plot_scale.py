"""Linear time axis and equal horizontal spacing for successive doublings."""
import csv
import math
import sys
from pathlib import Path
import xml.etree.ElementTree as ET

STYLES = [("ring","Ring","#305BA3",{}),
          ("ahc","AHC","#AE4925",{"stroke_dasharray":"10 5"}),
          ("tree","分层多树","#007362",{"stroke_dasharray":"3 4"})]


def draw(folder):
    with (folder/"results.csv").open() as f:
        rows = [r for r in csv.DictReader(f) if r["pattern"]=="mixed"]
    assert [int(r["cards"]) for r in rows] == [32,64,128,256,512,1024]
    assert len({r["mib"] for r in rows}) == 1
    svg = ET.Element("svg",xmlns="http://www.w3.org/2000/svg",width="980",
                     height="539",viewBox="0 0 980 539")
    ET.SubElement(svg,"title").text = f'单卡输入 {rows[0]["mib"]} MiB 时的 AllReduce 完成时间'
    ET.SubElement(svg,"rect",width="100%",height="100%",fill="white")
    g = ET.SubElement(svg,"g",{"font-family":"Microsoft YaHei, SimHei, Noto Sans CJK SC, sans-serif",
                               "font-size":"20","fill":"#213342"})

    def elem(kind,**attrs):
        return ET.SubElement(g,kind,{k.replace("_","-"):str(v) for k,v in attrs.items()})

    def label(x,y,value,anchor="middle",**style):
        elem("text",x=x,y=y,text_anchor=anchor,**style).text = str(value)

    def marker(x,y,name,c):
        if name == "tree":
            elem("circle",cx=x,cy=y,r=6.5,fill=c,stroke="white",stroke_width=1.4)
        elif name == "ring":
            elem("rect",x=x-6,y=y-6,width=12,height=12,fill="white",stroke=c,stroke_width=2.8)
        else:
            elem("path",d="M0,-6 L5.5,4.5 H-5.5Z",transform=f"translate({x},{y})",
                 stroke=c,fill=c,stroke_width=1.0)

    top = 5*math.ceil(max(float(r[a+"_ms"]) for r in rows for a,*_ in STYLES)/5)
    def pos(t):
        return round(452-378*t/top,2)

    xs = [111+141*i for i in range(len(rows))]
    for tick in range(0,top+1,5):
        y = pos(tick)
        elem("path",d=f"M87,{y}H828",stroke="#D7DFE6",stroke_width=1.1)
        label(74,y+7,tick,"end")
    elem("path",d="M87,74V452H828",fill="none",stroke="#475665",stroke_width=1.5)
    label(0,0,"算子完成时间（ms）",transform="translate(25,263) rotate(-90)")
    label(457,521,"通信域规模（卡）")
    for x,r in zip(xs,rows):
        elem("path",d=f"M{x},452v6",stroke="#475665",stroke_width=1.5)
        label(x,483,r["cards"])
    markers, ends = [], []
    for lx,(algo,title,color,line) in zip((205,401,590),STYLES):
        elem("path",d=f"M{lx},32h56",stroke=color,stroke_width=3,**line)
        marker(lx+28,32,algo,color)
        label(lx+68,39,title,"start")
        values = [float(r[algo+"_ms"]) for r in rows]
        ys = list(map(pos,values))
        pts = " ".join(f"{x},{y}" for x,y in zip(xs,ys))
        elem("polyline",points=pts,stroke=color,fill="none",stroke_width=3.2,**line)
        markers.extend((x,y,algo,color) for x,y in zip(xs,ys))
        ends.append((ys[-1],color,values[-1]))
    for args in markers:
        marker(*args)
    last = 44
    for y,c,v in sorted(ends):
        here = max(last+27,y)
        elem("path",d=f"M826,{y}L846,{here}",stroke=c,stroke_width=1.6)
        label(854,here+7,f"{v:.3f}","start",fill=c,font_weight="bold")
        last=here
    ET.indent(svg)
    ET.ElementTree(svg).write(folder/"scale.svg",encoding="utf-8",xml_declaration=False)


if __name__ == "__main__":
    draw(Path(sys.argv[1]))
