// ============================================================
//  《数字电路与逻辑设计实验》课程实验报告（实验六）
//  题目：可控 PWM 信号应用电路的设计与实现
//        —— 多模式 LED 彩灯（含异步呼吸灯）
// ============================================================

#set document(title: "可控PWM信号应用电路——多模式LED彩灯控制电路的设计与实现", author: "")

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
    可控 PWM 信号应用电路的设计与实现
  ]
  #v(0.25em)
  #text(font: ("SimHei", "STHeiti", "Heiti SC"), size: 13pt)[
    —— 多模式 LED 彩灯（含异步呼吸灯）
  ]
]
#v(0.6em)

// ------------------------------------------------------------
//  1、实验任务要求
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[1、实验任务要求])

本实验基于实验板上的 16 个 LED（`led[15:0]`，对应 LD15 \~ LD0，高电平点亮），设计一个由按键控制的
多模式 LED 彩灯控制电路。系统时钟为 1 MHz（`clk`），使用 BTN0 按键（`key`，按下为高电平）切换
工作模式，每按一次按键工作模式在 0 → 1 → 2 → 3 → 0 之间循环。电路需在同一硬件上实现 *走马灯*、
*幕布*、*同步呼吸* 三种基本模式，并在此基础上加入个人新增拓展的 *异步呼吸灯* 模式，要求各模式
行为清晰、切换稳定、亮度过渡平滑。具体任务要求如下：

#set list(indent: 1em)
- *模式 0 —— 走马灯*：单个 LED 在 LD15 \~ LD0 之间往返点亮（`one_hot`），从 LD15 移动至 LD0 后
  折返，每 0.25 s 移动一格（步进周期 `STEP_CYCLES` = 250000 个时钟周期）。
- *模式 1 —— 幕布（窗帘）模式*：从中间 LD7、LD8 向两侧逐格展开点亮，到达两端后再从两端向中间
  逐格收拢熄灭（`curtain_value`，`curtain_phase` 取值 0 \~ 7 为展开阶段、8 \~ 15 为收拢阶段），
  同样每 0.25 s 推进一步。
- *模式 2 —— 同步呼吸灯*：16 个 LED 共用同一路 PWM 信号同步呼吸，亮度级在 0 \~ 1000 之间往返
  （`breath_level`），每 2 ms 调整一级（`BREATH_STEP_CYCLES` = 2000 个时钟周期），渐亮约 2 s、
  渐暗约 2 s。PWM 周期为 1000（`PWM_PERIOD`），对应 1 kHz 的刷新频率，`pwm_cnt` 小于当前亮度级
  时点亮，占空比越大平均亮度越高。
- *模式 3 —— 异步呼吸灯（个人新增拓展功能）*：将 16 个 LED 按颜色分为 4 组（红 LD15 \~ LD12、
  黄 LD11 \~ LD8、绿 LD7 \~ LD4、蓝 LD3 \~ LD0），各组采用相位依次错开的三角波亮度
  （`triangle_level`，相位偏移分别为 0、250、500、750），形成此起彼伏、互不同步的呼吸效果。
  亮度相位 `async_phase` 在 0 \~ 1999 之间循环，每 2 ms 推进一步，整个呼吸周期约 4 s
  （`ASYNC_PHASE_MAX` = 2000）；相邻颜色组的呼吸相位错开约 0.5 s，即整周期的 1/8。
- *按键与模式切换*：`key` 经两级同步寄存器降低亚稳态后进行 20 ms 消抖
  （`DEBOUNCE_CYCLES` = 20000 个时钟周期），并以上升沿检测触发模式切换；每次切换模式时复位全部
  过程状态，保证各模式从确定的初始状态开始运行。

其中 *模式 3 异步呼吸灯为本人在基本要求之外自行新增的拓展功能*，开源教程仅包含走马灯、幕布与
同步呼吸三种模式。

// ------------------------------------------------------------
//  2、设计思路及框图
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[2、设计思路及框图])

=== 2.1 总体设计思路

