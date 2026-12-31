<h1 align="center">面向电动汽车的电力电子 AI 数据驱动设计</h1>

<p align="center">
  仿真电动汽车牵引逆变器，用 3000 个设计点训练 AI，再寻找效率、体积和成本之间更好的取舍。
</p>

<p align="center">
  <img alt="MATLAB R2026a" src="https://img.shields.io/badge/MATLAB-R2026a-0076A8">
  <img alt="Simulink 和 Simscape" src="https://img.shields.io/badge/Simulink-Simscape_Electrical-E16737">
  <a href="LICENSE"><img alt="MIT 许可证" src="https://img.shields.io/badge/Licence-MIT-2EA44F"></a>
  <img alt="状态：进行中" src="https://img.shields.io/badge/Status-work_in_progress-F2B600">
</p>

<p align="center"><a href="README.md">English</a> | <b>中文</b></p>

<p align="center">
  <a href="#项目简介">项目简介</a> ·
  <a href="#主要结果">主要结果</a> ·
  <a href="#快速开始">快速开始</a> ·
  <a href="#复现完整流程">复现流程</a> ·
  <a href="#文件夹结构">文件夹结构</a> ·
  <a href="#局限">局限</a>
</p>

![优化得到的最佳设计](EV_Inverter_Sim/results/figures/zh/09_best_designs_v2.png)

<p align="center"><sub>用 GPR 搜索得到的最佳设计。图中的效率是 AI 预测值，其中一部分已重新仿真核对，结果见下文。</sub></p>

## 项目简介

牵引逆变器把电池的直流电变成驱动电机的三相交流电。选择功率器件、开关频率和电容时，要同时考虑效率、体积和成本，而每个方案通常都要单独仿真。

本项目先用仿真数据训练机器学习模型，再用它快速搜索成千上万个设计，最后把选出的部分设计重新仿真核对。这是华威大学 ES327 个人项目。

```mermaid
flowchart LR
    A["器件手册<br/>和假设"] --> B["模型 A<br/>快速 Simulink 模型"]
    B --> C["数据集<br/>3000 个设计"]
    C --> D["预测模型<br/>ANN、GPR 和随机森林"]
    D --> E["NSGA-II<br/>多目标优化"]
    E --> F["选出的设计<br/>重新仿真"]
    F --> G["模型 B 核对<br/>Simscape 电路"]
```

### 主要内容

- **两个逆变器模型：** 模型 A 是快速的 Simulink 数学模型；模型 B 是 Simscape Electrical 电路，用来核对模型 A。
- **6 种主要功率器件：** 覆盖 400、800 和 1000 V 平台，参数来自公开手册。
- **5 种调制方式：** 六步方波、SPWM、THIPWM、SVPWM 和 DPWM。
- **2 种负载：** 采用磁场定向控制（FOC）的永磁电机，或 RL 负载。
- **敏感性分析：** 在 20 种情况下重新优化，包括改变冷却、损耗、价格、限值和驾驶工况。
- **数据可追溯：** 代码中注明器件参数是手册表格值、曲线读数还是假设。

## 主要结果

> [!IMPORTANT]
> 所有设计结果都来自仿真。本项目自制的低压电路板只做过空载测试，并带动过一台没有加负载的小电机，不能用来验证这些结果。
> - **结温和 THD 还没有验证。** 没有找到可以直接对比的公开实测数据。
> - **SiC 的小电流损耗是估算值**，由手册里的电容数据算出，不是实测值。

### 预测精度

447 个没有参加训练的设计点，平均绝对误差：

| 预测量 | ANN | GPR | 随机森林 |
|---|---:|---:|---:|
| 效率（百分点） | 0.057 | **0.051** | 0.430 |
| 开关管结温（°C） | 0.39 | **0.36** | 4.33 |
| 电流谐波 THD（百分点） | 0.13 | **0.09** | 0.83 |
| 电容纹波电流（A） | 1.81 | 1.81 | 7.04 |
| 找出过热或电容过载的设计（共 18 个） | 17 | **18** | 13 |

