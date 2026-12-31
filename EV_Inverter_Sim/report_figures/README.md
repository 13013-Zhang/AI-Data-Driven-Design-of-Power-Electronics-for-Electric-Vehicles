# 报告图 / Report figures

`make_figures.m` 用 MATLAB 重画报告里的图（共 13 张，公开版画 12 张），只读取结果文件，图片写入 `figures/`（会覆盖同名图片）。在本文件夹运行：

`make_figures.m` redraws the report figures (12 of 13 in this public version) from the result files and writes them to `figures/`, replacing files with the same name. Run it in this folder:

```matlab
make_figures
```

- 需要 `feedback_experiment/` 里的结果，仓库中已包含。 / It needs the results in `feedback_experiment/`, which are included.
- 含电路板布局的那张图（`pcb`）和布局截图 `pcb_layout.png` 没有放在这里，运行时会自动跳过，所以这里只有 12 张图。 / The figure with the board layout (`pcb`) and its picture `pcb_layout.png` are not included here. The program skips that figure, so 12 of the 13 figures are drawn here.
- `pcb_waveforms.csv` 是按示波器照片描点得到的，不是示波器直接导出的数据。只包含一相的栅极信号，测量时没有接母线。 / Traced from oscilloscope photos, not exported from the oscilloscope. It covers the gate signals of one phase, measured with the bus off.
- `pcb_switching.csv` 也是按示波器照片描点得到的：U 相开关节点和下管栅极，空载，母线约 23 V。 / Also traced from an oscilloscope photo: switching node and lower gate of phase U, without a load, bus about 23 V.
- `pcb_motor.csv` 是从录像中的屏幕读出的转速和调制比：12 V 母线，用手摩擦转子，每 0.2 秒一点。 / Speed and modulation index read from video of the display, every 0.2 s: 12 V bus, rotor braked by hand.
- `figures/` 里的图是英文的。`make_figures_zh` 把其中两张画成中文版，存到 `figures/zh/`，供中文首页使用。 / The figures are in English. `make_figures_zh` draws Chinese versions of two of them for the Chinese home page.
