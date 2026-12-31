# Figures with English labels

These are the English versions of the figures in the parent folder. File names, data, curves and axis ranges are the same; only the text differs. The full list of pairs is in [`figure_language_pairs.csv`](../figure_language_pairs.csv).

| Folder | Content | Program |
|---|---|---|
| [`3V`](3V) | Inverter board at 12, 24 and 48 V (simulated), and the no-load comparison with measurements | `fig_3V` |
| [`48V`](48V) | First study of the board, mostly at 48 V | `fig_48V` |
| [`scope`](scope) | Oscilloscope measurements compared with simulation, 12 V bus, no load | `fig_scope` |
| [`high_voltage`](high_voltage) | Waveforms and spectra of 18 high-voltage cases, and four comparisons | `fig_hv_wave` |
| [`all_cases`](all_cases) | Waveforms of all 165 high-voltage cases, and a few optimisation and dataset examples | `wave_run`, then `wave_fig` |
| [`compare_sets`](compare_sets) | Comparisons by modulation, device, operating point and switching frequency | `wave_compare` |
| [`results`](results) | Loss, THD, temperature, dataset, AI error, optimisation and sensitivity | `fig_results` |
| [`model_screenshots`](model_screenshots) | Simulink models of the board | `model_pics('en')` |

- All waveforms are simulated, except the curves marked as measured or oscilloscope.
- Each program saves both languages. Run `setenv('FIG_LANG','en')` first to save only the English version.
- The raw waveforms are not included. Run `hv_wave_run` before `fig_hv_wave` or `make_all`, and `wave_run` with a case number before `wave_fig` or `wave_compare`. `fig_3V` is skipped, and `fig_scope(true)` needs the original oscilloscope files.
