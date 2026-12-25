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

![优化得到的最佳设计](EV_Inverter_Sim/results/figures/09_best_designs_v2.png)

<p align="center"><sub>用 GPR 搜索得到的最佳设计。图中的效率是 AI 预测值，其中一部分已重新仿真核对，结果见下文。</sub></p>

## 项目简介

牵引逆变器把电池的直流电变成驱动电机的三相交流电。选择功率器件、开关频率和电容时，要同时考虑效率、体积和成本，而每个方案通常都要单独仿真。

本项目先用仿真数据训练机器学习模型，再用它快速搜索成千上万个设计，最后把选出的部分设计重新仿真核对。这是华威大学 ES327 个人项目。

```mermaid
flowchart LR
    A["器件手册<br/>和假设"] --> B["模型 A<br/>快速 Simulink 模型"]
    B --> C["数据集<br/>3000 个设计"]
    C --> D["预测模型<br/>ANN 和 GPR"]
    D --> E["NSGA-II<br/>多目标优化"]
    E --> F["选出的设计<br/>重新仿真"]
    F --> G["模型 B 核对<br/>Simscape 电路"]
```

### 主要内容

- **两个逆变器模型：** 模型 A 是快速的 Simulink 数学模型；模型 B 是 Simscape Electrical 电路，用来核对模型 A。
- **6 种主要功率器件：** 覆盖 400、800 和 1000 V 平台，参数来自公开手册。
- **5 种调制方式：** 六步方波、SPWM、THIPWM、SVPWM 和 DPWM。
- **2 种负载：** 采用磁场定向控制（FOC）的永磁电机，或 RL 负载。
- **数据可追溯：** 代码中注明器件参数是手册表格值、曲线读数还是假设。

## 主要结果

> [!NOTE]
> 所有结果都来自仿真，还没有经过实物验证。

### 预测精度

447 个没有参加训练的设计点，平均绝对误差：

| 预测量 | ANN | GPR |
|---|---:|---:|
| 效率（百分点） | 0.056 | **0.047** |
| 开关管结温（°C） | 0.37 | **0.36** |
| 电流谐波 THD（百分点） | 0.23 | **0.14** |
| 电容纹波电流（A） | **1.22** | 1.79 |

![预测精度](EV_Inverter_Sim/results/figures/06_ai_accuracy.png)

### 经过仿真核对的设计

保持原电机电感时，下表列出每种器件重新仿真过的 GPR 设计中效率最高的一个：

| 平台 | 器件 | 调制方式 | 开关频率 | 加权效率 | 逆变器体积 | 逆变器成本 |
|---|---|---|---:|---:|---:|---:|
| 400 V | Si IGBT | SVPWM | 14.5 kHz | 97.10% | 4.93 L | $957 |
| 400 V | SiC MOSFET | DPWM | 17.2 kHz | 99.04% | 3.89 L | $1,059 |
| 800 V | Si IGBT | SVPWM | 14.5 kHz | 96.73% | 3.55 L | $967 |
| 800 V | SiC MOSFET | DPWM | 17.2 kHz | 99.24% | 3.55 L | $1,131 |

重新仿真的 39 个 GPR 设计全部满足限制，16 个 ANN 设计中有 12 个满足。这里合计了两种电压上升时间限值：0.1 µs（28 个 GPR、8 个 ANN）和放宽后的 0.05 µs（11 个 GPR、8 个 ANN）。成本大多按零售价估算，只适合相互比较。

### 两个模型是否一致

在 35 个测试工况中，模型 A 和 B 的效率相差不超过约 0.03 个百分点，结温相差不超过 0.4 °C。两者共用控制器和损耗数据，所以这只能说明模型实现正确，不能证明与实物一致。

![模型 A 和模型 B 对比](EV_Inverter_Sim/results/figures/04_modelA_vs_modelB.png)

### AI 搜索与直接仿真对比

**待更新。** 直接仿真搜索正在补跑更多随机起点，因此这里暂不下结论。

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
| 2. 训练 | `ev_ml_train('ANN')` 和 `ev_ml_train('GPR')` | `results/ml/` |
| 3. 检查精度 | `ev_ml_report` | `results/ml/ml_errors.csv` |
| 4. 优化 | `ev_nsga2('GPR',200,100,1,[],2)` | `results/opt/front_GPR_s1_v2.csv` |
| 5. 抽查核对 | `ev_opt_verify({'GPR_s1_v2_sample'},2,'my_check.csv')` | `results/opt/my_check.csv` |

第 1、2 步会跳过已经保存的内容。想从头重做，请先把原来的分段数据或训练好的模型移到别处。第 3、4 步会覆盖表中的结果文件。在作者的电脑上，生成数据约 57 分钟，训练 GPR 约 64 分钟。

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
    ├── ml/                     ANN 和 GPR 的训练与测试
    ├── opt/                    NSGA-II 优化与核对
    ├── results/                数据、训练好的模型和图
    └── README.md               详细技术说明
```

## 局限

- 电机是代表性参数，不是量产电机，没有考虑磁饱和和铁耗。
- 开关瞬态是理想的，没有计算电磁干扰，关断过电压只是估算。
- 元件价格大多是公开零售价，不是车规批量价，因此 1000 V SiC 的成本严重偏高。
- 工况权重、THD 限值和母线波动限值都是假设，不是认证工况或标准。

## 进度

- [x] 搭建并互相核对两个逆变器模型
- [x] 生成 3000 个设计点的数据集
- [x] 训练并测试 ANN 和 GPR 模型
- [x] 完成优化，并重新仿真部分设计
- [ ] 完成与直接仿真优化的对比
- [ ] 低压硬件验证（计划中）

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
