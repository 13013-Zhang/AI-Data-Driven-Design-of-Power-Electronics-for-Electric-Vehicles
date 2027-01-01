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

<p align="center"><sub>Best designs found by the GPR-based search. Efficiencies in this figure are AI predictions. A sample was simulated again, as reported below.</sub></p>

## Overview

A traction inverter converts the battery's DC voltage into the three-phase AC that drives the motor. Choosing its power devices, switching frequency and capacitors means balancing efficiency, size and cost, and every candidate normally needs its own simulation.

This project trains machine-learning models on simulation data, uses them to search thousands of designs quickly, and then simulates selected results again to check them. It is an individual project (ES327) at the University of Warwick.

```mermaid
flowchart LR
    A["Device datasheets<br/>and assumptions"] --> B["Model A<br/>fast Simulink model"]
    B --> C["Dataset<br/>3,000 designs"]
    C --> D["Prediction models<br/>ANN, GPR and random forest"]
    D --> E["NSGA-II<br/>optimisation"]
    E --> F["Selected designs<br/>simulated again"]
    F --> G["Model B check<br/>Simscape circuit"]
```

### Features

- **Two inverter models.** Model A is a fast mathematical Simulink model. Model B is a Simscape Electrical circuit used to check it.
- **Six main power devices** on 400, 800 and 1000 V platforms, with parameters taken from public datasheets.
- **Five modulation methods:** six-step, SPWM, THIPWM, SVPWM and DPWM.
- **Two load types:** a permanent-magnet motor with field-oriented control (FOC), or an RL load.
- **Sensitivity study.** The search is repeated for 20 cases, including changes in cooling, losses, prices, limits and driving conditions.
- **Traceable data.** Device parameters are marked in the code as table values, curve readings or assumptions.

## Key results

> [!IMPORTANT]
> All design results come from simulation. The project's own low-voltage board has only been tested without a load and with a small, unloaded motor, so it does not validate them.
> - **Junction temperature and THD are not validated.** No comparable published measurements were found.
> - **The SiC loss at low current is an estimate** calculated from datasheet capacitance, not a measured value.

### Prediction accuracy

Mean absolute error on 447 designs that were not used for training:

| Quantity | ANN | GPR | Random forest |
|---|---:|---:|---:|
| Efficiency (percentage points) | 0.057 | **0.051** | 0.430 |
| Transistor junction temperature (°C) | 0.39 | **0.36** | 4.33 |
| Current distortion, THD (percentage points) | 0.13 | **0.09** | 0.83 |
| Capacitor ripple current (A) | 1.81 | 1.81 | 7.04 |
| Overheated or overloaded designs found (out of 18) | 17 | **18** | 13 |

These errors compare AI with simulation, not with real hardware. Only ANN and GPR are used in the optimisation.

![Prediction accuracy](EV_Inverter_Sim/results/figures/06_ai_accuracy.png)

### Designs checked by simulation

The cheapest design found for each device that still meets every limit when simulated:

| Platform | Device | Modulation | Switching frequency | Weighted efficiency | Inverter volume | Inverter cost |
|---|---|---|---:|---:|---:|---:|
| 400 V | Si IGBT | SVPWM | 17.5 kHz | 96.66% | 3.89 L | $764 |
| 400 V | SiC MOSFET | DPWM | 17.2 kHz | 99.03% | 3.89 L | $1,059 |
| 800 V | Si IGBT | THIPWM | 14.6 kHz | 96.70% | 3.55 L | $967 |
| 800 V | SiC MOSFET | DPWM | 17.2 kHz | 99.16% | 3.55 L | $1,131 |

- SiC is clearly more efficient, while the Si IGBT designs cost less. Costs are estimates for comparison, mostly based on retail prices.
- The 0.13-point gap between 800 V and 400 V SiC is smaller than the model's own uncertainty, so it does not show that 800 V is better.
- In the main check, **117 of 179** AI-selected designs met every limit: 82 of 89 from GPR, but only 35 of 90 from ANN. All 62 failures were Si IGBT designs with THD slightly above the 5% limit (5.41% at most). AI-selected designs therefore still need a final simulation.

### Can the failed designs improve the AI?

As an extra experiment, the 62 failed designs were added to the training data and the optimisation was repeated. Designs that met every limit when simulated, from four random starts with 20 designs each:

| Method | GPR | ANN |
|---|---:|---:|
| Original models, 3% THD safety margin | 73 of 80 | 30 of 80 |
| Original models, 6% THD safety margin | 79 of 80 | 47 of 80 |
| Retrained with the failed designs, 3% margin | 80 of 80 | 71 of 80 |