这里比较的是 AI 和仿真，不是 AI 和实物。优化只使用 ANN 和 GPR。

![预测精度](EV_Inverter_Sim/results/figures/zh/06_ai_accuracy.png)

### 经过仿真核对的设计

下表列出每种器件最便宜、并且重新仿真后仍满足全部限制的设计：

| 平台 | 器件 | 调制方式 | 开关频率 | 加权效率 | 逆变器体积 | 逆变器成本 |
|---|---|---|---:|---:|---:|---:|
| 400 V | Si IGBT | SVPWM | 17.5 kHz | 96.66% | 3.89 L | $764 |
| 400 V | SiC MOSFET | DPWM | 17.2 kHz | 99.03% | 3.89 L | $1,059 |
| 800 V | Si IGBT | THIPWM | 14.6 kHz | 96.70% | 3.55 L | $967 |
| 800 V | SiC MOSFET | DPWM | 17.2 kHz | 99.16% | 3.55 L | $1,131 |

- SiC 的效率明显更高，Si IGBT 更便宜。成本大多按零售价估算，只适合相互比较。
- 800 V SiC 比 400 V SiC 只高 0.13 个百分点，小于模型本身的不确定性，不能据此说 800 V 更好。
- 在主要核对中，179 个 AI 选出的设计有 **117 个**满足全部限制：GPR 89 个中有 82 个，ANN 90 个中只有 35 个。不合格的 62 个都是 Si IGBT 设计，THD 略超 5% 的上限，最高 5.41%。所以 AI 选出的设计最后仍要仿真核对。

### 不合格的设计能帮助 AI 改进吗？

补充实验把 62 个不合格设计加入训练，再重新优化。下表是仿真后满足全部限制的设计数，每种做法用 4 个随机起点，每个起点抽 20 个设计：

| 做法 | GPR | ANN |
|---|---:|---:|
| 原模型，THD 余量 3% | 80 个中 73 个 | 80 个中 30 个 |
| 原模型，THD 余量 6% | 80 个中 79 个 | 80 个中 47 个 |
| 加入不合格设计后重新训练，余量 3% | 80 个中 80 个 | 80 个中 71 个 |

对 GPR，加大余量和重新训练效果差不多。对 ANN，重新训练后合格的明显更多。这里只用了 4 个随机起点。详见[实验文件夹](EV_Inverter_Sim/feedback_experiment/)。

### AI 搜索与直接仿真对比

每种方法各用 4 个随机起点。得分综合了效率、体积和成本，全部用仿真结果计算，越高越好。

| 方法 | 得分范围 | 平均得分 | 每个起点尝试的设计数 | 仿真次数 |
|---|---:|---:|---:|---|
| GPR | 0.401–0.417 | **0.406** | 20,200 | 训练共需 3,000 次，之后每个起点约 100 次 |
| ANN | 0.391–0.405 | 0.400 | 20,200 | 训练共需 3,000 次，之后每个起点约 100 次 |
| 直接仿真 | 0.324–0.406 | 0.382 | 840 | 每个起点 4,200 次 |

两种 AI 方法的平均得分更高，但范围有重叠，所以不是每次都更好。尝试的设计数量相同（约 800 个）时，几种方法得分接近。AI 的优势是能便宜地尝试更多设计，并不是搜索方法更聪明。需要反复优化时，AI 才更省时间。

**如果直接仿真也用同样多的总时间呢？** 为此补跑了一次更长的直接搜索，随机种子在运行前就已定好。AI 的时间包含生成训练数据和训练。

