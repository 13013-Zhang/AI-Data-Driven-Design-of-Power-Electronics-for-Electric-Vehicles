<h1 align="center">AI Data-Driven Design of Power Electronics for Electric Vehicles</h1>

<p align="center">
  Simulate an EV traction inverter, learn from 3,000 simulated designs, and search for better trade-offs between efficiency, volume and cost.
</p>

<p align="center">
  <img alt="MATLAB R2026a" src="https://img.shields.io/badge/MATLAB-R2026a-0076A8">
  <img alt="Simulink and Simscape" src="https://img.shields.io/badge/Simulink-Simscape_Electrical-E16737">
  <a href="LICENSE"><img alt="MIT Licence" src="https://img.shields.io/badge/Licence-MIT-2EA44F"></a>
  <img alt="Status: work in progress" src="https://img.shields.io/badge/Status-work_in_progress-F2B600">
</p>

<p align="center"><b>English</b> | <a href="README_zh.md">中文</a></p>

<p align="center">
  <a href="#overview">Overview</a> ·
  <a href="#key-results">Key results</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#reproduce-the-workflow">Reproduce</a> ·
  <a href="#repository-structure">Structure</a> ·
  <a href="#limitations">Limitations</a>
</p>

![Best designs found by the optimiser](EV_Inverter_Sim/results/figures/09_best_designs_v2.png)

<p align="center"><sub>Best designs found by the GPR-based search. Efficiencies in this figure are AI predictions; a sample was re-simulated, as reported below.</sub></p>

## Overview

A traction inverter converts the battery's DC voltage into the three-phase AC that drives the motor. Choosing its power devices, switching frequency and capacitors means balancing efficiency, size and cost, and every candidate normally needs its own simulation.

This project trains machine-learning models on simulation data, uses them to search thousands of designs quickly, and then simulates selected results again to check them. It is an individual project (ES327) at the University of Warwick.

```mermaid
flowchart LR
    A["Device datasheets<br/>and assumptions"] --> B["Model A<br/>fast Simulink model"]
    B --> C["Dataset<br/>3,000 designs"]
    C --> D["Prediction models<br/>ANN and GPR"]
    D --> E["NSGA-II<br/>optimisation"]
    E --> F["Selected designs<br/>simulated again"]
    F --> G["Model B check<br/>Simscape circuit"]
```

### Features

- **Two inverter models.** Model A is a fast mathematical Simulink model. Model B is a Simscape Electrical circuit used to check it.
- **Six main power devices** on 400, 800 and 1000 V platforms, with parameters taken from public datasheets.
- **Five modulation methods:** six-step, SPWM, THIPWM, SVPWM and DPWM.
- **Two load types:** a permanent-magnet motor with field-oriented control (FOC), or an RL load.
- **Traceable data.** Device parameters are marked in the code as table values, curve readings or assumptions.

## Key results

> [!NOTE]
> All results come from simulation. Nothing has been validated on hardware yet.

### Prediction accuracy

Mean absolute error on 447 designs that were not used for training:

| Quantity | ANN | GPR |
|---|---:|---:|
| Efficiency (percentage points) | 0.056 | **0.047** |
| Transistor junction temperature (°C) | 0.37 | **0.36** |
| Current distortion, THD (percentage points) | 0.23 | **0.14** |
| Capacitor ripple current (A) | **1.22** | 1.79 |

![Prediction accuracy](EV_Inverter_Sim/results/figures/06_ai_accuracy.png)

### Designs checked by simulation

For each device below, this is the most efficient GPR-selected design among those re-simulated with the original motor inductance:

| Platform | Device | Modulation | Switching frequency | Weighted efficiency | Inverter volume | Inverter cost |
|---|---|---|---:|---:|---:|---:|
| 400 V | Si IGBT | SVPWM | 14.5 kHz | 97.10% | 4.93 L | $957 |
| 400 V | SiC MOSFET | DPWM | 17.2 kHz | 99.04% | 3.89 L | $1,059 |
| 800 V | Si IGBT | SVPWM | 14.5 kHz | 96.73% | 3.55 L | $967 |
| 800 V | SiC MOSFET | DPWM | 17.2 kHz | 99.24% | 3.55 L | $1,131 |

All 39 re-simulated GPR designs met the design limits, as did 12 of 16 ANN designs. These totals combine two versions of the voltage rise-time limit: 0.1 µs (28 GPR, 8 ANN) and a relaxed 0.05 µs (11 GPR, 8 ANN). Costs are estimates for comparison, mostly based on retail prices.

### Agreement between the two models

Across 35 test cases, Models A and B differ by no more than about 0.03 percentage points in efficiency and 0.4 °C in junction temperature. They share the same controller and loss data, so this checks the implementation, not agreement with real hardware.

![Model A compared with Model B](EV_Inverter_Sim/results/figures/04_modelA_vs_modelB.png)

### AI search compared with direct simulation

**To be updated.** Further random starts of the direct-simulation search are still running, so no conclusion is given here yet.

## Quick start

### Requirements

| Software | Needed for |
|---|---|
| MATLAB R2026a and Simulink | Everything |
| Simscape and Simscape Electrical | Model B |
| Statistics and Machine Learning Toolbox | Dataset plan, prediction models and optimisation |
| Parallel Computing Toolbox | Direct-simulation optimisation and design re-checking |
| Python with pandas, NumPy and Matplotlib | Redrawing some of the figures |