本电路以工作模式寄存器 `mode_sel` 为核心状态机，由单一按键 `key` 驱动状态在 0 → 1 → 2 → 3 → 0
之间循环切换，对应走马灯、幕布、同步呼吸、异步呼吸四种工作模式。整体采用「按键处理进程」与
「主控制进程」双进程结构：前者负责把外部按键安全地转换为一次干净的模式切换脉冲，后者依据
`mode_sel` 的当前取值执行对应的显示算法，并最终将内部寄存器 `led_reg` 经组合赋值输出至
`led[15:0]`，高电平点亮。所有显示效果统一由 1 MHz 时钟 `clk` 在上升沿驱动，各类时间参数均通过
对时钟周期的整数分频常量精确定义。具体设计要点如下：

- *按键同步与消抖、边沿检测与模式切换*：原始按键 `key` 先经 `key_meta`、`key_sync` 两级同步
  寄存器采样，以降低跨时钟域引入的亚稳态风险；随后比较 `key_sync` 与候选值 `key_candidate`，
  一旦候选值发生变化即清零计数器 `debounce_cnt`，在保持稳定后计满 `DEBOUNCE_CYCLES`
  （= `CLK_FREQ_HZ`/50 = 20000，即 20 ms）方更新稳定电平 `key_stable`。再通过 `key_stable` 与
  历史值 `key_prev` 比较实现上升沿检测，当 `key_stable` 为 `'1'` 且 `key_prev` 为 `'0'` 时，
  判定为一次有效按下，使 `mode_sel` 递增一档（在模式 3 时回绕至 0），从而保证每按一次仅切换一次模式。
- *切换时的状态复位*：主控制进程通过比较 `mode_sel` 与 `mode_last` 判别模式是否发生变化。当二者
  不等时，先把 `mode_last` 更新为当前模式，并将全部过程状态一次性复位至初值，包括步进计数器
  `step_cnt`、走马灯位置 `walk_pos` 与方向 `walk_dir`、幕布相位 `curtain_phase`、PWM 计数器
  `pwm_cnt`、亮度计数器 `breath_cnt`、亮度级 `breath_level` 与方向 `breath_dir`、异步相位
  `async_phase` 以及输出寄存器 `led_reg`，确保每次进入新模式都从确定的初始状态开始，避免残留
  状态造成的显示错乱。
- *模式 0 走马灯*：调用 `one_hot` 函数，根据 `walk_pos` 生成仅单个 LED 点亮的独热码。`step_cnt`
  计满 `STEP_CYCLES`（= `CLK_FREQ_HZ`/4 = 250000，即 0.25 s）后步进一格，`walk_pos` 在 LD15 \~
  LD0 之间往返移动，并借助 `walk_dir` 在到达两端时翻转移动方向，形成单灯往返扫描的效果。
- *模式 1 幕布*：调用 `curtain_value` 函数，依据相位 `curtain_phase`（0 \~ 15）计算点亮区间的左右
  边界。`curtain_phase` 在 0 \~ 7 阶段表示从中间 LD7、LD8 向两侧逐格展开点亮，8 \~ 15 阶段表示从
  两端向中间逐格收拢熄灭，同样每 `STEP_CYCLES`（0.25 s）步进一相，到达相位 15 后回绕至 0 周而复始。
- *模式 2 同步呼吸*：16 个 LED 共用同一路 PWM。`pwm_cnt` 在 0 \~ 999 之间循环，当 `pwm_cnt` 小于
  亮度级 `breath_level` 时全部点亮，否则全部熄灭。亮度计数器 `breath_cnt` 每计满
  `BREATH_STEP_CYCLES`（= `CLK_FREQ_HZ`/500 = 2000，即 2 ms）调整一级亮度，`breath_level` 在
  `breath_dir` 控制下于 0 \~ `BREATH_MAX_LEVEL`（= 1000）之间三角形升降，渐亮约 2 s、渐暗约 2 s，
  呈现 16 灯同步呼吸。
