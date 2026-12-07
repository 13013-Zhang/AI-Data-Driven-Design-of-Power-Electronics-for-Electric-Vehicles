# AI Data-Driven Design of Power Electronics for Electric Vehicles

**English** | [中文](README_zh.md)

MATLAB/Simulink framework for designing EV traction inverters with machine-learning surrogate models and multi-objective optimisation. Individual project ES327, University of Warwick.

> **Status:** work in progress. Results below come from the author's own simulation runs. Several modelling assumptions (cooling-resistance model, component prices, duty-cycle weights, constraint limits) are still to be confirmed with the project supervisor. Do not treat the numbers as validated against experiment.

## Aim

Replace slow circuit simulation with surrogate models, then use them to search the trade-off between **efficiency, volume and cost** of a three-phase two-level traction inverter, comparing the result against designs found by simulating directly.

## Repository layout

| Folder | Contents |
|---|---|
| `ev_inverter_R2026a_claude/` | **Phase 1.** Baseline inverter model (IGBT and SiC, 400 V and 800 V platforms): controller, modulators, loss and thermal model, metrics, parameter studies, plotting. Sub-folder `ev_optimise_R2026a/` holds the **Phase 2** code (surrogates + optimisation). |
| `ev_inverter_physical_claude/` | **Physical-component model** built from Simscape / Simscape Electrical parts, used to cross-check the baseline model (`evp_*.m`, `main_physical.m`). Also contains assumption-sensitivity scripts (`sens_*.m`) and an `optimise/` sub-folder. |
| `hardware/` | Planned: 24 V scaled-down validation board (not started). |

Result folders (`results*/`, `reference_results*/`) are included so that report figures and tables can be traced back to data.

## Method in brief

**Design variables:** switching frequency (IGBT 5–20 kHz, SiC 5–40 kHz), number of parallel DC-link capacitors N, cooling thermal resistance R_hs (9–40 K/kW, extended in a later study), PWM scheme (8 types), device technology (IGBT or SiC).

**Operating points (weight):** 2000 rpm / 60 Nm (0.4), 5000 rpm / 60 Nm (0.4), 4000 rpm / 180 Nm (0.2). Weights are assumptions, not a certified drive cycle.

**Objectives (minimised):** 100 − weighted efficiency, volume, component cost.

**Constraints:** junction temperature margin, DC-link ripple (≤ 5 % Vdc), capacitor current, torque error (≤ 2 %), current THD at the peak case (≤ 5 %).

**Surrogates:** Gaussian process regression (2 kernels) and neural networks (3 architectures × 2 regularisation values), selected per platform, operating point and output by 5-fold cross-validation; 15 % of designs held out for testing.

**Optimisation:** `gamultiobj` (MATLAB's elitist GA, a variant of NSGA-II) run per (device, PWM) combination and merged. Candidate Pareto designs (24 per platform) are re-simulated with the original model; hypervolume and dominance are compared against feasible non-dominated designs from the directly simulated dataset.

The inductance is not a design variable: motor inductance is a motor parameter, and DC-cable inductance has a negligible effect with no reliable size/cost data.

## Requirements

- MATLAB R2026a
- Simulink
- Statistics and Machine Learning Toolbox (surrogates)
- Global Optimization Toolbox (`gamultiobj`)
- Simscape and Simscape Electrical (physical-component model only)

## How to run

Open the relevant `main_*.m` script and run it section by section (Ctrl+Enter).

1. **Phase 1 baseline:** `main_run_all.m` in `ev_inverter_R2026a_claude/`.
2. **Phase 2 surrogates and optimisation:** `main_optimise.m` in `ev_optimise_R2026a/`.
   - Start with `ml_config(true)` (quick mode, output in `results_ml_quick/`). This is for error checking only and **must not be used for reported results**.
   - Then switch to `ml_config(false)` for the full run (480 designs, 3 operating points each, thermal iterations; several hours). Output goes to `results_ml/`. Section 2 can be interrupted with Ctrl+C and resumed.
3. **Physical-component model:** `main_physical.m` in `ev_inverter_physical_claude/`. Section 1 builds the models, section 2 runs one operating point and compares with the baseline. About 220–250 s per operating point (baseline: about 3 s).

Dataset generation uses random sampling (Latin hypercube). MATLAB and Octave random sequences differ, so compare against reference data by range and trend rather than design by design.

## Results so far

Surrogate and optimisation run, safety margin k = 1 × CV RMSE:

| | 400 V | 800 V |
|---|---|---|
| Designs simulated / feasible | 240 / 114 | 240 / 151 |
| Verified Pareto designs feasible | 19 / 24 (5 THD violations, max 5.026 % vs 5 %) | 24 / 24 |
| Mean efficiency error (percentage points) | 0.0024 | 0.0032 |
| Mean / max junction-temperature error (K) | 0.22 / 0.69 | 0.35 / 1.07 |
| Hypervolume, direct baseline / surrogate | 0.397 / 0.509 | 0.460 / 0.566 |
| Workflow time, repeat run (h) | 0.94 | 1.0 |

- With k = 2, all 24 verified designs are feasible on both platforms. The margin was chosen after seeing the k = 1 violations, which should be stated when reporting.
- A second full run with identical settings reproduced the data, surrogate errors, Pareto sets and verification files exactly; only timings differed.
- The physical-component model agrees with the baseline on 13 representative operating points (efficiency within 0.002 percentage points). This shows the two implementations agree, **not** experimental validation. The full 170-case sweep has not been run.
- One-at-a-time sensitivity tests (21 scenarios per platform) showed that the cheapest design is IGBT and the most efficient is SiC in every run, and that switching frequency is set mainly by the THD and ripple limits.
- Widening the cooling-resistance range lowered the verified smallest volume (1007 → 861 cm³ at 400 V, 806 → 659 cm³ at 800 V). Both new bounds are still active, so the range is limiting the result.

## Known limitations

- The cooling model adds a common thermal resistance R_hs to all switches (a simplification, conservative). Volume and price fits for cold plates use only four data points (R² 0.73 volume, 0.55 price).
- Prices are single-unit distributor prices from 27 Nov 2026, excluding tax and tariffs, and are not automotive volume prices. Some modules are obsolete or last-time-buy.
- Module volume, busbars, gate-drive boards and housing are not included.
- Capacitor current ratings are at 70 °C and 10 kHz, without frequency or temperature correction.
- The Simscape model uses ideal switches; switching energies still come from datasheet values.

## Hardware (planned)

A 24 V, three-phase scaled-down board is planned to compare measured behaviour against the model. Design work has not started in this repository.

## Use of AI

AI tools were part of the project methodology (machine-learning surrogates) and were also used to assist code development, documentation and writing. All modelling decisions, results and conclusions were reviewed by the author, who is responsible for them.

## Acknowledgements

- Dr Tianhua Xu, University of Warwick (academic supervisor)
- Dr Kai Shi, TAE Power Solutions UK (industry supervisor)
- TAE Power Solutions UK, project collaboration. No TAE proprietary data is included in this repository.

## Licence

Released under the [MIT Licence](LICENSE). Running the models requires your own licensed copy of MATLAB, Simulink and the toolboxes listed above.

Component parameters and prices in the models were taken from public manufacturer datasheets and distributor pages (accessed 27 Nov 2026) and may be out of date.

## Citation

If you use this work, please cite it as:

Zhang, B. (2026) *AI Data-Driven Design of Power Electronics for Electric Vehicles*. MATLAB/Simulink code, University of Warwick. Available at: https://github.com/13013-Zhang/AI-Data-Driven-Design-of-Power-Electronics-for-Electric-Vehicles
