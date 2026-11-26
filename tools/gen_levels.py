#!/usr/bin/env python3
"""Builds data/levels.json from the hand-authored table below.

The JSON is the runtime source of truth; this script only exists to keep the
table readable and to place starting pebbles without overlaps. Edit LEVELS,
then run:  python3 tools/gen_levels.py
"""
import json, os

RADII = [22, 30, 40, 50, 62, 76, 92, 108, 126, 146]
LEFT, RIGHT, FLOOR = 60, 660, 1150

# (goal_type, target, max_drops (0 = none), spawn_max, starting floor row)
LEVELS = [
    # --- Tier 1: learn the merge (no limits, small pebbles only)
    ("merges", 3, 0, 3, []),
    ("score", 50, 0, 3, []),
    ("reach_level", 4, 0, 3, []),
    ("merges", 6, 0, 3, []),
    ("reach_level", 5, 0, 3, []),
    ("score", 120, 0, 3, []),
    ("chain", 2, 0, 3, []),
    ("reach_level", 5, 0, 4, []),
    ("score", 200, 0, 4, []),
    ("reach_level", 6, 0, 4, []),
    # --- Tier 2: drop limits and starting boards
    ("merges", 8, 25, 4, []),
    ("reach_level", 5, 20, 4, [3, 4, 3, 4]),
    ("score", 250, 35, 4, []),
    ("chain", 2, 0, 4, [1, 2, 3, 4]),
    ("reach_level", 6, 40, 4, []),
    ("merges", 12, 35, 4, []),
    ("score", 350, 0, 4, [4, 2, 5, 3]),
    ("chain", 3, 0, 4, []),
    ("reach_level", 6, 32, 4, [5, 3, 4]),
    ("score", 500, 50, 4, []),
    # --- Tier 3: full spawn range
    ("reach_level", 7, 0, 5, []),
    ("merges", 15, 40, 5, []),
    ("chain", 3, 0, 5, []),
    ("score", 600, 55, 5, [5, 4, 3, 4, 5]),
    ("reach_level", 7, 50, 5, [6, 4, 5]),
    ("merges", 20, 45, 5, []),
    ("score", 800, 0, 5, []),
    ("chain", 3, 30, 5, [2, 3, 2, 3, 2]),
    ("reach_level", 7, 45, 5, []),
    ("score", 1000, 75, 5, []),
    # --- Tier 4: bigger targets
    ("reach_level", 8, 0, 5, []),
    ("merges", 25, 50, 5, []),
    ("chain", 4, 0, 5, []),
    ("score", 1100, 75, 5, [6, 5, 6]),
    ("reach_level", 8, 75, 5, [7, 5, 6]),
    ("merges", 30, 55, 5, []),
    ("score", 1300, 85, 5, []),
    ("chain", 4, 75, 5, []),
    ("reach_level", 8, 65, 5, [7, 6]),
    ("score", 1500, 90, 5, []),
    # --- Tier 5: tight planning
    ("reach_level", 8, 70, 5, [7, 4, 6, 3]),
    ("merges", 35, 60, 5, []),
    ("chain", 4, 50, 5, [3, 4, 3, 4, 3]),
    ("score", 1700, 95, 5, []),
    ("reach_level", 9, 120, 5, [8, 6, 7]),
    ("merges", 40, 65, 5, []),
    ("score", 1900, 100, 5, [6, 7, 6]),
    ("chain", 5, 0, 5, []),
    ("reach_level", 8, 50, 5, [7, 6, 5, 4]),
    ("score", 2200, 110, 5, []),
    # --- Tier 6: mastery
    ("reach_level", 9, 140, 5, [8, 7]),
    ("merges", 45, 70, 5, []),
    ("chain", 5, 100, 5, [2, 3, 4, 3, 2]),
    ("score", 2400, 110, 5, []),
    ("reach_level", 9, 95, 5, [8, 7, 6]),
    ("merges", 50, 75, 5, []),
    ("score", 2700, 120, 5, [7, 8]),
    ("chain", 5, 75, 5, [4, 5, 4, 5]),
    ("reach_level", 9, 120, 5, [8, 6, 7]),
    ("score", 3200, 130, 5, [8, 6, 7]),
    # --- Tier 7: remix (small-pebble puzzles mixed with long games)
    ("merges", 20, 36, 3, []),
    ("reach_level", 8, 70, 5, [6, 7]),
    ("score", 1500, 60, 5, [5, 6, 5]),
    ("chain", 4, 55, 3, []),
    ("reach_level", 9, 150, 5, []),
    ("merges", 55, 80, 5, []),
    ("score", 3000, 120, 5, []),
    ("chain", 5, 120, 5, [3, 4, 5, 4, 3]),
    ("reach_level", 9, 110, 5, [8, 7]),
    ("score", 3300, 140, 5, [7, 6, 7]),
    # --- Tier 8: pressure
    ("reach_level", 8, 55, 5, [7, 6, 5]),
    ("merges", 30, 40, 3, []),
    ("chain", 4, 0, 5, [2, 3, 4, 5]),
    ("score", 1800, 80, 5, [8, 6]),
    ("reach_level", 9, 115, 5, [7, 8, 6]),
    ("merges", 60, 85, 5, []),
    ("score", 3600, 135, 5, []),
    ("chain", 5, 100, 5, []),
    ("reach_level", 9, 80, 5, [8, 7, 5]),
    ("score", 3800, 135, 5, [8, 7]),
    # --- Tier 9: expert
    ("reach_level", 8, 50, 5, [7, 6, 4, 5]),
    ("merges", 40, 50, 4, []),
    ("chain", 5, 60, 5, [3, 4, 3, 4, 3]),
    ("score", 2200, 90, 5, [8, 7, 6]),
    ("reach_level", 9, 75, 5, [8, 7, 6]),
    ("merges", 65, 90, 5, []),
    ("score", 4000, 140, 5, []),
    ("chain", 5, 80, 5, []),
    ("reach_level", 9, 100, 5, [8, 6, 7]),
    ("score", 3900, 150, 5, [8, 6, 7]),
    # --- Tier 10: legend (finale: the Moonpebble)
    ("merges", 70, 95, 5, []),
    ("reach_level", 9, 80, 5, [8, 7, 6]),
    ("chain", 6, 90, 5, [2, 3, 4, 5, 4]),
    ("score", 4400, 145, 5, []),
    ("reach_level", 9, 55, 5, [7, 8, 6]),
    ("merges", 75, 100, 5, []),
    ("score", 3900, 150, 5, [7, 8]),
    ("chain", 5, 70, 5, [4, 5, 4, 5]),
    ("reach_level", 9, 85, 5, [8, 6, 5, 3]),
    ("reach_level", 10, 0, 4, [[9, 8], [7, 6]]),
]


