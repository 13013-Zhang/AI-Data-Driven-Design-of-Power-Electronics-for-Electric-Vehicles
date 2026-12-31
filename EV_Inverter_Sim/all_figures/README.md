# 全部仿真波形和对比图

> **GitHub 版说明：** 这里只有图片和程序，没有高压工况的原始波形（`data/*.mat`，约 300 MB）。
>
> | 命令 | 能否直接用 |
> |---|---|
> | `fig_results`、`fig_48V`、`fig_scope`、`wave_cases`、`wave_design` | 可以直接用（`wave_design` 会启动仿真） |
> | `fig_scope(true)` | 需要示波器原始 CSV（约 450 MB），GitHub 版没有 |
> | `fig_3V` | 需要 `pcb_48V/results_3V` 里的 `.mat` 波形，GitHub 版没有，运行时会跳过；图已在 `3V/` 和 `en/3V/` |
> | `model_pics`、`model_pics('en')` | 可以直接用，重新导出 Simulink 模型截图 |
> | `fig_hv_wave`、`make_all` | 先运行 `hv_wave_run`（18 个工况，约 7 分钟） |
> | `wave_fig`、`wave_compare` | 先运行 `wave_run("main_086")` 生成要看的工况，编号可以换；或运行 `wave_run` 生成全部 165 个（较慢，约需 300 MB 空间） |
>
> **English:** English figures and a short guide are in [`en/`](en).

每张图都有中文和英文两份，文件名相同：中文在本文件夹的各个分类里，英文在 `en/` 的同名分类里（例如 `3V/three_voltages_summary.png` 和 `en/3V/three_voltages_summary.png`）。两份只有文字不同，数据、曲线和坐标范围相同。全部对照见 `figure_language_pairs.csv`。

所有正式高压对比工况都有波形图，一共 165 个工况。编号和 `results` 里 CSV 的 `case` 列一致。

| 编号 | 内容 | 图片位置 |
|---|---|---|
| `main_001` 到 `main_120` | 8 种器件、5 种调制、3 种工况（RL 负载；4000 rpm、150 Nm；10000 rpm、100 Nm） | `all_cases/` |
| `fsw_01` 到 `fsw_30` | 开关频率 5、8、15、20、30 kHz（10 kHz 在 main 里） | `all_cases/` |
| `val_01` 到 `val_15` | 同一工况用模型 A 和模型 B 各跑一次，画在同一张图里 | `all_cases/` |
| 整套对比 | 按调制方式、器件、工况、开关频率排好的对比图 | `compare_sets/` |

自制板在 12 V、24 V、48 V 下的对比图在 `3V/`，画图程序是 `fig_3V.m`。

12 V 空载的示波器实测和仿真比较在 `scope/`（中文）和 `en/scope/`（英文），画图程序是 `fig_scope.m`。

48 V 器件（simos100）的转矩按功率缩小：4000 rpm 时 5 Nm，10000 rpm 时 3.33 Nm。它是 5 kW 的模型，不是自制的 48 V 板；自制板的图在 `48V/`。

## 自己做对比

```matlab
cd('本文件夹')
T = wave_cases;                                   % 全部工况清单
T(T.dev=="sic1200" & T.op=="4000rpm",:)           % 按条件查编号
wave_compare(["main_080" "main_086" "main_089"])  % 几个工况并排，存到 my_compare
wave_compare(["main_086" "fsw_19"],'',true)       % 在窗口里打开，可以放大，不存文件
wave_fig("main_086",true)                         % 在窗口里打开一个工况
wave_design('dataset',1234)                       % 画 3000 个 AI 训练设计中的任意一个
wave_design('opt',57)                             % 画 160 个优化设计中的任意一个（默认 4000 rpm、150 Nm）
wave_design('opt',57,10000,100)                   % 换转速和转矩
```

