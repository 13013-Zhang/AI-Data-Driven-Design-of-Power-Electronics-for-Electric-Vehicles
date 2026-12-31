# 三相两电平 EV 逆变器仿真

MATLAB R2026a / Simulink 26.1，模型 B 需要 Simscape Electrical。

## 快速开始

```matlab
cd('本文件夹')
ev_open('A')                                   % 模型 A：纯 Simulink，800 V SiC，SVPWM，电机负载
ev_open('A','load','RL','mod','DPWM')          % 模型 A：RL 负载，DPWM
ev_open('B','Vdc',400,'dev','igbt750')         % 模型 B：Simscape，400 V IGBT
```

打开后点 Run，双击 Scope 看波形（从上到下：相电流、线电压、母线电压、转矩）。

计算一个工况的效率、损耗、THD 和结温：

```matlab
R = ev_run(ev_case('Vdc',800,'dev','sic1200','mod','SVPWM','fsw',20e3),'A')
```

`'A'` 换成 `'B'` 就用模型 B。模型 B 慢得多，默认先跳过至少 3 ms 的启动瞬态，再统计 1 个基波周期，约 1 到 2 分钟；加 `'nSettle',2,'nMeas',2` 可以算更久。

## 可以改的参数（`config/ev_case.m`）

| 参数 | 含义 | 可选值或默认 |
|---|---|---|
| `Vdc` | 母线电压 | 48 / 400 / 800 / 1000 V |
| `dev` | 器件 | 见下表 |
| `mod` | 调制方式 | `SIXSTEP` `SPWM` `THIPWM` `SVPWM` `DPWM` |
| `load` | 负载 | `PMSM`（电机 + FOC）或 `RL` |
| `fsw` | 开关频率 | 10 kHz |
| `speed`, `torque` | 电机转速 rpm、转矩 Nm | 4000, 150（48 V 请用约 5 Nm） |
| `Prated` | 峰值功率，决定电机大小 | 150 kW；48 V 为 5 kW |
| `Prl`, `m`, `pf`, `f1`, `Lload` | RL 工况的功率、调制度、功率因数、频率、每相电感 | 2/3 峰值功率, 0.8, 0.9, 250 Hz, 自动 |
| `Cdc`, `ESR` | 母线电容及其等效电阻 | 随电压变化 |
| `RgOn`, `RgOff`, `tdead`, `Tf` | 栅极电阻、死区时间、冷却液温度 | 手册测试值 |

## 器件与出处（`config/ev_devices.m`）

| 名称 | 器件 | 用在哪里 |
|---|---|---|
| `igbt750` | Infineon FS820R08A6P2，750 V Si IGBT | VW ID.3 用同规格的 750 V/820 A HybridPACK（LTEC 拆解） |
| `sic750` | Infineon FS02MR08A7MA2B，750 V SiC | 公开车规器件，未找到对应车型 |
| `simos650` | Infineon IPW65R022CFD7A ×10 并联，650 V Si MOSFET | 仅作参考，不用于主驱；开关损耗为估算 |
| `igbt1200` | Infineon FS380R12A6T4B，1200 V Si IGBT | 公开车规器件，作对照 |
| `sic1200` | Infineon FS03MR12A6MA1B，1200 V SiC | Hyundai E-GMP（Ioniq 5）用同系列模块，具体型号未公开 |
| `igbt1700` | Infineon FF450R17ME4，1700 V Si IGBT | 工业级，作对照 |
| `sic1700` | Wolfspeed CAB500M17HM3，1700 V SiC | 代替 BYD 1000 V 平台的自研 1500 V SiC（无公开手册） |
| `simos100` | Infineon IAUT300N10S5N015，100 V Si MOSFET | 48 V 低压对照；开关损耗为估算 |

