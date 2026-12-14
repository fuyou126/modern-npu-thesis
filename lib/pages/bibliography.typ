#import "../deps.typ": format-authors, punctuation-for, terms-for

#let is-other-entry(entry) = {
  let raw-type = lower(str(entry.raw-entry-type))
  let fields = entry.fields
  let subtype = lower(str(fields.at("entrysubtype", default: "")))
  let note = lower(str(fields.at("note", default: "")))
  let mark = str(fields.at("mark", default: fields.at("usera", default: "")))
  let medium = str(fields.at("medium", default: ""))
  let url = str(fields.at("url", default: fields.at("howpublished", default: "")))

  (
    raw-type == "other"
      or subtype == "other"
      or note == "other"
      or (raw-type in ("misc", "unknown") and url != "" and mark == "" and medium == "")
  )
}

#let render-custom-patent(entry, punct) = {
  let fields = entry.fields
  let owner = format-authors(entry.parsed-names, entry.lang)
  let title = fields.at("title", default: "")
  let country = fields.at("location", default: fields.at("address", default: ""))
  let patent-number = fields.at("number", default: fields.at("call-number", default: ""))
  let publish-date = fields.at("date", default: fields.at("issued", default: fields.at("year", default: "")))

  let body = []
  if owner != "" {
    let o = if type(owner) == str { owner.trim(regex("[.．]"), at: end) } else { owner }
    body += [#o#punct.period ]
  }
  body += [#title]
  body += [[P]#punct.period ]
  if country != "" {
    body += [#country#punct.colon]
  }
  if patent-number != "" {
    body += [#patent-number]
  }
  if patent-number != "" and publish-date != "" {
    body += [#punct.comma]
  }
  if publish-date != "" {
    body += [#publish-date]
  }
  body += [#punct.period #entry.ref-label]
  body
}

// BibTeX 页码经解析后可能使用短横线或连接号。保持整个页码范围同一行。
#let graduate-pages(pages) = box(str(pages).replace("--", "-").replace("–", "-"))

#let render-custom-conference(entry, graduate: false, punct) = {
  let fields = entry.fields
  let lang = entry.lang
  let author = format-authors(entry.parsed-names, lang)
  let editor-names = entry.parsed-names.at("editor", default: ())
  let editor = if editor-names.len() > 0 { format-authors((author: (), editor: editor-names), lang) } else { "" }
  let title = fields.at("title", default: "")
  let proceedings-title = fields.at("booktitle", default: fields.at("titleaddon", default: ""))
  let location = fields.at("location", default: fields.at("address", default: ""))
  let publisher = fields.at("publisher", default: fields.at("institution", default: ""))
  let year = str(fields.at("year", default: fields.at("date", default: "")))
  let pages = str(fields.at("pages", default: "")).replace("--", "-")
  let in-prefix = terms-for(lang).at("in-word") + punct.semicolon

  let body = []
  if author != "" {
    let a = if type(author) == str { author.trim(regex("[.．]"), at: end) } else { author }
    body += [#a#punct.period ]
  }
  body += [#title]
  if graduate {
    body += [[C]#punct.period ]
    if proceedings-title != "" {
      body += [#proceedings-title#punct.period ]
    }
  } else {
    body += [[A]#punct.period ]
    body += [#in-prefix]
    if editor != "" {
      let e = if type(editor) == str { editor.trim(regex("[.．]"), at: end) } else { editor }
      body += [#e#punct.period ]
    }
    if proceedings-title != "" {
      body += [#proceedings-title]
      body += [[C]#punct.period ]
    }
  }
  if location != "" {
    body += [#location#punct.colon]
  }
  if publisher != "" {
    body += [#publisher]
  }
  if publisher != "" and year != "" {
    body += [#punct.comma]
  }
  if year != "" {
    body += [#year]
  }
  if pages != "" {
    if graduate {
      body += [#punct.colon#graduate-pages(pages)#punct.period #entry.ref-label]
    } else {
      body += [#punct.period #pages#punct.period #entry.ref-label]
    }
  } else {
    body += [#punct.period #entry.ref-label]
  }
  body
}

// 研究生范文按 [J] 著录期刊与 arXiv 预印本，保留 DOI 并显式注明预印本来源。
#let render-graduate-journal(entry, punct) = {
  let f = entry.fields
  let title = f.at("title", default: "")
  let year = str(f.at("year", default: ""))
  let doi = f.at("doi", default: "")
  if title == "" or year == "" { return entry.labeled-rendered }

  let authors = format-authors(entry.parsed-names, entry.lang).trim(regex("[.．]"), at: end)
  let body = [#authors#punct.period #title#box("[J]")#punct.period ]
  if entry.entry-type == "preprint" {
    let archive = f.at("archiveprefix", default: f.at("eprinttype", default: ""))
    let id = f.at("eprint", default: "")
    if lower(archive) != "arxiv" or id == "" { return entry.labeled-rendered }
    body += [arXiv preprint #("arXiv:" + id)#punct.comma#year#punct.period]
  } else {
    let journal = f.at("journal", default: f.at("journaltitle", default: ""))
    if journal == "" { return entry.labeled-rendered }
    let volume = str(f.at("volume", default: ""))
    let issue = str(f.at("number", default: f.at("issue", default: "")))
    let pages = f.at("pages", default: "")
    if entry.lang == "zh" and issue.contains(regex("^[1-9]$")) {
      issue = "0" + issue
    }
    body += [#journal#punct.comma#year]
    if volume != "" { body += [#punct.comma#volume] }
    if issue != "" { body += [#punct.lparen#issue#punct.rparen] }
    if pages != "" { body += [#punct.colon#graduate-pages(pages)] }
    body += [#punct.period]
  }
  if doi != "" {
    body += [ #link("https://doi.org/" + doi, [DOI: #doi])#punct.period]
  } else if entry.entry-type == "article" and f.at("url", default: "") != "" {
    body += [ #link(f.url, f.url)#punct.period]
  }
  [#body #entry.ref-label]
}

#let render-custom-other(entry, punct) = {
  let fields = entry.fields
  let author = format-authors(entry.parsed-names, entry.lang)
  let title = fields.at("title", default: "")
  let publish-date = str(fields.at("date", default: fields.at("year", default: fields.at("issued", default: fields.at("updated", default: "")))))
  let cited-date = str(fields.at("urldate", default: fields.at("accessed", default: "")))
  let url = str(fields.at("url", default: fields.at("howpublished", default: "")))

  let body = []
  if author != "" {
    let a = if type(author) == str { author.trim(regex("[.．]"), at: end) } else { author }
    body += [#a#punct.period ]
  }
  if title != "" {
    body += [#title#punct.period ]
  }
  let slash = if punct.period == "．" { "／" } else { "/" }
  if publish-date != "" {
    body += [#publish-date]
    if cited-date != "" {
      body += [#slash#cited-date]
    }
    body += [#punct.period ]
  } else if cited-date != "" {
    body += [#slash#cited-date#punct.period ]
  }
  if url != "" {
    body += [#url#punct.period #entry.ref-label]
  } else {
    body += [#entry.ref-label]
  }
  body
}

#let render-custom-standard(entry, punct) = {
  let fields = entry.fields
  let lang = entry.lang
  let drafter = format-authors(entry.parsed-names, lang, allow-anonymous: false)
  let standard-number = str(fields.at("number", default: fields.at("serial-number", default: "")))
  let title = fields.at("title", default: "")
  let location = fields.at("location", default: fields.at("address", default: ""))
  let publisher = fields.at("publisher", default: fields.at("institution", default: ""))
  let year = str(fields.at("year", default: fields.at("date", default: "")))

  let body = []
  if drafter != "" {
    let d = if type(drafter) == str { drafter.trim(regex("[.．]"), at: end) } else { drafter }
    body += [#d#punct.period ]
  }
  if standard-number != "" and title != "" {
    body += [#(standard-number + punct.comma + str(title))]
  } else if standard-number != "" {
    body += [#standard-number]
  } else if title != "" {
    body += [#title]
  }
  if location == "" and publisher == "" and year == "" {
    body += [[S]#punct.period #entry.ref-label]
    return body
  }

  body += [[S]#punct.period ]
  if location != "" {
    body += [#location]
    if publisher != "" {
      body += [#punct.colon]
    } else if year != "" {
      body += [#punct.comma]
    } else {
      body += [#punct.period #entry.ref-label]
      return body
    }
  }
  if publisher != "" {
    body += [#publisher]
    if year != "" {
      body += [#punct.comma]
    } else {
      body += [#punct.period #entry.ref-label]
      return body
    }
  }
  if year != "" {
    body += [#year#punct.period #entry.ref-label]
  } else {
    body += [#entry.ref-label]
  }
  body
}

// 逐类型 + par-indent 三分支渲染器（供主参考文献表与 bib-list 共用，单一来源）。
// par-indent: "first-line" | "none" | 其它(悬挂/box)。
#let gb7714-entries-renderer(graduate: false, par-indent: "none") = (entries) => {
  let render-one = (entry, punct) => {
    if graduate and entry.entry-type in ("article", "preprint") {
      render-graduate-journal(entry, punct)
    } else if entry.entry-type == "patent" {
      render-custom-patent(entry, punct)
    } else if entry.entry-type == "inproceedings" or entry.entry-type == "conference" {
      render-custom-conference(entry, graduate: graduate, punct)
    } else if is-other-entry(entry) {
      render-custom-other(entry, punct)
    } else if entry.entry-type == "standard" {
      render-custom-standard(entry, punct)
    } else {
      entry.labeled-rendered
    }
  }
  for entry in entries {
    let punct = punctuation-for(entry.lang)
    if par-indent == "first-line" {
      set par(first-line-indent: (amount: 2em, all: true))
      [[#entry.order]#h(0.5em)#render-one(entry, punct)]
    } else if par-indent == "none" {
      set par(hanging-indent: 0em, first-line-indent: (amount: 0em, all: true))
      [[#entry.order]#h(0.5em)#render-one(entry, punct)]
    } else if graduate {
      // 序号右对齐，续行起点与作者左端一致。
      let number-width = 20pt
      let gap = 5.4pt
      set par(leading: 11.9pt, spacing: 14.5pt, hanging-indent: number-width + gap, first-line-indent: 0pt)
      [#box(width: number-width, align(right)[\[#entry.order\]])#h(gap)#render-one(entry, punct)]
    } else {
      set par(hanging-indent: 2.5em, first-line-indent: (amount: 0em, all: true))
      [#box(width: 2em, align(right)[\[#entry.order\]])#h(0.5em)#render-one(entry, punct)]
    }
    parbreak()
  }
}
