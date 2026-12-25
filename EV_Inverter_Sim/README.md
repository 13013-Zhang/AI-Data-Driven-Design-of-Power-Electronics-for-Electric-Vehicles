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
6. 六步方波的电压幅值固定。RL 工况按相同功率折算了负载；电机在低速时会被迫使用更大的电流，因此低速结果不代表实车用法。
7. 每个器件用各自手册的栅极电阻，开关速度因此不同（例如 `sic1700` 为 1.5 Ω，`sic1200` 为 5.1 Ω），所以不同电压等级的损耗差别不全是电压造成的。
8. `igbt1700` 是工业模块，不适合 10 kHz，结果只作对照。

## 重新生成模型和批量对比

```matlab
ev_setup
build_modelA('PMSM'); build_modelA('RL');
build_modelB('PMSM','MOSFET'); build_modelB('PMSM','IGBT'); build_modelB('RL','MOSFET'); build_modelB('RL','IGBT');
ev_sweep('main'); ev_sweep('fsw'); ev_sweep('validate'); ev_plots;
```

重新生成时，旧的 .slx 会移到 `models/backup`，不会删除。

## results 文件夹

- `main_all.csv`：120 个对比工况（8 种器件 × 5 种调制 × 3 种工况），模型 A。
- `fsw_part1/2.csv`：开关频率扫描，4000 rpm、150 Nm、SVPWM。`TjOK=0` 表示超过允许结温，结果无效。
- `validate_part1/2.csv`：同一工况的模型 A 和 B 对比。模型 B 的 `Pon` 一列是开通加关断损耗之和。
- 三张 PNG：各调制方式的损耗、各调制方式的电流 THD、开关频率与效率和结温。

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

- `ev_ml_train('ANN')`、`ev_ml_train('GPR')`：训练两种预测模型。数据按 70/15/15 分成训练、验证、测试。`ev_ml_report` 用没见过的测试数据算误差并画图，结果在 `results/ml/`。
- `ev_ml_progress`：训练进度窗口。
- 体积和成本本来就由公式算出，它们误差很小不能说明 AI 有多强；要看效率、温度、谐波和电容电流。

## 自动优化（`opt/`）

- `ev_nsga2(kind,nPop,nGen,seed)`：同时优化效率、体积、成本。`kind` 是 `'ANN'`、`'GPR'` 或 `'SIM'`（每个设计都真的仿真）。
- `ev_opt_verify({'ANN_s1','GPR_s1'})`：把 AI 选出的设计重新仿真核对。AI 选出的设计必须经过这一步才能用。
- `ev_opt_progress`：优化进度窗口。`python opt/plot_opt.py`：画对比图。结果在 `results/opt/`。
- 工作点、权重、谐波不超过 5% 和母线波动不超过 10% 都是假设，写在 `ev_opt_problem.m`。
- 模型没有算电磁干扰和关断过电压，所以优化总会选最小的门极电阻；电机电感没有计代价，所以总会偏向上限 1.5 倍。这两个结果不能直接当设计建议（第一版的问题，第二版已处理，见下）。

### 第二版优化：给门极电阻和电机电感加上代价

- 第一版的程序和结果原样保存在 `results/backup_opt_v1/`，`results/opt/` 里原来的结果文件也没有改动。新结果文件名以 `_v2`、`_v3` 结尾。
- 运行：`ev_nsga2('GPR',200,100,1,[],2)`。最后一个数选版本：1 = 第一版；2 = 电压上升时间不短于 0.1 us；3 = 放宽到 0.05 us（假设）。第 5 个数填 1 表示电机电感保持原值。
- 门极电阻（`opt/ev_opt_gate.m`）：电阻越小，电压变化越快，越伤电机绝缘。0.1 us 来自 NEMA MG1 Part 31（工业变频电机标准，从二手资料查到，没有核对标准原文），不是某款车用电机的指标。手册没给开通时的电压变化速度，按与关断相同处理，这是假设。
- 电机电感：按“铁心加长”估算，每增加 1 倍电感加 495 美元和 3 L（美国能源部 EETT Roadmap 2017 表 4 的 2025 目标值，偏低；换算方法是假设）。结果里 `costMotor`、`volMotor` 单列，不混进逆变器的 `cost`、`volume`。
- 核对：`ev_opt_verify({'GPR_s1_Lfix_v2'},2,'verify_v2.csv')`；画图：`python opt/plot_opt_v2.py`。

### 第二版：最终核对和对比（主要结果）
- 模型 B 复核：4 种器件的 GPR 设计各 5 个工况，共 20 点（`check_modelB_v2.csv`）。效率最多差 0.03 个百分点，结温最多差 0.4 °C。
- `run/ev_logB.m`：Simscape 的导通损耗记录偶尔出现单点负尖峰，程序会用同一时刻的电压乘电流代替。
- 随机起点：GPR 用 4 个种子，综合得分（超体积，AI 预测）0.422–0.423，基本一致。
- **待更新：** 直接仿真正在补跑更多随机起点，下面三条对比是补跑前的初步结果，不是最终结论。
- 和直接反复仿真比较（`python run/compare_v2.py`）：GPR 抽查的 20 个设计经仿真确认后得分 0.421，直接仿真 0.396（840 个设计，72 分钟，只有 1 个种子，结束时仍在缓慢上升）。
- 搜索数量不同：GPR 评估 20200 个设计，直接仿真 840 个。同样约 800 个设计时，GPR 的预测得分为 0.392–0.410，与直接仿真接近，所以优势主要来自能试更多设计。
- 时间：GPR 搜索约 1.5–3 分钟，但事先要约 57 分钟仿真数据和约 64 分钟训练。本次直接仿真的前两代因电脑变慢用了 22 分钟，不宜直接用 72 分钟比较速度。

## 数据表格对应的图
`python run/plot_tables.py` 重画 `results/figures/` 里的 11 张图；其余的图沿用原来的位置。`ev_live` 可实时查看本轮计算进度。

| 数据表 | 图 |
|---|---|
| `main_all.csv`（120 个对比工况） | `loss_by_modulation.png`、`thd_by_modulation.png`、`figures/01`（损耗组成）、`figures/02`（结温） |
| `fsw_part*.csv`（开关频率扫描） | `fsw_sweep.png`、`figures/03` |
| `validate_part*.csv`、`opt/check_modelB_v2.csv`（模型 A/B 复核） | `figures/04` |
| `dataset_all.csv`（3000 次仿真） | `analysis/1`–`6`、`figures/05` |
| `ml/ml_errors.csv`、`ml/ml_feasibility.csv` | `ml/ml_test_accuracy.png`、`figures/06` |
| `opt/hist_*.csv` | `figures/07` |
| `opt/verify*.csv` | `figures/08`、`figures/10` |
| `opt/front_*.csv` | `opt/opt_comparison.png`、`figures/09`、`figures/11` |
| `opt/check_sic1700_strict.csv` | `opt/opt_v2_comparison.png` |

`opt/check_modelB_v2_raw.csv` 是修正损耗读取程序之前的旧结果（最后两行有误），只作记录，不画图。`opt/*_s99*` 是程序测试，不画图。