车型来源：
[VW ID.3 拆解](https://www.marklines.com/statics/teardown/ltec_pdf_086.pdf)、
[Infineon 与 ID.3](https://www.marklines.com/en/news/244760)、
[Hyundai Ioniq 5](https://www.electrive.com/2021/05/03/infineon-technologies-launches-new-power-module)、
[BYD Super e-Platform](https://www.byd.com/us/news-list/BYD-Unveils-Super-e-Platform-Megawatt-Flash-Charging-Electric-Vehicles-Matching-Refueling-Speeds.html)。

代码里每个数值都标了 [表]（手册表格）、[图]（手册曲线读数）或 [假设]。

## 两个模型的区别

- **模型 A**：桥臂用开关函数加器件压降，损耗用解析公式，电机用 dq 方程。速度快，适合以后生成训练数据。
- **模型 B**：6 个 Simscape 器件、电池、电缆电感、母线电容和 Simscape 电机，由电路求解器计算。

两者共用控制器、调制代码和器件损耗表。所以两者一致只能说明电路和代码实现正确，**不能证明损耗数值与实物一致**。

## 已知限制

1. 电机是按典型主驱指标设计的代表性参数，不是某款量产电机；没有考虑磁饱和和铁耗。其他电压按改变匝数缩放。
2. 转速恒定，相当于测功机台架，还没有整车和驾驶循环。
3. 开关瞬态是理想的，不能看电压尖峰和振荡。`VceOver` 只是用 Vdc + L·di/dt 估算。
4. 结温是稳态平均值，没有计算一个电周期内的波动；冷却液温升没有计入。
5. 输入电流不包含开关损耗，效率按 输出 /（输出 + 全部损耗）计算。
6. 六步方波的电压幅值固定，转矩靠较慢的电压角度环调节（带宽 30 rad/s，增益按电机电感自动缩放，见下面“六步方波控制的修正”）。RL 工况按相同功率折算了负载；电机在低速时会被迫使用更大的电流，因此低速结果不代表实车用法。
7. 每个器件用各自手册的栅极电阻，开关速度因此不同（例如 `sic1700` 为 1.5 Ω，`sic1200` 为 5.1 Ω），所以不同电压等级的损耗差别不全是电压造成的。
8. `igbt1700` 是工业模块，不适合 10 kHz，结果只作对照。

9. SiC 的小电流开关损耗（`D.E0`，见 `config/ev_devices.m`）由手册的输出电容估算，不是实测值。
10. 没有实物验证。与公开论文对比时，400 V 效率吻合；SiC 在小电流时仍可能偏低；THD 和结温没有找到可比的实测（见 `literature_check/Literature_Comparison_Notes.md`）。

## 六步方波控制的修正（2026 年 12 月 30 到 31 日，相关结果已全部重跑）

- 原因：原来的电压角度环增益太高，在部分工况下不稳定，三相电流里出现缓慢增大的直流分量，4000 rpm 时的 THD 和损耗因此偏高。
- 做法：角度环按每台电机自动缩放增益；每次仿真从上一次的终点接着算，直到转矩、直流分量和结温都稳定。改动在 `blocks/fcn_controller.m`、`config/ev_params.m`、`config/ev_case.m`、`run/ev_run.m`，6 个模型重新生成。
- 数据：重跑了 `main_all.csv` 里 16 个六步方波电机工况、`validate_all.csv` 里的六步方波工况和 3000 个训练设计里的 600 个六步方波设计；AI 训练、优化、核对、敏感性分析和反馈实验全部重做。其他调制方式的仿真结果没有变，直接仿真的优化结果也沿用原来的。
- 影响：4000 rpm、150 Nm 时六步方波的 THD 从 11%–17% 变为约 9.5%。
- 并行仿真：`opt/ev_opt_pool.m` 让每个并行进程用自己的编译缓存，避免刚改过模型时报“Cached model compile data may be stale”。
- 长的直接搜索（种子 5，60 代，2440 个设计，2.47 小时，综合得分 0.413）在 `results/opt/long_direct/`。只跑了一次。
- 改动前的版本保存在作者电脑的 `backup_before_sixstep_fix/`，也可在 GitHub 历史记录 `1504a9e` 中查看。查原因的过程见 `sixstep_dc_check/README.md`。

## 小电流开关损耗（2026 年 12 月 25 日加入的改动，全部结果已据此重跑）

- 原因：SiC 芯片的输出电容每次开通都要放电，电流接近 0 时仍有损耗，原来的模型漏掉了这一项。
- 做法：三种 SiC 的开通能量加上 `E0·max(0, 1 − I/I1)`，I1 是手册曲线的第一个电流点；IGBT 和 Si MOSFET 不变。依据和核对方法见 `literature_check/SiC_Low_Current_Switching_Loss_Changes.md`。
- 数据：3000 个设计中 1500 个 SiC 点重新仿真；1500 个 IGBT 点参数完全没变，沿用原来的仿真结果。
- 影响：SiC 效率平均下降 0.05 个百分点，最多下降 2.08（小功率时）。对比图是 `results/figures/10_low_current_loss_effect.png`。
- 改动前的完整代码、模型和结果保存在作者电脑的 `backup_before_E0/` 和 `results_before_E0/`。GitHub 上这两个文件夹只放了画图和对比脚本需要的几个表格；完整的改动前版本可在 GitHub 历史记录 `89d4c23` 中查看。

## 重新生成模型和批量对比

```matlab
ev_setup
build_modelA('PMSM'); build_modelA('RL');
build_modelB('PMSM','MOSFET'); build_modelB('PMSM','IGBT'); build_modelB('RL','MOSFET'); build_modelB('RL','IGBT');
ev_sweep('main'); ev_sweep('fsw'); ev_sweep('validate'); ev_plots;
```

`ev_sweep` 的结果存成 `*_part1.csv`，不会覆盖现有的 `*_all.csv`；`ev_plots` 会优先画新的 `*_part*.csv`。

重新生成时，旧的 .slx 会移到 `models/backup`，不会删除。

## results 文件夹

- `main_all.csv`：120 个对比工况（8 种器件 × 5 种调制 × 3 种工况），模型 A。
- `fsw_all.csv`：开关频率扫描，4000 rpm、150 Nm、SVPWM。`TjOK=0` 表示超过允许结温，结果无效。
- `validate_all.csv`：同一工况的模型 A 和 B 对比。模型 B 的 `Pon` 一列是开通加关断损耗之和。
- `loss_by_modulation.png`、`thd_by_modulation.png`、`fsw_sweep.png`：由 `ev_plots` 画出。

## 体积和成本

```matlab
R = ev_design('sic1200',4,'fsw',10e3,'speed',4000,'torque',320);   % 4 = 母线电容并联个数
[R.eff R.volume R.cost R.feasible]                                  % 效率 %、体积 L、成本 美元、是否可行
```

- 体积 =（功率模块 + 水冷板 + 驱动和控制板 + 母线电容）/ 0.6。尺寸来自手册；水冷板厚 20 mm、电路板占高 25 mm、装配填充率 0.6 是假设。
- 成本 = 功率模块 + 母线电容 + 其余零件。模块和电容用公开零售价；其余零件用美国能源部 [EETT Roadmap 2017](https://www.energy.gov/sites/prod/files/2017/11/f39/EETT%20Roadmap%2010-27-17.pdf) 表 9 的大批量估算；水冷板 50 美元是假设。
- 可行条件：结温不超过允许值；电容纹波电流不超过额定值；母线电压波动（峰峰值）不超过 10%（假设）；开关频率至少为电机电频率的 12 倍。
- 所有数据和出处在 `config/ev_cost_data.m`。零售价不等于车厂的批量采购价，只适合作相对比较。
- `sic1700` 是工业小批量模块，单件约 3117 美元，每台要 3 个，所以 1000 V SiC 的成本严重偏高，不能据此判断 1000 V 平台贵。
- `igbt1200` 已停产、`sic1200` 用后继型号的标价代替，价格都有偏差。
- `simos100`（48 V）和 `simos650` 只作对照，不计算体积和成本。

## 训练数据

- `results/dataset_all.csv`：3000 个设计点（每种器件 500 个），由 `ev_dataset` 生成、`ev_dataset_merge` 合并。设计范围见 `run/ev_dataset_plan.m`。
- `valid=1`：有结果，可用于训练。`valid=0` 的 25 个点是 SPWM 或六步方波在该转速和转矩下没有可行工作点（电压或电流超限），原因见 `msg`。
- `feasible=0`：过热或电容过载。`TjT=250` 表示结温已超出计算上限，数值只说明“过热”。
- `Lscale`：电机电感相对基准的倍数（0.7 到 1.5），不计入逆变器的体积和成本。
- 重新生成：`ev_dataset(1,2)` 和 `ev_dataset(2,2)` 分别在两个 MATLAB 里运行，中断后会接着做；`ev_progress` 显示进度。
- Simulink 会把波形缓存到临时文件夹，脚本每 20 次清一次，磁盘剩余不足 5 GB 时自动停止。

## AI 模型（`ml/`）

- `ev_ml_train('ANN')`、`ev_ml_train('GPR')`、`ev_ml_train('RF')`：训练神经网络、高斯过程、随机森林三种预测模型。数据按 70/15/15 分成训练、验证、测试。`ev_ml_report` 用没见过的测试数据算误差并画图，结果在 `results/ml/`。
- `ev_ml_progress`：训练进度窗口。
- 体积和成本本来就由公式算出，它们误差很小不能说明 AI 有多强；要看效率、温度、谐波和电容电流。

## 自动优化（`opt/`）

- `ev_nsga2(kind,nPop,nGen,seed)`：同时优化效率、体积、成本。`kind` 是 `'ANN'`、`'GPR'` 或 `'SIM'`（每个设计都真的仿真）。
- `ev_opt_verify({'ANN_s1','GPR_s1'})`：把 AI 选出的设计重新仿真核对。AI 选出的设计必须经过这一步才能用。
- `ev_opt_progress`：优化进度窗口。图由 `python run/plot_tables.py` 画出。结果在 `results/opt/`。
- 工作点、权重、谐波不超过 5% 和母线波动不超过 10% 都是假设，写在 `ev_opt_problem.m`。
- 运行：`ev_nsga2('GPR',200,100,1,[],2)`，第 4 个数是随机起点。最后一个数固定用 2：电压上升时间不短于 0.1 us，并给门极电阻和电机电感加上代价。结果文件名以 `_v2` 结尾。第 5 个数填 1 表示电机电感保持原值。
- 门极电阻（`opt/ev_opt_gate.m`）：电阻越小，电压变化越快，越伤电机绝缘。0.1 us 来自 NEMA MG1 Part 31（工业变频电机标准，从二手资料查到，没有核对标准原文），不是某款车用电机的指标。手册没给开通时的电压变化速度，按与关断相同处理，这是假设。
- 电机电感：按“铁心加长”估算，每增加 1 倍电感加 495 美元和 3 L（美国能源部 EETT Roadmap 2017 表 4 的 2025 目标值，偏低；换算方法是假设）。结果里 `costMotor`、`volMotor` 单列，不混进逆变器的 `cost`、`volume`。
- 核对：`ev_opt_verify({'GPR_s1_Lfix_v2'},2,'verify_v2.csv')`。

### 主要结果
- AI 预测误差（447 个没见过的设计，效率平均误差）：GPR 0.051、ANN 0.057、随机森林 0.43 个百分点。优化只用 GPR 和 ANN。
- 仿真核对 179 个 AI 设计：117 个合格。不合格的都是 Si IGBT 设计，电流 THD 略超 5%（最高 5.41%）。GPR 82/89 合格，ANN 只有 35/90 合格。
- 模型 B 复核 20 个工况（`check_modelB_v2.csv`）：效率最多差 0.026 个百分点，结温最多差 0.41 °C。
- AI 和直接反复仿真的对比（各 4 个随机起点，综合得分越高越好，全部用仿真结果计算）：GPR 0.401–0.417，ANN 0.391–0.405，直接仿真 0.324–0.406。平均值 AI 更高，但范围有重叠，不是每次都更好。
- 看相同的设计数量（约 800 个）时，AI 的预测得分是 0.384–0.403，与直接仿真接近。所以 AI 的优势主要来自能便宜地试更多设计（20200 个对 840 个），不是搜索方法更聪明。
- 仿真次数：直接仿真每个起点 4200 次（840 个设计 × 5 个工况）；AI 事先要 3000 次训练仿真，之后每个起点只需约 100 次核对。只优化一次时，两者总时间差别不大；要反复优化（例如敏感性分析）时 AI 才明显更快。

## 敏感性分析（`sens/`）
- `ev_sens_cases.m` 列出 20 种改动，每次只改一个假设；`ev_scenario.m` 说明每个系数的含义。
- `ev_sens_run` 逐个优化；`ev_sens_pool` 把所有设计放在一起，在每种假设下重新打分，去掉单次优化的随机误差；`ev_sens_verify` 用仿真核对，结果是 `results/sens/verify.csv`。
- 原来单次优化的结果在 `results/sens/single_run/`。
- 改变冷却、热阻、开关损耗时，AI 没有重新训练，而是用 `ev_loss_correct.m` 修正预测，与仿真相比效率最多差 0.033 个百分点。
- 结果（各类器件最便宜的合格设计，仿真值）：主要结果里 800 V SiC 99.16%、400 V SiC 99.03%、400 V IGBT 96.66%、800 V IGBT 96.70%；成本依次约 1133、1059、764、967 美元。
- 20 种情况里 SiC 的效率都高于 IGBT。大多数情况下 IGBT 更便宜；SiC 模块半价时，只剩 800 V SiC 在最优设计里。
- 影响最大的假设：THD 上限（放宽到 8% 时 800 V IGBT 升到 98.27%）、电压上升时间（要求 0.2 us 时 400 V SiC 退出最优设计）、SiC 价格。母线波动上限 5%–15% 没有影响。
- 小电流损耗加倍时，800 V SiC 比 400 V SiC 的优势从 0.13 缩小到约 0.07 个百分点。这个差距比模型本身的不确定性小，不能据此断言 800 V 更好。
- `verify.csv` 里名字以 `failed_` 开头的是仿真后略超谐波上限、已被替换的设计（这次只有 1 个：THD 上限 4% 时的一个 400 V IGBT 设计，THD 4.15%，换成下一个后合格）。
- `ev_sens_e0fix` 是上一版用来补一行的，这次的结果不需要它。

## 从头重跑全部（`pipeline/`）
`lane_a.m`（数据、训练、优化、直接仿真）和 `lane_b.m`（对比工况、模型 B 复核、敏感性分析）在两个 MATLAB 里同时运行，中断后会接着做，合计约 8 小时。`ev_live` 显示实时进度。

## 数据表格对应的图
`python run/plot_tables.py` 重画 `results/figures/` 里的 12 张图；其余的图沿用原来的位置。这些图是英文的；GitHub 中文首页用到的几张有中文版，在 `results/figures/zh/`、`literature_check/zh/` 和 `report_figures/figures/zh/`，用 `run/plot_zh.py` 和 `report_figures/make_figures_zh.m` 重画。所有图的中英文对照在 `all_figures/figure_language_pairs.csv`。`ev_live` 可实时查看本轮计算进度。

| 数据表 | 图 |
|---|---|
| `main_all.csv`（120 个对比工况） | `loss_by_modulation.png`、`thd_by_modulation.png`、`figures/01`（损耗组成）、`figures/02`（结温） |
| `fsw_all.csv`（开关频率扫描） | `fsw_sweep.png`、`figures/03` |
| `validate_all.csv`、`opt/check_modelB_v2.csv`（模型 A/B 复核） | `figures/04` |
| `dataset_all.csv`（3000 次仿真） | `analysis/1`–`6`、`figures/05` |
| `ml/ml_errors.csv`、`ml/ml_feasibility.csv` | `ml/ml_test_accuracy.png`、`figures/06` |
| `opt/hist_*.csv` | `figures/07` |
| `opt/verify_v2.csv` | `figures/08`、`figures/10`、`figures/11` |
| `opt/front_*_v2.csv` | `figures/09`、`figures/11` |
| `sens/verify.csv` | `figures/12` |
