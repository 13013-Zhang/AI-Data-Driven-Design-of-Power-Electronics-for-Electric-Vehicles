# 带负载测电流 THD：测试前的仿真

**English:** Simulated values expected in the planned 12 V and 24 V load tests. No current has been measured yet, so these results do not validate current THD.

`pcb_load_plan` 算出带负载测试时应看到的正常值。**全部是仿真，还没有实测，不能当作电流 THD 的验证。**

- `cases_load.csv`：每个工况一行。`12V_r4p7_SVPWM100` 表示 12 V、三只 4.7 ohm 星形负载、SVPWM、M = 1.00；`24V_mot_Rs4p7_20Hz_L2mH` 表示 24 V、电机每相串 4.7 ohm、20 Hz、每相电感按 2 mH（假设）。
- 母线按 11.55 V 和 23.1 V。电流单位 A，有效值（`Ipk` 为峰值），THD 单位 %。
- `wave_*.mat`：一个基波周期的波形，没有上传；先移走 `cases_load.csv`，再运行 `pcb_load_plan` 可以重新生成。列 1 到 3 为桥臂对母线负端电压，4 到 6 为相电压（对负载中点），7 到 9 为相电流；`h` 为采样间隔。
- 电机工况的磁链和摩擦用 12 V 实测校准过，电感是假设的。

测完以后，用 `load_scope` 读示波器 CSV 并计算电流和 THD，用 `load_thd` 里的同一规则。
