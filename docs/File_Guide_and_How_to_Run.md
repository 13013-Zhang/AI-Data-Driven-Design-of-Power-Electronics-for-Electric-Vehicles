# 文件说明和自己运行的方法

2026年12月31日 · @13013-Zhang

模型、数据、程序和结果都在 `EV_Inverter_Sim` 文件夹。平时最常用的是 `ev_open`（打开模型看波形）、`ev_run`（算一个工况）和 `results` 文件夹（看结果）。需要的软件和下载方法见[中文首页](../README_zh.md)。

**这是 GitHub 版说明。** 高压工况的原始波形、示波器原始数据、旧版备份和电路板的单片机程序没有上传，用到它们的命令会在下面注明。

## EV_Inverter_Sim 里有什么

它像一条流水线：参数进去，模型仿真，数据交给 AI 学习，AI 帮忙挑设计，最后再用仿真核对。

| 文件夹                                  | 干什么的                                                                                          | 你需要动吗                         |
|-----------------------------------------|---------------------------------------------------------------------------------------------------|------------------------------------|
| `config`                                | 所有参数：芯片、电机、价格、默认工况                                                              | 想改数据时，在副本里改             |
| `models`                                | 6 个 Simulink 模型文件                                                                            | 用 `ev_open` 打开                  |
| `blocks`、`build`                       | 用代码自动搭出模型的“图纸”                                                                        | 一般不用                           |
| `run`                                   | 运行仿真、批量仿真、画图                                                                          | 经常用                             |
| `ml`                                    | 训练 AI，让它学会预测                                                                             | 重新训练时才用                     |
| `opt`                                   | 自动寻找又省电、又小、又便宜的设计                                                                | 想自己优化时用                     |
| `sens`                                  | 每次改一个假设，看结论会不会变                                                                    | 很少用                             |
| `feedback_experiment`                   | 补充实验：把失败的设计教给 AI，看能不能改进                                                       | 看结果，见第 7 步                  |
| `margin_experiment`                     | 后续实验：加大 THD 安全余量，看合格率和代价                                                       | 看结果，打开里面的 README          |
| `report_figures`                        | 画 12 张主要结果图的 MATLAB 程序                                                            | 想重画时用，见第 6 步              |
| `pcb_48V`                               | 自制 48 V 电路板的仿真，低压对照组                                                            | 看波形，见第 8 步                  |
| `all_figures`                           | 全部波形图和数据图，以及画图的 MATLAB 程序                                                        | 想看图、自己做对比时用，见第 9 步 |
| `sixstep_dc_check`                      | 查六步方波电流偏移的原因，以及修正前后的对比                                                      | 想了解原因时看                     |
| `literature_check`                      | 和公开论文的实测数据比较                                                                          | 想看依据时看                       |
| `pipeline`                              | 一次重跑全部步骤                                                                                  | 全套重跑时才用                     |
| `results`                               | 正式结果：表格、图、训练好的 AI                                                                   | 只看，不要改                       |

## 自己运行：从最简单的开始

第 1 到 4 步不会改动正式结果，可以放心试。时间是在作者的电脑上实测的，电脑同时开着很多程序时会慢一些。

### 准备：每次打开 MATLAB 先做

在 MATLAB 的命令窗口输入下面两行，把“下载的文件夹”换成你电脑上的位置：

```matlab
cd('下载的文件夹\EV_Inverter_Sim')
ev_setup
```

### 第 1 步：打开模型看波形（约半分钟）

```matlab
ev_open('A')
```

1.  模型打开后，点上方绿色的 Run。

2.  双击 Scope，从上到下是相电流、线电压、母线电压和转矩。

3.  关闭时如果问要不要保存，选**不保存**。

正常的电流是三条互相错开的平滑波浪，最高约 150 A，边缘的小锯齿来自开关动作。最开始约 1 ms 不规则，是正常的启动过程。

![800 V SiC 的三相电流](File_Guide_and_How_to_Run_files/image1.png)

想看电路元件搭成的模型 B，输入下面这句，再点 Run：

```matlab
ev_open('B','Vdc',400,'dev','igbt750')
```

