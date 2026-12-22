// ============================================================
//  《数字电路与逻辑设计实验》课程实验报告
//  题目：可控 PWM 信号生成及应用电路的设计与实现
// ============================================================

#set document(title: "可控PWM信号生成及应用电路的设计与实现", author: "")

// ---------- 全局页面与字体设置 ----------
#set page(
  paper: "a4",
  margin: (top: 2.5cm, bottom: 2.5cm, left: 2.6cm, right: 2.6cm),
)

// 正文：英文 / 数字用 Times New Roman，中文用宋体
#set text(font: ("Cambria", "SimSun", "Songti SC"), size: 12pt, lang: "zh")
#set par(justify: true, leading: 1.0em, first-line-indent: (amount: 2em, all: true))

// 标题：英文 Times New Roman 加粗，中文用黑体
#show heading: set text(font: ("Cambria", "SimHei", "STHeiti"), weight: "bold")
#show heading: set block(above: 1.2em, below: 0.7em)
#show heading.where(level: 3): set text(size: 12.5pt)

// 行内 / 块状代码：Courier New（正式等宽字体）
#show raw: set text(font: ("Consolas", "Courier New", "Courier"), size: 10pt)

// 代码块样式（白底细边框，简洁正式）
#show raw.where(block: true): it => block(
  width: 100%,
  fill: white,
  stroke: 0.6pt + luma(40%),
  inset: 9pt,
  breakable: true,
  text(size: 8pt, it),
)

// 图标题样式（手动编号，仅显示标题正文，去掉自动“图/代码 N”前缀）
#show figure.caption: it => text(size: 10.5pt, it.body)
#set figure(gap: 0.6em)

// 框图辅助函数（黑白简洁风格）
// blk：功能模块，直角方框；io：输入/输出端口，圆角方框
#let blk(body, w: auto) = box(
  width: w,
  inset: 7pt,
  stroke: 0.8pt + black,
  fill: white,
  align(center + horizon, text(font: ("Cambria", "SimSun", "Songti SC"), size: 10pt, body)),
)
#let io(body, w: auto) = box(
  width: w,
  inset: (x: 8pt, y: 6pt),
  radius: 5pt,
  stroke: 0.8pt + black,
  fill: white,
  align(center + horizon, text(font: ("Cambria", "SimSun", "Songti SC"), size: 9.5pt, body)),
)
#let ar = text(size: 13pt)[$arrow.r$]
#let dn = text(size: 13pt)[$arrow.b$]

// ============================================================
//  封面
// ============================================================
#set page(numbering: none)

#v(4cm)
#align(center)[
  #text(font: ("SimHei", "STHeiti", "Heiti SC"), size: 26pt, weight: "bold")[
    《数字电路与逻辑设计实验》课程
  ]
  #v(0.8cm)
  #text(font: ("SimHei", "STHeiti", "Heiti SC"), size: 26pt, weight: "bold")[
    实验报告
  ]
]

#v(5cm)

#align(center)[
  #block(width: 8.5cm)[
    #set text(font: ("SimHei", "STHeiti", "Heiti SC"), size: 16pt)
    #set par(justify: false, first-line-indent: 0pt, leading: 1em)
    // 标签固定列宽、数值落在下划线上，三行冒号对齐
    #let label(s) = box(inset: (bottom: 3pt))[#s]
    #let blank(s) = box(width: 100%, inset: (bottom: 3pt), stroke: (bottom: 0.7pt))[#s]
    #grid(
      columns: (auto, 1fr),
      row-gutter: 1.8em,
      column-gutter: 0.3em,
      align: bottom,
      label[班级：], blank[2024211204],
      label[学号：], blank[2024210879],
      label[姓名：], blank[刘稣安],
    )
  ]
]

#pagebreak()

// ============================================================
//  正文
// ============================================================
#set page(numbering: "1")
#counter(page).update(1)