- *模式 3 异步呼吸*：将 16 个 LED 按颜色分为四组（红 LD15 \~ LD12、黄 LD11 \~ LD8、绿 LD7 \~ LD4、
  蓝 LD3 \~ LD0），各组由 `triangle_level` 函数依据公共相位 `async_phase` 与各自相位偏移（红 0、
  黄 250、绿 500、蓝 750，即 `BREATH_MAX_LEVEL` 的 0、1/4、1/2、3/4）独立计算三角波亮度，并分别
  与 `pwm_cnt` 比较驱动对应位段。`async_phase` 每 `BREATH_STEP_CYCLES`（2 ms）步进一步，在 0 \~
  `ASYNC_PHASE_MAX`−1（= 1999）间循环，整周期约 4 s；由于完整呼吸周期为 2000 个相位步，相邻颜色
  组的呼吸相位依次错开 1/8 周期（250 步，约 0.5 s），形成此起彼伏的异步呼吸效果。
- *PWM 生成原理*：呼吸类模式的亮度调节均基于脉宽调制。计数器 `pwm_cnt` 以 `PWM_PERIOD`（= 1000）
  为周期循环计数，PWM 频率为 `CLK_FREQ_HZ`/`PWM_PERIOD` = 1 kHz，远高于人眼闪烁感知阈值；通过
  「`pwm_cnt` 小于亮度级则点亮，否则熄灭」的比较关系控制占空比，亮度级越大、点亮时间占比越高，
  LED 的平均亮度也越高，从而实现连续可控的亮度变化与平滑的呼吸观感。

=== 2.2 模块划分及电路框图

顶层实体 `led_breathing` 的端口与内部模块关系如下框图所示。按键经同步消抖产生模式选择信号
`mode_sel`，四个模式子模块在统一时钟下并行运算，再由输出选择逻辑按 `mode_sel` 选出一路灯型，
写入 `led_reg` 后驱动 16 路 LED。

#figure(
  caption: [图 2-1　多模式 LED 彩灯控制电路总体框图],
  block(breakable: false, width: 100%, {
    set par(first-line-indent: 0pt, leading: 0.55em)
    align(center)[
      // 输入端口
      #grid(
        columns: (3.4cm, 3.4cm),
        column-gutter: 1.2cm, align: center + horizon,
        io[clk（1 MHz 时钟）], io[key（BTN0 按键）],
      )
      #v(4pt)
      #dn
      #v(4pt)
      // 按键处理 → mode_sel
      #blk(w: 11cm)[按键同步消抖与模式切换模块\ （两级同步 + 20 ms 消抖 + 上升沿检测 → `mode_sel`：0 → 1 → 2 → 3 → 0）]
      #v(3pt)
      #text(size: 9pt, fill: luma(30%))[切换模式时（`mode_sel` ≠ `mode_last`）统一复位全部过程状态]
      #v(4pt)
      #text(size: 9pt)[`mode_sel`（模式选择）]
      #h(4pt)
      #dn
      #v(4pt)
      // 四个模式子模块
      #grid(
        columns: (1fr, 1fr, 1fr, 1fr),
        column-gutter: 6pt, align: center + horizon,
        blk(w: 100%)[模式 0\ 走马灯\ 0.25 s / 格],
        blk(w: 100%)[模式 1\ 幕布\ 中心展开 / 收拢],
        blk(w: 100%)[模式 2\ 同步呼吸\ PWM 1 kHz],
        blk(w: 100%)[模式 3\ 异步呼吸\ 四色组（新增）],
      )
      #v(4pt)
      #grid(columns: (1fr, 1fr, 1fr, 1fr), align: center, dn, dn, dn, dn)
      #v(2pt)
      #blk(w: 11cm)[输出选择 MUX（按 `mode_sel` 选择一路 16 位灯型）]
      #v(4pt)
      #dn
      #v(4pt)
      #blk(w: 7cm)[LED 驱动寄存器 `led_reg[15:0]`（时钟同步）]
      #v(4pt)
      #dn
      #v(4pt)
      #io(w: 8cm)[led[15:0]（LD0 \~ LD15，高电平点亮）]
    ]
  }),
)

// ------------------------------------------------------------
//  3、仿真波形图及波形分析
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[3、仿真波形图及波形分析])