def floor_row(levels, floor=FLOOR):
    """Lays pebbles side by side on the floor, centred, 4px apart.
    A list of lists stacks rows: each later row rests above the previous one."""
    if not levels:
        return []
    if isinstance(levels[0], list):
        out, y = [], floor
        for row in levels:
            out += floor_row(row, y)
            y -= max(RADII[l - 1] * 2 for l in row) + 6
        return out
    gap = 4
    width = sum(RADII[l - 1] * 2 for l in levels) + gap * (len(levels) - 1)
    assert width <= RIGHT - LEFT, f"row too wide: {levels} ({width}px)"
    for a, b in zip(levels, levels[1:]):
        assert a != b, f"adjacent equal pebbles would merge instantly: {levels}"
    x = LEFT + (RIGHT - LEFT - width) / 2
    out = []
    for l in levels:
        r = RADII[l - 1]
        out.append({"level": l, "x": round(x + r, 1), "y": floor - r})
        x += r * 2 + gap
    return out


def main():
    levels = []
    for i, (gtype, target, max_drops, spawn_max, row) in enumerate(LEVELS):
        lid = i + 1
        tier = i // 10
        levels.append({
            "id": lid,
            "goal": {"type": gtype, "target": target},
            "max_drops": max_drops,
            "spawn_max": spawn_max,
            "seed": lid * 7919,
            "coins": 20 + tier * 10 + (10 if max_drops else 0),
            "board": floor_row(row),
        })
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    path = os.path.join(root, "data", "levels.json")
    with open(path, "w") as f:
        json.dump({"version": 1, "levels": levels}, f, indent=1)
    print(f"wrote {len(levels)} levels to {path}")


if __name__ == "__main__":
    main()