| 方法 | 优化一次的总时间 | 得分 | $1,200 以内的最低损耗 |
|---|---:|---:|---:|
| 直接仿真，长搜索 1 次（2,440 个设计） | 2.5 小时 | **0.413** | 0.96% |
| GPR，4 次平均 | 2.6 小时 | 0.406 | **0.83%** |
| ANN，4 次平均 | 2.3 小时 | 0.400 | 0.87% |

所以只优化一次时，直接仿真就够用：它的得分略高于 AI 的平均值，不过 GPR 最好的一次达到 0.417。在 $1,200 以内，AI 找到的设计损耗更低。大约优化满 3 次以后，AI 才更快。长搜索只跑了一次，换一个随机种子会差多少还不知道。数据见 [long_direct](EV_Inverter_Sim/results/opt/long_direct/)。

![AI 搜索与直接仿真对比](EV_Inverter_Sim/results/figures/zh/11_ai_vs_simulation_only.png)

### 假设改变后，结论还成立吗？

在测试的 20 种情况里，SiC 的效率都高于 Si IGBT。Si IGBT 通常更便宜；但如果 SiC 模块降到半价，最优设计里就只剩 800 V SiC。影响最大的是 THD 上限、电压上升时间限值和 SiC 价格。

![改变假设的影响](EV_Inverter_Sim/results/figures/zh/12_sensitivity.png)

### 模型有多可信？

