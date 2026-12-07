# EV 三相逆变器模型（MATLAB / Simulink R2026a）

## 运行步骤
1. 解压，在 MATLAB 里把“当前文件夹”切到 `ev_inverter`。
2. 打开 `main_run_all.m`，**按节运行**（光标放在节内按 Ctrl+Enter）。
   - 第 1 节：`ev_build_model` 自动生成并编译 `ev_inverter_model.slx`（无需手动连线）。
   - 第 2 节：Simulink 与纯脚本循环对比。预期差异接近 0（例如小于 1e-6）；把数值填进报告第 4 节。
   - 第 3 节：单工况波形。
   - 第 4 节：8 组研究（170 个工况，每个迭代 2 次）。耗时取决于电脑，建议先设 `quick = true` 试跑。
   - 第 5 节：生成报告用图，保存在 `results/figures/`。
3. 手动在 Simulink 里按 Run 也可以（默认工况：400 V SiC SVPWM）。结果在 `out.ylog`。

只需要 MATLAB + Simulink；不使用 Simscape 或其他工具箱。

## 换工况
```matlab
c = ev_config('Vdc',800,'dev','IGBT','mod','DPWM1','fsw',15e3,'speed',3000,'torque',120);
[r, w] = ev_run_case(c);          % Simulink
[r, w] = ev_run_case(c,'script'); % 不用 Simulink
```
调制方式：SPWM, THIPWM, SVPWM, DPWMMAX, DPWMMIN, DPWM0, DPWM1, DPWM2。

## 文件
| 文件 | 作用 |
|---|---|
| ev_build_model.m | 用代码创建 Simulink 模型 |
| ev_controller.m | FOC 电流环（双更新、一拍延迟、死区补偿） |
| ev_modulator.m | 零序注入、三角载波、死区 |
| ev_bridge.m | 三相桥：器件压降、导通/开关损耗 |
| ev_dclink.m / ev_pmsm.m | 电池+母线电容 / 内置式永磁同步电机 |
| ev_logger.m | 信号与能量积分记录 |
| ev_device.m / ev_motor.m | 器件与平台参数（要改参数只改这里） |
| ev_study.m | 测试矩阵 |
| ev_metrics.m / ev_analytic.m | 性能指标 / 解析公式验证 |
| ev_plot_results.m | 出图 |

## 重要说明
- **本代码没有在真实 MATLAB/Simulink 中运行过。** 物理方程和指标在 GNU Octave 中运行验证，全矩阵用一个与 .m 函数在两个测试工况上逐点一致的 C++ 步进器完成。`ev_build_model.m` 与 Simulink 相关接口未经实测。若报错，把完整错误信息发给我。
- 若提示 MATLAB Function 模块缺少编译器，在 Add-Ons 中安装 MinGW-w64。
- `reference_results/` 是上述预计算结果，用来核对你的运行结果。
- 器件参数取自数据手册的典型值（经网页提取，部分表格列对应关系需对照原 PDF 核对，尤其是 FS820R08A6P2B 和 FS380R12A6T4B 的导通压降）。标记 ASSUMED 的值，以及电机、电池、母线参数、死区时间、损耗缩放指数均为假设值。如有 TAE 授权数据可替换（注意 NDA）。
- 修改 `ev_param_names.m` 时必须同步修改 `ev_unpack.m`。
