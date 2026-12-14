#import "chapter2.typ": execution-figure, cell, wire, flow-arrow, ink, blue, gray, local-fill, remote-fill

// 蓝色为昇腾拓扑、建模和调度模块，浅棕色为复用的执行引擎与网络后端。
#let comsim-architecture = execution-figure(219, {
  set par(leading: 5pt)
  let ochre = rgb("#855620")
  let pen = 0.8pt + ink
  let layer(x, y, w, h, name) = {
    cell(x, y, w, h, [], stroke: 0.6pt + gray, radius: 3pt)
    cell(x + 6, y + 3, 74, 15, text(fill: ink, weight: "bold", name))
  }
  let node(x, y, w, h, body, kind: "adapt") = {
    let (fg, bg) = if kind == "adapt" { (blue, local-fill) }
      else if kind == "base" { (ochre, remote-fill) }
      else { (gray, white) }
    cell(x, y, w, h, text(size: 9.5pt, body),
      fill: bg, stroke: 0.7pt + fg, radius: 2pt)
  }
  let note(x, y, w, body) = cell(x, y, w, 13, text(size: 9pt, body))
  layer(1, 1, 112, 184, [网络拓扑层])
  layer(125, 1, 314, 98, [工作负载处理层])
  layer(125, 127, 314, 58, [网络仿真调度层])

  node(12, 23, 90, 20, [集群拓扑参数], kind: "io")
  node(12, 61, 90, 32, [910B、910C \ 互连拓扑生成])
  node(12, 146, 90, 30, [路由计算与 \ 转发表生成])
  flow-arrow(57, 43, 57, 61)
  flow-arrow(57, 93, 57, 146)
  note(59, 110, 49, [拓扑文件])

  node(134, 22, 92, 19, [CSV 负载与通信域], kind: "io")
  node(134, 51, 92, 19, [HCCL 算法建模])
  node(134, 77, 92, 17, [已展开的 JSON 负载], kind: "io")
  node(250, 45, 84, 31, [SimAI \ 工作负载调度], kind: "base")
  node(358, 45, 72, 31, [逐卡时间线 \ 与分阶段耗时], kind: "io")
  flow-arrow(180, 41, 180, 51)
  flow-arrow(226, 56, 250, 56)
  wire(226, 85.5, 239, 85.5, stroke: pen)
  wire(239, 85.5, 239, 68, stroke: pen)
  flow-arrow(239, 68, 250, 68)
  flow-arrow(334, 60, 358, 60)

  node(134, 146, 92, 30, [NS-3 \ RoCE 逐包仿真], kind: "base")
  node(250, 146, 84, 30, [HCCL \ 原子操作调度])
  node(358, 146, 72, 30, [HCCS \ 时延带宽模型])
  flow-arrow(102, 161, 134, 161)
  flow-arrow(273, 76, 273, 146)
  flow-arrow(311, 146, 311, 76)
  note(209, 106, 62, [原子操作序列])
  note(314, 106, 56, [算子完成])
  for (a, b) in ((250, 226), (334, 358)) {
    flow-arrow(a, 154, b, 154)
    flow-arrow(b, 168, a, 168)
  }

  node(59, 204, 19, 10, [])
  note(80, 202, 90, [需要实现的模块])
  node(189, 204, 19, 10, [], kind: "base")
  note(209, 202, 74, [复用的仿真模块])
  node(303, 204, 19, 10, [], kind: "io")
  note(324, 202, 57, [输入与输出])
})

