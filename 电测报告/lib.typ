#import "cover.typ": generate-cover

#let experiment-report(
  title: "",
  semester: "",
  name: "",
  student-id: "",
  class: "",
  date: "",
  body,
) = {
  set page(
    paper: "a4",
    margin: (top: 2.54cm, bottom: 2.54cm, left: 3.18cm, right: 3.18cm),
  )
  set text(
    font: ("Times New Roman", "SimHei"),
    size: 12pt,
    weight: "regular",
    lang: "zh",
  )
  set par(
    first-line-indent: (amount: 2em, all: true),
    leading: 1.45em,
    justify: true,
  )

  generate-cover(
    title,
    semester,
    class,
    name,
    student-id,
    date,
  )

  // 封面之后重置页码，并设置带有“第 n 页”模板的格式
  set page(numbering: "第 1 页")
  counter(page).update(1)

  show figure.caption: it => {
    text(font: ("Times New Roman", "FangSong"), size: 9pt)[#it.body]
  }

  show heading.where(level: 1): it => [
    #align(center)[
      #v(10pt)
      #par(first-line-indent: (amount: 0em, all: true))[
        #text(font: ("Times New Roman", "SimHei"), size: 16pt, weight: "bold")[#it.body]
      ]
      #v(16pt)
    ]
  ]

  show heading.where(level: 2): it => [
    #counter(heading.where(level: 2)).step()
    #counter(heading.where(level: 3)).update(0)
    #let num = counter(heading.where(level: 2)).get().at(0)

    #align(left)[
      #v(4pt)
      #par(first-line-indent: (amount: 0em, all: true))[
        #text(font: ("Times New Roman", "SimHei"), size: 14pt, weight: "bold")[
          #numbering("一、", num)
          #it.body
        ]
      ]
      #v(4pt)
    ]
  ]

  show heading.where(level: 3): it => [
    #counter(heading.where(level: 3)).step()
    #let two-head = counter(heading.where(level: 2)).get().at(0)
    #let num = counter(heading.where(level: 3)).get().at(0)

    #align(left)[
      #par(first-line-indent: (amount: 2em, all: true))[
        #text(font: ("Times New Roman", "SimHei"), size: 12pt, weight: "bold")[
          #numbering("1.1", two-head, num)
          #it.body
        ]
      ]
      #v(2pt)
    ]
  ]

  show raw.where(block: true): block => [
    #pad(left: 2.5em)[
      #block
    ]
  ]

  body
}
