#!/usr/bin/env python3
"""1,000-run 7-day economy Monte Carlo simulator for Odd Dragon Island M2 Gate."""
import json, os, random

CFG_DIR = os.path.join(os.path.dirname(__file__), "..", "config")
RIGS = {
    "DRG_01": "rig_biped", "DRG_02": "rig_biped", "DRG_03": "rig_biped",
    "DRG_04": "rig_quad",  "DRG_05": "rig_quad",  "DRG_06": "rig_quad",
    "DRG_07": "rig_serpent","DRG_08": "rig_serpent","DRG_09": "rig_serpent",
    "DRG_10": "rig_wyvern","DRG_11": "rig_wyvern","DRG_12": "rig_wyvern",
}
ALL_IDS = list(RIGS.keys())

def run_once(rng, econ, tp):
    glimmer, berries, essences, crystal = 120, 0, 0, 0
    owned = {"DRG_01"}
    rigs_owned = {"rig_biped"}
    d1_adult = False
    treasure_misses = 0
    for day in econ["daily_rewards"]:
        glimmer += day["glimmer"]
        berries += day["berries"]
        essences += day["essences"]
        glimmer += 2 * tp["pomodoro"]["per_session_reward"]["glimmer"]
        berries += 2 * tp["pomodoro"]["per_session_reward"]["berry"]
        for _ in range(2):
            if treasure_misses >= tp["treasure"]["essence_pity_after_misses"]:
                essences += 1
                treasure_misses = 0
            else:
                roll = rng.uniform(0, 100)
                if roll < 35:
                    berries += rng.randint(1, 2); treasure_misses += 1
                elif roll < 65:
                    glimmer += rng.randint(40, 80); treasure_misses += 1
                elif roll < 90:
                    essences += 1; treasure_misses = 0
                elif roll < 98:
                    crystal += rng.randint(1, 2); treasure_misses += 1
                else:
                    treasure_misses += 1
        if day["day_index"] == 1 and berries >= econ["growth_exp_thresholds"]["stage_1_to_2_berries"]:
            berries -= econ["growth_exp_thresholds"]["stage_1_to_2_berries"]
            d1_adult = True
        while essences >= 2 and glimmer >= 30:
            essences -= 2
            glimmer -= 30
            missing_rigs = [d for d in ALL_IDS if RIGS[d] not in rigs_owned]
            pool = missing_rigs if missing_rigs else ALL_IDS
            got = rng.choice(pool)
            if got in owned:
                crystal += 2
            else:
                owned.add(got)
                rigs_owned.add(RIGS[got])
        assert glimmer >= 0 and berries >= 0 and essences >= 0 and crystal >= 0
    return d1_adult, len(rigs_owned) == 4, len(owned)

def main():
    with open(os.path.join(CFG_DIR, "economy_balance_7d.json"), encoding="utf-8") as f:
        econ = json.load(f)
    with open(os.path.join(CFG_DIR, "treasure_and_pomodoro.json"), encoding="utf-8") as f:
        tp = json.load(f)
    rng = random.Random(20261229)
    runs = 1000
    d1_ok = 0; rig4_ok = 0; total_owned = 0
    for _ in range(runs):
        a, r4, cnt = run_once(rng, econ, tp)
        d1_ok += int(a); rig4_ok += int(r4); total_owned += cnt
    print(f"PASS: {runs} runs | D1_adult={d1_ok/runs*100:.1f}% | D7_all4_rigs={rig4_ok/runs*100:.1f}% | avg_dragons_D7={total_owned/runs:.2f}")
    assert d1_ok == runs, "D1 adult rate must be 100%"
    assert rig4_ok / runs >= 0.95, "D7 4-rig rate must be >= 95%"

if __name__ == "__main__":
    main()