#align(center)[
  #text(font: ("SimHei", "STHeiti", "Heiti SC"), size: 18pt, weight: "bold")[
    可控 PWM 信号生成及应用电路的设计与实现
  ]
]
#v(0.6em)

// ------------------------------------------------------------
//  1、实验任务要求
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[1、实验任务要求])

本设计基于 FPGA 与 VHDL 硬件描述语言，实现一个占空比可控的 PWM（脉宽调制）信号发生及
应用电路。个人完成部分主要负责 *占空比设定（按键 + 矩阵键盘）* 与 *PWM 波形生成、显示输出*
等核心模块，具体任务要求如下：

#set list(indent: 1em)
- 以 1 MHz 时钟为基准，产生频率固定为 100 Hz（周期 10 ms）的 PWM 输出信号 `pwm_out`。
- PWM 占空比在 1% \~ 100% 范围内可调，调节步进为 1%。
- 提供两种占空比设定方式：
  - *4×4 矩阵键盘直接输入*：数字键 0\~9 逐位输入数值（最多 3 位），`*` 键清除当前输入，
    `#` 键确认；确认后数值自动限幅在 1\~100 之间。
  - *独立按键调节*（`btn_inc`）：支持 *短按一次加 1*；*长按连续加 1*（长按 0.5 s 后开始，
    其后每 0.1 s 自动加 1）。
- 占空比加到 100% 后再加 1 自动回卷到 1%，形成循环调节。
- 设置异步复位 `rst`（高电平有效），复位后占空比恢复为初始值 1%。
- 通过 8 位输出端口实时反映当前状态：`duty_value_vec` 输出已确认的占空比值，
  `disp_value_vec` 输出当前用于数码管显示 / 预览的数据。

// ------------------------------------------------------------
//  2、设计思路及框图
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[2、设计思路及框图])

=== 2.1 总体设计思路

整个电路以 *占空比寄存器 `duty_reg`* 为核心：键盘输入、按键调节两条数据通路最终都汇聚到
`duty_reg`，再由 PWM 生成模块根据 `duty_reg` 的值产生相应占空比的方波。其中：

- *时基分频*：由 1 MHz 时钟分频得到 1 ms 时基脉冲 `tick_1ms`，用于按键计时（短按 / 长按判定、
  长按自动重复）。计数器 `ms_div` 计满 1000（0\~999）产生一个 `tick_1ms` 脉冲。
- *边沿检测与消抖*：对按键 `btn_inc`、键盘脉冲 `key_pulse` 打一拍寄存，检测上升沿 / 释放沿，
  避免一次操作被重复采样；按键以 1 ms 周期采样并要求按下时间 ≥ 20 ms，实现软件消抖。
- *矩阵键盘输入处理*：将 4 位键值 `key_code_vec` 译码为 0\~9 数字、`*`(10)、`#`(15)。数字键
  按 “乘 10 加新值” 的方式逐位拼接为 `input_value`；`*` 清零；`#` 将输入限幅后写入 `duty_reg`。
- *按键调节*：在 1 ms 时基下统计按下时长 `press_ms`。释放且按下时长在 20\~500 ms 之间判为短按，
  占空比加 1；按下超过 500 ms 进入长按状态，立即加 1 并随后每 100 ms（`repeat_ms` 计满 100）
  自动加 1。加到 100 后回卷为 1。
- *PWM 生成*：周期计数器 `pwm_cnt` 在 0\~9999 间循环（10000 × 1 µs = 10 ms）。比较门限
  `high_count = duty_reg × 100`，当 `pwm_cnt < high_count` 时 `pwm_out` 为高，否则为低，
  从而使高电平占比恰为 `duty_reg`%。
- *显示输出*：当处于键盘输入态（`input_active = 1`）时显示当前预览输入值（限幅 100），
  否则显示已生效的 `duty_reg`，便于数码管实时呈现。

=== 2.2 模块划分及电路框图

顶层实体 `PWM_SIM_ALL` 的端口与内部模块关系如下框图所示。