### 第 2 步：算一个工况（第一次约 15 秒，之后约 2 秒）

```matlab
R = ev_run(ev_case('Vdc',800,'dev','sic1200'),'A')
```

意思是：800 V 电池、SiC 芯片，其余用默认值（4000 转/分、150 Nm、每秒开关一万次）。屏幕会列出一串数字，主要看这几个：

| 名字    | 意思                       | 应该得到 |
|---------|----------------------------|----------|
| `eff`   | 效率，越高越省电           | 99.22%   |
| `Ploss` | 浪费的功率                 | 503 W    |
| `THDi`  | 电流不干净的程度，越小越好 | 2.78%    |
| `TjT`   | 芯片温度                   | 73.4 °C  |
| `TjOK`  | 1 表示没有过热             | 1        |
| `Te`    | 电机转矩，应接近设定的 150 | 150.0 Nm |

得到这些数字，就说明你的环境没有问题。

### 第 3 步：改一个条件，看有什么变化（每次约 2 秒）

```matlab
R = ev_run(ev_case('Vdc',800,'dev','igbt1200'),'A')
R = ev_run(ev_case('Vdc',800,'dev','sic1200','fsw',20e3),'A')
R = ev_run(ev_case('Vdc',48,'dev','simos100','torque',5),'A')
```

| 改了什么     | 效率   | 损耗   | THD   | 说明什么                       |
|--------------|--------|--------|-------|--------------------------------|
| 换成 IGBT    | 97.81% | 1426 W | 3.18% | 浪费的电约是 SiC 的 2.8 倍     |
| 开关频率加倍 | 98.59% | 909 W  | 1.47% | 电流更干净，但更费电           |
| 48 V 低压    | 99.09% | 19 W   | 2.77% | 功率很小，不能直接和高压比损耗 |

还可以改 `speed`（转速）、`torque`（转矩）和 `mod`（`SIXSTEP`、`SPWM`、`THIPWM`、`SVPWM`、`DPWM`）。电压和芯片要配对：

| 电压   | 可用的芯片名                    |
|--------|---------------------------------|
| 48 V   | `simos100`                      |
| 400 V  | `igbt750`、`sic750`、`simos650` |
| 800 V  | `igbt1200`、`sic1200`           |
| 1000 V | `igbt1700`、`sic1700`           |

把最后的 `'A'` 换成 `'B'` 就用模型 B，效率几乎一样，但要约 3 分钟。

### 第 4 步：比较几种芯片，存成自己的表（约 10 秒）

```matlab
dev = {'igbt750','sic750','igbt1200','sic1200'}; V = [400 400 800 800]; T = table();
for k = 1:4
    R = ev_run(ev_case('Vdc',V(k),'dev',dev{k}),'A');
    T = [T; table(dev(k),V(k),R.eff,R.Ploss,R.THDi,max(R.TjT,R.TjD),'VariableNames',{'dev','Vdc','eff','loss_W','THD','Tj'})];
end
disp(T)
if ~isfolder('my_results'), mkdir('my_results'); end
writetable(T,'my_results/compare4.csv')
```

四种芯片的效率应依次为 97.98%、99.02%、97.81% 和 99.22%。表格存在新建的 `my_results` 文件夹，可以用 Excel 打开。

想同时看体积和成本，用 `ev_design`。下面的 `4` 是电容个数：

```matlab
R = ev_design('sic1200',4,'fsw',10e3,'speed',4000,'torque',320);
[R.eff R.volume R.cost R.feasible]
```

四个数依次是效率约 99.2%、体积约 3.9 L、成本约 1179 美元，最后的 1 表示合格。

### 第 5 步：重新画图（几秒钟）

在 PowerShell 里先进入 `EV_Inverter_Sim` 文件夹，再运行：

```powershell
cd "下载的文件夹\EV_Inverter_Sim"
python run/plot_tables.py
python run/plot_dataset.py
```

第一个画 `results/figures` 的 12 张图，第二个画 `results/analysis` 的 6 张图。它们会用现有数据重画，并替换同名的图；数据没变，图就不会变。

