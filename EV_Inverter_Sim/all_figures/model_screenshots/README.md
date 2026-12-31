# Simulink 模型截图

[English](../en/model_screenshots/README.md)

共 10 个模型、30 张截图，文件名是“模型名__层级”。`00_Top_Level` 是第一层，其余是子系统。MATLAB Function 模块里是代码，所以没有截图。重新导出：在 `all_figures` 里运行 `model_pics`。高压模型 `EV_Model*` 里的文字本来就是英文。

| 模型 | 说明 |
|---|---|
| `EV_ModelA_PMSM`, `EV_ModelA_RL` | 高压模型 A（公式计算，速度快）：接电机、接 RL 负载 |
| `EV_ModelB_PMSM_MOSFET`, `EV_ModelB_PMSM_IGBT` | 高压模型 B（Simscape 电路）接电机 |
| `EV_ModelB_RL_MOSFET`, `EV_ModelB_RL_IGBT` | 高压模型 B 接 RL 负载 |
| `PCB_48V_motor` | 自制板接电机，12、24、48 V 都用它 |
| `PCB_48V_fast` | 自制板空载或接电阻 |
| `PCB_48V`, `PCB_48V_leg` | 自制板详细模型，含栅极驱动：整机、单个桥臂 |
