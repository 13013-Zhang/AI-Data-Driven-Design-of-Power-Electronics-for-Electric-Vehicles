# 报告图 / Report figures

`make_figures.m` 用 MATLAB 重画报告里的 12 张图，只读取结果文件，图片写入 `figures/`（会覆盖同名图片）。在本文件夹运行：

`make_figures.m` redraws all 12 report figures from the result files and writes them to `figures/`, replacing files with the same name. Run it in this folder:

```matlab
make_figures
```

- 需要 `feedback_experiment/` 里的结果，仓库中已包含。 / It needs the results in `feedback_experiment/`, which are included.
- `pcb_layout.png` 是逆变器电路板的布局图。 / Layout of the inverter board.
- `pcb_waveforms.csv` 是按示波器照片描点得到的，不是示波器直接导出的数据。只包含一相的栅极信号，测量时没有接母线。 / Traced from oscilloscope photos, not exported from the oscilloscope. It covers the gate signals of one phase, measured with the bus off.
- `pcb_switching.csv` 也是按示波器照片描点得到的：U 相开关节点和下管栅极，空载，母线约 23 V。 / Also traced from an oscilloscope photo: switching node and lower gate of phase U, without a load, bus about 23 V.