为验证按键切换工作模式以及四种模式下 `led[15:0]` 输出与呼吸 PWM 的正确性，对顶层实体
`led_breathing` 进行功能仿真，激励信号为 1 MHz 时钟 `clk` 与模拟按键脉冲 `key`，观测模式寄存器
随按键的切换以及各模式对应的 LED 波形。

#figure(
  image("实验六仿真波形.png", width: 100%),
  caption: [图 3-1　按键切换模式及各模式 LED 输出仿真波形],
)

*波形分析：*

#set list(indent: 1em)
- *按键触发模式切换：* 波形顶部 `key` 信号呈窄脉冲，每个脉冲经两级同步寄存器 `key_meta` /
  `key_sync` 与 20 ms 消抖窗口（`DEBOUNCE_CYCLES` = 20000）后，在稳定值的上升沿（`key_stable` = 1
  且 `key_prev` = 0）触发一次 `mode_sel` 递增，循环 0 → 1 → 2 → 3 → 0。每次切换时所有过程状态
  （`step_cnt`、`walk_pos`、`curtain_phase`、`breath_level`、`async_phase`、`led_reg` 等）被复位，
  可见 `led[15:0]` 总线在脉冲后重新从初值起步。
- *走马灯（模式 0）取值：* 进入模式 0 后 `led[15:0]` 首先为 `0x8000`，即仅 LD15 点亮，为 `one_hot`
  走马灯的起始位置；随后每隔 `STEP_CYCLES` = 250000 个时钟周期（0.25 s）移动一格，单个点亮位由
  LD15 \~ LD0 往返移动，波形上表现为总线值按 0.25 s 的步长逐拍变化。
- *幕布（模式 1）取值：* 切换到模式 1 后 `led[15:0]` 由中间向两侧展开。仿真中先后出现 `0x0180`
  （LD8、LD7 点亮，`curtain_phase` = 0 的起亮态）与 `0x03C0`（LD9 \~ LD6 点亮，向两侧展开一步）
  等取值，与 `curtain_value` 函数 phase 0 \~ 7 展开、8 \~ 15 收拢的设计一致，同样以 0.25 s 为
  一步推进。
- *阶梯上升的亮度状态：* 波形中部可见缓慢逐级递增的阶梯信号，对应 `breath_level`（模式 2）与
  `async_phase`（模式 3）。二者均每隔 `BREATH_STEP_CYCLES` = 2000 个周期（2 ms）递增一级，
  `breath_level` 在 0 \~ 1000 间往返、对应约 2 s 渐亮加约 2 s 渐暗；`async_phase` 在 0 \~ 1999 间
  循环、整周期约 4 s，为四组颜色相位错开的三角波亮度提供相位基准。
- *PWM 呼吸的密集翻转：* 波形右侧 `led[15:0]` 出现密集的黑白交替条纹，反映进入呼吸模式后 `pwm_cnt`
  在 0 \~ 999 间循环、以「`pwm_cnt` 小于亮度级」为条件控制 LED 通断所产生的 1 kHz
  （1 MHz / `PWM_PERIOD` = 1000）PWM 高速翻转。随亮度级增大，点亮区段（占空比）随之展宽，对应
  平均亮度的逐步提升，即呼吸效果。

综上，仿真波形中 `key` 脉冲触发的模式切换次序、各模式下 `led[15:0]` 的取值与步进节奏，以及
`breath_level` / `async_phase` 阶梯递增和 1 kHz PWM 的密集翻转，均与设计预期完全一致，表明按键
消抖、模式切换与四种 LED 显示 / 呼吸功能的逻辑实现正确。

// ------------------------------------------------------------
//  4、故障及问题分析
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[4、故障及问题分析])

#set enum(numbering: "(1)", indent: 1em)

+ *按键抖动与亚稳态导致单次按键多档跳变。* 机械按键在闭合瞬间存在毫秒级抖动，且 `key` 与系统时钟
  异步，直接采样会引入亚稳态，可能在一次按压中被识别为多次上升沿，使 `mode_sel` 一次跨过若干模式。
  解决办法是在按键通道上设置两级同步寄存器 `key_meta`、`key_sync` 降低亚稳态概率；随后以候选值
  `key_candidate` 变化即清零 `debounce_cnt` 的方式构成 `DEBOUNCE_CYCLES`（20 ms）稳定窗口，电平
  持续稳定后才更新 `key_stable`；最后用 `key_stable` = 1 且 `key_prev` = 0 的上升沿检测触发切换，
  确保每次按压只产生一次 0 → 1 → 2 → 3 → 0 的模式递进。

