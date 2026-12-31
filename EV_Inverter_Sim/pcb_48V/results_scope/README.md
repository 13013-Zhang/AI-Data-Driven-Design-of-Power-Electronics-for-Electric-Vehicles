# 12 V 空载：示波器实测和仿真

原始数据（7 组，每组 CH1、CH2 各一个 CSV，约 450 MB）只保存在作者电脑的 `Oscilloscope_Data`，没有放到 GitHub。分析和画图：在 `all_figures` 里运行 `fig_scope`；加 `true` 会重新读 CSV，GitHub 版不能用。图在 `all_figures/scope`（中文）和 `all_figures/en/scope`（英文）。

测量条件：CH1 = U 相，CH2 = V 相，地线夹接母线负端；20 MSa/s，50 ms；没接电机。万用表量的母线电压：第 0 组 11.66 V，第 1 到 6 组 11.55 V。

| 内容 | 性质 |
|---|---|
| 桥臂电压、线电压（CH1 减 CH2）、滤波后电压和它们的频谱 | 实测 |
| `simulated` 列 | 仿真（12 V 空载 4 个工况），按 11.55/11.57 换算到实测母线 |
| `WTHD`、`THDi_…` | 推算，没有测电流。每相电阻 4.7 ohm（实测的一半线间电阻），每相电感 2 mH 是假设，另给 1 mH 和 4 mH；没有计入反电动势 |

要注意的地方：

- 两个通道的增益差约 1%（10 kHz 分量之比 1.008 到 1.010）。所以电压比较的可信程度大约是 1%，不能说准到 0.3%。
- 滤波后单个通道对母线负端有很大的 10 kHz 共模电压。两个通道增益不同，相减后会剩一点，使第 6 组的电压 THD 显示为 1.77%。把增益调成一致后是 0.65%，仿真是 0.66%。`measured_gain_matched` 列就是调整后的结果。
- 低次谐波（5、7 次等）都小于基波的 0.35%，实测和仿真的单项大小不一致，电流 THD 在滤波后主要由它们决定，所以那里只能说同一量级。
- 这是空载结果。接上负载后死区的影响会变，不能用它证明带载 THD。

| 文件 | 内容 |
|---|---|
| `measured_vs_simulated.csv` | 每组的基波、THD、各开关频率附近的谐波和推算的电流 THD |
| `spectrum_*.csv` | 50 Hz 到 100 kHz 的实测和仿真频谱（有效值） |
| `channel_gain_ratio.csv` | 两个通道的增益比 |
| `scope_spectra.mat` | 画图用的中间数据 |

## English summary

Oscilloscope measurements compared with the simulation, 12 V supply (11.55 V measured), no motor or load.

- **Measured:** voltages of phases U and V, before and after the output filter, and their spectra up to 100 kHz.
- **Calculated, not measured:** all current THD values. They assume 2 mH per phase (1 and 4 mH are also given) and use 4.7 Ω per phase, half the measured resistance between motor wires. Back-EMF is not included.
- The two oscilloscope channels differ in gain by about 1%, so the voltages agree within about 1%, not better. `measured_gain_matched` gives the results after matching the two gains.
- After the filter, single harmonics do not agree closely. All are below 0.35% of the fundamental for the 5th, 7th and other low orders.
- The results do not validate THD under load.
- The original files (about 450 MB) are not included.
