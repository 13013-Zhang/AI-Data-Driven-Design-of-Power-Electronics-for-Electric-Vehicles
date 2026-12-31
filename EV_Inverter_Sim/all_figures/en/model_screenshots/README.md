# Simulink model screenshots

[中文](../../model_screenshots/README.md)

There are 30 screenshots of 10 models. File names are `model__level`: `00_Top_Level` is the top level, and the others are subsystems. MATLAB Function blocks contain code, so they have no screenshot.

- This folder has the 14 screenshots of the board models (`PCB_48V*`). The block names were translated for these pictures only; the model files still use Chinese names. To export them again, run `model_pics('en')` in `all_figures`.
- The 16 screenshots of the high-voltage models (`EV_Model*`) are already in English and are kept in [`all_figures/model_screenshots`](../../model_screenshots).

| Model | Description |
|---|---|
| `EV_ModelA_PMSM`, `EV_ModelA_RL` | High-voltage Model A (equations, fast): motor, RL load |
| `EV_ModelB_PMSM_MOSFET`, `EV_ModelB_PMSM_IGBT` | High-voltage Model B (Simscape circuit) with motor |
| `EV_ModelB_RL_MOSFET`, `EV_ModelB_RL_IGBT` | High-voltage Model B with RL load |
| `PCB_48V_motor` | Inverter board with motor, used at 12, 24 and 48 V |
| `PCB_48V_fast` | Inverter board without load or with resistors |
| `PCB_48V`, `PCB_48V_leg` | Detailed board models with gate drive: full board, one leg |
