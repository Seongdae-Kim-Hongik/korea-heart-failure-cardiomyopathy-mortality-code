#!/bin/bash
# Part of the public analysis code for mortality from other heart disease (I26-I51) in Korean districts, 2011-2024 (MIT licence). Inputs are read from environment variables; see README.md.
source ${ST_PROJECT}/env.sh
. "$L/hw_runlib.sh"
T=NIHD; RS="$SC/rslot.sh"; GR="$L/graph_593.graph"; RCLOG="$L/run_nihd_rc.log"; LG="$L/logs_v2"; mkdir -p "$LG"
rcl(){ echo "$(date '+%F %T') rc=$2 $1" >> "$RCLOG"; }
gR(){ while [ $(pgrep -f 'bin/exec/R --no-echo' | wc -l) -ge 12 ]; do sleep 60; done; }
wl0(){ wl; gR; }
PIDS=(); NAMES=(); bgadd(){ PIDS+=("$1"); NAMES+=("$2"); }
waitall(){ local i rc; for i in "${!PIDS[@]}"; do wait "${PIDS[$i]}"; rc=$?; rcl "${NAMES[$i]}" "$rc"; done; PIDS=(); NAMES=(); }
chmod +x "$RS"; bash -n "$0" || { rcl precheck_bash 1; exit 1; }
python3 -c "import pandas as pd;g=pd.read_csv('$L/gate/tables/G02b_outcome_flag_review.csv');assert (g['판정'].str.startswith('유지')).all()" || { rcl precheck_G02b 1; exit 1; }
python3 -c "import json;J=json.load(open('$L/panel_INFO_NIHD_std3_v2.json'));assert not J.get('vif_over_threshold')" || { rcl precheck_vif 1; exit 1; }
for f in 81_fit_inla_nihd.R 81R_nihd_refit_lik.R 85_window_maps.R 88g_sens_suite.R 88h_ppc_varpart.R 88k_struct_kh.R 88k_struct_kh_anem.R 88X_nihd_extra.R; do Rscript -e "invisible(parse('$SC/$f'))" || { rcl "precheck_parse_$f" 1; exit 1; }; done
rcl precheck 0
export TAG=$T ST_VER=std3_v2 ST_THREADS=1 ST_GRAPH="$GR" SK_RSLOTS=1 NCO=PERIO
cd "$SC"
wl0; ST_MV_DEFER=1 ST_MV_PARTS=4 $RS Rscript 81_fit_inla_nihd.R $T > "$LG/81_main.log" 2>&1; rc=$?; rcl 81_main_v2 $rc; [ $rc -eq 0 ] || exit 1
VERS="v2s577 v2s2 v2sc v2s8 v2sexE v2fix15 v2x2021 v2supply"
for V in $VERS; do (cd "$SK" && ST_VER=$V python3 01_스크립트/80_build_disease_panel_v.py $T) > "$LG/80_$V.log" 2>&1; rcl "80_$V" $?; done
for R in 1-50 51-100 101-150 151-200; do wl0; ST_MV_RANGE=$R $RS Rscript 81_fit_inla_nihd.R $T > "$LG/81_mv_$R.log" 2>&1 & bgadd $! "81_mv_$R"; sleep 8; done
MVP=("${PIDS[@]}"); MVN=("${NAMES[@]}"); PIDS=(); NAMES=()
wl0; $RS Rscript 81R_nihd_refit_lik.R $T > "$LG/81R.log" 2>&1 & bgadd $! 81R_refit_lik; sleep 8
for V in $VERS; do wl0; ( if [ $V = v2s577 ]; then unset ST_GRAPH; fi; ST_VER=$V ST_MV_N=2 ST_SENS_LITE=1 $RS Rscript 81_fit_inla_nihd.R $T ) > "$LG/81_$V.log" 2>&1 & bgadd $! "81_$V"; sleep 8; done
(cd "$SK" && python3 01_스크립트/87_window_grid.py $T std3_v2) > "$LG/87.log" 2>&1; rcl 87_window_grid $?
wl0; $RS Rscript 85_window_maps.R $T std3_v2 > "$LG/85.log" 2>&1 & bgadd $! 85_window_maps; sleep 8
(cd "$SK" && python3 01_스크립트/88g_sens_prep.py $T std3_v2 PERIO) > "$LG/88gprep.log" 2>&1; rcl 88g_sens_prep $?
for X in A B C; do wl0; EXG=$X $RS Rscript 88X_nihd_extra.R > "$LG/88X_$X.log" 2>&1 & bgadd $! "88X_$X"; sleep 8; done
for G in nb struct kh; do wl0; $RS Rscript 88k_struct_kh.R $G > "$LG/88k_$G.log" 2>&1 & bgadd $! "88k_$G"; sleep 8; done
for i in "${!MVP[@]}"; do wait "${MVP[$i]}"; rcl "${MVN[$i]}" $?; done
wl0; ST_MV_PARTS=4 $RS Rscript 81_fit_inla_nihd.R $T > "$LG/81_merge.log" 2>&1; rc=$?; rcl 81_S7_merge $rc
test -s "$L/results_std3_v2/S7_multiverse_summary.csv" || rcl S7_summary_missing 1
(cd "$SK" && python3 01_스크립트/86_yearly_maps_ehsa.py $T std3_v2) > "$LG/86.log" 2>&1; rcl 86_yearly_maps_ehsa $?
(cd "$SK" && ST_VER=std3_v2 python3 01_스크립트/86b_ehsa_modified_mk_nihd.py) > "$LG/86b.log" 2>&1; rcl 86b_ehsa_mk $?
for G in 1 2 3 4 5 6; do wl0; GROUP=$G $RS Rscript 88g_sens_suite.R > "$LG/88g_$G.log" 2>&1 & bgadd $! "88g_$G"; sleep 8; done
wl0; $RS Rscript 88h_ppc_varpart.R > "$LG/88h.log" 2>&1 & bgadd $! 88h; sleep 8
wl0; $RS Rscript 88k_struct_kh.R review > "$LG/88k_review.log" 2>&1 & bgadd $! 88k_review
waitall
if grep -q 'KH_typeII FAILED\|KH_typeIV FAILED' "$LG/88k_kh.log"; then KH_INIT=0 $RS Rscript 88k_struct_kh_anem.R kh > "$LG/88k_kh_init0.log" 2>&1; rcl 88k_kh_init0 $?; fi
(cd "$SK" && TAG=$T ST_VER=std3_v2 python3 01_스크립트/89g_sens_combine.py $T std3_v2) > "$LG/89g.log" 2>&1; rcl 89g_sens_combine $?
(cd "$L" && python3 90_nihd_summary_numbers.py) > "$LG/90.log" 2>&1; rcl 90_summary_numbers $?
echo ALL_DONE; rcl ALL_DONE 0
