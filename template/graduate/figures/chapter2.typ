// 以 pt 为坐标单位，图中文字和公式均由 Typst 直接排印。
#let at(x, y, body) = place(top + left, dx: x * 1pt, dy: y * 1pt, body)
#let ink = rgb("#1c303f")
#let blue = rgb("#20577e")
#let gray = rgb("#697883")
#let local-fill = rgb("#e6f0f6")
#let remote-fill = rgb("#f5e8d4")
#let wire(x, y, u, v, stroke: 0.9pt + blue) = at(0, 0, line(
  start: (x * 1pt, y * 1pt), end: (u * 1pt, v * 1pt), stroke: stroke,
))
#let cell(x, y, w, h, body, stroke: none, fill: none, radius: 0pt) = at(x, y, rect(
  width: w * 1pt, height: h * 1pt, radius: radius, stroke: stroke, fill: fill, inset: 0pt,
  align(center + horizon, body),
))

// 三种原语共享同一组输入。实线表示逻辑数据依赖，不对应特定算法的物理路径。
#let collective-example(kind) = block(width: 440pt, height: 127pt, breakable: false)[
  #set text(size: 10.5pt, fill: ink)
  #set par(first-line-indent: 0pt, justify: false, leading: 2pt)
  #{
    assert(kind in ("AllReduce", "ReduceScatter", "AllGather"))
    let gather = kind == "AllGather"
    let scatter = kind == "ReduceScatter"
    let ids = range(4)
    let inputs = ids.map(i => ids.map(j => 4 * i + j + 1))
    let sums = ids.map(j => inputs.map(row => row.at(j)).sum())
    let y(i) = 35 + 25 * i
    let mid = (y(0) + y(3)) / 2
    let pen = 0.8pt + blue
    let arrow(x, v, end) = {
      wire(x, v, end, v, stroke: pen)
      for sign in (-1, 1) { wire(end - 4, v + sign * 2, end, v, stroke: pen) }
    }
    let element(x, v, w, j, value) = cell(
      x, v - 9, w, 18, text(fill: if j == 2 { white } else { ink }, [#value]),
      stroke: 0.55pt + blue, fill: if j == 2 { blue } else { local-fill },
    )
    let vector(x, v, values, w: 21) = {
      for (j, val) in values.enumerate() { element(x + j * w, v, w, j, val) }
    }
    cell(0, 0, 124, 16, [输入（每卡 #(if gather { 1 } else { 4 }) 个元素）])
    cell(150, 0, 140, 16, if gather { [按 Rank 顺序拼接] }
      else if scatter { [逐列求和后按列分发] } else { [逐列求和后复制] })
    cell(316, 0, 124, 16, [输出（每卡 #(if scatter { 1 } else { 4 }) 个元素）])
    cell(160, 22, 120, 101, [], stroke: 0.7pt + gray, radius: 2pt)

    // 合流表示所有 Rank 的输入共同参与运算，分流表示各卡得到相同副本。
    for i in ids {
      let v = y(i)
      cell(0, v - 9, 35, 18, [Rank #i])
      cell(405, v - 9, 35, 18, [Rank #i])
      if gather {
        element(39, v, 48, i, sums.at(i))
      } else {
        vector(39, v, inputs.at(i))
      }
      wire(if gather { 90 } else { 126 }, v, 132, v, stroke: pen)
      wire(132, v, 149, mid, stroke: pen)
      if scatter {
        arrow(280, v, 350)
        element(353, v, 48, i, sums.at(i))
      } else {
        wire(291, mid, 308, v, stroke: pen)
        arrow(308, v, 315)
        vector(317, v, sums)
      }
    }
    arrow(149, mid, 160)
    if not scatter { wire(280, mid, 291, mid, stroke: pen) }

    if gather {
      cell(161, 30, 118, 15, [分片来源（Rank）])
      for i in ids {
        let x = 220 + (i - 1.5) * 25
        cell(x - 12, 48, 24, 15, [#i])
        wire(x, 66, x, 80, stroke: pen)
        for sign in (-1, 1) { wire(x + sign * 2, 76, x, 80, stroke: pen) }
      }
      vector(170, 95, sums, w: 25)
    } else {
      for j in ids {
        let terms = inputs.map(row => str(row.at(j))).join(" + ")
        cell(164, y(j) - 9, 112, 18,
          text(fill: if j == 2 { white } else { ink }, [#terms = #sums.at(j)]),
          fill: if j == 2 { blue } else { none },
        )
      }
    }
  }
]

#let fabric-comparison = block(width: 440pt, height: 369pt, breakable: false)[
  #set text(size: 9.5pt, fill: ink)
  #set par(first-line-indent: 0pt, justify: false, leading: 2pt)
  #{
    let cards = range(8)
    let net = (paint: ink, thickness: 0.85pt, dash: (3pt, 2pt))
    let edge = 0.65pt + gray
    let node(x, y, id) = cell(x - 8, y - 8, 16, 16, [#id],
      stroke: 0.8pt + blue, fill: white, radius: 8pt)
    let switch(cx, cy, level) = cell(cx - 42, cy - 8, 84, 16,
      [HCCS Switch (L#level)], stroke: 0.8pt + blue, fill: local-fill, radius: 1.5pt)
    let network(y) = cell(12, y, 416, 17, [RoCE 交换网络],
      stroke: 0.7pt + ink, fill: remote-fill, radius: 1.5pt)
    let server(id) = [服务器 #("ABCD".at(id))（8 卡）]

    // 910B 每台服务器绘制完整的 8 卡全连接图，每对卡只连一次。
    network(1)
    for s in range(2) {
      let x = 2 + 224 * s
      cell(x, 27, 212, 105, [], stroke: edge, radius: 3pt)
      let pts = cards.map(i => {
        let angle = (i - 0.5) * 45deg
        (x + 106 + 85 * calc.sin(angle), 72 - 35 * calc.cos(angle))
      })
      for (i, a) in pts.enumerate() {
        for b in pts.slice(i + 1) { wire(..a, ..b, stroke: 0.6pt + blue) }
      }
      for (i, a) in pts.enumerate() {
        if i < 2 { wire(a.first(), 18, ..a, stroke: net) }
        node(..a, 8 * s + i)
      }
      cell(x, 114, 212, 15, server(s))
    }
    cell(0, 136, 440, 16, [(a) 910B 服务器组网拓扑])

    // 910C 每台服务器的 8 张卡分列在 L1 两侧，同一超节点的两台服务器共用 L2。
    network(161)
    for s in range(2) {
      let x = 2 + 224 * s
      cell(x, 187, 212, 135, [], stroke: 0.9pt + ink, radius: 3pt)
      for j in range(2) {
        let id = 2 * s + j
        let cx = x + 52 + 108 * j
        let side = if j == 0 { 1 } else { -1 }
        let uplink = cx + side * 51
        cell(cx - 46, 194, 92, 87, [], stroke: edge, radius: 2pt)
        cell(cx - 46, 264, 92, 15, server(id))
        for i in cards {
          let px = cx + (calc.rem(i, 4) - 1.5) * 21
          let py = if i < 4 { 206 } else { 254 }
          if i == 0 or i == 3 { wire(px, 178, px, py, stroke: net) }
          wire(px, py, px, 230)
          node(px, py, 8 * id + i)
        }
        wire(cx + side * 42, 230, uplink, 230)
        wire(uplink, 230, uplink, 289)
        switch(cx, 230, 1)
      }
      switch(x + 106, 297, 2)
      cell(x, 306, 212, 15, [超节点 #(s + 1)])
    }
    cell(0, 326, 440, 16, [(b) 910C 服务器组网拓扑])
    node(78, 358, 0)
    cell(90, 350, 60, 16, [NPU 卡号])
    wire(164, 358, 192, 358)
    cell(196, 350, 60, 16, [HCCS 链路])
    wire(274, 358, 302, 358, stroke: net)
    cell(306, 350, 84, 16, [RoCE 链路示例])
  }
]

// 并行训练和 HCCL 执行机制示意图共用的画布与箭头。
#let execution-figure(h, body) = block(width: 440pt, height: h * 1pt, breakable: false)[
  #set text(size: 10pt, fill: ink)
  #set par(first-line-indent: 0pt, justify: false, leading: 2pt)
  #body
]
#let flow-arrow(x, y, u, v, color: ink) = {
  let pen = 0.8pt + color
  let angle = calc.atan2(u - x, v - y)
  wire(x, y, u, v, stroke: pen)
  for sign in (-1, 1) {
    let a = angle + sign * 27deg
    wire(u, v, u - 4.5 * calc.cos(a), v - 4.5 * calc.sin(a), stroke: pen)
  }
}
// 图 2-1。上下两行对应两张卡。矩阵实色区域和带编号的模型层是该卡负责的部分。
#let training-parallelism = execution-figure(140, {
  let navy = rgb("#204c70")
  let jade = rgb("#08776f")
  let ochre = rgb("#bd7627")
  let faint = rgb("#dde4eb")
  let label(x, y, width, body, size: 9.5pt, color: ink) = cell(
    x - width / 2, y - 7, width, 14, text(size: size, fill: color, body),
  )
  let face(c, pts) = at(0, 0, polygon(..pts.map(p => (p.first() * 1pt, p.last() * 1pt)), fill: c))
  // 两行共用相同的芯片和图例样式。
  let chip(x, y, color) = {
    for i in (-6, -2, 2, 6) {
      wire(x + i, y - 12, x + i, y + 12, stroke: 1.1pt + color)
      wire(x - 12, y + i, x + 12, y + i, stroke: 1.1pt + color)
    }
    cell(x - 9, y - 9, 18, 18, [], fill: white, stroke: 1pt + color, radius: 2pt)
    cell(x - 6.8, y - 6.8, 13.6, 13.6, [], fill: color, radius: 1pt)
    for a in (-4.5, 0.7) {
      for b in (-4.5, 0.7) {
        cell(x + a, y + b, 3.8, 3.8, [], fill: color.lighten(78%), radius: 0.35pt)
      }
    }
  }
  let samples(cx, cy, color) = {
    for i in (2, 1, 0) {
      let x = cx - 13 + 3 * i
      let y = cy - 7.5 - 2.25 * i
      cell(x, y, 20, 19.5, [], fill: if i == 0 { white } else { color.lighten(81%) },
        stroke: 0.8pt + color, radius: 1.3pt)
    }
    for (i, w) in (7, 13, 10, 12).enumerate() {
      let y = cy - 3 + 3.4 * i
      wire(cx - 9.5, y, cx - 9.5 + w, y, stroke: if i == 0 { 1.75pt + color } else { 1pt + color.lighten(28%) })
    }
  }
  // 左右两列均以四层模型为例，保留空轮廓以便比较整模复制与分段部署。
  let model(cx, cy, pitch, color, stage: none) = {
    for j in range(4) {
      let x = cx + (j - 2) * pitch
      let w = pitch - 5
      let y = cy - 9.5
      let h = 22
      let active = stage == none or calc.floor(j / 2) == stage
      if active {
        face(color.lighten(40%), ((x, y), (x + 3, y - 3), (x + w + 3, y - 3), (x + w, y)))
        face(color.darken(25%), ((x + w, y), (x + w + 3, y - 3),
          (x + w + 3, y + h - 3), (x + w, y + h)))
        cell(x, y, w, h, text(fill: white, size: 10.5pt, weight: "bold", [#(j + 1)]), fill: color)
      } else {
        cell(x, y, w, h, [], fill: rgb("#f5f7f9"),
          stroke: (paint: rgb("#a9b8c6"), thickness: 0.65pt, dash: (2pt, 1.5pt)))
      }
    }
  }
  // X 按列、W 按行划分，两个局部乘积的形状相同。
  let matrix(cx, cy, kind, rank, color) = {
    let step = 6.1
    for i in range(4) {
      for j in range(4) {
        let part = if kind == "X" { j } else { i }
        let active = kind == "Y" or calc.floor(part / 2) == rank
        cell(cx + (j - 2) * step, cy + (i - 2) * step, step, step, [],
          stroke: 0.55pt + white, fill: if active { color } else { faint })
      }
    }
    if kind == "X" { wire(cx, cy - 12.7, cx, cy + 12.7, stroke: 0.7pt + ink) }
    if kind == "W" { wire(cx - 12.7, cy, cx + 12.7, cy, stroke: 0.7pt + ink) }
  }
  let exchange(x, title, detail) = {
    flow-arrow(x, 58, x, 43, color: navy)
    flow-arrow(x, 58, x, 73, color: navy)
    label(x - 47, 51, 86, title, size: 10pt)
    label(x - 47, 65, 86, detail, color: navy)
  }

  for (r, color) in (navy, jade).enumerate() {
    let y = 14.5 + 73 * r
    chip(16, y, color)
    label(16, y + 20.5, 35, [Rank #r], color: color)

    samples(63, y, color)
    label(63, y + 20.5, 46, [样本组 #("AB".at(r))])
    flow-arrow(80, y, 92, y)
    model(131, y, 18, navy)
    label(131, y + 20.5, 70, [完整模型])

    matrix(196, y, "X", r, color)
    matrix(241, y, "W", r, color)
    matrix(286, y, "Y", r, ochre)
    label(218.5, y, 16, [$times$], size: 11pt)
    label(263.5, y, 16, [$=$], size: 11pt)
    label(196, y + 20.5, 38, [$X_#r$], size: 10.5pt)
    label(241, y + 20.5, 38, [$W_#r$], size: 10.5pt)
    label(286, y + 20.5, 38, [$Y_#r$], size: 10.5pt)

    model(375, y, 27, color, stage: r)
    label(375, y + 20.5, 125, [阶段 #(r + 1)（第 #(2 * r + 1)、#(2 * r + 2) 层）])
  }
  exchange(131, [梯度同步], [AllReduce])
  exchange(286, [部分和AllReduce], [$Y = Y_0 + Y_1$])
  flow-arrow(366, 43, 366, 73, color: navy)
  flow-arrow(382, 73, 382, 43, color: jade)
  label(338, 58, 48, [激活值], color: navy)
  label(411, 58, 51, [激活梯度], color: jade)

  for (i, title) in ([(a) 数据并行（DP）], [(b) 张量并行（TP）], [(c) 流水线并行（PP）]).enumerate() {
    let cx = 105 + 135 * i
    label(cx, 131, 132, title, size: 10.5pt)
  }
})

// 参照《HCCL通信算子建模组件调研报告》“HCCL基本概念”图 1—4 重绘。
// 图中只突出本次搬运的方向，CCL Buffer 代表通信域分配的通信缓冲区。
#let buffer-layout = execution-figure(126, {
  let copy = rgb("#146b64")
  for (r, x) in (59, 275).enumerate() {
    cell(x, 0, 106, 16, text(weight: "bold")[Rank #r])
    for (j, name) in ([Input Buffer], [Output Buffer], [CCL Buffer]).enumerate() {
      let on-path = j == 2 or j == r
      let bg = if j == 2 { local-fill } else if on-path { rgb("#e0f2ef") } else { white }
      let pen = if j == 2 { blue } else if on-path { copy } else { gray.lighten(28%) }
      cell(x, 22 + j * 39, 106, 22, text(fill: if on-path { ink } else { gray }, name),
        fill: bg, stroke: 0.8pt + pen, radius: 2pt)
    }
  }
  // Rank 0 的输入经本地拷贝进入通信区，Rank 1 再把收到的数据拷贝至输出区。
  wire(59, 33, 24, 33, stroke: 0.8pt + copy)
  wire(24, 33, 24, 111, stroke: 0.8pt + copy)
  flow-arrow(24, 111, 59, 111, color: copy)
  cell(0, 62, 49, 20, text(fill: copy)[本地拷贝], fill: white)
  flow-arrow(165, 111, 275, 111, color: blue)
  cell(170, 89, 100, 17, text(fill: blue)[通信链路])
  wire(381, 111, 416, 111, stroke: 0.8pt + copy)
  wire(416, 111, 416, 72, stroke: 0.8pt + copy)
  flow-arrow(416, 72, 381, 72, color: copy)
  cell(391, 83, 49, 17, text(fill: copy)[本地拷贝], fill: white)
})

// 每条横向箭头表示流内次序。两个垂直方向分别使用独立的 Notify。
#let stream-tasks = execution-figure(85, {
  let centers = (110, 198, 286, 374)
  for (row, tasks) in (([Post], [Task A], [Task B], [Wait]),
                       ([Wait], [Task X], [Task Y], [Post])).enumerate() {
    let y = 15 + 55 * row
    cell(0, y - 11, 49, 22, if row == 0 { [主流] } else { [从流] })
    for (j, x) in centers.enumerate() {
      let signal = j == 0 or j == 3
      cell(x - 31, y - 11, 62, 22, tasks.at(j), radius: 4pt,
        fill: if signal { remote-fill } else { local-fill },
        stroke: 0.7pt + if signal { rgb("#99631e") } else { blue })
      flow-arrow(if j == 0 { 49 } else { x - 57 }, y, x - 31, y)
    }
    flow-arrow(405, y, 435, y)
  }
  flow-arrow(110, 26, 110, 59, color: blue)
  flow-arrow(374, 59, 374, 26, color: blue)
  cell(114, 34, 50, 17, text(fill: blue)[Notify 1])
  cell(320, 34, 50, 17, text(fill: blue)[Notify 2])
})

// 每行只有一个参与端执行该项任务。斜箭头为跨卡通知，纵箭头为本端任务顺序。
#let transport-example(mode) = {
  assert(mode in ("SDMA", "RDMA"))
  let read = mode == "SDMA"
  let steps = (
    (1, [TxAck], if read { [源数据已就绪] } else { [接收缓冲区已就绪] }, 0),
    (0, [RxAck], if read { [确认可读取对端数据] } else { [确认可写入对端缓冲区] }, 0),
    (0, if read { [Read] } else { [Write] },
      if read { [Rank 0 读取 Rank 1 的数据] } else { [Rank 0 向 Rank 1 异步写入数据] }, 1),
    (0, [TxDataSignal], if read { [通知对端读取结束] } else { [在写请求之后提交数据通知] }, 2),
    (1, [RxDataSignal], if read { [确认对端已完成读取] } else { [确认写入的数据已到达] }, 2),
  )
  if not read {
    steps += (
      (1, [TxDataAck], [向发送端返回接收完成通知], 3),
      (0, [RxDataAck], [确认对端已完成接收], 3),
    )
  }
  let colors = (rgb("#14756a"), blue, rgb("#a3631c"), rgb("#436493"))
  let fills = (rgb("#ddf3ed"), local-fill, remote-fill, rgb("#e4e9f8"))
  let centers = (62, 205)
  let row(i) = 38 + 32 * i
  execution-figure(row(steps.len() - 1) + 14, {
    for (i, x) in centers.enumerate() {
      cell(x - 52, 0, 104, 17, text(weight: "bold")[Rank #i])
    }
    cell(277, 0, 162, 17, [操作说明])
    wire(3, 20, 437, 20, stroke: 0.55pt + gray)
    wire(270, 26, 270, row(steps.len() - 1) + 10, stroke: 0.5pt + luma(195))
    for (i, (r, task, note, k)) in steps.enumerate() {
      let x = centers.at(r)
      let y = row(i)
      let other = centers.at(1 - r)
      cell(x - 52, y - 10, 104, 20, task, stroke: 0.75pt + colors.at(k),
        fill: fills.at(k), radius: 2pt)
      cell(other - 52, y - 10, 104, 20, [], radius: 2pt,
        stroke: (paint: luma(195), thickness: 0.55pt, dash: (2.5pt, 2.5pt)))
      cell(277, y - 10, 162, 20, note)
      if i > 0 {
        if steps.at(i - 1).first() == r {
          flow-arrow(x, row(i - 1) + 10, x, y - 10)
        } else {
          let side = if r == 0 { 1 } else { -1 }
          flow-arrow(other - side * 52, row(i - 1), x + side * 52, y, color: colors.at(k))
        }
      }
    }
  })
}

// 细粒度仿真时，计算与通信分别向执行引擎返回完成事件。
#let simulation-flow = execution-figure(212, {
  let compute = rgb("#20577e")
  let net = rgb("#855620")
  let stage(x, y, title, detail, network: false) = {
    let color = if network { net } else { compute }
    let bg = if network { remote-fill } else { local-fill }
    cell(x, y, 112, 36, [], fill: bg, stroke: 0.7pt + color, radius: 2pt)
    cell(x, y + 3, 112, 14, text(fill: color, weight: "bold", title))
    cell(x, y + 19, 112, 13, text(size: 9pt, detail))
  }
  let note(x, y, w, label) = cell(x, y, w, 12, text(size: 9pt, label))
  cell(1, 1, 438, 123, [], stroke: 0.65pt + compute, radius: 3pt)
  cell(1, 143, 438, 68, [], stroke: 0.65pt + net, radius: 3pt)
  cell(9, 4, 118, 16, text(fill: compute, weight: "bold")[SimAI 训练仿真])
  cell(9, 146, 118, 16, text(fill: net, weight: "bold")[NS-3 网络后端])

  stage(12, 26, [工作负载生成], [Workload])
  stage(164, 26, [执行引擎], [按任务依赖调度])
  stage(316, 26, [计算仿真], [Compute])
  stage(316, 80, [集合通信分解], [截取NCCL操作])
  flow-arrow(124, 44, 164, 44)
  note(122, 29, 44, [任务])
  flow-arrow(276, 35, 316, 35)
  note(274, 20, 44, [计算])
  flow-arrow(316, 54, 276, 54)
  note(274, 55, 44, [耗时])
  wire(244, 62, 244, 98, stroke: 0.8pt + ink)
  flow-arrow(244, 98, 316, 98)
  note(246, 81, 68, [通信算子])

  stage(316, 165, [分组发送], [生成数据包], network: true)
  stage(164, 165, [逐跳传输], [排队、发送与传播], network: true)
  stage(12, 165, [传输完成], [通知上层调度器], network: true)
  flow-arrow(372, 116, 372, 165)
  note(287, 126, 80, [点对点通信流])
  flow-arrow(316, 183, 276, 183)
  flow-arrow(164, 183, 124, 183)
  wire(111, 165, 111, 98, stroke: 0.8pt + ink)
  wire(111, 98, 196, 98, stroke: 0.8pt + ink)
  flow-arrow(196, 98, 196, 62)
  note(140, 81, 60, [完成事件])
})

// 2.3.2 参照《HCCL通信算子建模组件设计调研报告》图 7、图 8。
// 横线按流内的下发顺序连接任务。主流与各从流之间的通知分别画出。
#let stream-row(y, name, tasks) = {
  cell(0, y - 9, 38, 18, name)
  wire(40, y, 438, y, stroke: (paint: gray, thickness: 0.6pt, dash: (3pt, 2pt)))
  for (x, w, label) in tasks {
    let sync = label.starts-with("Post") or label.starts-with("Wait(") or label == "Wait"
    cell(x - w/2, y - 9, w, 18, text(size: 9pt, label),
      stroke: 0.65pt + if sync { rgb("#a26421") } else { blue },
      fill: if sync { remote-fill } else { local-fill }, radius: 5pt)
  }
}

// 同一列的多次 Post/Wait 对应不同的 Notify。连线避开其他从流的任务框。
#let stream-notify(x, y, n, back: false, right: false, post-arrows: true) = {
  let dir = if back or right { 1 } else { -1 }
  let side = x + dir * 24
  if back { flow-arrow(side, y, x + 19, y, color: blue) }
  else { wire(x + dir * 19, y, side, y, stroke: 0.8pt + blue) }
  wire(side, y, side, y + 30 * n, stroke: 0.8pt + blue)
  for i in range(1, n + 1) {
    let v = y + 30 * i
    if not back { flow-arrow(side, v, x + dir * 16, v, color: blue) }
    else if post-arrows { flow-arrow(x + 16, v, side, v, color: blue) }
    else { wire(x + 16, v, side, v, stroke: 0.8pt + blue) }
  }
}

#let mesh-direct = execution-figure(151, {
  cell(38, 0, 197, 16, [准备本地数据并与对端同步])
  cell(236, 0, 204, 16, [并行拷贝至 Output Buffer])
  stream-row(31, [主流], (
    (64, 46, "MemCopy"), (118, 38, "Post(3)"), (207, 38, "Wait(3)"),
    (265, 38, "Post(3)"), (315, 46, "MemCopy"), (412, 38, "Wait(3)"),
  ))
  for i in range(1, 4) {
    stream-row(31 + 30 * i, [从流 #i], (
      (118, 32, "Wait"), (165, 40, "Ack"), (207, 32, "Post"),
      (265, 32, "Wait"), (315, 46, "MemCopy"), (368, 46, "DataSignal"), (412, 32, "Post"),
    ))
  }
  for x in (118, 265) { stream-notify(x, 31, 3, right: true) }
  for x in (207, 412) { stream-notify(x, 31, 3, back: true, post-arrows: false) }
  cell(0, 135, 440, 16, text(size: 9.5pt)[主流拷贝 $D_0$，从流 1、2、3 分别读取 $D_1$、$D_2$、$D_3$])
})

#let mesh-streams = execution-figure(102, {
  let exchange = ((174, 37, "Ack"), (227, 47, "TxAsync"), (286, 47, "RxAsync"), (346, 52, "WaitDone"))
  for i in range(3) {
    let flow = if i == 0 { [主流] } else { [从流 #i] }
    let tasks = if i == 0 {
      ((64, 46, "MemCopy"), (120, 38, "Post(2)"), ..exchange, (410, 38, "Wait(2)"))
    } else {
      ((120, 32, "Wait"), ..exchange, (410, 32, "Post"))
    }
    stream-row(12 + i * 30, flow, tasks)
  }
  stream-notify(120, 12, 2)
  stream-notify(410, 12, 2, back: true)
  cell(0, 86, 440, 16, text(size: 9.5pt)[主流与 Rank 1 交换数据，从流 1、2 分别与 Rank 3、2 交换数据])
})

// 报告图 9—14。每一列为一个 Rank，缓冲区的槽位编号由上至下递增。
// 每轮的发送者仅转发上一轮取得的块，回绕线连接 Rank 3 与 Rank 0。
#let data-slot(x, y, j, filled, active: false, w: 46) = {
  let bg = if active { blue } else if filled { local-fill } else { rgb("#f4f6f4") }
  let fg = if active { white } else { ink }
  cell(x - w/2, y, w, 14, if filled { text(size: 9pt, fill: fg)[$D_#j$] } else { [] },
    fill: bg, stroke: 0.55pt + gray)
}
#let ring-center(i) = 110 + 96 * i
#let ring-head() = {
  for i in range(4) { cell(ring-center(i) - 30, 0, 60, 15, [Rank #i]) }
}
#let ring-gather = execution-figure(317, {
  ring-head()
  for r in range(4) {
    let y = 19 + 73 * r
    cell(0, y + 10, 72, 16, if r == 0 { [初始状态] } else { [第 #r 轮后] })
    cell(0, y + 27, 72, 16, text(size: 9pt, fill: gray)[CCL\_Out])
    for i in range(4) {
      let x = ring-center(i)
      for j in range(4) {
        let age = calc.rem(i + 4 - j, 4)
        data-slot(x, y + j * 14, j, age <= r, active: age == r)
      }
      if r > 0 {
        let j = calc.rem(i + 5 - r, 4)
        let v = y + j * 14 + 7
        if i < 3 {
          flow-arrow(x + 23, v, ring-center(i + 1) - 23, v, color: blue)
        } else {
          let back = y + 63
          wire(x + 23, v, 433, v)
          wire(433, v, 433, back)
          wire(433, back, 74, back)
          wire(74, back, 74, v)
          flow-arrow(74, v, ring-center(0) - 23, v, color: blue)
        }
      }
    }
  }
  cell(0, 303, 440, 14, text(size: 9.5pt)[深色为本轮新写入的数据块，浅色为已保留的数据块，箭头表示本轮传输方向])
})

#let ring-direct = execution-figure(265, {
  ring-head()
  for (index, title) in ([CCL\_Out], [Output]).enumerate() {
    let y = 20 + 85 * index
    cell(0, y + 19, 70, 18, title)
    for i in range(4) {
      let x = ring-center(i)
      let missing = calc.rem(i + 1, 4)
      for j in range(4) {
        data-slot(x, y + 14*j, j, index == 1 or j != missing,
          active: j == calc.rem(i + 2 - index, 4))
      }
    }
  }
  for i in range(4) {
    let x = ring-center(i) + 23
    let j = calc.rem(i + 2, 4)
    let v = 27 + j * 14
    let u = ring-center(calc.rem(i + 1, 4)) - 23
    let bend = if i == 3 { 432 } else { x + 25 }
    wire(x, v, bend, v)
    if i == 3 {
      wire(bend, v, bend, 91)
      // 跨越中间三条纵向连线时留白，以免误读为汇合点。
      for j in range(3) {
        let between = ring-center(j) + 48
        wire(between - 2, 91, between + 2, 91, stroke: 3pt + white)
      }
      wire(bend, 91, 74, 91)
      wire(74, 91, 74, v + 85)
      flow-arrow(74, v + 85, u, v + 85, color: blue)
    } else {
      wire(bend, v, bend, v + 85)
      flow-arrow(bend, v + 85, u, v + 85, color: blue)
    }
  }
  cell(0, 165, 440, 17, [(a) Ring Direct 最后一轮直接写入后继 Rank 的输出缓冲区])
  stream-row(200, [主流], ((65, 40, "TxAck"), (114, 40, "RxAck"), (167, 45, "TxAsync"),
    (219, 34, "Wait"), (270, 34, "Post"), (333, 50, "RxAsync"), (404, 34, "Wait")))
  stream-row(230, [从流], ((219, 34, "Post"), (270, 34, "Wait"), (333, 50, "MemCopy"), (404, 34, "Post")))
  for x in (219, 404) { flow-arrow(x, 221, x, 209, color: blue) }
  flow-arrow(270, 209, 270, 221, color: blue)
  cell(0, 246, 440, 16, [(b) Ring Concurrent Direct 中间一轮的主从流任务])
})

// 报告图 15—18。用槽位表示拼接，箭头只表示跨 Rank 发送，不含本地保留。
#let rhd-gather = execution-figure(202, {
  let cx(k) = (60, 135, 228, 322, 409).at(k)
  let cy(i) = 38 + 30 * i
  let stages = (
    ((0,), (1,), (2,), (3,), (4,)),
    ((0, 1), (), (2,), (3,), (4,)),
    ((0, 1, 2), (), (0, 1, 2), (3, 4), (3, 4)),
    (range(5), (), range(5), range(5), range(5)),
    (range(5), range(5), range(5), range(5), range(5)),
  )
  for (k, name) in ([初始块], [合并], [第 1 轮交换], [第 2 轮交换], [回传]).enumerate() {
    cell(cx(k) - 35, 1, 70, 15, name)
  }
  wire(0, 21, 439, 21, stroke: 0.55pt + gray)
  for i in range(5) {
    cell(0, cy(i)-9, 34, 18, [Rank #i])
    for (k, stage) in stages.enumerate() {
      let group = stage.at(i)
      if group.len() == 0 {
        if k == 2 { cell(cx(k)-32, cy(i)-9, 64, 18, text(fill: gray)[等待回传]) }
        continue
      }
      for (j, id) in group.enumerate() {
        let x = cx(k) + (j - group.len()/2) * 12
        let new = k > 0 and id not in stages.at(k - 1).at(i)
        cell(x, cy(i) - 9, 12, 18, text(fill: if new { white } else { ink })[#id],
          stroke: 0.55pt + blue, fill: if new { blue } else { local-fill })
      }
    }
  }
  let send(k, src, dst) = {
    let s = cx(k - 1) + stages.at(k - 1).at(src).len() * 6
    let d = cx(k) - stages.at(k).at(dst).len() * 6
    flow-arrow(s, cy(src), d, cy(dst), color: blue)
  }
  send(1, 1, 0)
  for (k, pairs) in ((2, ((0, 2), (3, 4))), (3, ((0, 3), (2, 4)))) {
    for (a, b) in pairs {
      send(k, a, b)
      send(k, b, a)
    }
  }
  send(4, 0, 1)
  cell(0, 177, 440, 19, text(size: 9.5pt)[方格内的编号 $i$ 表示数据块 $D_i$，深色为新接收的数据块，浅色为本地保留的数据块])
})

// Pipeline 以 CANN 9.0.0 的 AllGather 描述为依据。服务器按 C、A、B 排列，沿 D5 的路径展开。
#let pipeline-schedule = execution-figure(242, {
  let jade = rgb("#146c61")
  let xs = (97, 184, 271)
  let titles = ("C", "A", "B")
  let seen = ((1, 4, 5), (0, 1, 3, 4, 5), range(6))
  let rank0 = ((1, 4), (2, 5), (3,))
  for (col, cx) in xs.enumerate() {
    cell(cx - 34, 0, 68, 16, [服务器 #titles.at(col)])
  }
  cell(311, 0, 129, 16, [Rank 0 的输出缓冲区])
  for step in range(3) {
    let y = 22 + 65 * step
    let stage = ([第 1 轮], [第 2 轮], [机内收尾]).at(step)
    cell(0, y + 17, 55, 17, stage)
    for (col, x) in xs.enumerate() {
      let first = (4, 0, 2).at(col)
      cell(x - 28, y, 56, 54, [], radius: 2pt, stroke: 0.6pt + gray.lighten(12%))
      for i in range(2) {
        let id = first + i
        let got = id in seen.at(step)
        let v = y + 4 + 30 * i
        cell(x - 22, v, 44, 16, text(size: 9.5pt, fill: if got { white } else { ink })[Rank #id],
          fill: if got { jade } else { white }, radius: 1.5pt, stroke: 0.65pt + if got { jade } else { gray })
      }
    }
    let x = xs.at(step)
    flow-arrow(x, y + 34, x, y + 20, color: jade)
    if step < 2 { flow-arrow(x + 22, y + 42, xs.at(step + 1) - 22, y + 42, color: jade) }
    for j in range(6) {
      let fresh = j in rank0.at(step)
      let filled = j == 0 or rank0.slice(0, step+1).flatten().contains(j)
      let color = if j == 5 { jade } else { blue }
      cell(315 + 20*j, y + 9, 20, 18,
        if filled { text(size: 9pt, fill: if fresh { white } else { ink })[$D_#j$] } else { [] },
        fill: if fresh { color } else if filled { local-fill } else { white }, stroke: 0.6pt + gray)
    }
    let note = ([收到 $D_4$ 和 $D_1$], [收到 $D_2$ 和 $D_5$], [收到 $D_3$]).at(step)
    cell(312, y + 31, 126, 15, text(size: 9.5pt, note))
  }
  cell(0, 217, 440, 17, text(size: 9.5pt)[左侧箭头表示 $D_5$ 的传输方向，实色框表示该步结束时已持有 $D_5$ 的 Rank])
})
