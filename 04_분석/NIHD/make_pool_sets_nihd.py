#!/usr/bin/env python3
# Part of the public analysis code for mortality from other heart disease (I26-I51) in Korean districts, 2011-2024 (MIT licence). Inputs are read from environment variables; see README.md.
import os, sys, json, copy
HERE = os.path.dirname(os.path.abspath(__file__)); POOL = "EXT_canonical_pool_NIHD.csv"
SUF = sys.argv[1] if len(sys.argv) > 1 else ""
X = lambda L: ["ext__" + v for v in L]
FORCED = ["urban_population_share", "physicians_per_1000", "sex_ratio", "fiscal_independence", "pop80_share"]
NEG = ["hit_and_run_rate", "traffic_culture_index", "fires_per_10000"]
SENS = ["beds_per_1000", "tertiary_educated_share", "living_alone_elderly"]
HYP = ["htn_suspect_share", "dm_suspect_share", "obesity_rate", "smoking_rate", "high_risk_drinking", "basic_livelihood_rate", "im_specialists_per100k", "ill_defined_death_share", "annual_mean_temp"]
EXP = {"htn_suspect_share": "+ (suspected hypertension at screening)", "dm_suspect_share": "+ (suspected diabetes at screening)", "obesity_rate": "+", "smoking_rate": "+", "high_risk_drinking": "+",
       "basic_livelihood_rate": "+", "im_specialists_per100k": "- (specialist access)", "ill_defined_death_share": "- (deaths certified as ill-defined)", "annual_mean_temp": "- (cold exposure)"}
allv = ["nihd_cases", "nihd_pop"] + FORCED + NEG + SENS + HYP
B = {"tag": "NIHD", "outcome_column": "ext__nihd_cases", "main_set": "S1_narrative_full",
     "outcome_label_en": "Deaths from other heart disease (ICD-10 I26-I51 = heart disease I20-I51 minus ischaemic heart disease I20-I25), by district of residence (Statistics Korea cause-of-death statistics, annual)",
     "disease_en": "Other heart disease mortality (I26-I51)", "offset": "ext__nihd_pop", "exclude_years": [], "forced": X(FORCED), "negative_controls": X(NEG),
     "offset_E_column": "E_std", "offset_E_file": "NIHD_Estd3.csv",
     "offset_E_label": "sex-and-age-standardised expected deaths, 2 sexes x 18 five-year age bands, rescaled so that annual expected equals observed totals, 2011-2024",
     "graph": "593-edge contact graph, ST_GRAPH=04_분석/NIHD/graph_593.graph",
     "population_override": [{"year": 2023, "fbd_region": "경상남도창원시", "population": 1009038, "source": "KOSIS DT_1YL20651E 2023 integrated Changwon total"}],
     "sensitivity_only_extra": X(SENS), "version": "std3_v2 disease-epidemiology pathway, 2011-2024",
     "sets": {"S1_narrative_full": X(HYP), "S2_cardiometabolic": X(HYP[:5]), "S3_care_certification": X(HYP[5:8]), "S4_climate": X(["annual_mean_temp"])},
     "transform": {"ext__" + v: "none" for v in FORCED + NEG + SENS + HYP}, "expected_direction": {"ext__" + k: v for k, v in EXP.items()},
     "rules": {"likelihood": "forced-only WAIC (Poisson/NB)", "set_choice": "main model fixed = S1_narrative_full", "credible": "95% CrI excludes 1", "vif_drop": 10, "vif_action": "drop", "multiverse_specs": 200,
               "years": [2011, 2024], "windows": {"W1_2011-15": [2011, 2015], "W2_2016-19": [2016, 2019], "W3_2020-24": [2020, 2024]}, "covid_post_from": 2020},
     "extra_columns": {"ext__" + v: [POOL, v] for v in allv}}
F = list(B["forced"])
V = {"std3_v2": {}, "v2s577": {}, "v2s2": {"forced": F[:4]}, "v2sc": {"offset_E_column": "E_crude"}, "v2s8": {"offset_E_column": "E_std_age"}, "v2sexE": {"offset_E_column": "E_sex"},
     "v2fix15": {"offset_E_column": "E_fix2015"}, "v2x2021": {"exclude_years": [2020, 2021]}, "v2supply": {"forced": F + ["ext__beds_per_1000"]}}
for v, upd in V.items():
    j = copy.deepcopy(B); j.update(upd)
    if "forced" in upd: j["sensitivity_only_extra"] = [x for x in j["sensitivity_only_extra"] if x not in j["forced"]]
    json.dump(j, open(os.path.join(HERE, f"sets_NIHD_{SUF}{v}.json"), "w"), ensure_ascii=False, indent=1)
print("written", len(V))
