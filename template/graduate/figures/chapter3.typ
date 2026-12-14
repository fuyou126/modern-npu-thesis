#import "chapter2.typ": at, execution-figure, cell, flow-arrow, wire, ink, blue, local-fill, remote-fill

#let allgather-selection = execution-figure(240, {
  set par(leading: 5pt)
  let pen = 0.8pt + blue
  let decision(x, y, w, body) = {
    let half = w / 2 * 1pt
    at(x - w / 2, y - 22, polygon(
      (0pt, 22pt), (half, 0pt), (2 * half, 22pt), (half, 44pt),
      stroke: pen, fill: white,
    ))
    cell(x - w / 2, y - 9, w, 18, body)
  }
  let branch(x, y, body) = cell(x - 8, y - 7, 16, 14, text(size: 9.5pt, body))
  let choice(y, body, h: 26) = {
    cell(151, y - h / 2, 156, h, body, stroke: pen, fill: local-fill, radius: 2pt)
    wire(307, y, 331, y, stroke: pen)
  }

  // 显式指定时只校验给定算法，校验失败即终止本次建模。
  decision(62, 24, 122, [是否已指定算法])
  flow-arrow(123, 24, 151, 24)
  branch(137, 14, [是])
  decision(229, 24, 156, [拓扑与卡数是否匹配])
  flow-arrow(307, 24, 349, 24)
  branch(328, 14, [否])
  cell(349, 11, 90, 26, [终止本次建模],
    stroke: 0.8pt + rgb("#855620"), fill: remote-fill, radius: 13pt)
  flow-arrow(229, 46, 229, 60)
  branch(240, 53, [是])
  choice(73, [采用指定算法])

  // 自动选择时先区分单机与跨机，再检查跨机流水条件。
  flow-arrow(62, 46, 62, 96)
  cell(66, 62, 78, 18, [否（自动选择）])
  decision(62, 118, 122, [通信域是否跨机])
  flow-arrow(123, 118, 151, 118)
  branch(137, 108, [否])
  choice(118, [按机内拓扑和卡数选择 \ Mesh Direct、Double Ring 等], h: 35)
  flow-arrow(62, 140, 62, 151)
  branch(73, 145, [是])
  decision(62, 173, 122, [能否采用 Pipeline])
  flow-arrow(123, 173, 151, 173)
  branch(137, 163, [是])
  choice(173, [采用 Pipeline])
  wire(62, 195, 62, 221, stroke: 0.8pt + ink)
  branch(73, 208, [否])
  flow-arrow(62, 221, 151, 221)
  choice(221, [按卡数、拓扑和消息大小选择 \ RHD、Ring、NHR 等], h: 35)

  wire(331, 73, 331, 221, stroke: pen)
  flow-arrow(331, 147, 357, 147, color: blue)
  cell(357, 124, 82, 46, text(fill: white)[生成逐卡 \ 操作序列], fill: blue, radius: 3pt)
})

// 序号取自建模组件测试报告图 2，仅画出本次同步的依赖。