### 第 6 步：重画主要结果图（约 2 分钟）

先做“准备”那两行，再输入：

```matlab
addpath('report_figures')
make_figures([],[],fullfile(pwd,'my_results','report_figures'))
```

你会在 `my_results/report_figures` 得到 12 张图，每张都有 PDF 和 PNG 两种格式。它只读取结果，不会改动正式的图。

### 第 7 步：看补充实验的结果（几秒钟）

先做“准备”那两行，再输入：

```matlab
r = 'feedback_experiment/results/opt';
for t = {'GPR_m6','GPRfb_fb','ANN_m6','ANNfb_fb'}
    n = 0;
    for s = 1:4
        T = readtable(fullfile(r,sprintf('verify_%s_s%d.csv',t{1},s)));
        n = n + sum(T.ok);
    end
    fprintf('%s: %d / 80\n',t{1},n)
end
```

应该依次得到 79、80、47 和 71，也就是 80 个设计里有几个合格。`m6` 是只加大安全余量，`fb` 是加入失败设计重新训练。作为对比，原来的 GPR 是 73，ANN 是 30。

想重跑这个实验，见 [`feedback_experiment` 的说明](../EV_Inverter_Sim/feedback_experiment/README.md)。

### 第 8 步：看 48 V 电路板的仿真波形（约 20 秒）

先进入电路板的文件夹，再看波形。不加编号会列出全部 16 个工况：

```matlab
cd('下载的文件夹\EV_Inverter_Sim\pcb_48V')
pcb_plot
pcb_plot('V4')
pcb_plot('sw')
```

`V4` 是 24 V 空载、SVPWM 1.0 档，也就是实测 14.16 V 的那个工况。`sw` 是 24 V 的开关边沿放大图。这几句只读已有数据，不会改动结果。

| 编号             | 工况                                                |
|------------------|-----------------------------------------------------|
| `V1` 到 `V4`     | 12 V 和 24 V 空载，和实测比较用                     |
| `N1`、`N2`       | 48 V 空载                                           |
| `R1`、`R2`       | 48 V，接 4.7 Ω 和 330 Ω 电阻                        |
| `G1`、`G4`、`G6` | 24 V 接电机                                         |
| `G2`             | 48 V 接电机，程序不改。电机会过热，实物不要这样运行 |
| `G3`、`G5`、`G7` | 48 V 接电机，输出强度减半                           |
| `G8`             | 48 V 接电机，带较大的负载                           |

想换条件自己算一次，用下面这句。它会现场仿真并画图，不保存结果。我试运行时第一次用了约 4 分钟：

```matlab
pcb_plot(pcb_case('Vdc',48,'M',0.4,'Rload',1e6))
```

`Vdc` 是电源电压，`M` 是输出强度，`Rload` 是每相负载电阻；`1e6` 表示几乎不接负载。结果里 12 V 和 24 V 的空载电压有实测支持，其余都没有实测。接电机的工况已按实测的 9.4 Ω 重算。12 V、24 V、48 V 的对比结果在 results_3V，运行 pcb_study3 可以重算，已完成的工况会跳过；图在 all_figures 的 3V 文件夹。模型截图在 `all_figures/model_screenshots`，英文版在 `all_figures/en/model_screenshots`。

示波器比较的图在 `all_figures/scope`，数据在 `pcb_48V/results_scope`。

### 第 9 步：看全部波形图，自己做对比

只想看图，不用开 MATLAB，直接打开 `EV_Inverter_Sim/all_figures` 里的图片。中文版一共 336 张，见下表。英文版在里面的 en 文件夹，分类和文件名都相同：

| 文件夹         | 张数 | 内容                                                                                   |
|----------------|------|----------------------------------------------------------------------------------------|
| `compare_sets` | 53   | 排好的对比图，建议先看：比较调制方式、芯片、工况和开关频率                             |
| `all_cases`    | 165  | 每个正式工况一张：电流、电压、转矩和频谱。另外几张 dataset、opt 开头的是试画的 AI 设计 |
| `48V`          | 21   | 自制电路板的仿真，其中两张含实测                                                       |
| `3V`           | 36   | 自制电路板在 12 V、24 V、48 V 下的仿真对比                                             |
| `scope`        | 7    | 12 V 空载：示波器实测和仿真对比                                                        |
| `high_voltage` | 40   | 18 个代表工况的大图和频谱                                                              |
| `results`      | 14   | 损耗、AI 误差、优化结果等数据图                                                        |