+ *模式切换时残留状态导致画面错乱。* 各模式共用 `step_cnt`、`walk_pos`、`curtain_phase`、
  `pwm_cnt`、`breath_level`、`async_phase` 等状态信号，若切换时不清零，上一模式遗留的计数与位置
  会使新模式从中途畸形画面起步。解决办法是引入 `mode_last` 记录上一拍模式，在主控制进程中以
  `mode_sel /= mode_last` 作为切换判据，命中时统一将全部过程状态与 `led_reg` 复位到初值
  （`walk_pos` 回到 15、`breath_dir` 回到变亮方向等），保证每种模式都从确定的起点开始运行。

+ *呼吸灯易出现肉眼可见闪烁，须合理选取 PWM 频率。* 呼吸效果依赖 PWM 调节占空比，若载波频率过低，
  亮度变化会被感知为周期性闪烁而非连续渐变。解决办法是取 `PWM_PERIOD` = 1000，在 1 MHz 时钟下
  得到 1 kHz 的 PWM 载波，远高于人眼视觉暂留的临界闪烁频率，使每一级亮度都呈现稳定均匀的发光；
  同时 `pwm_cnt` 在 0 \~ 999 间循环、`pwm_cnt` 小于亮度级时点亮，亮度级越大占空比越高，配合每
  2 ms（`BREATH_STEP_CYCLES`）调一级、共 1000 级，实现约 2 s 渐亮加 2 s 渐暗的平滑呼吸。

+ *幕布模式的中心对称与两端边界 phase 需精确处理。* 幕布要求从 LD7 / LD8 向两侧展开、到端后再
  从两端向中间收拢，展开段与收拢段的点亮区间随 `curtain_phase` 反向变化，边界处极易出现错位或
  漏点。解决办法是在 `curtain_value` 函数中按 phase 分段计算点亮区间：phase 在 0 \~ 7（展开）时取
  `left_limit = 7 - phase`、`right_limit = 8 + phase`，phase 在 8 \~ 15（收拢）时取
  `left_limit = phase - 7`、`right_limit = 22 - phase`，再以 `i` 落在 `[left_limit, right_limit]`
  区间内点亮，从而保证两端到中心始终关于 LD7 / LD8 对称且边界无毛刺。

+ *异步呼吸的四个颜色组需均匀错开相位。* 模式 3 要求红、黄、绿、蓝四组形成此起彼伏的异步呼吸，
  若相位分配不当，会显得杂乱而非有序流动。解决办法是用统一的三角波亮度函数
  `triangle_level(phase, offset)`，对同一 `async_phase` 施加四个等间隔相位偏移——红 `offset` = 0、
  黄 250、绿 500、蓝 750，即最高亮度级 `BREATH_MAX_LEVEL`（= 1000）的 0、1/4、1/2、3/4，对应整个
  呼吸周期（`ASYNC_PHASE_MAX` = 2000）的 0、1/8、1/4、3/8；由此四组亮度峰值依次相差 250 个相位步
  （即 1/8 周期、约 0.5 s），配合每 2 ms 推进一步、整周期约 4 s，得到错落有致、循环平滑的异步
  呼吸效果。

// ------------------------------------------------------------
//  5、实验总结
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[5、实验总结])

本实验以 `led_breathing` 为顶层实体，围绕「可控 PWM + 多模式状态机」的思路，在一片 16 路 LED
（`led[15:0]`，LD15 \~ LD0 高电平点亮）上实现了走马灯、幕布、同步呼吸与异步呼吸四种工作模式，
并以单个 `key` 按键完成 0 → 1 → 2 → 3 → 0 的循环切换。通过本次设计与仿真，对状态机的模式管理、
PWM 调光的物理本质以及按键工程化处理有了系统性的理解，主要收获归纳如下：