#let mesh-dependencies = execution-figure(128, {
  set par(leading: 4pt)
  let ochre = rgb("#855620")
  let heading(x, w, title, color) = {
    cell(x, 0, w, 15, text(size: 9.5pt, fill: color, weight: "bold", title))
    wire(x, 18, x + w, 18, stroke: 0.7pt + color)
  }
  let task(x, y, w, body, h: 20, remote: false, master: false) = {
    let pen = if remote { ochre } else { blue }
    let bg = if remote { remote-fill } else if master { blue } else { local-fill }
    cell(x, y - h / 2, w, h, text(size: 9.5pt, fill: if master { white } else { ink }, body),
      stroke: 0.65pt + pen, fill: bg, radius: 2pt)
  }
  heading(1, 53, [对端 Rank], ochre)
  heading(70, 106, [Rank 0 的从流], blue)
  heading(196, 173, [Rank 0 的主流], blue)
  heading(389, 50, [Rank 0 的从流], blue)

  // 箭头指向依赖该通知或前序操作的完成事件，水平距离不表示时长。
  for (i, peer) in (3, 2, 1).enumerate() {
    let y = 38 + 37 * i
    task(1, y, 53, [Rank #peer \ TxAck], h: 29, remote: true)
    task(70, y, 52, [$S_#i$ \ #(4 + 2 * i) RxAck], h: 29)
    task(135, y, 41, [9 Post])
    task(389, y, 50, [$S_#i$ \ 12 Wait], h: 29)
    flow-arrow(54, y, 70, y, color: ochre)
    flow-arrow(122, y, 135, y)
    let join-y = 75 + (i - 1) * 8
    flow-arrow(176, y, 196, join-y, color: blue)
    flow-arrow(369, join-y, 389, y, color: blue)
  }
  task(196, 75, 65, [10 Wait], h: 28, master: true)
  task(304, 75, 65, [13 Post], h: 28, master: true)
  flow-arrow(261, 75, 304, 75)
  cell(196, 43, 65, 13, text(size: 9pt, fill: ink)[收齐三条通知])
  cell(304, 43, 65, 13, text(size: 9pt, fill: ink)[通知三条从流])
})

// 传输两端各按本地序号自上而下排列，横向箭头指示分片或通知的方向。
#let broadcast-pair = execution-figure(146, {
  let ochre = rgb("#855620")
  for (x, heading) in ((1, [Rank 0]), (309, [Rank 1])) {
    cell(x, 0, 130, 16, text(weight: "bold", fill: blue, heading))
    for k in range(3) {
      flow-arrow(x + 65, 41 + 34 * k, x + 65, 53 + 34 * k)
    }
  }
  let pair(k, sender, receiver, label, direction) = {
    let y = 30 + 34 * k
    let pen = if direction == -1 { ochre } else { blue }
    let bg = if direction == -1 { remote-fill } else if direction == 1 { local-fill } else { white }
    for (x, op) in ((1, sender), (309, receiver)) {
      cell(x, y - 11, 130, 22, op, fill: bg, radius: 2pt, stroke: 0.7pt + pen)
    }
    if direction != 0 {
      let (start, end) = if direction == 1 { (131, 309) } else { (309, 131) }
      flow-arrow(start, y + 5, end, y + 5, color: pen)
    }
    cell(132, y - (if direction == 0 { 7 } else { 11 }), 176, 14,
      text(size: 9.5pt, fill: pen, label))
  }
  pair(0, [RxAck], [TxAck], [接收缓冲区就绪], -1)
  pair(1, [TxAsync], [RxAsync], [发送数据], 1)
  pair(2, [TxWaitDone], [RxWaitDone], [确认发送完成], 1)
  pair(3, [WaitFinAck], [PostFinAck], [确认接收完成], -1)
})

// 测试报告图 2。以序号 1 的 Post 结束时刻为零点，每一列为 10 μs。
#let mesh-wait-timeline = execution-figure(121, {
  let x(k) = 94 + k * 79
  let y(i) = 22 + i * 25
  let ochre = rgb("#855620")
  let label(x, y, w, body, color: ink) = cell(x, y, w, 16,
    text(size: 9.5pt, fill: color, body))
  let task(row, start, n, body, wait: false, post: false) = {
    let pen = if wait { ochre } else { blue }
    let bg = if wait { remote-fill } else if post { blue } else { local-fill }
    cell(x(start), y(row), 79 * n, 19,
      text(size: 9.5pt, fill: if post { white } else { ink }, body),
      stroke: 0.6pt + pen, fill: bg)
  }
  label(0, 1, 89, [相对时间（μs）])
  for k in range(5) {
    label(x(k) - 10, 1, 20, [#(10 * k)])
    wire(x(k), 17, x(k), 120, stroke: (paint: rgb("#8998a3"), thickness: 0.5pt, dash: (2pt, 2pt)))
  }
  label(0, y(0) + 1, 89, [主流])
  task(0, 0, 3, [Wait（等待三条从流）], wait: true)
  task(0, 3, 1, [Post], post: true)
  for (i, peer) in (3, 2, 1).enumerate() {
    let row = i + 1
    label(0, y(row) + 1, 89, [从流 $S_#i$（对端 #peer）])
    task(row, 0, 1, [TxAck])
    task(row, 1, 1, [RxAck], wait: true)
    task(row, 2, 1, [Post], post: true)
    task(row, 3, 1, [Wait], wait: true)
  }
})

// 只跟踪分片 D_0。每列为一轮结束后的有效副本，数值为已合并的输入数。
#let allreduce-slice-paths = execution-figure(149, {
  let ochre = rgb("#855620")
  let y(i) = 49 + 29 * i
  let panel(first, step, name, states, routes) = {
    let x(k) = first + step * k
    let last = x(states.len() - 1)
    cell(first - 12, 0, last - first + 24, 15, text(weight: "bold", fill: blue, name))
    wire(first - 12, 18, last + 12, 18, stroke: 0.6pt + blue)
    for (k, state) in states.enumerate() {
      cell(x(k) - 14, 21, 28, 15, if k == 0 { [初始] } else { [#k] })
      if k == 0 { continue }
      // 虚线表示本地保留的分片，实线箭头只画跨卡传输。
      for i in range(4) {
        if state.at(i) > 0 and states.at(k - 1).at(i) > 0 {
          wire(x(k - 1) + 8, y(i), x(k) - 8, y(i),
            stroke: (thickness: 0.65pt, paint: rgb("#8191a0"), dash: (2pt, 2pt)))
        }
      }
      for (src, dst) in routes.at(k - 1) {
        let dy = y(dst) - y(src)
        let scale = 9 / calc.sqrt(step * step + dy * dy)
        flow-arrow(x(k - 1) + step * scale, y(src) + dy * scale,
          x(k) - step * scale, y(dst) - dy * scale,
          color: if states.at(k - 1).at(src) == 4 { blue } else { ochre })
      }
    }
    for (k, state) in states.enumerate() {
      for (i, n) in state.enumerate() {
        if n == 0 { continue }
        let pen = if n == 4 { blue } else { ochre }
        cell(x(k) - 8, y(i) - 8, 16, 16,
          text(fill: if n == 4 { white } else { ink }, [#n]),
          stroke: 0.7pt + pen, fill: if n == 4 { blue } else { remote-fill }, radius: 8pt)
      }
    }
  }
  cell(0, 21, 33, 15, [轮次])
  for i in range(4) { cell(0, y(i) - 8, 33, 16, [Rank #i]) }
  panel(49, 32, [Ring], (
    (1, 1, 1, 1), (1, 0, 2, 1), (1, 0, 0, 3), (4, 0, 0, 0),
    (4, 4, 0, 0), (4, 4, 4, 0), (4, 4, 4, 4),
  ), (((1, 2),), ((2, 3),), ((3, 0),), ((0, 1),), ((1, 2),), ((2, 3),)))
  panel(279, 37, [RHD], (
    (1, 1, 1, 1), (2, 2, 0, 0), (4, 0, 0, 0), (4, 4, 0, 0), (4, 4, 4, 4),
  ), (((2, 0), (3, 1)), ((1, 0),), ((0, 1),), ((0, 2), (1, 3))))
})

// 4 至 64 卡采用表 3-11 的数据，子图 (b) 中更大规模的耗时由本节公式计算。
#let allreduce-times = execution-figure(260, {
  let rows = csv("/experiments/3.4.2/results.csv", row-type: dictionary)
  let mib = 1024 * 1024
  let sizes = (64 * 1024, mib, 8 * mib, 32 * mib, 128 * mib)
  let ranks = (4, 8, 16, 32, 64, 128, 256, 512, 1024)
  let time-us(p, bytes, algo) = {
    if p <= 64 {
      let row = rows.find(r => r.algorithm == algo and int(r.ranks) == p and int(r.input_bytes) == bytes)
      return float(row.estimate_us)
    }
    // 卡数为 2 的整数次幂，分片等长。RHD 的接收确认不单独计时。
    let ring = algo == "ring"
    let syncs = if ring { 4 * (p - 1) + 2 } else { 4 * calc.log(p, base: 2) }
    let sent = 2 * (p - 1) * bytes / p
    let local = if ring { bytes / p } else { bytes }
    // 节点间 25 GB/s，节点内 28 GB/s，分别折合 25000 和 28000 字节/μs。
    syncs * 10 + sent / 25000 + local / 28000
  }
  let ochre = rgb("#a45317")
  let pen(algo) = 1.2pt + if algo == "ring" { blue } else { ochre }
  let marker(x, y, algo) = if algo == "ring" {
    at(x - 1.9, y - 1.9, circle(radius: 1.9pt, fill: blue))
  } else {
    at(x - 2.1, y - 2.1, circle(radius: 2.1pt, fill: white, stroke: 1pt + ochre))
  }
  for (x, algo, name) in ((150, "ring", [Ring]), (227, "rhd", [RHD])) {
    wire(x, 7, x + 25, 7, stroke: pen(algo))
    marker(x + 12.5, 7, algo)
    cell(x + 28, 0, 30, 14, name)
  }

  let top = 37
  let bottom = 210
  let panel(left-x, w, fixed-ranks, ticks, xlabel, title) = {
    let xs = if fixed-ranks { sizes } else { ranks }
    let labels = if fixed-ranks {
      ([64~KB], [1~MB], [8~MB], [32~MB], [128~MB])
    } else { ranks.map(p => [#p]) }
    // 两图均采用对数坐标，以保留小数据量及小规模下的耗时差异。
    let x(v) = left-x + w * calc.log(v / xs.first()) / calc.log(xs.last() / xs.first())
    let lo = calc.log(ticks.first())
    let hi = calc.log(ticks.last())
    let y(t) = bottom - (bottom - top) * (calc.log(t) - lo) / (hi - lo)
    cell(left-x - 31, 15, 83, 16, [预估总耗时/μs])
    for t in ticks {
      at(left-x - 33, y(t) - 7, box(width: 28pt, height: 14pt,
        align(right + horizon, text(size: 9pt, [#t]))))
      wire(left-x, y(t), left-x + w, y(t), stroke: 0.45pt + rgb("#cdd6dc"))
    }
    wire(left-x, top, left-x, bottom, stroke: 0.65pt + ink)
    wire(left-x, bottom, left-x + w, bottom, stroke: 0.65pt + ink)
    for (i, v) in xs.enumerate() {
      wire(x(v), bottom, x(v), bottom + 3, stroke: 0.6pt + ink)
      cell(x(v) - 17, bottom + 4, 34, 13, text(size: 9pt, labels.at(i)))
    }
    for algo in ("rhd", "ring") {
      let points = xs.map(v => {
        let (p, bytes) = if fixed-ranks { (8, v) } else { (v, 32 * mib) }
        (x(v), y(time-us(p, bytes, algo)))
      })
      for i in range(1, points.len()) {
        wire(..points.at(i - 1), ..points.at(i), stroke: pen(algo))
      }
      for (u, v) in points { marker(u, v, algo) }
    }
    cell(left-x, 228, w, 14, xlabel)
    cell(left-x, 245, w, 15, title)
  }
  panel(32, 170, true, (100, 200, 500, 1000, 2000, 5000, 10000, 20000),
    [单卡输入量], [(a) 固定参与卡数为 8])
  panel(257, 173, false, (2000, 3000, 4000, 6000, 10000, 20000, 30000, 50000),
    [参与卡数], [(b) 固定单卡输入量为 32~MB])
})