想自己选几个工况并排看，在 MATLAB 里输入下面几句。GitHub 版没有高压原始波形，所以要先用 `wave_run` 生成这几个工况：

```matlab
cd('下载的文件夹\EV_Inverter_Sim\all_figures')
T = wave_cases;
T(T.dev=="sic1200" & T.op=="4000rpm",1:9)
wave_run(["main_080" "main_086" "main_089"])
wave_compare(["main_080" "main_086" "main_089"])
```

`T(...)` 那一行列出 800 V SiC 在 4000 转/分时的工况编号。最后一行把 SPWM、SVPWM 和 DPWM 并排画出来，图片存在 `my_compare` 文件夹。一次最好不超过 8 个。

想看 AI 训练或优化里的某一个设计，用下面两句。它们会先仿真，再画图：

```matlab
wave_design('dataset',1234)
wave_design('opt',57)
```

第一句是 3000 个训练设计里的第 1234 个，第二句是 179 个核对过的优化设计里的第 57 个。图片存在 all_cases 文件夹，文件名以 dataset 或 opt 开头。

看图时注意：六步方波接电机的图已在 12 月 31 日用修正后的控制器重画，电流不再整体偏移。

### 第 10 步：自己做一次 AI 优化（约 2 到 3 分钟）

**第 4 个数必须写 99 这样的新编号。** 编号 1 到 4 是正式结果，写它们会覆盖。

```matlab
S = ev_nsga2('GPR',200,100,99,[],2);
S.front(1:5,:)
```

AI 会试 20,200 个设计，留下一批各有所长的。每行是一个设计，`eff` 是效率，`cost` 是成本，`volume` 是体积。

AI 只是预测，还要用仿真核对。下面从中挑 5 个：

```matlab
T = readtable('results/opt/front_GPR_s99_v2.csv');
T = T(round(linspace(1,height(T),5)),:);
writetable(T,'results/opt/front_my5.csv');
ev_opt_verify({'my5'},2,'verify_my5.csv');
delete(gcp('nocreate'))
```

我测试时 5 个全部合格，效率预测平均只差 0.04 个百分点。结果在 `results/opt/verify_my5.csv`：`effAI` 是预测，`effSim` 是仿真，`ok` 为 1 表示合格。

### 第 11 步：全套重跑（约 8 到 9 小时）

**一般不需要做。** 只有改了芯片数据、电机或限制条件，想更新全部结论时才用。请在副本里跑，正式结果就不会受影响。

步骤如下，总时间是按作者电脑上一次重跑的用时估算的：

1.  复制一份 `EV_Inverter_Sim`，以下都在副本里做。把副本里的 `results` 改名为 `results_old`，再新建 `results` 和里面的 `live`、`ml`、`opt`、`sens`、`figures`、`analysis` 六个空文件夹。

2.  如果要改参数，现在改副本里 `config` 的文件。

3.  打开两个终端，都进入副本，分别运行：

```powershell
matlab -batch "run('pipeline/lane_a.m')"
```

```powershell
matlab -batch "run('pipeline/lane_b.m')"
```

4.  想看进度，就打开 MATLAB，进入副本文件夹，输入 `ev_live`。

5.  两个窗口分别显示 `LANE A DONE` 和 `LANE B DONE` 后，在 MATLAB 里进入副本，做最后的整理（约半小时）：

```matlab
ev_setup
ev_sens_pool
ev_sens_verify
ev_plots;
```

6.  在副本里运行第 5 步的两个 `python` 命令，得到新图。

中途要停，在两个窗口各按 Ctrl+C。之后重复第 3 点，会跳过已完成的部分；正在进行的那次优化会从头开始。这套重跑不包括补充实验。

## 哪些命令会覆盖正式结果