For GPR, a larger margin works almost as well as retraining. For ANN, retraining passed many more designs. Only four random starts were used. See the [experiment folder](EV_Inverter_Sim/feedback_experiment/).

**What if the margin is larger still?** This follow-up was done on 1 January 2027, after the project report, and is not part of it. The random starts and sampling are the same, and only the THD margin changes:

| THD margin | GPR | ANN | Retrained ANN |
|---|---:|---:|---:|
| 3% | 73 of 80 | 30 of 80 | 71 of 80 |
| 6% | 79 of 80 | 47 of 80 | 79 of 80 |
| 9% | **80 of 80** | 59 of 80 | **80 of 80** |
| 12% | 80 of 80 | 78 of 80 | not tested |
| 15% | not tested | **80 of 80** | not tested |

- With GPR, a 9% margin was enough for every sampled design to pass. The original ANN needed 15%.
- **Cost (GPR, 9% compared with 3%):** the best Si IGBT efficiency fell by about 0.15 to 0.17 percentage points, and SiC hardly changed. The lowest loss below $1,200 rose from 0.83% to 0.91% on average.
- **Limits:** the 9% and 15% values were picked after seeing the results and were not checked with new random starts. Passing 80 sampled designs does not guarantee that every design will pass, so selected designs still need a final simulation.

Data: [margin experiment](EV_Inverter_Sim/margin_experiment/).

### AI search compared with direct simulation

Each method was run from four random starts. The score combines efficiency, volume and cost, uses simulated results only, and is better when higher.

| Method | Score range | Mean score | Designs tried per start | Simulations |
|---|---:|---:|---:|---|
| GPR | 0.401–0.417 | **0.406** | 20,200 | 3,000 once for training, then about 100 per start |
| ANN | 0.391–0.405 | 0.400 | 20,200 | 3,000 once for training, then about 100 per start |
| Direct simulation | 0.324–0.406 | 0.382 | 840 | 4,200 per start |

Both AI methods have a higher mean score, but the ranges overlap, so AI was not better in every run. With the same number of designs (about 800), the methods score about the same. The AI advantage comes from trying many more designs cheaply, not from a smarter search. AI saves time when the search is repeated.

**What if direct simulation gets the same total time?** One longer direct search was run with a seed fixed in advance. AI times include the training data and training.

| Method | Total time for one optimisation | Score | Lowest loss below $1,200 |
|---|---:|---:|---:|
| Direct simulation, one long run (2,440 designs) | 2.5 h | **0.413** | 0.96% |
| GPR, mean of four runs | 2.6 h | 0.406 | **0.83%** |
| ANN, mean of four runs | 2.3 h | 0.400 | 0.87% |

For a single optimisation, direct simulation is therefore good enough: its score was slightly above the AI average, although the best GPR run reached 0.417. The AI designs below $1,200 had lower losses. AI becomes faster after about three searches. The long search was run only once, so it is not known how much the result depends on the seed. Data: [long_direct](EV_Inverter_Sim/results/opt/long_direct/).

![AI search compared with direct simulation](EV_Inverter_Sim/results/figures/11_ai_vs_simulation_only.png)

### Do the conclusions depend on the assumptions?

SiC designs are more efficient than Si IGBT designs in all 20 cases tested. Si IGBT designs are usually cheaper, but if SiC modules cost half as much, only 800 V SiC remains among the best designs. The THD limit, the voltage rise-time limit and the SiC price matter most.

![Effect of changing the assumptions](EV_Inverter_Sim/results/figures/12_sensitivity.png)

### How far can the model be trusted?