#set enum(numbering: "1.", indent: 1em)

+ *状态机统一管理多模式*：以 `mode_sel` 作为模式寄存器，主控进程用 `case` 结构在四种模式间分支，
  各模式仅维护各自的状态变量（`walk_pos`、`curtain_phase`、`breath_level`、`async_phase` 等）。
  当检测到 `mode_sel /= mode_last` 即一次性复位 `step_cnt`、`pwm_cnt`、`led_reg` 等全部过程状态，
  保证每次切换都从确定的初态开始，避免残留状态导致显示异常。这种「集中分发、状态隔离、切换复位」
  的结构清晰且易于扩展。

+ *PWM 调光的本质是占空比即平均亮度*：模式 2、3 中，`pwm_cnt` 在 0 \~ 999 间循环构成周期为
  `PWM_PERIOD` = 1000 的 PWM 波，频率为 1 MHz / 1000 = 1 kHz，远高于人眼视觉暂留频率，因而看不到
  闪烁。当 `pwm_cnt` 小于亮度级时点亮、否则熄灭，亮度级越大则高电平占空比越大、LED 平均亮度越高。
  把亮度级在 0 \~ `BREATH_MAX_LEVEL`（1000）间连续升降，即可让灯「呼吸」。这让我直观理解了用纯
  数字逻辑实现模拟亮度感的原理。

+ *统一时基与计数器分频*：全部时序均以 1 MHz 系统时钟为唯一时基，再由计数器分频得到各级节拍——
  `STEP_CYCLES` = 250000 对应走马灯 / 幕布每步 0.25 s，`BREATH_STEP_CYCLES` = 2000 对应每 2 ms
  调一级亮度，从而同步呼吸渐亮约 2 s、渐暗约 2 s，异步呼吸整周期（`ASYNC_PHASE_MAX` = 2000 步）
  约 4 s。这种「单一时钟 + 多级计数分频」的方法既节省资源，又保证各节拍严格同源、相位可控。

+ *按键的同步与消抖具有重要工程意义*：按键经 `key_meta`、`key_sync` 两级同步寄存器，先把异步输入
  打两拍以降低亚稳态风险；随后用 `DEBOUNCE_CYCLES` = 20000 实现 20 ms 消抖窗口，候选值一旦变化即
  重置 `debounce_cnt`，稳定满 20 ms 才更新 `key_stable`；最后由 `key_stable` = 1 且 `key_prev` = 0
  的上升沿检测确保「一次按下只切换一次模式」。这让我体会到：机械按键的抖动与跨时钟域亚稳态若不
  处理，会直接破坏状态机的可靠性。

+ *个人新增异步呼吸的相位错开收获*：作为拓展功能，我将 16 路 LED 按颜色分为红（LD15 \~ LD12）、
  黄（LD11 \~ LD8）、绿（LD7 \~ LD4）、蓝（LD3 \~ LD0）四组，用同一相位变量 `async_phase` 配合
  `triangle_level` 三角波亮度函数，分别施加 0、250、500、750 的相位偏移（每级为最高亮度级
  `BREATH_MAX_LEVEL` 的 1/4、对应整周期的 1/8），使四组呼吸节奏依次错开约 0.5 s、此起彼伏、
  错落有致。这一拓展加深了我对「同一时基下用相位调度产生丰富视觉效果」的理解，也锻炼了将抽象
  时序参数映射为实际显示行为的设计能力。

综上，本电路在仿真中各模式时序与切换行为均与设计预期一致，按键消抖与模式循环稳定可靠，PWM 呼吸
效果平滑无可见闪烁，仿真验证通过，达到了本次实验的全部要求。

// ------------------------------------------------------------
//  6、VHDL 代码（含注释）
// ------------------------------------------------------------
#heading(level: 1, numbering: none, text(size: 14pt)[6、VHDL 代码（含注释）])

顶层模块 `led_breathing`，包含按键同步消抖与模式切换，以及走马灯、幕布、同步呼吸、异步呼吸四种
模式的显示逻辑与 PWM 调光，关键之处均加有注释。

#raw(read("led_breathing_utf8.vhd"), lang: "vhdl", block: true)