最稳妥的办法：第 1 到 4 步、第 6 步、第 8 步、第 9 步，以及第 7 步的看结果部分可以在原文件夹做，其他都在副本里做。

| 命令                                                                            | 会发生什么                                                        | 怎样避免                       |
|---------------------------------------------------------------------------------|-------------------------------------------------------------------|--------------------------------|
| `ev_open`、`ev_run`、`ev_design`、`ev_cost_volume`、`ev_ml_predict`、各进度窗口 | 不写任何结果，安全                                                | 打开模型后不要保存             |
| `pcb_plot`、`wave_compare`、`wave_design`                                       | 不改正式结果。后两个会在 `all_figures` 里存新图或新数据           | 可以放心用                     |
| `make_all`、`fig_48V`、`fig_hv_wave`、`fig_results`                             | 用现有数据重画第一批图，替换同名的图                              | 数据没变就没有影响             |
| `pcb_motor_ramp`、`pcb_losstable`、`build_pcb`                                  | 覆盖电机启动结果、开关损耗表或同名的电路板模型                    | 只在副本里运行                 |
| `make_figures`                                                                  | 不写输出位置时，会替换 `report_figures/figures` 里的正式图        | 像第 6 步那样写上自己的文件夹  |
| `run_feedback`                                                                  | 会重写补充实验的误差表和日志，缺少的结果会重新计算                | 只在副本里运行                 |
| `plot_tables.py`、`plot_dataset.py`、`ev_plots`、`ev_ml_report`                 | 用现有数据重画，替换同名的图和成绩表                              | 数据没变就没有影响             |
| `ev_sweep`                                                                      | 新建 `_part1.csv`，不覆盖正式表。但之后 `ev_plots` 会改用新表画图 | 看完后把 `_part1.csv` 移走     |
| `ev_nsga2`                                                                      | 编号 1 到 4 会覆盖正式的优化结果                                  | 编号用 99，并保留最后的 `[],2` |
| `ev_opt_verify`                                                                 | 写 `verify_v2.csv` 会整个替换正式核对表                           | 换成自己的文件名               |
| `ev_dataset`、`ev_dataset_merge`                                                | 不写名字时会动到正式的 3000 个设计                                | 加自己的名字，见下方           |
| `ev_sens_pool`、`ev_sens_verify`                                                | 覆盖敏感性分析的正式结果                                          | 只在副本里运行                 |
| `lane_a.m`、`lane_b.m`、`lane_a7.m`                                             | 即使结果都在，前两个仍会重写部分核对表                            | 只在副本里运行                 |
| `ev_rerun_sic`、`ev_check_b`、`ev_lit16`                                        | 覆盖对比工况或核对表                                              | 只在副本里运行                 |
| `build_modelA`、`build_modelB`                                                  | 重新生成模型，旧的移到 `models/backup`                            | 只在副本里运行                 |
| `literature_check` 里的 `.py`                                                   | 多数会替换那里的表和图                                            | 只在副本里运行                 |

想自己仿真一小批设计，这样写不会碰到正式数据（30 个，约 50 秒；数量必须是 30 的倍数）：

```matlab
ev_dataset(1,1,30,'mytest'); T = ev_dataset_merge('mytest');
```

改 `config` 里的文件虽然不会马上改变结果，但之后算出的数字就和正式结果对不上了，所以也请在副本里改。

## 每个文件是干什么的

这部分当字典用，不需要从头读。

### EV_Inverter_Sim 最外层：直接输入名字就能用

| 文件                                                     | 作用                                                   |
|----------------------------------------------------------|--------------------------------------------------------|
| `README.md`                                              | 总说明，包括参数、限制和主要结果                       |
| `ev_setup.m`                                             | 告诉 MATLAB 到哪里找其他文件，每次打开 MATLAB 先运行它 |
| `ev_open.m`                                              | 打开模型并填好参数，之后可以点 Run                     |
| `ev_live.m`                                              | 全套重跑的实时进度窗口                                 |
| `ev_progress.m`、`ev_ml_progress.m`、`ev_opt_progress.m` | 只看某一步的进度：数据仿真、AI 训练、优化              |

