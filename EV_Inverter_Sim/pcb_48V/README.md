# 48 V 自制逆变板的低压仿真

所有命令都在这个文件夹里运行（MATLAB R2026a，需要 Simscape Electrical）。

| 想做什么 | 命令 | 时间 |
|---|---|---|
| 列出能看的工况 | `pcb_plot` | 几秒 |
| 看一个工况的波形 | `pcb_plot('V4')` | 几秒 |
| 看 24 V 开关边沿 | `pcb_plot('sw')` | 几秒 |
| 现跑一个工况并画图 | `pcb_plot(pcb_case('Vdc',48,'M',0.4,'Rload',1e6))` | 半分钟到两分钟 |
| 现跑一个电机工况 | `pcb_plot(pcb_case('Vdc',48,'M',0.227,'f1',30,'motor',1,'TL',0))` | 一分钟左右 |
| 仿真电机启动 | `pcb_motor_ramp;` | 几秒 |
| 重跑全部 16 个工况 | 先移走 `results/pcb_cases.csv`，再 `pcb_study` | 约 15 分钟 |

`pcb_study` 会跳过已经完成的工况。`pcb_motor_ramp` 不带参数时会覆盖 `results/motor_ramp.mat`。

- `PCB_48V_fast.slx`：理想开关加导通电阻，接电阻负载，日常用这个。
- `PCB_48V_motor.slx`：同一块板，接 GM4108H 电机。
- `PCB_48V.slx`：详细模型，1 ms 约算 80 秒，只用来看开关边沿，不要直接运行整个周期。
- `PCB_48V_leg.slx`：单桥臂，用来算 `loss_table.csv`。
- `pcb_case.m`：全部参数，每个都标了出处（原理图、手册、实物、假设）。
- `build_pcb.m`：重新生成模型，会覆盖同名 `.slx`。

工况编号：V1–V4 是 12 V、24 V 空载核对；N1、N2 是 48 V 空载；R1、R2 是 48 V 电阻负载；G1、G4、G6 是 24 V 电机；G2 是 48 V 电机但程序不改；G3、G5、G7 是 48 V 电机且调制度减半；G8 是 48 V 电机带 0.147 Nm。

## 电路来源 / Source of the circuit

模型按这块板的原理图搭建。原理图由作者仿照 bnnbnn 的开源项目[“基于UCC21520的三相逆变器”](https://oshwhub.com/bnnbnn/project_dbbpudvy)（GPL 3.0）绘制，PCB 由作者自己制作。

The model follows the schematic of this board. The author drew the schematic by following the open-source project linked above (by bnnbnn, GPL 3.0) and made the PCB.