`wave_design` 会返回编号，例如 `dataset_1234`，这个编号也可以放进 `wave_compare`。`wave_run` 可以重跑正式工况；已有数据的会跳过，中断后重新运行会接着跑。

坐标范围：在 `all_cases` 里，母线电压和负载工况都相同的图使用同一套范围，六步方波单独用一套，因为它的电流和波动大得多。在对比图里，同一行的范围都相同。

`data/check_official.csv` 是这次重跑和正式结果的逐个核对。

---

# 第一批图片和画图程序

图片都是仿真结果。只有文件名带 `measured` 的图和 `results/13` 右图含实测数据，其中 `13` 的实测来自论文，不是自己的 PCB。

| 文件夹 | 内容 | 画图程序 |
|---|---|---|
| `48V/` | 自制 48 V 板：16 个工况的波形、实测对比、带载汇总、电机启动、开关损耗 | `fig_48V` |
| `high_voltage/` | 18 个高压工况的波形和频谱，另有 4 张对比图 | `fig_hv_wave` |
| `results/` | 已有指标数据：损耗、THD、结温、频率、数据集、AI 误差、优化、敏感性 | `fig_results` |
| `../report_figures/figures/` | 以前已有的 12 张图（没有重复画） | `../report_figures/make_figures.m` |

## 怎么用

```matlab
cd('本文件夹')
make_all                 % 重画全部图，中英文各存一份，不启动仿真
setenv('FIG_LANG','en')  % 之后只画英文；'zh' 只画中文；'' 两种都画
fig_hv_wave({'D4'})      % 只画一个高压工况
hv_wave_run              % 重跑高压仿真；已有数据的工况会跳过
```

图里的英文由 `af_en.m` 里的中英对照表自动替换。新图有新的中文时，在表里加一行；没有翻译到的文字，画图时会用红字提示。

要加新的高压工况，在 `hv_cases.m` 加一行，再运行 `hv_wave_run` 和 `fig_hv_wave`。波形数据在 `data/`。

## 高压工况编号

没有写明的都是 SVPWM、10 kHz、电机负载、4000 rpm、150 Nm。

| 编号 | 工况 |
|---|---|
| D1 到 D6 | 400、800、1000 V 的 IGBT 和 SiC |
| M1 到 M4 | 800 V SiC：六步方波、SPWM、THIPWM、DPWM（SVPWM 就是 D4） |
| S1、S2、S3 | 800 V SiC：20 Nm 轻载；10000 rpm、100 Nm；20 kHz |
| R1、R2、R3 | 400、800、1000 V SiC 接 RL 负载 |
| B1、B2 | 模型 B（Simscape）：400 V IGBT、800 V SiC |

## 看图时注意

- 相电压等于桥臂对母线负端的电压减去三相平均值。平均值曲线在一个开关周期内取平均；六步方波不取平均。
- DPWM（M4）的平均电压上有小尖角，出现在某一相开始或停止开关的时刻，是取平均的窗口跨过切换点造成的，不是真实的电压尖峰。
- `compare_modelA_B.png` 中间一列的电流差主要来自两个模型开关时刻的微小错位（对齐时只能按基波相位平移），不是平均电流的差别。
- 高压模型的开关是理想的，看不到电压尖峰和振荡。
- 六步方波的波形是控制修正后重新仿真的（2026 年 12 月 31 日）。原来电流里最大约 60 A 的直流偏置是角度环不稳定造成的，现在已经消除到基波幅值的 2% 以内。
- `48V/switching_edges_measured_vs_simulated.png`：实测点是从示波器截图上读的，中间用虚线连接，不是完整的采样波形。
- `48V/switching_loss_table.png`：小电流时关断损耗略小于 0，是两个模型相减的数值误差。

10 个 Simulink 模型的 30 张截图在 [`model_screenshots/`](model_screenshots)，其中 14 张有中文，对应的英文版在 [`en/model_screenshots/`](en/model_screenshots)。