### models：两个模型，6 个文件

模型 A 用公式计算，快；模型 B 用真实电路元件连接，慢。

| 文件                                                   | 内容                                             |
|--------------------------------------------------------|--------------------------------------------------|
| `EV_ModelA_PMSM.slx`                                   | 模型 A，带电机。所有正式数据主要用它             |
| `EV_ModelA_RL.slx`                                     | 模型 A，用电阻和电感代替电机                     |
| `EV_ModelB_PMSM_MOSFET.slx`、`EV_ModelB_PMSM_IGBT.slx` | 模型 B，带电机，分别用 SiC（或硅 MOSFET）和 IGBT |
| `EV_ModelB_RL_MOSFET.slx`、`EV_ModelB_RL_IGBT.slx`     | 模型 B，电阻电感负载                             |

### config：参数

| 文件                                  | 作用                                         |
|---------------------------------------|----------------------------------------------|
| `ev_case.m`                           | 一个工况的全部设置和默认值                   |
| `ev_devices.m`                        | 8 种芯片的手册数据，注明了出处               |
| `ev_motor.m`                          | 电机参数，是有代表性的电机，不是某款量产电机 |
| `ev_cost_data.m`                      | 体积和价格的原始数据                         |
| `ev_params.m`、`ev_operating_point.m` | 把设置换算成模型要的数字；算出需要多大电流   |
| `ev_default_params.m`                 | 直接双击模型时自动载入默认参数               |

### blocks 和 build：模型是怎么搭出来的

- `blocks`：模型里每个方块的计算代码。`fcn_controller` 控制电机电流，`fcn_modulator` 决定开关节奏，`fcn_carrier` 产生三角波，`fcn_inverter` 计算电压和损耗，`fcn_abc2dq`、`fcn_dq2abc` 做坐标换算。

- `build`：`build_modelA`、`build_modelB` 自动搭模型，另外四个是它们用到的小工具。

### run：仿真和画图

| 文件                                                                    | 作用                                                           |
|-------------------------------------------------------------------------|----------------------------------------------------------------|
| `ev_run.m`                                                              | 仿真一个工况，得到效率、损耗、谐波和温度                       |
| `ev_design.m`                                                           | 仿真一个设计，再加上体积、成本和是否合格                       |
| `ev_cost_volume.m`                                                      | 只算体积和成本，不仿真                                         |
| `ev_sweep.m`、`ev_cases.m`                                              | 批量仿真；`ev_cases` 是工况清单                                |
| `ev_plots.m`                                                            | 画 3 张对比图                                                  |
| `ev_dataset_plan.m`、`ev_dataset.m`、`ev_dataset_merge.m`、`ev_point.m` | 安排、仿真、合并 3000 个设计，给 AI 当练习题                   |
| `ev_metrics.m`、`ev_logA.m`、`ev_logB.m`、`ev_settle.m`                 | 从波形里算出结果的小工具                                       |
| `plot_tables.py`、`plot_dataset.py`                                     | 画 `results/figures` 的 12 张图和 `results/analysis` 的 6 张图 |
| `compare_v2.py`                                                         | 在屏幕上打印 AI 优化和直接仿真的得分对比                       |

### ml：AI 预测

- `ev_ml_train.m` 训练，`ev_ml_predict.m` 用训练好的 AI 预测，`ev_ml_report.m` 用没见过的设计考试并画图。

- `ev_ml_data.m`、`ev_ml_features.m`、`ev_ml_out.m` 负责整理输入和输出。

### opt：自动优化

- `ev_opt_problem.m` 是优化的“题目”：谐波上限 5%、行驶工况、惩罚项都写在这里。

- `ev_nsga2.m` 是搜索程序，`ev_opt_verify.m` 把 AI 选出的设计重新仿真。

- `ev_opt_eval.m`、`ev_opt_decode.m`、`ev_opt_gate.m`、`ev_opt_pool.m` 是给设计打分、检查开关速度、启动并行计算的小工具。

- `plot_opt.py`、`plot_opt_v2.py` 是旧的画图脚本，**现在运行会报错**，因为它们要读的旧表已不在。改用 `run/plot_tables.py`。