| 核对内容 | 结果 |
|---|---|
| 模型 A 与模型 B，35 个工况 | 效率最多差 0.026 个百分点，结温最多差 0.41 °C。两者共用控制器和损耗数据，所以只能说明模型实现正确。 |
| 420 V 效率，对比[公开的实测效率图](https://doi.org/10.3390/en15197025) | 从图上读取 21 个点，最多差 0.72 个百分点 |
| 700 V IGBT 损耗算法，对比[公开实测](https://doi.org/10.1109/TTE.2023.3300669) | 换成论文的器件数据后，相差不超过约 8% |
| SiC 小电流损耗 | 原来偏低，所以按手册电容估算并补上了这一项，受影响的结果已经重跑。SiC 效率平均下降 0.05 个百分点，小功率时最多下降 2.08（[对比图](EV_Inverter_Sim/results/figures/10_low_current_loss_effect.png)）。 |
| 800 V 行驶循环损耗，对比[公开实测](https://doi.org/10.3390/wevj14040112) | 仍然偏低：IGBT 为实测的 70%–78%，SiC 为 67%–76%（与论文中损耗最低的一代 SiC 相比）。补上小电流损耗前，SiC 是 51%–63%。剩余差距的原因还没有完全查清。 |
| 700 V SiC 中等电流损耗 | 偏高：50–150 A 时，即使换成论文的器件数据，仍比[实测](https://doi.org/10.1109/TTE.2023.3300669)高约 10%–60% |
| 结温和 THD | **未验证**：没有找到可比的实测 |

这些公开测试用的模块和电机与本项目不同，不少数值是从图上估读的。上面的模型数字都来自更新后的模型，用 Python 版的模型 A 重算；在 56 个工况中，它与 Simulink 的损耗最多差 4.1%。这些对比只支持损耗模型的一部分，不能说明整个模型已经验证。详见[对比说明](EV_Inverter_Sim/literature_check/Literature_Comparison_Notes.md)。

![模型与公开实测对比](EV_Inverter_Sim/literature_check/zh/comparison.png)

![模型 A 和模型 B 对比](EV_Inverter_Sim/results/figures/zh/04_modelA_vs_modelB.png)

### 首次硬件测试

本项目做了一块小型三相逆变器电路板（硅 MOSFET，目标母线电压 48 V），供以后测量使用。原理图、PCB 布局和制作均由作者完成，参考了 bnnbnn 的开源项目。该项目是[“基于UCC21520的三相逆变器”](https://oshwhub.com/bnnbnn/project_dbbpudvy)，许可证是 GPL 3.0。空载测试的开关频率为 10 kHz，输出 50 Hz：

| 母线电压 | 调制比 | 实测线电压（有效值） | 计算值 |
|---:|---|---|---:|
| 11.56 V | 0.4，SPWM | 2.832、2.832、2.835 V | 2.83 V |
| 11.57 V | 1.0，SVPWM | 7.066 V（一次读数） | 7.09 V |
| 23.12 V | 0.4 | 5.67、5.67、5.667 V | 5.66 V |
| 23.17 V | 1.0，SVPWM | 14.16 V（只测了 U-V） | 14.19 V |
| 23.13 V | 1.0，SVPWM（重测） | 三组都约 14.14 V | 14.16 V |

表中实测与计算最多差约 0.3%。电机模式 30 Hz、没有接电机时，相差 2.2%。实测死区为 0.99 µs，设定值是 1 µs。母线约 23 V 时，U 相开关节点的峰峰值约 28 V（含振铃）。V、W 相在示波器屏幕上看过，但没有保存记录。

这些测试说明电路板能输出预期的电压。

![U 相空载开关波形](EV_Inverter_Sim/report_figures/figures/zh/pcb_switching.png)

<sub>按示波器照片重画，细节是近似的。</sub>

**示波器测试。** 12 V 供电（实测 11.55 V），不接电机和负载，记录 U、V 两相电压，再与电路板仿真比较。表中是滤波前的线电压，谐波算到 100 kHz。

| 调制度 | 基波有效值，实测 / 仿真 | 电压 THD，实测 / 仿真 | 推算的电流 THD，用实测 / 仿真电压 |
|---|---:|---:|---:|
| 1.00，SVPWM | 7.04 / 7.07 V | 65.3% / 64.8% | 1.52% / 1.52% |
| 0.40，SVPWM | 2.82 / 2.83 V | 153.5% / 152.6% | 2.49% / 2.47% |
| 0.40，SPWM | 2.82 / 2.83 V | 153.7% / 152.8% | 2.52% / 2.50% |
| 0.90，SPWM | 6.34 / 6.36 V | 76.0% / 75.3% | 1.86% / 1.83% |

- 示波器两个通道的增益相差约 1%，所以只能说实测和仿真在约 1% 的测量误差内一致。
- **没有测量电流。** 电流 THD 是用电压推算的，按电机直接接桥臂、不经过滤波来算。每相电感 2 mH 是假设，每相电阻取实测线间电阻的一半。
- 电压 THD 很高，是因为滤波前的电压是一串开关脉冲。
- 这项测试只检查 12 V 空载时的输出电压，不能证明带载 THD、损耗、温度或高压模型。

![示波器实测和仿真](EV_Inverter_Sim/all_figures/scope/measured_summary.png)

<sub>蓝色来自示波器实测，橙色来自仿真。波形和频谱图在 [`scope`](EV_Inverter_Sim/all_figures/scope)，数据在 [`results_scope`](EV_Inverter_Sim/pcb_48V/results_scope)。</sub>

**电机测试。** 电路板现在也能带动一台 GM4108H 小电机（11 对极）：

| 项目 | 结果 |
|---|---|
| 电机两根线之间的电阻 | 三组都是 9.4 Ω |
| 首次试转，12 V 母线，5 Hz，开环 | 转动平稳，电机和 MOS 管都是凉的，没有测温度 |
| 编码器测得的转速 | 约 27.3 rpm，与计算值 27.3 rpm 一致 |

速度闭环也已在实物上运行。下表是 12 V 母线、空载的实测结果：

| 设定转速 | 实测波动 | 实测调制比 |
|---:|---:|---:|
| 30 rpm | 约 ±0.1 rpm | 0.11–0.13 |
| 60 rpm | 约 ±0.1 rpm | 0.19–0.20 |
| 90 rpm | 约 ±0.1 rpm | 0.26–0.27 |

- **60 rpm 时用手指摩擦转子：** 控制器把调制比从约 0.21 升到上限 0.50，约 0.8 秒内转速保持在 51 rpm 以上，之后转子被按停。重新转动后约 0.4–0.6 秒回到 60 rpm 附近，有短暂过冲（约 66–86 rpm）。手指的力没有测量，不能说明电路板的带载能力。开环时调制比固定不变，转子会突然停住。

![闭环和开环时用手摩擦转子](EV_Inverter_Sim/report_figures/figures/zh/pcb_motor.png)

<sub>两次单独的测试，12 V 母线。数值由录像中的屏幕每 0.2 秒读一次。</sub>

- **角度保持：** 0°、90°、180°、270° 都能到达，停稳后误差在 ±0.2° 以内（以编码器读数为准）。

还没做：24 V 母线带电机、可测量的负载、48 V 母线，以及效率、温度和电流 THD 的测量。电路板没有电流检测，也没有过流保护。

### 12、24、48 V 电路板仿真

[`pcb_48V`](EV_Inverter_Sim/pcb_48V) 里是这块电路板的电路级 Simulink 模型，三种母线电压跑了同一组工况，包括空载、接电阻和接 GM4108H 电机，共 29 个。另有 16 个工况来自第一轮电路板仿真。

| 仿真结果（电机工况：现在的程序，不加机械负载） | 12 V | 24 V | 48 V |
|---|---:|---:|---:|
| 空载线电压，调制度 1.0 | 7.09 V | 14.18 V | 29.43 V |
| 电机 20 Hz：电流峰值 | 0.09 A | 0.58 A | 1.35 A |
| 电机 20 Hz：线圈发热 | 0.06 W | 2.3 W | 12.9 W |
| 电机 30 Hz：电流峰值 | 未跑 | 0.71 A | 1.74 A |
| 电机 30 Hz：线圈发热 | 未跑 | 3.6 W | 21.5 W |

- 空载时，6 组线电压中有 5 组与实测相差不到 0.4%。24 V 电机档 30 Hz 相差 2.1%，原因还没查清。空载模型没有用这些实测值校准。
- 24 V 的开关边沿没有和实测完全对上。
- 电机模型用实测的线间电阻 9.4 Ω。磁链和摩擦用 12 V 闭环实测校准过，所以 12 V 电机结果不能算独立验证。
- **24 V 带电机、48 V 和带载结果都只是仿真**，不能用来验证效率、温度或 THD。
- 48 V 接电机前必须先改控制程序。按现在的设置，30 Hz 时线圈发热约 22 W。

![空载线电压：实测和仿真](EV_Inverter_Sim/all_figures/3V/noload_measured_vs_simulated.png)

<sub>左图蓝色为实测，橙色为仿真；右图是两者相差的百分比。</sub>

![三种母线电压的仿真结果](EV_Inverter_Sim/all_figures/3V/three_voltages_summary.png)

<sub>蓝色 12 V，橙色 24 V，绿色 48 V。全部波形图在 [`all_figures/3V`](EV_Inverter_Sim/all_figures/3V)，10 个 Simulink 模型的截图在 [`model_screenshots`](EV_Inverter_Sim/all_figures/model_screenshots)。</sub>

### 波形图

[`all_figures`](EV_Inverter_Sim/all_figures/) 里有全部 165 个高压对比工况的波形图，以及画图用的 MATLAB 程序。英文版的图在 `en/` 文件夹。这些波形都是仿真结果。原始波形数据约 300 MB，没有上传，所以有些命令要先重新仿真才能用，见该文件夹里的说明。

![五种调制方式的波形](EV_Inverter_Sim/all_figures/high_voltage/compare_modulation.png)

## 快速开始

### 需要的软件

| 软件 | 用途 |
|---|---|
| MATLAB R2026a 和 Simulink | 全部功能 |
| Simscape 和 Simscape Electrical | 模型 B |
| Statistics and Machine Learning Toolbox | 设计点抽样、预测模型和优化 |
| Parallel Computing Toolbox | 直接仿真优化和设计核对 |
| Python（pandas、NumPy、Matplotlib） | 重画部分图片 |

### 1. 下载

```bash
git clone --depth 1 https://github.com/13013-Zhang/AI-Data-Driven-Design-of-Power-Electronics-for-Electric-Vehicles.git
```

`--depth 1` 表示不下载旧的历史版本。也可以在 GitHub 页面点 **Code > Download ZIP**。

### 2. 打开模型

在 MATLAB 中进入下载好的文件夹，运行：

```matlab
cd EV_Inverter_Sim
ev_open('A')        % 800 V SiC 逆变器，SVPWM，电机负载
```

在 Simulink 中点 **Run**，再双击 Scope 查看电流、电压和转矩。

### 3. 计算一个工况

```matlab
ev_setup
C = ev_case('Vdc',800, 'dev','sic1200', 'mod','SVPWM', 'fsw',20e3);
R = ev_run(C,'A')   % 效率、损耗、THD 和结温
```

把 `'A'` 改成 `'B'` 就使用 Simscape 电路模型，但会慢很多。

## 复现完整流程

仓库已经包含数据集和训练好的模型，可以从任意一步开始。先运行 `ev_setup`。

| 步骤 | 命令 | 输出 |
|---|---|---|
| 1. 生成数据 | 在两个 MATLAB 窗口分别运行 `ev_dataset(1,2)` 和 `ev_dataset(2,2)`，再运行 `ev_dataset_merge` | `results/dataset_all.csv` |
| 2. 训练 | `ev_ml_train('ANN')`、`ev_ml_train('GPR')` 和 `ev_ml_train('RF')` | `results/ml/` |
| 3. 检查精度 | `ev_ml_report` | `results/ml/ml_errors.csv` |
| 4. 优化 | `ev_nsga2('GPR',200,100,1,[],2)` | `results/opt/front_GPR_s1_v2.csv` |
| 5. 抽查核对 | `ev_opt_verify({'GPR_s1_v2_sample'},2,'my_check.csv')` | `results/opt/my_check.csv` |
| 6. 敏感性分析 | 先运行 `ev_sens_run`，再运行 `ev_sens_verify` | `results/sens/verify.csv` |
| 7. 重画图片 | `python run/plot_tables.py` | `results/figures/` |

第 1、2 步会跳过已经保存的内容。想从头重做，请先把原来的分段数据或训练好的模型移到别处。第 3、4、6、7 步可能覆盖表中的结果文件。在作者的电脑上，训练 GPR 约 48 分钟，ANN 约 30 分钟，随机森林约 5 分钟。用 `pipeline/` 里的两个脚本从头重跑全部，约 8 小时。

## 设计问题

| 部分 | 定义 |
|---|---|
| **目标** | 加权效率更高、体积更小、成本更低 |
| **可选项** | 器件、调制方式、开关频率、母线电容个数、开通和关断门极电阻、电机电感 |
| **限制** | 结温、电容电流、THD ≤ 5%、母线波动 ≤ 10%、电压上升时间 ≥ 0.1 µs |
| **效率权重** | 1500 rpm（0.2）、4000 rpm（0.4）、8000 rpm（0.4），转矩均为 60 Nm |
| **只检查限制的工况** | 4000 rpm、320 Nm；11000 rpm、120 Nm |

六步方波参加了仿真，但不能用于低速工况，所以没有参加优化。增大电机电感会另外计入成本和体积。

## 文件夹结构

```text
.
├── README.md, README_zh.md     项目介绍
├── LICENSE                     许可证
└── EV_Inverter_Sim/
    ├── models/                 6 个可直接打开的 Simulink 模型
    ├── config/                 器件、电机、成本和工况数据
    ├── blocks/                 控制和调制代码
    ├── build/                  自动生成模型的脚本
    ├── run/                    仿真、扫描、数据集和画图
    ├── ml/                     预测模型的训练与测试
    ├── opt/                    NSGA-II 优化与核对
    ├── sens/                   敏感性分析
    ├── literature_check/       与公开实测数据的对比
    ├── feedback_experiment/    补充实验：加入不合格设计后重新训练
    ├── sixstep_dc_check/       查找六步方波控制器问题的过程
    ├── report_figures/         报告图的 MATLAB 画图程序和图片（13 张中的 12 张）
    ├── pcb_48V/                电路板的电路级仿真（12、24、48 V）
    ├── all_figures/            波形图、结果图和 MATLAB 画图程序（英文图在 en/）
    ├── pipeline/               从头重跑全部流程的脚本
    ├── results/                数据、训练好的模型和图
    ├── backup_before_E0/       少量改动前的结果表，供对比脚本使用
    ├── results_before_E0/      重画图 10 所需的改动前结果
    └── README.md               详细技术说明
```

## 局限

- 电机是代表性参数，不是量产电机，没有考虑磁饱和和铁耗。
- 开关瞬态是理想的，没有计算电磁干扰，关断过电压只是估算。
- 元件价格大多是公开零售价，不是车规批量价，因此 1000 V SiC 的成本严重偏高。
- 新加入的 SiC 小电流损耗由手册电容估算，实际最多可能约为估算值的 2 倍。
- 很多优化设计贴近 5% 的 THD 上限。THD 还没有验证，所以实物可能超限。
- 早先版本的六步方波电机电流里有不真实的直流偏置，原因是调节转矩角的控制环在 4000 rpm 不稳定。这是控制器的问题，不是六步方波本身的特性。2026 年 12 月 31 日已修正，受影响的数据、AI 模型和后面的步骤都已重做。4000 rpm 的 THD 从 11.0%–17.0% 降到约 9.5%。详见[说明](EV_Inverter_Sim/sixstep_dc_check/README.md)。
- 工况权重、THD 限值和母线波动限值都是假设，不是认证工况或标准。

## 进度

- [x] 搭建并互相核对两个逆变器模型
- [x] 生成 3000 个设计点的数据集
- [x] 训练并测试 ANN、GPR 和随机森林模型
- [x] 完成优化，并重新仿真部分设计
- [x] 完成与直接仿真优化的对比
- [x] 检查各项假设对结果的影响
- [x] 在有合适数据的地方，与公开实测损耗对比
- [x] 仿真 48 V 电路板，作为低压对照
- [x] 电路板空载测试，并开环带动电机
- [x] 用修正后的六步方波控制器完成重算
- [x] 用实测电机电阻在 12、24、48 V 下重跑电路板仿真
- [x] 在电路板上测试速度闭环和角度保持（12 V，空载）
- [x] 上传修正后的结果
- [x] 12 V 空载输出电压和频谱与电路板仿真对比
- [ ] 低压硬件验证（24 V 带电机、带载和 48 V 测试还没做）

## AI 的使用

AI 是本项目方法的一部分，也用于辅助代码开发、文档和写作。所有建模决策、结果和结论均由作者审核并对其负责。

## 致谢

- Dr Tianhua Xu，华威大学（学术导师）
- Dr Kai Shi，TAE Power Solutions UK（企业导师）

本仓库不包含任何 TAE 的专有数据。

## 引用

```bibtex
@misc{zhang2026evinverter,
  author = {Zhang, Boyu},
  title  = {AI Data-Driven Design of Power Electronics for Electric Vehicles},
  year   = {2026},
  note   = {MATLAB/Simulink code, University of Warwick},
  url    = {https://github.com/13013-Zhang/AI-Data-Driven-Design-of-Power-Electronics-for-Electric-Vehicles}
}
```

## 许可证

代码以 [MIT 许可证](LICENSE) 发布。MATLAB、Simulink 和工具箱需要各自的授权。
