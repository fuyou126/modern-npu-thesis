#import "../deps.typ": outrageous, zh

// 用原生缩进对齐编号与续行，避免对目录中的章节编号重复测宽。
#let outline-link(entry, prefix, body, gap: 0.5em) = {
  if prefix == none { gap = 0pt }
  link(entry.element.location(), entry.indented(prefix, gap: gap, body))
}

// 目录页
#let outline-page(
  title: none,
  graduate: false,
  indent: auto,
  weight: ("bold", "regular", "regular"),
  fill: ([#repeat(gap: -2pt)[#text(zh(6.5))[·]]],),
  vspace: (1.25em, 1em),
  gap: (-0.5em, 0.5em),
) = {
  if indent == auto {
    // 各级缩进逐级累加，研究生目录的编号距版心左边界为 0、4、8.6 mm。
    indent = if graduate { (0mm, 4mm, 4.6mm) } else { (0em, 1.8em, 1.3em) }
  }
  [
    #heading(level: 1, outlined: false, title)

    #set outline(indent: level => indent.slice(0, calc.min(level + 1, indent.len())).sum())
    #show outline.entry: entry => {
      let entry-page-number = counter(page).at(entry.element.location()).first()
      let in-mainmatter-or-later = query(
        selector(label("__nwpu_mainmatter_start__")).before(entry.element.location()),
      ).len() > 0
      let page-display = if not in-mainmatter-or-later {
        numbering("I", entry-page-number)
      } else {
        numbering("1", entry-page-number)
      }
      let is-abstract = entry.element.body == [*Abstract*]

      if graduate {
        let body = if is-abstract { [ABSTRACT] } else { entry.body() }
        // 章编号末尾已有两个空格，按级别补足编号与标题之间的间距。
        let prefix-gap = (1.6pt, 6.5pt, 8.3pt).at(entry.level - 1)
        let content = [#body #box(width: 1fr, repeat[.]) #sym.wj#page-display]
        return outline-link(entry, entry.prefix(), content, gap: prefix-gap)
      }

      outrageous.show-entry(
        entry,
        font: (auto,),
        font-weight: weight,
        fill: fill,
        vspace: vspace,
        gap: gap,
        fill-right-pad: 0em,
        fill-align: false,
        body-transform: (level, prefix, body) => {
          if is-abstract { [ABSTRACT] }
        },
        page-transform: (level, page) => {
          set text(weight: "regular")
          page-display
        },
      )
    }

    #outline(title: none, depth: 3)
  ]
}

// 图目录、表目录共用正文题注和编号，按章分组。
#let float-outline-page(title, kind) = {
  heading(level: 1, title)

  show outline.entry: entry => context {
    let fig = entry.element
    if fig.counter.at(fig.location()).first() == 1 {
      v(0.8em)
    }

    // 原生前缀为「图/表 + 空格 + 编号」，在各自的目录中只保留编号。
    let number = entry.prefix().children.last()
    let dots = box(width: 1fr, align(right, repeat(gap: 0.5em)[.]))
    let page-number = box(width: 2em, align(right, entry.page()))
    let caption = h(0pt, weak: true) + entry.body()
    outline-link(entry, number, caption + h(0.3em) + dots + page-number)
  }

  pad(left: 1.5em, outline(title: none, target: figure.where(kind: kind)))
}