### sens：改变假设

- `ev_sens_cases.m` 是 20 种假设的清单，`ev_scenario.m` 说明每个系数。

- `ev_sens_run.m` 重新优化，`ev_sens_pool.m` 把所有设计放在一起重新打分，`ev_sens_verify.m` 用仿真核对。

- `ev_loss_correct.m` 在假设改变时修正 AI 的预测；`ev_sens_e0fix.m` 只补算一行数据。

### pipeline：全套重跑

- `lane_a.m` 是主线，`lane_b.m` 是副线，两个同时运行。

- `lane_a7.m` 只跑最后一步，也就是不用 AI 的直接仿真优化。

- `ev_check_b.m` 用模型 B 复核，`ev_lit16.m` 算论文对比要用的 16 个工况，`ev_rerun_sic.m` 重算对比工况里的 SiC 部分。

- `ev_note.m`、`ev_wait.m`、`ev_rd.m` 用来记录进度、互相等待和读表。

### literature_check：和论文比较

- 先看 `Literature_Comparison_Notes.md`，它写清了比较方法和结论；`SiC_Low_Current_Switching_Loss_Changes.md` 解释为什么修改 SiC 损耗。

- `comparison.png` 和 `check_700V.png` 是对比图，`.csv` 是对应的数字。

- `quasi_modelA.py` 用 Python 重算模型 A，其余 `.py` 各做一项核对。

### feedback_experiment：补充实验

这里只放补充实验自己的程序和结果。和外面相同的代码、模型和数据没有重复上传，重跑前先运行 `prepare_folder`。

| 文件                                            | 作用                                                   |
|-------------------------------------------------|--------------------------------------------------------|
| `run_feedback.m`                                | 主程序：重新仿真失败的设计、重新训练、重新优化、核对   |
| `fb_live.m`                                     | 这个实验的实时进度窗口                                 |
| `results/feedback_points.csv`                   | 62 个失败设计在 5 个工况下的数据，共 310 行            |
| `results/feedback_test_errors.csv`              | 补充训练前后的考试成绩                                 |
| `results/opt/verify_…csv`                       | 重新优化后选出的设计，已用仿真核对；`ok` 为 1 表示合格 |
| `prepare_folder.m`                              | 从上一级复制重跑所需的文件                             |
| `run_feedback.log`                              | 运行记录                                               |

### pcb_48V：自制电路板的仿真

| 文件                                          | 作用                                                             |
|-----------------------------------------------|------------------------------------------------------------------|
| `README.md`                                   | 命令和工况说明                                                   |
| `pcb_plot.m`                                  | 看波形，平时只用这个                                             |
| `pcb_case.m`                                  | 电路板和电机的全部参数，每个都标了来源：原理图、手册、实物或假设 |
| `pcb_run.m`、`pcb_study.m`                    | 仿真一个工况；仿真全部 16 个工况（约 15 分钟，已完成的会跳过）   |
| `pcb_motor_ramp.m`                            | 看电机从静止启动会不会失步                                       |
| `pcb_losstable.m`、`loss_table.csv`           | 计算开关损耗的程序和结果                                         |
| `build_pcb.m`、`ev_line.m`、`pcb_modulator.m` | 自动搭模型用的程序                                               |
| `PCB_48V_fast.slx`、`PCB_48V_motor.slx`       | 日常用的两个模型：接电阻，接电机                                 |
| `PCB_48V.slx`、`PCB_48V_leg.slx`              | 详细模型，只看开关边沿和算损耗。它很慢，不要直接点 Run           |
| `results`                                     | 16 个工况的结果表 `pcb_cases.csv` 和波形数据                     |

### all_figures：全部波形图和画图程序

