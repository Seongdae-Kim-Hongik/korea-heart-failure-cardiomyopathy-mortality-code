# Analysis code: Bayesian spatio-temporal analysis of mortality from other heart disease (ICD-10 I26-I51) in Korean districts, 2011-2024

Code-only repository (version 1.0.0). Archived version: https://doi.org/10.5281/zenodo.24594009

This repository contains the data-processing and analysis code for an ecological spatio-temporal analysis of sex-and-age-standardised mortality from other heart disease (ICD-10 I26-I51) in 229 districts of the Republic of Korea, 2011-2024. No data, results or manuscript files are included. All inputs are publicly released aggregate statistics.

## Software
Python 3.9 (pandas, numpy, geopandas, statsmodels, pymannkendall), R 4.x with INLA, sf and spdep.

## Environment variables

- `ST_REF_DATASET`: path to the reference SQLite dataset of district-year indicators (public statistics compiled by district and year)
- `ST_FBDZIP`: folder with resident registration population by district, sex and 5-year age group, one CSV per year
- `ST_MORT_NATIONAL`: CSV of national deaths by cause, sex and 5-year age group (Statistics Korea, KOSIS DT_1B34E01, long format, 2011-2024)
- `ST_SHP`: district boundary shapefile (229 districts)
- `ST_GRAPH`: INLA graph file of the 593-edge contiguity graph
- `ST_DATA_ROOT`: folder holding auxiliary public files referenced by the shared scripts
- `ST_THREADS`: INLA threads (1 used)
- `SK_RSLOTS`: parallel R jobs (1 used)

## Order of execution

| Step | Script | Purpose |
|---|---|---|
| 1 | `01_스크립트/99L_build_Estd_nihd.py` | Outcome (deaths from other heart disease, ICD-10 I26-I51 = heart disease I20-I51 minus ischaemic heart disease I20-I25, by district of residence), check against national totals, resident population by sex and 5-year age, indirectly standardised expected counts (national cause-specific death rates by sex and age, rescaled to observed annual totals) and alternative expected counts |
| 2 | `04_분석/NIHD/gate/code/06_village_corrections.py` | Corrections of village sports facility counts with verified source-table row errors |
| 3 | `04_분석/NIHD/build_pool_from_sqlite_nihd.py` | District-year covariate pool from the reference dataset |
| 4 | `04_분석/NIHD/gate/code/10_nihd_cell_gate.py, then 04_분석/NIHD/gate/code/12_nihd_outcome_flag_review.py` | Cell-level checks (year jumps, boundary changes, unit breaks) and internal-consistency review of flagged outcome cells |
| 5 | `04_분석/NIHD/make_pool_sets_nihd.py` | Model settings for the main analysis (sets_NIHD_std3_v2.json) and its eight sensitivity versions (sets_NIHD_v2*.json) |
| 6 | `ST_VER=<version> python3 01_스크립트/80_build_disease_panel_v.py NIHD` | Analytic panel for each version (std3_v2 = main analysis, v2* = sensitivity versions) |
| 7 | `04_분석/NIHD/make_nco_perio.py` | Negative-control outcome panel (periodontal care) used by 88g |
| 8 | `04_분석/NIHD/run_nihd_all.sh` | Main model, multiverse, sensitivity versions, period models and maps, emerging hot spots, sensitivity suite, posterior predictive checks, structural confounding and space-time interaction |
| 9 | `04_분석/NIHD/90_nihd_summary_numbers.py` | Robustness verdicts, E-values, false discovery rates and the numbers file used for all reported values |

## Data sources
Statistics Korea cause-of-death statistics by district (deaths from heart disease and ischaemic heart disease, KOSIS DT_1B34E13) and nationally by cause, sex and age (DT_1B34E01), Korea Community Health Survey district estimates, general health screening statistics, resident registration population (KOSIS) and other public district indicators compiled in the reference dataset.

## Korean identifiers
Folder names (`01_스크립트/` scripts, `02_패널/` panels created by the code, `04_분석/` analysis), some column and region names, variable labels and console messages are in Korean because the source tables and the shared pipeline are Korean; they are left unchanged so that the code runs on the original files. Comments are in English or were removed.

## Licence
MIT (see LICENSE).

## Citation
See CITATION.cff.
