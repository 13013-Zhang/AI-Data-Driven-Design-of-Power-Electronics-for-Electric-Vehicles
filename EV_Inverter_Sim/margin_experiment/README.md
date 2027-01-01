# 加大 THD 安全余量的补充实验 / Larger THD safety margin（2027-01-01）

**English summary.** The optimisation was repeated with larger safety margins on current distortion (THD). For each setting, 80 selected designs (four random starts, 20 each) were simulated again. With GPR, raising the margin from 3% to 9% increased the number that met every limit from 73 to 80 of 80. ANN needed a 15% margin to go from 30 to 80 of 80. The cost was small: the best Si IGBT efficiency fell by about 0.15 to 0.17 percentage points and SiC hardly changed. The 9% and 15% values were picked after seeing the results and were not checked with new random starts. All results are simulated. This experiment was done after the project report and is not part of it.

**结论：THD 余量从 3% 加大到 9%，GPR 选出的设计 80 个全部合格；ANN 要加到 15% 才全部合格。代价很小。建议以后用 GPR，余量取 9%。**

这个实验在项目报告完成之后做，没有写进报告，也没有改动原来的结果。

## 做了什么

AI 预测的 THD 有误差，所以优化时不能让预测值贴着 5% 的上限。“余量 9%”的意思是预测值不能超过 5% × (1 − 0.09) = 4.55%。

每种情况用随机种子 1 到 4 各优化一次（种群 200，100 代），每次从结果里等间隔抽 20 个设计，用 Simulink 仿真核对，共 80 个。要比较的余量在计算前就定好，下面列出全部结果。3% 和 6% 的原模型、“补学后 3%”是以前的结果，其余是这次新算的。

“补学后”指把以前 62 个不合格设计加入训练后的模型。

## 结果

| 模型 | 余量 | 合格（共 80） | 4 个种子各合格 | 仿真 THD 最高 | 超体积平均 | $1200 以内最低损耗（4 次平均） |
|---|---|---|---|---|---|---|
| GPR | 3%（原来） | 73 | 19, 17, 17, 20 | 5.21% | 0.406 | 0.83% |
| GPR | 6% | 79 | 20, 19, 20, 20 | 5.07% | 0.409 | 0.85% |
| **GPR** | **9%** | **80** | 20, 20, 20, 20 | 4.81% | 0.410 | 0.91% |
| GPR | 12% | 80 | 20, 20, 20, 20 | 4.83% | 0.403 | 0.89% |
| GPR 补学后 | 3% | 80 | 20, 20, 20, 20 | 4.91% | 0.406 | 0.83% |
| ANN | 3%（原来） | 30 | 11, 5, 8, 6 | 5.36% | 0.400 | 0.87% |
| ANN | 6% | 47 | 17, 11, 10, 9 | 5.31% | 0.410 | 0.83% |
| ANN | 9% | 59 | 16, 13, 15, 15 | 5.32% | 0.413 | 0.85% |
| ANN | 12% | 78 | 20, 19, 20, 19 | 5.26% | 0.410 | 0.90% |
| ANN | 15% | 80 | 20, 20, 20, 20 | 4.94% | 0.411 | 0.90% |
| ANN 补学后 | 3% | 71 | 16, 19, 17, 19 | 5.27% | 0.409 | 0.85% |
| ANN 补学后 | 6% | 79 | 20, 20, 19, 20 | 5.14% | 0.407 | 0.87% |
| ANN 补学后 | 9% | 80 | 20, 20, 20, 20 | 4.88% | 0.411 | 0.87% |

超体积和损耗只用仿真合格的设计计算。超体积越大越好，同一种情况的 4 次结果之间本来就相差约 0.01 到 0.03。

所有不合格的设计都是 IGBT，而且都只超了 THD 这一项。

## 代价（GPR，3% 和 9% 相比）

| | 余量 3% | 余量 9% |
|---|---|---|
| 750 V IGBT 最便宜的合格设计 | $764 | $764 |
| 750 V IGBT 最高加权效率 | 97.93% | 97.78% |
| 1200 V IGBT 最高加权效率 | 97.29% | 97.12% |
| 1200 V SiC 最高加权效率 | 99.35% | 99.33% |
| $1200 以内最低损耗（平均） | 0.83% | 0.91% |

- 最便宜的 750 V IGBT 设计价格没有变。IGBT 的最高效率低了约 0.15 到 0.17 个百分点，SiC 几乎不变。
- $1200 以内的损耗平均高了 0.08 个百分点，主要来自种子 4（1.04%）；另外 3 次是 0.84% 到 0.90%，原来是 0.83% 到 0.87%。

## 为什么 ANN 要留更多

ANN 对 400 V IGBT 的 THD 平均低估约 8%。余量小于这个误差时，很多设计仍会超标。补学之后误差变小，所以 9% 就够。

## 不能说过头的地方

- 80 个全部合格不等于以后不会失败。即使这 80 个设计互相独立，真实不合格率仍可能有约 4%（95% 置信上限）；同一次优化出来的设计彼此相似，实际的把握更小。选出的设计仍然要仿真核对。
- “9%”和“15%”是看过结果后选的，用的也是同样的 4 个种子，没有用新的种子再验证。
- 合格只表示仿真合格。THD 本身还没有在高压硬件上验证。
- 比较的是每种情况 80 个设计。主要结果里的“179 个中 62 个不合格”还包括 19 个固定电机电感的设计，不能直接和这里的数字相比；对应的数字是 160 个中 57 个不合格。

## 文件和重新运行

| 文件 | 内容 |
|---|---|
| `prepare_folder.m` | 复制重跑所需的代码、模型和数据 |
| `run_margin.m`、`run_margin.log` | 优化和核对，约 55 分钟；运行记录 |
| `compare_margin.py` | 比较并生成下面两个表，几秒 |
| `results/margin_summary.csv` | 全部汇总数字 |
| `results/margin_failed.csv` | 不合格的设计 |
| `results/opt/` | 每次优化的前沿、抽样和核对结果 |

只想重新汇总，在本文件夹运行 `python compare_margin.py`。它会读取 `../results/opt` 和 `../feedback_experiment` 的结果，并重写上面两个表。

想重新优化和核对，在 MATLAB 里进入本文件夹，运行：

```matlab
prepare_folder      % 复制所需文件 / copy the shared files
run_margin          % 已有结果的步骤会跳过 / finished steps are skipped
```

想从头计算，请先把 `results/opt` 里的文件移到别处。
