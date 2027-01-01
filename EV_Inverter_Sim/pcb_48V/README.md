# 48 V 自制逆变板的低压仿真

所有命令都在这个文件夹里运行（MATLAB R2026a，需要 Simscape Electrical）。

| 想做什么 | 命令 | 时间 |
|---|---|---|
| 列出能看的工况 | `pcb_plot` | 几秒 |
| 看一个工况的波形 | `pcb_plot('V4')` | 几秒 |
| 看 24 V 开关边沿 | `pcb_plot('sw')` | 几秒 |
| 现跑一个工况并画图 | `pcb_plot(pcb_case('Vdc',48,'M',0.4,'Rload',1e6))` | 半分钟到两分钟 |
| 现跑一个电机工况 | `pcb_plot(pcb_case('Vdc',48,'M',0.227,'f1',30,'motor',1,'TL',0))` | 一分钟左右 |
| 仿真电机启动 | `pcb_motor_ramp;` | 几秒 |
| 重跑全部 16 个工况 | 先移走 `results/pcb_cases.csv`，再 `pcb_study` | 约 15 分钟 |

`pcb_study` 会跳过已经完成的工况。`pcb_motor_ramp` 不带参数时会覆盖 `results/motor_ramp.mat`。

- `PCB_48V_fast.slx`：理想开关加导通电阻，接电阻负载，日常用这个。
- `PCB_48V_motor.slx`：同一块板，接 GM4108H 电机。
- `PCB_48V.slx`：详细模型，1 ms 约算 80 秒，只用来看开关边沿，不要直接运行整个周期。
- `PCB_48V_leg.slx`：单桥臂，用来算 `loss_table.csv`。
- `pcb_case.m`：全部参数，每个都标了出处（原理图、手册、实物、假设）。
- `build_pcb.m`：重新生成模型，会覆盖同名 `.slx`。

工况编号：V1–V4 是 12 V、24 V 空载核对；N1、N2 是 48 V 空载；R1、R2 是 48 V 电阻负载；G1、G4、G6 是 24 V 电机；G2 是 48 V 电机但程序不改；G3、G5、G7 是 48 V 电机且调制度减半；G8 是 48 V 电机带 0.147 Nm。

电机电阻：2026-12-31 起按实测的线间 9.4 Ω 计算（每相 4.7 Ω），G1–G8 和 `motor_ramp.mat` 已重跑。以前按手册的 11.1 Ω 计算，旧结果只保存在作者电脑，也可在 GitHub 历史记录 `b9d3251` 中查看。空载和电阻负载的工况不受影响。

## 12 V、24 V、48 V 对比（2026-12-31）

`pcb_study3` 用同一组工况跑三种母线电压，结果在 `results_3V`，和 `results` 分开；图在 `all_figures/3V`。12 V 和 24 V 用实测母线电压 11.57 V 和 23.13 V。

| 文件 | 内容 |
|---|---|
| `cases_3V.csv` | 29 个工况的结果，编号如 `12V_nl_SVPWM100`（空载，M = 1.00）、`24V_mot_20Hz`（电机） |
| `noload_vs_measured.csv` | 空载线电压：实测和仿真 |
| `cases_3V_before_calibration.csv`、`motor_ramp_3V_before_calibration.mat` | 电机参数校准前的结果，用来比较 |
| `motor_ramp_3V.mat` | 校准后的电机启动过程 |
| `scope_*.mat`、`spectrum_*.csv` | 空载时一个基波周期的桥臂电压、滤波后电压（0.1 µs 一点）和频谱 |

空载电压没有用实测校准，所以和实测的比较是独立的。电机的磁链和摩擦由 12 V 速度闭环实测的 M 反推，所以 12 V 电机结果和实物一致属于校准，不算独立验证。24 V 和 48 V 带电机没有实测。

48 V 接电机前必须先改单片机程序里的电压设置。仿真中程序不改、30 Hz、不加负载时，电机铜损约 22 W。

**GitHub 版说明：** `results_3V` 里只有 CSV，没有 `.mat` 原始波形（约 134 MB）。波形图可以直接在 `all_figures/3V` 看。要重新生成波形，先移走 `cases_3V.csv`（否则程序会认为已经算完而跳过），再运行 `pcb_study3`，约 30 分钟，然后可以用 `pcb_plot('24V_mot_20Hz')` 看波形。两个 `motor_ramp_3V*.mat` 不由 `pcb_study3` 生成，所以在 GitHub 版里不能用 `fig_3V` 重画启动对比图。`progress_3V.ps1` 显示计算进度。

**English:** `results_3V` holds the summary tables and spectra for the same cases at 12, 24 and 48 V. The raw waveforms are not included. The motor flux and friction were fitted to the 12 V closed-loop measurements, so the 12 V motor results are not an independent check. There is no motor measurement at 24 or 48 V.

示波器实测和 12 V 空载仿真的比较在 `results_scope`，先看里面的 `README.md`；图由 `all_figures/fig_scope.m` 画。

**English:** `results_scope` compares oscilloscope measurements with the simulation at 12 V without a load.

## 带负载电流 THD：测试前的仿真（2027-01-01）

三只 4.7 Ω 电阻接成星形，或电机每相串一只 4.7 Ω，在 12 V 和 24 V 下算出测试时应看到的电流和 THD。**这些是仿真值，还没有实测。**

- `pcb_load_plan.m`：仿真 16 个带负载工况，结果在 [`results_load`](results_load)。已算完的工况会跳过。
- `load_scope.m`：读示波器 CSV（放在仓库最外层的 `Oscilloscope_Data/Load` 文件夹，也可以写完整路径），算出电流和 THD 并画图。要等实测以后才能用。
- `load_thd.m`：计算 THD 的规则，仿真和实测用同一个。

> **English:** Simulation of 16 load cases at 12 V and 24 V, prepared for a planned current THD test with 4.7 Ω resistors. Nothing has been measured with a load yet. `load_scope.m` will process the oscilloscope files after the test.

## 电路来源 / Source of the circuit

模型按这块板的原理图搭建。原理图、PCB 布局和制作均由作者完成，参考了 bnnbnn 的开源项目[“基于UCC21520的三相逆变器”](https://oshwhub.com/bnnbnn/project_dbbpudvy)（GPL 3.0）。

The model follows the schematic of this board. The author drew the schematic, laid out the circuit board and built it, with reference to the open-source project linked above (by bnnbnn, GPL 3.0).
