# Simulink model screenshots / Simulink 模型截图

30 screenshots of the 10 models. File names are `model__level`. `00_Top_Level` is the top level; the others are subsystems. MATLAB Function blocks contain code, so they have no screenshot. To export them again, run `model_pics` in `all_figures`.

共 10 个模型、30 张截图，文件名是“模型名__层级”。`00_Top_Level` 是第一层，其余是子系统。MATLAB Function 模块里是代码，所以没有截图。重新导出：在 `all_figures` 里运行 `model_pics`。

| Model / 模型 | Description | 说明 |
|---|---|---|
| `EV_ModelA_PMSM`, `EV_ModelA_RL` | High-voltage Model A (equations, fast): motor, RL load | 高压模型 A（公式计算，速度快）：接电机、接 RL 负载 |
| `EV_ModelB_PMSM_MOSFET`, `EV_ModelB_PMSM_IGBT` | High-voltage Model B (Simscape circuit) with motor | 高压模型 B（Simscape 电路）接电机 |
| `EV_ModelB_RL_MOSFET`, `EV_ModelB_RL_IGBT` | High-voltage Model B with RL load | 高压模型 B 接 RL 负载 |
| `PCB_48V_motor` | Inverter board with motor, used at 12, 24 and 48 V | 自制板接电机，12、24、48 V 都用它 |
| `PCB_48V_fast` | Inverter board without load or with resistors | 自制板空载或接电阻 |
| `PCB_48V`, `PCB_48V_leg` | Detailed board models with gate drive: full board, one leg | 自制板详细模型，含栅极驱动：整机、单个桥臂 |
