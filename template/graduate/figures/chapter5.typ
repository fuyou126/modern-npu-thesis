#let unbalanced-topology = block(width: 440pt, breakable: false)[
  #align(center, image("ch5-hccs-roce.png", width: 320pt,
    alt: "服务器 A、B 各有两张参与卡，C、D 各有三张参与卡，机内通过 HCCS 互连，机间通过 RoCE 网络通信。"))
]

#import "chapter2.typ": execution-figure, cell, wire, flow-arrow, ink, blue, gray, local-fill, remote-fill

// 每棵树只画规约方向。根节点为深色，广播时沿原边反向传输。
#let server-trees = execution-figure(114, {
  let node(x, y, name, root: false) = cell(x - 12, y - 9, 24, 18,
    text(weight: "bold", fill: if root { white } else { ink }, name),
    stroke: 0.8pt + blue, fill: if root { blue } else { local-fill }, radius: 3pt)
  for (x, root, leaves) in ((70, [C], ([A], [B], [D])), (220, [D], ([A], [B], [C]))) {
    node(x, 12, root, root: true)
    for (j, name) in leaves.enumerate() {
      let dx = (j - 1) * 43
      node(x + dx, 74, name)
      flow-arrow(x + dx, 65, x + dx * 0.18, 22, color: blue)
    }
  }
  node(370, 12, [A], root: true)
  node(344, 43, [B])
  node(396, 43, [C])
  node(344, 74, [D])
  flow-arrow(344, 65, 344, 53, color: blue)
  flow-arrow(344, 34, 363, 22, color: blue)
  flow-arrow(396, 34, 377, 22, color: blue)
  for (j, label) in ([(a) 树 1，48 MiB], [(b) 树 2，48 MiB], [(c) 树 3，24 MiB]).enumerate() {
    cell(150 * j, 92, 140, 17, label)
  }
})