#figure(
  caption: [图 2-1　PWM 信号发生电路总体框图],
  block(breakable: false, width: 100%, {
    set par(first-line-indent: 0pt, leading: 0.55em)
    align(center)[
      // 第一层：输入端口 → 第二层：输入处理模块
      #grid(
        columns: (3cm, 3cm, 3.6cm),
        column-gutter: 12pt, row-gutter: 7pt,
        align: center + horizon,
        io[clk (1 MHz)\ rst], io[btn_inc], io[key_code_vec\ key_pulse],
        dn, dn, dn,
        grid.cell(colspan: 2, blk(w: 100%)[时基分频 与\ 按键短 / 长按检测模块]),
        blk(w: 100%)[矩阵键盘\ 输入处理模块],
      )
      // 汇聚 → 占空比寄存器
      #v(5pt)
      #dn
      #v(4pt)
      #blk(w: 7cm)[占空比寄存器　duty_reg　(1 \~ 100)]
      // 扇出 → 输出处理 → 输出端口
      #v(4pt)
      #dn
      #v(6pt)
      #grid(
        columns: (4.2cm, 4.2cm),
        column-gutter: 1.4cm, row-gutter: 7pt,
        align: center + horizon,
        blk(w: 100%)[PWM 生成模块\ (10 ms 周期，比较输出)],
        blk(w: 100%)[显示输出 / 译码模块],
        dn, dn,
        io(w: 100%)[pwm_out], io(w: 100%)[duty_value_vec\ disp_value_vec],
      )
    ]
  }),
)

// ------------------------------------------------------------
//  3、仿真波形图及波形分析
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[3、仿真波形图及波形分析])

=== 3.1 占空比步进调节仿真

下图为占空比逐级递增的功能仿真。通过按键 / 键盘连续触发 “加 1” 操作，已确认占空比值
依次取 1%、2%、3%、4%、5%、6% …… 直至 13%，对应 `duty_value_vec` 数值逐级递增。

#figure(
  image("实验一.png", width: 100%),
  caption: [图 3-1　占空比步进递增（1% → 13%）仿真波形],
)

*波形分析：* 图中最上方为 1 MHz 时钟 `clk`；中部两组总线分别为 `duty_value_vec`
（已确认占空比）与 `disp_value_vec`（当前显示值），可见两者随每次 “加 1” 操作同步阶梯上升；
底部红色标注 1%、2%…13% 即为当前占空比读数。`pwm_out` 行随占空比增大，单个周期内的高电平
时间逐步加宽。由于截图时基远大于 PWM 周期（10 ms），单个周期被压缩，`pwm_out` 表现为密集脉冲串，
但其包络宽度随占空比增加而增大的趋势清晰可见，验证了步进调节与回卷逻辑的正确性。

=== 3.2 典型占空比 PWM 波形仿真

下图为占空比分别取 25%、50%、100% 三个典型值时的 PWM 输出波形。

#figure(
  image("实验二.png", width: 100%),
  caption: [图 3-2　25% / 50% / 100% 占空比 PWM 输出波形],
)

*波形分析：* 三段波形对应不同的 `duty_reg` 设定值。
- *25%*：每个 10 ms 周期内高电平约占 1/4，低电平约占 3/4，脉冲较窄；
- *50%*：高、低电平各占一半，输出为标准方波；
- *100%*：比较门限 `high_count = 100 × 100 = 10000`，恰好等于周期计数最大值，
  `pwm_out` 在整个周期内保持高电平，输出恒为 “1”。

实测高电平宽度与设定占空比严格成正比，且周期保持 10 ms（100 Hz）不变，说明
“周期计数器 + 比较门限” 的 PWM 生成方案工作正常，占空比线性可控。

// ------------------------------------------------------------
//  4、故障及问题分析
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[4、故障及问题分析])

#set enum(numbering: "(1)", indent: 1em)