### 1. Download

```bash
git clone --depth 1 https://github.com/13013-Zhang/AI-Data-Driven-Design-of-Power-Electronics-for-Electric-Vehicles.git
```

`--depth 1` skips the old project history. You can also choose **Code > Download ZIP** on GitHub.

### 2. Open a model

In MATLAB, go to the downloaded folder and run:

```matlab
cd EV_Inverter_Sim
ev_open('A')        % 800 V SiC inverter, SVPWM, motor load
```

Click **Run** in Simulink, then double-click the Scope to see current, voltage and torque.

### 3. Calculate one operating point

```matlab
ev_setup
C = ev_case('Vdc',800, 'dev','sic1200', 'mod','SVPWM', 'fsw',20e3);
R = ev_run(C,'A')   % efficiency, losses, THD and junction temperature
```

Change `'A'` to `'B'` to use the Simscape circuit. It is much slower.

## Reproduce the workflow

The repository already includes the dataset and trained models, so you can start from any step. Run `ev_setup` first.

| Step | Command | Output |
|---|---|---|
| 1. Generate data | `ev_dataset(1,2)` and `ev_dataset(2,2)` in two MATLAB windows, then `ev_dataset_merge` | `results/dataset_all.csv` |
| 2. Train | `ev_ml_train('ANN')` and `ev_ml_train('GPR')` | `results/ml/` |
| 3. Test accuracy | `ev_ml_report` | `results/ml/ml_errors.csv` |
| 4. Optimise | `ev_nsga2('GPR',200,100,1,[],2)` | `results/opt/front_GPR_s1_v2.csv` |
| 5. Check a sample | `ev_opt_verify({'GPR_s1_v2_sample'},2,'my_check.csv')` | `results/opt/my_check.csv` |

Steps 1 and 2 skip work that is already saved. To rebuild from scratch, first move the existing dataset parts or trained models elsewhere. Steps 3 and 4 overwrite the listed results. On the author's PC, data generation took about 57 minutes and GPR training about 64 minutes.

## Design problem

| Part | Definition |
|---|---|
| **Goals** | Higher weighted efficiency, smaller volume, lower cost |
| **Choices** | Device, modulation, switching frequency, number of DC-link capacitors, turn-on and turn-off gate resistance, motor inductance |
| **Limits** | Junction temperature, capacitor current, THD ≤ 5%, DC-link ripple ≤ 10%, voltage rise time ≥ 0.1 µs |
| **Efficiency weights** | 1500 rpm (0.2), 4000 rpm (0.4) and 8000 rpm (0.4), each at 60 Nm |
| **Limit-only checks** | 4000 rpm at 320 Nm, and 11000 rpm at 120 Nm |

Six-step modulation is simulated but excluded from the optimisation because it cannot cover the low-speed point. Extra motor inductance carries its own cost and volume penalty.

## Repository structure

```text
.
├── README.md, README_zh.md     Project introduction
├── LICENSE
└── EV_Inverter_Sim/
    ├── models/                 Six ready-to-open Simulink models
    ├── config/                 Device, motor, cost and operating data
    ├── blocks/                 Control and modulation code
    ├── build/                  Scripts that generate the models
    ├── run/                    Simulation, sweep, dataset and plotting
    ├── ml/                     ANN and GPR training and testing
    ├── opt/                    NSGA-II optimisation and checking
    ├── results/                Data, trained models and figures
    └── README.md               Detailed technical notes (Chinese)
```

## Limitations

- The motor is representative, not a production design. Magnetic saturation and iron loss are not included.
- Switching transitions are ideal. Electromagnetic interference is not modelled, and turn-off overvoltage is only estimated.
- Most component prices are public retail prices, not automotive volume prices. The 1000 V SiC cost is therefore heavily overstated.
- Operating-point weights, the THD limit and the DC-link ripple limit are assumptions, not a certified drive cycle or standard.

## Roadmap

- [x] Build and cross-check the two inverter models
- [x] Generate the 3,000-point dataset
- [x] Train and test the ANN and GPR models
- [x] Optimise and re-simulate selected designs
- [ ] Complete the comparison with direct-simulation optimisation
- [ ] Hardware validation at low voltage (planned)

## Use of AI

AI is part of the project method and was also used to assist code development, documentation and writing. All modelling decisions, results and conclusions were reviewed by the author, who is responsible for them.

## Acknowledgements

- Dr Tianhua Xu, University of Warwick (academic supervisor)
- Dr Kai Shi, TAE Power Solutions UK (industry supervisor)

This repository contains no TAE proprietary data.

## Citation

```bibtex
@misc{zhang2026evinverter,
  author = {Zhang, Boyu},
  title  = {AI Data-Driven Design of Power Electronics for Electric Vehicles},
  year   = {2026},
  note   = {MATLAB/Simulink code, University of Warwick},
  url    = {https://github.com/13013-Zhang/AI-Data-Driven-Design-of-Power-Electronics-for-Electric-Vehicles}
}
```

## Licence

The code is released under the [MIT Licence](LICENSE). MATLAB, Simulink and the toolboxes require their own licences.