// 两行按相同的全局偏移绘制，箭头所在区间的宽度与消息长度成正比。
#let edge-slices = execution-figure(120, {
  let x(p) = 65 + p * 7.5
  let strip(a, b, y, name, fill) = cell(x(a), y, x(b) - x(a), 21, name,
    fill: fill, stroke: 0.75pt + blue)
  cell(0, 1, 57, 14, text(size: 9pt, [偏移/MiB]))
  cell(0, 20, 57, 21, [发送端])
  cell(0, 92, 57, 21, [接收端])
  for p in (0, 16, 24, 32, 48) {
    cell(x(p) - 13, 1, 26, 14, [#p])
    wire(x(p), 16, x(p), 113, stroke: (paint: gray, thickness: 0.6pt, dash: (2pt, 2pt)))
  }
  strip(0, 24, 20, [A1], local-fill)
  strip(24, 48, 20, [A2], local-fill)
  strip(0, 16, 92, [C1], local-fill)
  strip(16, 32, 92, [C2], remote-fill)
  strip(32, 48, 92, [C3], local-fill)
  for (a, b) in ((0, 16), (16, 24), (24, 32), (32, 48)) {
    let mid = x((a + b) / 2)
    flow-arrow(mid, 42, mid, 90, color: blue)
    cell(mid - 22, 57, 44, 16, [#(b - a) MiB], fill: white)
  }
})

// 第三棵树的上行操作。序号为各卡的本地 index，纵向间距不表示耗时。
#let tree-reduce-sequence = execution-figure(244, {
  let ochre = rgb("#855620")
  let y(i) = 30 + 25 * i
  let op(x, w, i, body, ack: false) = cell(x, y(i) - 8, w, 16, body,
    fill: if ack { remote-fill } else { local-fill },
    stroke: 0.65pt + if ack { ochre } else { blue }, radius: 2pt)
  let next(x, i) = flow-arrow(x, y(i) + 8, x, y(i + 1) - 9)
  let data(x, u, i, size) = {
    flow-arrow(x, y(i) + 4, u, y(i) + 4, color: blue)
    cell(x, y(i) - 11, u - x, 13, text(size: 9.5pt, fill: blue)[#size MiB])
  }
  for (x, w, label) in ((1, 114, [子节点 D（D1、D2）]), (166, 108, [中间节点 B（B1）]), (325, 114, [根节点 A（A1）])) {
    cell(x, 0, w, 16, text(weight: "bold", fill: blue, label))
  }
  for i in range(8) { next(220, i) }
  for (i, card, idx, size) in ((0, [D1], 25, 8), (3, [D2], 31, 4)) {
    next(58, i)
    next(58, i + 1)
    op(1, 114, i, [#card　RxAck], ack: true)
    op(1, 114, i + 1, [#card　 TxWithReduce])
    op(1, 114, i + 2, [#card　TxWaitDone])
    op(166, 108, i, [TxAck], ack: true)
    op(166, 108, i + 1, [RxAsync])
    op(166, 108, i + 2, [RxWaitDone])
    flow-arrow(166, y(i), 115, y(i), color: ochre)
    data(115, 166, i + 1, size)
  }

  // A1 可提前通知，B1 需同时满足本地规约完成和父节点就绪两个条件。
  op(325, 114, 0, [TxAck], ack: true)
  wire(325, y(0), 300, y(0), stroke: 0.8pt + ochre)
  wire(300, y(0), 300, y(6), stroke: 0.8pt + ochre)
  flow-arrow(300, y(6), 274, y(6), color: ochre)
  flow-arrow(382, y(0) + 8, 382, y(7) - 9)
  cell(326, 105, 112, 22, [等待 B1 的部分和], fill: white)
  op(166, 108, 6, [RxAck], ack: true)
  op(166, 108, 7, [TxWithReduce])
  op(166, 108, 8, [TxWaitDone])
  op(325, 114, 7, [RxAsync])
  op(325, 114, 8, [RxWaitDone])
  next(382, 7)
  data(274, 325, 7, 12)
  for (i, label, color) in ((7, [就绪通知], ochre), (8, [数据传输], blue)) {
    flow-arrow(13, y(i), 46, y(i), color: color)
    cell(49, y(i) - 8, 57, 16, label)
  }
})

// 每机交替参与 3、5 张卡。tree_ms 对应第 5.2.3 节的逐树执行顺序。
#let tree-input-times = execution-figure(194, {
  let rows = csv("/experiments/5.3.2/data/results.csv", row-type: dictionary)
    .filter(r => r.pattern == "mixed" and r.cards == "128")
    .sorted(key: r => float(r.mib))
  let series = (
    ("ring_ms", [Ring], rgb("#d0dce4")),
    ("ahc_ms", [AHC], rgb("#cd8a48")),
    ("tree_ms", [分层多树], blue),
  )
  let y(ms) = 155 - 4.15 * ms
  cell(0, 0, 68, 15, [完成时间/ms])
  for (j, (_, name, color)) in series.enumerate() {
    let x = 127 + 72 * j
    cell(x, 3, 14, 9, [], fill: color, stroke: 0.4pt + ink)
    cell(x + 17, 0, if j == 2 { 44 } else { 27 }, 15, name)
  }
  for t in range(0, 31, step: 5) {
    cell(1, y(t) - 7, 20, 14, [#t])
    wire(24, y(t), 436, y(t), stroke: 0.45pt + rgb("#cdd6dc"))
  }
  for (i, row) in rows.enumerate() {
    let mid = 75.5 + 103 * i
    for (j, (field, _, color)) in series.enumerate() {
      let x = mid + 29 * (j - 1)
      let ms = float(row.at(field))
      cell(x - 11.5, y(ms), 23, y(0) - y(ms), [], fill: color, stroke: 0.4pt + ink)
      cell(x - 13.5, y(ms) - 13, 27, 12, text(size: 9pt, str(calc.round(ms, digits: 3))), fill: white)
    }
    cell(mid - 28, 158, 56, 14, row.mib)
  }
  wire(24, y(31), 24, y(0), stroke: 0.65pt + ink)
  wire(24, y(0), 436, y(0), stroke: 0.65pt + ink)
  cell(24, 176, 412, 15, [单卡输入量/MiB])
})