| 文件                                                        | 作用                                                                                            |
|-------------------------------------------------------------|-------------------------------------------------------------------------------------------------|
| `README.md`                                                 | 工况编号、命令和看图时的注意事项                                                                |
| `wave_cases.m`                                              | 列出 165 个正式工况的编号                                                                       |
| `wave_compare.m`                                            | 把几个工况并排画；`wave_compare('sets')` 画 `compare_sets` 里缺少的图                           |
| `wave_fig.m`                                                | 画单个工况。加 `true` 会在窗口里打开，可以放大，例如 `wave_fig("main_086",true)`                |
| `wave_design.m`                                             | 仿真并画出任意一个 AI 设计                                                                      |
| `wave_run.m`                                                | 仿真 165 个正式工况并保存波形，已有的会跳过                                                     |
| `make_all.m`、`fig_48V.m`、`fig_hv_wave.m`、`fig_results.m` | 重画电路板图、示波器对比图、代表工况图和数据图，中英文各 118 张，不启动仿真，估计 20 到 30 分钟 |
| `hv_cases.m`、`hv_wave_run.m`                               | 18 个代表工况的清单和仿真                                                                       |
| `af.m`、`wave_load.m`、`wave_spec.m`、`wave_cache.m`        | 画图用的小工具。af_en.m 是图里文字的中英对照表                                                  |
| `data`                                                      | `check_official.csv` 是和正式结果的核对，全部一致                                     |

### sixstep_dc_check：六步方波的检查

| 位置                                                   | 内容                                                 |
|--------------------------------------------------------|------------------------------------------------------|
| `sixstep_dc_check/README.md`                           | 错误的原因、做过的实验和重算方法                     |
| `sixstep_dc_check/cause.png`、`modulation_compare.png` | 原因图；修正前后的对比图                             |
| `sixstep_dc_check/compare.csv`                         | 16 个工况修正前后的数字                              |
| `sixstep_dc_check` 里的 `.m` 和 `summary.py`           | 做这些实验和画图的程序                               |

### report_figures：主要结果图

- `make_figures.m` 一次画出 12 张图，`figures` 是画好的 PDF 和 PNG。

- `pcb_waveforms.csv` 和 `pcb_switching.csv` 是从示波器照片上读出的波形。

### results：正式结果

| 位置                                    | 内容                                                                                |
|-----------------------------------------|-------------------------------------------------------------------------------------|
| `main_all.csv`                          | 120 个对比工况                                                                      |
| `fsw_all.csv`                           | 改变开关频率的结果                                                                  |
| `validate_all.csv`                      | 模型 A 和 B 的对比                                                                  |
| `dataset_all.csv`                       | 3000 个设计，AI 的练习题；`dataset_part1.csv`、`dataset_part2.csv` 是合并前的两半   |
| `figures`、`analysis`，以及 3 张 `.png` | 所有图。**想看结果，先看 `figures`**                                                |
| `ml`                                    | 24 个训练好的 AI（`.mat`）和考试成绩                                                |
| `opt`                                   | 优化结果：`front_` 开头是选出的设计，`hist_` 是搜索过程，`verify_v2.csv` 是仿真核对 |
| `sens/verify.csv`                       | 改变假设后的设计，已用仿真核对                                                      |

## 常见问题

| 看到什么                                         | 怎么办                                                         |
|--------------------------------------------------|----------------------------------------------------------------|
| `Unrecognized function or variable 'ev_…'`       | 没有进入文件夹，重做“准备”那两行                               |
| 模型 B 出现很多橙色警告，提到 initial conditions | 正常，不影响结果。红色的才是错误                               |
| 提示“裕量不足”                                   | 芯片和电压不配，看第 3 步的配对表                              |
| 提示“没有可行工作点”                             | 这个转速和转矩超出了电机或电压的能力，把转速或转矩调低         |
| 不确定运行的是正式文件夹还是副本                 | 输入 `which ev_run` 看路径。切换文件夹前最好重开 MATLAB        |
| Python 提示 `No module named …`                  | 在 PowerShell 运行 `pip install numpy pandas matplotlib scipy` |
| 提示磁盘剩余不足 5 GB                            | 清理空间后重新运行同一命令，会接着做                           |

这些结果几乎都来自仿真。自己的电路板测过 12 V 和 24 V 空载，也在 12 V 下带动过电机，但还不能验证效率、温度和谐波。电路板的单片机程序不在这个文件夹里。