| Check | Result |
|---|---|
| Model A against Model B, 35 cases | Within 0.026 percentage points in efficiency and 0.41 °C in junction temperature. They share the same controller and loss data, so this checks the implementation only. |
| Efficiency at 420 V against a [published measured map](https://doi.org/10.3390/en15197025) | Within 0.72 percentage points at 21 points read from the chart |
| IGBT loss method at 700 V against [published measurements](https://doi.org/10.1109/TTE.2023.3300669) | Within about 8% when the paper's device data are used |
| SiC loss at low current | Was too low, so a loss term estimated from datasheet capacitance was added and the affected results were rerun. SiC efficiency falls by 0.05 points on average and by up to 2.08 points at low power ([figure](EV_Inverter_Sim/results/figures/10_low_current_loss_effect.png)). |
| 800 V drive-cycle loss against [published measurements](https://doi.org/10.3390/wevj14040112) | Still too low: 70–78% of the measured value for IGBT and 67–76% for SiC, against the lowest-loss SiC generation tested. The added term raised SiC from 51–63%. The cause of the remaining gap is not fully known. |
| SiC loss at medium current and 700 V | Too high: about 10–60% above the [measured values](https://doi.org/10.1109/TTE.2023.3300669) from 50 to 150 A, even with the paper's device data |
| Junction temperature and THD | **Not validated**: no comparable measurements found |

The published tests used different modules and motors, and many values were read from charts. All model values above come from the updated model, recalculated with a Python version of Model A that stays within 4.1% of the Simulink loss in 56 cases. This comparison supports parts of the loss model only; it does not validate the whole model. Details are in the [comparison notes (Chinese)](EV_Inverter_Sim/literature_check/Literature_Comparison_Notes.md).

![Model compared with published measurements](EV_Inverter_Sim/literature_check/comparison.png)

![Model A compared with Model B](EV_Inverter_Sim/results/figures/04_modelA_vs_modelB.png)

### First hardware tests

A small three-phase inverter board (silicon MOSFETs, intended for 48 V) has been made as a platform for later measurements. The author drew the schematic, laid out the circuit board and built it, with reference to the open-source project below. The project is [Three-phase inverter based on UCC21520 (基于UCC21520的三相逆变器)](https://oshwhub.com/bnnbnn/project_dbbpudvy) by bnnbnn, licensed under GPL 3.0. The no-load tests used 10 kHz switching and 50 Hz output:

| Bus voltage | Modulation index | Measured line voltage (RMS) | Calculated |
|---:|---|---|---:|
| 11.56 V | 0.4, SPWM | 2.832, 2.832 and 2.835 V | 2.83 V |
| 11.57 V | 1.0, SVPWM | 7.066 V (one reading) | 7.09 V |
| 23.12 V | 0.4 | 5.67, 5.67 and 5.667 V | 5.66 V |
| 23.17 V | 1.0, SVPWM | 14.16 V (U-V only) | 14.19 V |
| 23.13 V | 1.0, SVPWM (repeat test) | About 14.14 V for all three | 14.16 V |

Measured and calculated voltages in this table differ by no more than about 0.3%. In motor mode at 30 Hz, without a motor connected, the difference was 2.2%. The measured dead time is 0.99 µs, against a setting of 1 µs. With a bus of about 23 V, the phase U switching node measured about 28 V peak to peak, including ringing. Phases V and W were checked on the oscilloscope screen, but not recorded.

These tests show that the board produces the intended voltages.

![Phase U switching without a load](EV_Inverter_Sim/report_figures/figures/pcb_switching.png)

<sub>Redrawn from an oscilloscope photo, so small details are approximate.</sub>

**Oscilloscope test.** The voltages of phases U and V were recorded with a 12 V supply (11.55 V measured), without a motor or load, and compared with the board simulation. The table uses the line voltage before the output filter and harmonics up to 100 kHz.

| Modulation index | Fundamental (RMS), measured / simulated | Voltage THD, measured / simulated | Calculated current THD, from measured / simulated voltage |
|---|---:|---:|---:|
| 1.00, SVPWM | 7.04 / 7.07 V | 65.3% / 64.8% | 1.52% / 1.52% |
| 0.40, SVPWM | 2.82 / 2.83 V | 153.5% / 152.6% | 2.49% / 2.47% |
| 0.40, SPWM | 2.82 / 2.83 V | 153.7% / 152.8% | 2.52% / 2.50% |
| 0.90, SPWM | 6.34 / 6.36 V | 76.0% / 75.3% | 1.86% / 1.83% |

- Measurement and simulation agree within the measurement uncertainty of about 1%, because the two oscilloscope channels differ in gain by about 1%.
- **No current was measured.** The current THD is calculated from the voltage, as if the motor were connected directly to the bridge without the filter. It assumes an inductance of 2 mH per phase and uses half the measured resistance between motor wires.
- The voltage THD is high because this voltage is a train of switching pulses before the filter.
- This test checks the no-load output voltage at 12 V only. It does not validate THD under load, losses, temperature or the high-voltage models.

![Oscilloscope measurements compared with simulation](EV_Inverter_Sim/all_figures/en/scope/measured_summary.png)

<sub>Blue: from the oscilloscope. Orange: from simulation. Waveforms and spectra are in [`en/scope`](EV_Inverter_Sim/all_figures/en/scope), and the data are in [`results_scope`](EV_Inverter_Sim/pcb_48V/results_scope).</sub>

**Motor test.** The board now also turns a small GM4108H motor (11 pole pairs):

| Item | Result |
|---|---|
| Resistance between motor wires | 9.4 Ω for all three pairs |
| First run, 12 V bus, 5 Hz, open loop | Smooth rotation. The motor and MOSFETs stayed cool; no temperature was measured. |
| Speed from the encoder | About 27.3 rpm, equal to the calculated 27.3 rpm |

Closed-loop speed control also works. The table shows results with a 12 V bus and no load:

| Set speed | Measured variation | Measured modulation index |
|---:|---:|---:|
| 30 rpm | About ±0.1 rpm | 0.11–0.13 |
| 60 rpm | About ±0.1 rpm | 0.19–0.20 |
| 90 rpm | About ±0.1 rpm | 0.26–0.27 |

- **Finger friction at 60 rpm:** the controller raised the modulation index from about 0.21 to its limit of 0.50. Speed stayed above 51 rpm for about 0.8 s, then the rotor was held still. Once turning again, it returned to about 60 rpm in 0.4–0.6 s, with a short overshoot (about 66–86 rpm). The force was not measured, so this does not show how much load the board can drive. In open loop, the index stays fixed and the rotor stops suddenly.

![Motor braked by hand in closed and open loop](EV_Inverter_Sim/report_figures/figures/pcb_motor.png)

<sub>Two separate tests with a 12 V bus. Values were read from video of the display every 0.2 s.</sub>

- **Angle hold:** the rotor reached 0°, 90°, 180° and 270° and settled within ±0.2° of the target, according to the encoder.

Still to do: a motor test on the 24 V bus, a measured load, a 48 V bus, and measurements of efficiency, temperature and current THD. The board has no current measurement or over-current protection.

### Board simulation at 12, 24 and 48 V

A circuit-level Simulink model of this board is in [`pcb_48V`](EV_Inverter_Sim/pcb_48V). The same set of cases was run at all three bus voltages, without a load, with resistors and with a GM4108H motor (29 cases). Another 16 cases come from the first study of the board.

| Simulated result (motor cases: present program, no mechanical load) | 12 V | 24 V | 48 V |
|---|---:|---:|---:|
| No-load line voltage, modulation index 1.0 | 7.09 V | 14.18 V | 29.43 V |
| Motor at 20 Hz: peak current | 0.09 A | 0.58 A | 1.35 A |
| Motor at 20 Hz: winding loss | 0.06 W | 2.3 W | 12.9 W |
| Motor at 30 Hz: peak current | not run | 0.71 A | 1.74 A |
| Motor at 30 Hz: winding loss | not run | 3.6 W | 21.5 W |

- Without a load, five of six simulated line voltages are within 0.4% of the measured ones. The sixth, the 24 V motor setting at 30 Hz, differs by 2.1%, and the cause is not known. The no-load model was not fitted to these measurements.
- The switching edges at 24 V do not fully match the measured edges.
- The motor model uses the measured 9.4 Ω between two wires. Its flux and friction were fitted to the 12 V closed-loop measurements, so the 12 V motor results are not an independent check.
- **The 24 V motor, 48 V and load results are simulation only.** They do not validate efficiency, temperature or THD.
- Another 16 cases with a load at 12 V and 24 V were simulated to prepare for a current THD test. With three 4.7 Ω resistors and a modulation index of 1.0, the expected current THD is about 0.9% (up to 30 kHz). **Nothing has been measured with a load yet**; see [`results_load`](EV_Inverter_Sim/pcb_48V/results_load).
- The control program must be changed before a motor is connected at 48 V. With the present settings the winding loss would be about 22 W at 30 Hz.

![Measured and simulated no-load line voltages](EV_Inverter_Sim/all_figures/en/3V/noload_measured_vs_simulated.png)

<sub>Blue bars on the left: measured on the board. Orange bars: simulated. Right: difference in percent.</sub>

![Simulated results at three bus voltages](EV_Inverter_Sim/all_figures/en/3V/three_voltages_summary.png)

<sub>Blue: 12 V. Orange: 24 V. Green: 48 V. All waveforms are in [`en/3V`](EV_Inverter_Sim/all_figures/en/3V). Screenshots of the Simulink models are in [`en/model_screenshots`](EV_Inverter_Sim/all_figures/en/model_screenshots).</sub>

### Waveforms

The folder [`all_figures/en`](EV_Inverter_Sim/all_figures/en/) contains waveform figures for all 165 high-voltage comparison cases, with English labels. The same figures with Chinese labels and the MATLAB programs are in the parent folder. These waveforms are simulated. The raw waveform data (about 300 MB) are not included, so some commands need the simulations to be run again first; see the notes in that folder.

![Waveforms of five modulation methods](EV_Inverter_Sim/all_figures/en/high_voltage/compare_modulation.png)

<sub>800 V SiC, 4000 rpm, 150 Nm. Rows: six-step, SPWM, THIPWM, SVPWM and DPWM. Columns: phase currents, phase U leg voltage, phase voltages and line voltage.</sub>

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
| 2. Train | `ev_ml_train('ANN')`, `ev_ml_train('GPR')` and `ev_ml_train('RF')` | `results/ml/` |
| 3. Test accuracy | `ev_ml_report` | `results/ml/ml_errors.csv` |
| 4. Optimise | `ev_nsga2('GPR',200,100,1,[],2)` | `results/opt/front_GPR_s1_v2.csv` |
| 5. Check a sample | `ev_opt_verify({'GPR_s1_v2_sample'},2,'my_check.csv')` | `results/opt/my_check.csv` |
| 6. Sensitivity study | `ev_sens_run`, then `ev_sens_verify` | `results/sens/verify.csv` |
| 7. Redraw figures | `python run/plot_tables.py` | `results/figures/` |

Steps 1 and 2 skip work that is already saved. To rebuild from scratch, first move the existing dataset parts or trained models elsewhere. Steps 3, 4, 6 and 7 can overwrite the listed results. On the author's PC, training took about 48 minutes for GPR, 30 for ANN and 5 for random forest. Rerunning everything with the two scripts in `pipeline/` takes about 8 hours.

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
├── docs/                       Project review and file guide (Chinese)
└── EV_Inverter_Sim/
    ├── models/                 Six ready-to-open Simulink models
    ├── config/                 Device, motor, cost and operating data
    ├── blocks/                 Control and modulation code
    ├── build/                  Scripts that generate the models
    ├── run/                    Simulation, sweep, dataset and plotting
    ├── ml/                     Training and testing of the prediction models
    ├── opt/                    NSGA-II optimisation and checking
    ├── sens/                   Sensitivity study
    ├── literature_check/       Comparison with published measurements
    ├── feedback_experiment/    Extra experiment: retraining with failed designs
    ├── margin_experiment/      Follow-up experiment: larger THD safety margin
    ├── sixstep_dc_check/       How the six-step controller fault was found
    ├── report_figures/         MATLAB program and output for the report figures (12 of 13)
    ├── pcb_48V/                Circuit-level simulation of the board (12, 24, 48 V)
    ├── all_figures/            Waveform and result figures with their MATLAB programs (English in en/)
    ├── pipeline/               Scripts that rerun the whole workflow
    ├── results/                Data, trained models and figures
    ├── backup_before_E0/       A few earlier result tables, used by comparison scripts
    ├── results_before_E0/      Earlier results needed to redraw Figure 10
    └── README.md               Detailed technical notes (Chinese)
```

## Limitations

- The motor is representative, not a production design. Magnetic saturation and iron loss are not included.
- Switching transitions are ideal. Electromagnetic interference is not modelled, and turn-off overvoltage is only estimated.
- Most component prices are public retail prices, not automotive volume prices. The 1000 V SiC cost is therefore heavily overstated.
- The added SiC loss at low current is estimated from datasheet capacitance and could be up to about twice as large.
- Many optimised designs sit close to the 5% THD limit. Because THD is not validated, real hardware might exceed it.
- An earlier version contained a false DC offset in the six-step motor currents. The torque-angle control loop was unstable at 4000 rpm. This was a controller fault, not a property of six-step modulation. It was corrected on 31 December 2026, and all affected data, AI models and later steps were rerun. THD at 4000 rpm fell from 11.0–17.0% to about 9.5%. See the [notes (Chinese)](EV_Inverter_Sim/sixstep_dc_check/README.md).
- Operating-point weights, the THD limit and the DC-link ripple limit are assumptions, not a certified drive cycle or standard.

## Roadmap

- [x] Build and cross-check the two inverter models
- [x] Generate the 3,000-point dataset
- [x] Train and test the ANN, GPR and random forest models
- [x] Optimise and re-simulate selected designs
- [x] Compare with direct-simulation optimisation
- [x] Test how the assumptions affect the results
- [x] Compare losses with published measurements where suitable data exist
- [x] Simulate the 48 V board as a low-voltage comparison
- [x] Test the board without a load, and turn a motor in open loop
- [x] Finish the rerun with the corrected six-step controller
- [x] Rerun the board simulation with the measured motor resistance at 12, 24 and 48 V
- [x] Test closed-loop speed control and angle hold on the board (12 V, no load)
- [x] Upload the corrected results
- [x] Compare the no-load output voltage and its spectrum with the board simulation (12 V)
- [x] Test larger THD safety margins (simulation)
- [x] Simulate the values expected in the loaded current THD test
- [ ] Hardware validation at low voltage (24 V motor, load and 48 V tests still to do)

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
