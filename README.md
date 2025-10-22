# 差分放大器实验报告（LaTeX）

本仓库包含一份可直接编译的中文 LaTeX 模板 `main.tex`，用于撰写“差分放大器的设计与调测报告”。结构按四部分组织：

1. 静态调测  
2. 测量差模电压放大倍数  
3. 测量差模输入电阻  
4. 测量传输特性

## 编译方法（Windows / PowerShell）

建议安装 TeX Live 或 MiKTeX，并使用 XeLaTeX 编译（模板使用 `ctexart` 中文文档类）。

```powershell
# 进入工作目录
Set-Location d:\desktop\electric2

# 用 XeLaTeX 编译（建议执行两次以稳定目录/引用）
xelatex -interaction=nonstopmode main.tex
xelatex -interaction=nonstopmode main.tex
```

编译成功后，生成 `main.pdf`。

## 模板要点
- 中文支持：`ctexart`（无需额外配置字体）。
- 常用宏包：`siunitx`（单位）、`booktabs`（表格）、`hyperref`（跳转）、`amsmath`（公式）。
- 已预置：数据表格、关键公式（差模增益/输入电阻/传输特性）、误差分析框架、结论占位。
- 单端与双端增益公式均已给出，按你的接法选择填写。

## 推荐填写顺序
1. 在“实验设备与准备”“静态调测”中填入电源、电阻、静态工作点；
2. 在“差模电压放大倍数”表格中粘贴示波器读数并计算 \(A_d\)；
3. 在“差模输入电阻”中根据串联源电阻法公式计算 \(r_{id}\)；
4. 在“传输特性”中粘贴 X–Y 曲线或逐点数据，标注线性区；
5. 在“结果与结论”汇总关键数值与相对误差。

## 常见问题
- `! LaTeX Error: File 'ctexart.cls' not found.`  
  安装 TeX Live / MiKTeX，或用其包管理器安装 `ctex` 宏集；然后用 XeLaTeX 重新编译。

- 图片插入  
  将图像放在 `d:\desktop\electric2\fig\`，取消模板中相应 `\includegraphics` 的注释并替换文件名。

- 负载/探头影响  
  测试时尽量使用高阻/1×或 10×探头并保持两侧对称，避免明显改动等效负载。

## 许可证
仅用于教学与学习目的，报告内容请按你的实测数据如实填写。