// 交换网络只画交换设备，接入同一设备的 NPU 在正文中按服务器编号展开。
#let roce-topologies = execution-figure(241, {
  let brown = rgb("#89571d")
  let border = (paint: gray, thickness: 0.6pt, dash: (2.4pt, 1.8pt))
  let mark(x, y, body, w: 38, top: false) = {
    cell(x - w/2, y - 7.5, w, 15, text(size: 9pt, body),
      stroke: 0.7pt + if top { brown } else { blue },
      fill: if top { remote-fill } else { local-fill }, radius: 2pt)
  }
  let cross(xs, y, us, v) = {
    for x in xs {
      for u in us { wire(x, y, u, v, stroke: 0.78pt + blue) }
    }
  }
  let caption(x, y, name) = cell(x, y, 214, 15, name)
  for offset in (0, 226) {
    let leaves = (27, 80, 134, 187).map(x => x + offset)
    let spines = (56, 158).map(x => x + offset)
    let y = if offset == 0 { 12 } else { 46 }
    cross(leaves, 82, spines, y)
    if offset > 0 {
      cross(spines, y, spines, 10)
      for x in spines { mark(x, 10, [Core], w: 44, top: true) }
    }
    for x in spines { mark(x, y, [Spine], w: 44, top: offset == 0) }
    for x in leaves { mark(x, 82, [Leaf]) }
  }
  caption(0, 96, [(a) Spine-Leaf])
  caption(226, 96, [(b) Core-Spine-Leaf])

  // k = 4 时，每个 Pod 内的两台汇聚交换机各连一组核心交换机。
  let cores = (27, 74, 140, 187)
  for (i, left) in (3, 116).enumerate() {
    let pair = (left + 24, left + 71)
    cell(left, 153, 95, 67, [], stroke: border, radius: 3pt)
    cross(pair, 194, pair, 166)
    for (j, x) in pair.enumerate() {
      cross((x,), 166, cores.slice(2*j, 2*j + 2), 126)
      mark(x, 166, [汇聚])
      mark(x, 194, [边缘])
    }
    cell(left, 204, 95, 14, text(size: 9pt, [Pod #i]))
  }
  for x in cores { mark(x, 126, [核心], top: true) }
  caption(0, 226, [(c) FatTree])

  // g = 2, r = 3, h = 1 时，去重后的全局链路连接组内序号相同的路由器。
  let global-pen = (paint: brown, thickness: 1pt, dash: (4pt, 2pt))
  let ys = (138, 167, 196)
  let xs = ((246, 283, 246), (420, 383, 420))
  for (i, y) in ys.enumerate() {
    wire(xs.first().at(i), y, xs.last().at(i), y, stroke: global-pen)
  }
  for (g, left) in (229, 366).enumerate() {
    let pts = xs.at(g).zip(ys)
    cell(left, 121, 71, 99, [], stroke: border, radius: 3pt)
    for (i, p) in pts.enumerate() {
      for q in pts.slice(i+1) { wire(..p, ..q) }
    }
    for (i, p) in pts.enumerate() { mark(..p, [R#(g*3+i)], w: 24) }
    cell(left, 204, 71, 14, text(size: 9pt, [组 #g]))
  }
  cell(301, 148, 64, 14, text(size: 9pt, fill: brown, [组间链路]))
  caption(226, 226, [(d) DragonFly])
})

// 两幅子图分别使用 128 卡 Spine-Leaf 拓扑文件中的实际节点编号。
#let routing-failures = execution-figure(238, {
  let fault = rgb("#a42e26")
  let brown = rgb("#855620")
  let dashed = (paint: gray, thickness: 1pt, dash: (4pt, 2.2pt))
  let box-node(x, y, name, kind: "npu") = {
    let (w, color, bg) = if kind == "npu" { (52, ink, white) }
      else if kind == "roce" { (62, brown, remote-fill) }
      else { (62, blue, local-fill) }
    cell(x - w/2, y - 9, w, 18, text(size: 9.5pt, name),
      fill: bg, stroke: 0.8pt + color, radius: 2pt)
  }
  let outage(x, y) = {
    for sign in (-1, 1) {
      wire(x - 4, y - sign * 4, x + 4, y + sign * 4, stroke: 1.8pt + fault)
    }
  }
  let note(x, y, w, body, color: ink) = cell(x, y, w, 14,
    text(size: 9.5pt, fill: color, body))
  let switches = (125, 220, 315)
  // (a) 源卡到 Leaf 的唯一上行失效，旁路需同机另一张卡参与转发。
  wire(30, 15, 410, 15, stroke: 1.15pt + ink)
  wire(30, 15, 30, 56, stroke: dashed)
  wire(30, 56, 82, 56, stroke: dashed)
  wire(82, 56, 125, 15, stroke: dashed)
  box-node(30, 15, [NPU 0])
  box-node(410, 15, [NPU 8])
  box-node(30, 56, [NPU 1])
  for (x, name) in switches.zip(([Leaf], [Spine], [Leaf])) {
    box-node(x, 15, name, kind: "roce")
  }
  outage(75, 15)
  note(33, 28, 43, [HCCS], color: gray)
  cell(0, 81, 440, 15, [(a) 910B 跨服务器通信中NPU 0的 RoCE 接入链路故障])

  // (b) 0 和 8 同属超节点 0，分别接入不同的一级 HCCS 交换机。
  for (y, pen) in ((116, 1.15pt + ink), (179, dashed)) {
    wire(30, 147.5, 94, y, stroke: pen)
    wire(94, y, 346, y, stroke: pen)
    wire(346, y, 410, 147.5, stroke: pen)
  }
  box-node(30, 147.5, [NPU 0])
  box-node(410, 147.5, [NPU 8])
  for (i, x) in switches.enumerate() {
    box-node(x, 116, ([L1 Switch], [L2 Switch], [L1  Switch]).at(i), kind: "hccs")
    box-node(x, 179, ([Leaf], [Spine], [Leaf]).at(i), kind: "roce")
  }
  outage(172.5, 116)
  cell(0, 194, 440, 15, [(b) 910C 同一超节点内跨节点通信中 HCCS 上行链路故障])

  wire(58, 229, 86, 229, stroke: 1.15pt + ink)
  note(88, 222, 63, [正常路径])
  wire(168, 229, 196, 229, stroke: dashed)
  note(198, 222, 94, [禁止的绕行路径])
  outage(321, 229)
  note(330, 222, 57, [故障位置])
})

// 上图按 Op 类型给出推进条件。下图从左上方开始，沿回路逐流处理队首。
#let hccl-scheduling = execution-figure(278, {
  set par(leading: 4.5pt)
  let ochre = rgb("#855620")
  let node(x, y, w, h, body, kind: "op") = {
    let (fg, bg) = if kind == "op" { (blue, local-fill) }
      else if kind == "event" { (ochre, remote-fill) }
      else { (gray, white) }
    cell(x, y, w, h, text(size: 9.5pt, body),
      stroke: 0.7pt + fg, fill: bg, radius: 2pt)
  }
  let edge(x, y, u, v) = wire(x, y, u, v, stroke: 0.8pt + ink)
  let caption(y, body) = cell(0, y, 440, 15, body)

  node(1, 32, 80, 32, [Workload \ 取当前 Op])
  node(365, 32, 74, 32, [推进至 \ 下一条 Op])
  edge(81, 48, 97, 48)
  edge(97, 11, 97, 76)
  edge(348, 11, 348, 89)
  flow-arrow(348, 48, 365, 48)
  for y in (11, 37, 76) { flow-arrow(97, y, 112, y) }
  node(112, 1, 94, 20, [计算操作])
  node(112, 27, 94, 20, [wait 操作])
  node(112, 53, 94, 46, [通信操作 \ Op::issue\_comm])
  for (i, body) in (
    [计入指定的计算时长], [目标通信已完成],
    [非阻塞通信已发起], [阻塞通信已完成],
  ).enumerate() {
    let y = 11 + 26 * i
    flow-arrow(206, y, 226, y)
    node(226, y - 10, 106, 20, body, kind: "plain")
    edge(332, y, 348, y)
  }
  caption(104, [(a) 工作负载中各类操作的推进条件])

  node(1, 129, 82, 32, [集合通信参数 \ 与通信域], kind: "plain")
  node(99, 129, 93, 32, [algo\_operator \ 分片与收发配对])
  node(208, 129, 103, 32, [提取本卡操作序列 \ rank\_operations])
  node(327, 129, 112, 32, [构造 SingleFlow \ 按所属执行流入队])
  for x in (83, 192, 311) { flow-arrow(x, 145, x + 16, 145) }
  flow-arrow(383, 161, 383, 189)
  node(327, 189, 112, 32, [HcclFlowScheduler \ 逐流取队首操作])
  edge(327, 205, 310, 205)
  edge(310, 181, 310, 229)
  edge(183, 181, 183, 229)
  for (i, body) in ([流间与跨卡同步], [HCCS 定时事件], [RoCE 逐包仿真]).enumerate() {
    let y = 181 + 24 * i
    flow-arrow(310, y, 294, y)
    node(199, y - 9, 95, 18, body, kind: "event")
    edge(199, y, 183, y)
  }
  flow-arrow(183, 205, 167, 205)
  node(94, 189, 73, 32, [操作完成 \ 更新流状态])
  flow-arrow(94, 205, 64, 205)
  cell(59, 174, 40, 14, text(size: 9pt, [各流结束]))
  node(1, 189, 63, 32, [本卡算子 \ 执行结束], kind: "plain")
  edge(130, 221, 130, 250)
  edge(130, 250, 383, 250)
  flow-arrow(383, 250, 383, 221)
  cell(204, 243, 105, 14, text(size: 9pt, [继续调度就绪的执行流]), fill: white)
  caption(263, [(b) 集合通信的分解与原子操作的调度（以 CSV 输入为例）])
})
