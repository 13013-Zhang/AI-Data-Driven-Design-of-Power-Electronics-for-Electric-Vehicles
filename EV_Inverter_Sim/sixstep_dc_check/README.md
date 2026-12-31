# 六步方波直流偏置：原因和重算结果（2026-12-30）

本文件夹记录查找原因的过程。之后控制器已修正，正式数据、模型和 AI 结果都已重做（2026-12-31），最终数字以上一级的 `results` 为准。仿真波形数据（`data/*.mat`）没有放到 GitHub，可以用这里的程序重新生成。

**English:** How the cause of the false DC offset was found. The controller has since been corrected and all affected results were rerun; the final numbers are in `../results`. Figures in English: `cause_en.png` and `modulation_compare_en.png`.

## 原因
六步方波的电压幅值固定，控制器只能靠调节电压角度来控制转矩（`blocks/fcn_controller.m` 第 11 到 16 行，积分增益 150）。
电流里只要有一点直流分量，转矩就会按基波频率波动；调节环把这个波动也当成误差去修正，角度跟着摆动，正负半周不再对称，又产生新的直流电压。4000 rpm 时这个作用比电阻的衰减更强，所以偏置越来越大。
这是控制器设置问题，不是六步方波本身的特性，也不是死区造成的。

实验（800 V SiC，4000 rpm，150 Nm，同一个模型 A，只改传入参数）：

| 实验 | 直流分量 |
|---|---|
| 正式控制器 | 17 A（4 ms）到 61 A（30 ms）到 134 A（45 ms），之后失控，超过 1000 A |
| 角度固定 | 13 A 衰减到 1.5 A（30 ms），再到 0 |
| 增益降到 0.5 / 0.25 / 0.1 倍 | 都衰减，增益越低越快 |
| 正式增益，初始电流取精确稳态值 | 仍从 1.3 A 长到 19 A（60 ms），所以初始电流只是起因，不是根源 |
| 去掉死区 | 仍然增大（30 ms 时 60 A） |
| 10000 rpm，正式控制器 | 慢慢衰减（45 ms 时 0.9 A），正式统计时还剩 3 到 11 A |
| 模型 B，前 4 个周期 | 17、21、26、31 A，与模型 A 相同；角度固定时同样衰减 |

简化的线性分析也得到同样结论：4000 rpm 不稳定，10000 rpm 稳定（临界增益的数值只是近似，仿真的临界值更高）。

## 重算方法
角度固定，微调到平均转矩等于指令，等直流分量衰减后统计 4 个周期。结温迭代、损耗和 THD 的算法与正式结果相同。
16 个工况的前后对比在 `compare.csv`，图在 `cause.png` 和 `modulation_compare.png`；英文版是 `cause_en.png` 和 `modulation_compare_en.png`。

## 训练数据
2975 个有效设计中有 593 个是六步方波。抽查 36 个：损耗平均差 0.7 %（最大 2.2 %），效率最多差 0.04 个百分点，THD 平均差 0.6、最大差 2.3 个百分点。
没有重算全部 593 个。去掉全部六步方波后重新训练，结果在 `data/ml_GPR.csv` 和 `data/ml_ANN.csv`。

## 程序
`dc_sim` 长时间仿真；`exp1`、`exp2` 原因实验；`fix_run`、`exp3` 重算；`exp_b` 模型 B；`exp_ds` 抽查训练数据；`exp_ml` 重新训练；`summary.py` 汇总和画图；`summary_en.py` 画英文版，用的是本机 `backup_before_sixstep_fix` 里修正前的数据，没有这个文件夹就不能重画。

## 后续（2026-12-31）
修正已经用到正式模型，六步方波数据、AI、优化和 report 全部重做并替换。这里的结果是当时的检查记录；正式数据以 `results` 为准。