+ *按键抖动导致占空比多加。* 机械按键在按下 / 释放瞬间存在抖动，若直接对电平计数会出现一次按键
  占空比连跳多格的现象。解决办法：利用 1 ms 时基对按键采样，并规定有效短按时长须 ≥ 20 ms
  （`press_ms >= 20`），小于该阈值的毛刺被忽略，相当于软件消抖。

+ *键盘一次按键被重复识别。* 初版直接用 `key_pulse` 电平触发，导致一次按键在高电平期间被多次采样，
  数字被重复输入。解决办法：对 `key_pulse` 打拍寄存为 `key_pulse_d`，仅在
  `key_rise = key_pulse and (not key_pulse_d)` 的上升沿时刻处理一次按键，保证 “一次按键、一次响应”。

+ *占空比越界 / 输入溢出。* 键盘可输入三位数（最大 999），但占空比物理上限为 100%。解决办法：在
  数字拼接时对 `next_input` 限幅到 999，并在 `#` 确认时统一钳位到 1\~100；按键加 1 在到达 100 后
  回卷为 1，避免寄存器溢出或非法占空比。

+ *长按手感不佳。* 若长按一启动就高速连加，调节过快难以停在目标值。解决办法：设置 0.5 s 长按启动
  延时（`press_ms = 499`）后再开始自动重复，且自动重复周期定为 0.1 s（`repeat_ms` 计满 100），
  兼顾 “短按精调、长按快调” 的体验。

+ *显示值与生效值不一致。* 键盘输入过程中希望预览正在输入的数字，但又不能误以为已生效。解决办法：
  引入 `input_active` 标志，输入态显示 `input_value`（限幅 100），非输入态显示已确认的 `duty_reg`，
  二者通过组合逻辑进程切换，确保显示语义清晰。

// ------------------------------------------------------------
//  5、实验总结
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[5、实验总结])

本次实验完成了可控 PWM 信号发生电路的设计、仿真与验证。通过本实验，主要收获与体会如下：

#set enum(numbering: "1.", indent: 1em)

+ *掌握了 PWM 的数字实现原理。* “周期计数器 + 比较门限” 是数字 PWM 的通用范式：周期由计数模值决定，
  占空比由比较门限与模值之比决定。本设计中 10000 个时钟（1 µs）构成 10 ms 周期，门限
  `duty_reg × 100` 使占空比恰为百分比值，结构简洁且线性可控。

+ *体会到时序设计中 “统一时基” 的重要性。* 将按键计时、长短按判定、自动重复都建立在统一的 1 ms 时基上，
  既避免了用主频直接计数带来的巨大计数器，又使各时间参数（20 ms、0.5 s、0.1 s）的设定直观可读。

+ *理解了边沿检测与消抖的工程意义。* 通过打拍取沿、设置最小有效时长，有效抑制了机械抖动和电平重复触发，
  这是从 “理论可行” 到 “实物可靠” 的关键一步。

+ *学会了多输入源的优先级与状态管理。* 键盘输入与按键调节共享同一个 `duty_reg`，借助 `input_active`、
  `digit_count` 等状态信号协调两条通路，并对所有写入做限幅 / 回卷保护，保证状态机始终处于合法状态。

+ *注意事项与经验教训：* 复位应使所有寄存器（计数器、标志位、输出）回到确定初值，避免上电不确定态；
  仿真时应针对边界值（1%、100%、回卷、越界输入）专门设计激励，才能充分暴露逻辑漏洞。仿真波形与设计
  预期一致，表明本设计功能正确、逻辑严谨，达到了实验要求。

// ------------------------------------------------------------
//  6、VHDL 代码（含注释）
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[6、VHDL 代码（含注释）])

顶层模块 `PWM_SIM_ALL`，包含时基分频、按键短 / 长按检测、矩阵键盘输入处理、PWM 生成与显示输出
等功能，关键之处均加有注释。

#raw(read("PWM_SIM_ALL.vhd"), lang: "vhdl", block: true)
