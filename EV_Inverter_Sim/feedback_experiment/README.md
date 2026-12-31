# 补充实验：把不合格设计加入训练 / Feedback experiment

**English summary.** The 62 AI-selected designs that failed the final simulation check were simulated at five operating points each (310 points) and added to the training data. The optimisation was then repeated with four random starts. This was compared with simply using a larger safety margin on current distortion (THD). All results come from simulation.

主要优化中有 62 个 AI 选出的设计没有通过仿真核对。本实验把它们在 5 个工况下的结果（共 310 个点）加入训练，再重新优化，并与“只加大 THD 余量”对比。所有结果都来自仿真。

| 做法 / Method | GPR 合格 / passed | ANN 合格 / passed |
|---|---:|---:|
| 原模型，THD 余量 3% / original models, 3% THD margin | 73 / 80 | 30 / 80 |
| 原模型，THD 余量 6% / original models, 6% THD margin | 79 / 80 | 47 / 80 |
| 加入不合格设计后重新训练，余量 3% / retrained with failed designs, 3% margin | 80 / 80 | 71 / 80 |

- 每格是 4 个随机起点、每个起点抽 20 个设计。对应的原始合计是 103/160，不是主要结果里的 117/179，因为后者还包含 19 个固定电感的设计。
- GPR：重新训练 80 个全部合格，只加大余量是 79 个，差不多。ANN：重新训练的合格数明显更多。这里只用了 4 个随机起点。
- 新做的两种做法里，320 个设计仍有 43 个不合格（40 个 400 V Si IGBT，3 个 800 V Si IGBT），THD 为 5.003%–5.306%，略超 5% 的上限。
- `hist_*.csv` 里的综合得分是 AI 预测值，不是仿真值。

## 文件 / Files

- `run_feedback.m`：完整实验；`run_feedback.log`：运行记录；`fb_live.m`：进度窗口。
- `results/feedback_points.csv`：加入训练的 310 个点。
- `results/feedback_test_errors.csv`：447 个测试设计上的误差，重新训练前后对比。
- `results/ml/*fb_*.mat`：重新训练后的模型。
- `results/opt/verify_*.csv`：仿真核对结果（`m6` 是余量 6%，`fb` 是加入不合格设计）。

## 重新运行 / Run it again

与上一级文件夹完全相同的代码、模型和数据没有重复上传。先在本文件夹运行：

```matlab
prepare_folder      % 从上一级复制所需文件 / copy the shared files
run_feedback        % 已有结果的步骤会跳过 / finished steps are skipped
```

想从头计算，请先把 `results` 里的 `feedback_*.csv`、`ml/*fb_*.mat` 和 `opt` 里的结果移到别处，再运行这两条命令。
