#!/usr/bin/env python3
# Part of the public analysis code for mortality from other heart disease (I26-I51) in Korean districts, 2011-2024 (MIT licence). Inputs are read from environment variables; see README.md.
import os, sqlite3, unicodedata
import pandas as pd
NFC = lambda s: unicodedata.normalize("NFC", str(s))
B = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T = os.path.join(B, "tables")
os.makedirs(os.path.join(B, "tables"), exist_ok=True)
DB = os.path.expanduser("~/Research/연구데이터셋_5종_GPT버전/02_체육건강_시공간_GPT버전/02_체육건강_시공간_GPT버전.sqlite")
g = pd.read_csv(os.path.join(T, "G02_cell_jump_flags.csv")); g = g[g["var"].isin(["nihd_cases", "rate"])].copy(); g["fbd_region"] = g.fbd_region.map(NFC)
con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
R = pd.read_sql('select year, fbd_region, population, "mort__전체사망_deaths" a, "mort__순환계통질환_deaths" c, "mort__심장질환_deaths" h, "mort__허혈성심장질환_deaths" i from region_year where year between 2011 and 2024', con); R["fbd_region"] = R.fbd_region.map(NFC)
R["n"] = R.h - R.i; R["a_ratio"] = R.a / R.groupby("fbd_region").a.transform("median"); R["pop_ratio"] = R.population / R.groupby("fbd_region").population.transform("median")
X = g.merge(R, on=["year", "fbd_region"], how="left", validate="many_to_one")
X["ok_order"] = (X.n <= X.h) & (X.h <= X.c) & (X.c <= X.a); X["ok_allcause"] = X.a_ratio <= 1.5; X["ok_pop"] = X.pop_ratio.between(0.67, 1.5)
X["판정"] = X[["ok_order", "ok_allcause", "ok_pop"]].all(1).map({True: "유지(소규모 셈 변동, 원천 내부 일관)", False: "원표 결함 의심"})
X.to_csv(os.path.join(T, "G02b_outcome_flag_review.csv"), index=False, encoding="utf-8-sig")
print(X[["var", "fbd_region", "year", "value", "prev", "next", "a", "c", "h", "i", "a_ratio", "pop_ratio", "판정"]].to_string())
bad = X[X.판정 != "유지(소규모 셈 변동, 원천 내부 일관)"]; assert bad.empty, bad
print(f"[G02b] 결과 플래그 {len(X)}칸 모두 유지 판정 — 원표 결함 0")
