"""Hand-designed teacher policies for pig, chicken and sheep 11k .pcnn models.

Shared 59-observation / 10-action contract matching:
  scripts/pigs.lua, scripts/sheep.lua, scripts/chickens.lua
  scripts/training/train_{pig,sheep,chicken}_ai.lua

HUNGER SEMANTICS (all species):
  obs[1] is satiety/hunger 0..1 where 1.0 = 100% FULL and 0.0 = starving.
  Food seeking starts when hunger <= 0.35 (ANIMAL_HUNGRY_THRESH).
  - Pigs & sheep eat wild carrots (and light grass graze).
  - Chickens DO NOT eat carrots; they peck at the ground (+0.18 per peck).

MINECRAFT-STYLE MOVEMENT & HEAD LOOK (obs 44..47):
  44 move_urge (0 = calm stand/sit window, 1 = committed walk-to-goal window)
  45 look_cue  (-1..1 smooth head-glance target cue while idle)
  46 goal_dx   (-1..1 unit X toward waypoint when move_urge == 1, else 0)
  47 goal_dz   (-1..1 unit Z toward waypoint when move_urge == 1, else 0)

  52 player_close (0..1, starts inside 5.5 blocks)

10 ACTION CHANNELS:
  0 move_x    (-1..1)
  1 move_z    (-1..1)
  2 sprint    (0..1)
  3 roll (pig) / peck (chicken) / unused (sheep)
  4 eat (pig/sheep) / flap (chicken)
  5 sleep (pig/sheep) / jump (chicken)
  6 graze (pig/sheep) / vocal (chicken)
  7 vocal (pig/sheep) / rest (chicken)
  8 head_yaw  (-1..1 -> -70..+70 deg relative to body yaw)
  9 head_pitch (-1..1 -> -40..+30 deg)
"""
import math
import numpy as np

HUNGRY_THRESH = 0.35


def _clamp(v, lo, hi):
    if v < lo:
        return lo
    if v > hi:
        return hi
    return v


def _unit(x, z):
    n = math.hypot(x, z)
    if n < 1e-5:
        return 0.0, 0.0
    return x / n, z / n


def _blend(ax, az, bx, bz, w):
    return _unit(ax + bx * w, az + bz * w)


def _nearest_carrot(o):
    cdx = cdz = 0.0
    cdist = 999.0
    for k in range(4):
        dx = float(o[12 + 3 * k]) * 24.0
        dz = float(o[13 + 3 * k]) * 24.0
        d = float(o[14 + 3 * k]) * 24.0
        if abs(dx) + abs(dz) > 0.02 and d < cdist:
            cdist = d
            cdx, cdz = dx, dz
    return cdx, cdz, cdist


def _idle_head_look(pd, pdx, pdz, has_mate, nd, ndx, ndz, look_cue):
    """While standing still, rotate the head (not body) to look around."""
    if pd < 9.0 and pd > 0.01:
        # Glance toward the player (normalized horizontal direction as proxy).
        yaw = _clamp(pdx / max(pd, 1.0) * 0.85, -0.9, 0.9)
        pitch = 0.12 if pd < 6.0 else 0.05
        return yaw, pitch
    if has_mate and nd < 5.0 and nd > 0.01:
        yaw = _clamp(ndx / max(nd, 1.0) * 0.65, -0.8, 0.8)
        return yaw, 0.0
    return _clamp(look_cue * 0.75, -0.85, 0.85), _clamp(look_cue * 0.12, -0.15, 0.15)


def teacher_pig(o):
    a = np.zeros(10, dtype=np.float32)
    hunger = float(o[1])          # 1 = full, 0 = starving
    night = o[3] > 0.5
    on_grass = o[6] > 0.5
    in_water = o[7] > 0.5
    shallow = o[8] > 0.5
    deep = o[11] > 0.5
    water_t = float(o[48]) * 8.0
    panic = float(o[50])
    panic_on = o[51] > 0.5
    player_close = float(o[52])

    cdx, cdz, cdist = _nearest_carrot(o)
    has_carrot = cdist < 900.0
    near_carrot = o[43] > 0.5

    hx = float(o[27]) * 24.0
    hz = float(o[28]) * 24.0
    has_herd = abs(hx) + abs(hz) > 0.02

    ndx = float(o[30]) * 16.0
    ndz = float(o[31]) * 16.0
    nd = float(o[32]) * 16.0
    has_pig = abs(ndx) + abs(ndz) > 0.02
    if not has_pig:
        nd = 999.0

    pdx = float(o[35]) * 24.0
    pdz = float(o[36]) * 24.0
    pd = float(o[37]) * 24.0
    threat = o[39] > 0.5

    shore_x = float(o[56]) * 24.0
    shore_z = float(o[57]) * 24.0
    has_shore = abs(shore_x) + abs(shore_z) > 0.02

    move_urge = float(o[44])
    look_cue = float(o[45])
    goal_dx, goal_dz = _unit(float(o[46]), float(o[47]))

    def away_from_mate(weight):
        if has_pig and nd > 1e-4:
            return (-ndx / nd) * weight, (-ndz / nd) * weight
        return 0.0, 0.0

    # --- Panic: sprint directly away from attacker/player.
    if panic_on or panic > 0.2:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = goal_dx if (abs(goal_dx) + abs(goal_dz) > 0.1) else (1.0, 0.0)
        if has_pig and nd < 1.5:
            sx, sz = away_from_mate(1.2)
            dx, dz = _unit(dx + sx, dz + sz)
        if in_water and has_shore:
            sx, sz = _unit(shore_x, shore_z)
            dx, dz = _unit(dx + 0.5 * sx, dz + 0.5 * sz)
        a[0], a[1], a[2] = dx, dz, 1.0
        a[8], a[9] = 0.0, 0.15
        return a

    # --- Water: leave promptly (brief shallow wallow only if full and calm).
    if in_water:
        if shallow and not deep and water_t < 0.7 and hunger > 0.65 and move_urge < 0.2:
            a[3] = 1.0
            a[8], a[9] = 0.0, -0.2
            return a
        if has_shore:
            dx, dz = _unit(shore_x, shore_z)
        elif has_herd:
            dx, dz = _unit(hx, hz)
        else:
            dx, dz = goal_dx, goal_dz
        a[0], a[1] = dx, dz
        a[2] = 0.8 if water_t > 0.6 else 0.45
        a[8], a[9] = 0.0, 0.0
        return a

    # --- Fast close player: sprint away.
    if threat:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = 1.0, 0.0
        a[0], a[1], a[2] = dx, dz, 1.0
        a[8], a[9] = 0.0, 0.1
        return a

    # --- Player within 5.0 blocks: calmly walk away, glance head back.
    if pd < 5.0 or player_close > 0.1:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = 1.0, 0.0
        if has_pig and nd < 1.5:
            sx, sz = away_from_mate(1.0)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1] = dx, dz
        a[8] = _clamp(look_cue * 0.45, -0.5, 0.5)
        a[9] = 0.05
        return a

    # --- Night: sleep peacefully on land with head down.
    if night:
        if has_pig and nd < 1.5:
            dx, dz = away_from_mate(1.0)
            a[0], a[1] = dx, dz
            return a
        a[5] = 1.0
        a[8], a[9] = 0.0, -0.25
        return a

    # --- Hungry (<= 0.35): seek wild carrots!
    if hunger <= HUNGRY_THRESH:
        if near_carrot:
            a[4] = 1.0
            a[8], a[9] = 0.0, -0.8
            return a
        if has_carrot:
            dx, dz = _unit(cdx, cdz)
            if has_pig and nd < 1.5:
                sx, sz = away_from_mate(1.1)
                dx, dz = _unit(dx + sx, dz + sz)
            a[0], a[1] = dx, dz
            a[2] = 0.35 if hunger < 0.18 else 0.0
            a[8], a[9] = 0.0, -0.15
            return a
        # No carrot visible: graze briefly if very hungry, otherwise walk toward goal.
        if on_grass and hunger < 0.20:
            a[6] = 1.0
            a[8], a[9] = 0.0, -0.75
            return a
        if abs(goal_dx) + abs(goal_dz) > 0.1:
            dx, dz = goal_dx, goal_dz
        else:
            dx, dz = _unit(1.0, 0.0)
        a[0], a[1] = dx, dz
        a[8], a[9] = _clamp(look_cue * 0.5, -0.6, 0.6), -0.1
        return a

    # --- Crowded with another pig: gently step apart.
    if has_pig and nd < 1.5:
        dx, dz = away_from_mate(1.0)
        a[0], a[1] = dx, dz
        return a

    # --- Calm & fed (hunger > 0.35): Minecraft-style stand still & look with head!
    if move_urge < 0.5:
        a[0], a[1] = 0.0, 0.0
        a[8], a[9] = _idle_head_look(pd, pdx, pdz, has_pig, nd, ndx, ndz, look_cue)
        return a

    # --- Committed walk-to-goal window.
    if abs(goal_dx) + abs(goal_dz) > 0.1:
        dx, dz = goal_dx, goal_dz
    elif has_herd and math.hypot(hx, hz) > 4.0:
        dx, dz = _unit(hx, hz)
    else:
        a[0], a[1] = 0.0, 0.0
        a[8], a[9] = _idle_head_look(pd, pdx, pdz, has_pig, nd, ndx, ndz, look_cue)
        return a
    a[0], a[1] = dx, dz
    a[8], a[9] = 0.0, 0.0
    return a


def teacher_sheep(o):
    """Sheep: same Minecraft calm + head-look + carrot seeking at <= 0.35, never roll."""
    a = np.zeros(10, dtype=np.float32)
    hunger = float(o[1])
    night = o[3] > 0.5
    on_grass = o[6] > 0.5
    in_water = o[7] > 0.5
    deep = o[11] > 0.5
    water_t = float(o[48]) * 8.0
    panic = float(o[50])
    panic_on = o[51] > 0.5
    player_close = float(o[52])

    cdx, cdz, cdist = _nearest_carrot(o)
    has_carrot = cdist < 900.0
    near_carrot = o[43] > 0.5

    hx = float(o[27]) * 24.0
    hz = float(o[28]) * 24.0
    has_herd = abs(hx) + abs(hz) > 0.02

    ndx = float(o[30]) * 16.0
    ndz = float(o[31]) * 16.0
    nd = float(o[32]) * 16.0
    has_sheep = abs(ndx) + abs(ndz) > 0.02
    if not has_sheep:
        nd = 999.0

    pdx = float(o[35]) * 24.0
    pdz = float(o[36]) * 24.0
    pd = float(o[37]) * 24.0
    threat = o[39] > 0.5

    shore_x = float(o[56]) * 24.0
    shore_z = float(o[57]) * 24.0
    has_shore = abs(shore_x) + abs(shore_z) > 0.02

    move_urge = float(o[44])
    look_cue = float(o[45])
    goal_dx, goal_dz = _unit(float(o[46]), float(o[47]))

    def away_from_mate(weight):
        if has_sheep and nd > 1e-4:
            return (-ndx / nd) * weight, (-ndz / nd) * weight
        return 0.0, 0.0

    # --- Panic: sprint away from attacker/player.
    if panic_on or panic > 0.2:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = goal_dx if (abs(goal_dx) + abs(goal_dz) > 0.1) else (1.0, 0.0)
        if has_sheep and nd < 1.6:
            sx, sz = away_from_mate(1.2)
            dx, dz = _unit(dx + sx, dz + sz)
        if in_water and has_shore:
            sx, sz = _unit(shore_x, shore_z)
            dx, dz = _unit(dx + 0.5 * sx, dz + 0.5 * sz)
        a[0], a[1], a[2] = dx, dz, 1.0
        a[8], a[9] = 0.0, 0.15
        return a

    # --- Water: sheep leave immediately, never roll.
    if in_water:
        if has_shore:
            dx, dz = _unit(shore_x, shore_z)
        elif has_herd:
            dx, dz = _unit(hx, hz)
        else:
            dx, dz = goal_dx, goal_dz
        a[0], a[1] = dx, dz
        a[2] = 0.85 if (deep or water_t > 0.5) else 0.5
        a[8], a[9] = 0.0, 0.0
        return a

    # --- Fast close player: sprint away.
    if threat:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = 1.0, 0.0
        a[0], a[1], a[2] = dx, dz, 1.0
        a[8], a[9] = 0.0, 0.1
        return a

    # --- Player within 5.0 blocks: calmly walk away.
    if pd < 5.0 or player_close > 0.1:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = 1.0, 0.0
        if has_sheep and nd < 1.6:
            sx, sz = away_from_mate(1.0)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1] = dx, dz
        a[8] = _clamp(look_cue * 0.45, -0.5, 0.5)
        a[9] = 0.05
        return a

    # --- Night: sleep peacefully.
    if night:
        if has_sheep and nd < 1.6:
            dx, dz = away_from_mate(1.0)
            a[0], a[1] = dx, dz
            return a
        a[5] = 1.0
        a[8], a[9] = 0.0, -0.25
        return a

    # --- Hungry (<= 0.35): seek wild carrots!
    if hunger <= HUNGRY_THRESH:
        if near_carrot:
            a[4] = 1.0
            a[8], a[9] = 0.0, -0.8
            return a
        if has_carrot:
            dx, dz = _unit(cdx, cdz)
            if has_sheep and nd < 1.6:
                sx, sz = away_from_mate(1.1)
                dx, dz = _unit(dx + sx, dz + sz)
            a[0], a[1] = dx, dz
            a[2] = 0.35 if hunger < 0.18 else 0.0
            a[8], a[9] = 0.0, -0.15
            return a
        if on_grass and hunger < 0.20:
            a[6] = 1.0
            a[8], a[9] = 0.0, -0.75
            return a
        if abs(goal_dx) + abs(goal_dz) > 0.1:
            dx, dz = goal_dx, goal_dz
        else:
            dx, dz = _unit(1.0, 0.0)
        a[0], a[1] = dx, dz
        a[8], a[9] = _clamp(look_cue * 0.5, -0.6, 0.6), -0.1
        return a

    # --- Crowded: gently step apart.
    if has_sheep and nd < 1.6:
        dx, dz = away_from_mate(1.0)
        a[0], a[1] = dx, dz
        return a

    # --- Calm & fed: stand still & rotate head to look around.
    if move_urge < 0.5:
        a[0], a[1] = 0.0, 0.0
        a[8], a[9] = _idle_head_look(pd, pdx, pdz, has_sheep, nd, ndx, ndz, look_cue)
        return a

    if abs(goal_dx) + abs(goal_dz) > 0.1:
        dx, dz = goal_dx, goal_dz
    elif has_herd and math.hypot(hx, hz) > 4.0:
        dx, dz = _unit(hx, hz)
    else:
        a[0], a[1] = 0.0, 0.0
        a[8], a[9] = _idle_head_look(pd, pdx, pdz, has_sheep, nd, ndx, ndz, look_cue)
        return a
    a[0], a[1] = dx, dz
    a[8], a[9] = 0.0, 0.0
    return a


def teacher_chicken(o):
    """Chicken: calm stand + head look, NO carrots! When hunger <= 0.35, pecks the ground."""
    a = np.zeros(10, dtype=np.float32)
    hunger = float(o[1])
    night = o[3] > 0.5
    on_grass = o[6] > 0.5
    in_water = o[7] > 0.5
    deep = o[11] > 0.5
    water_t = float(o[48]) * 8.0
    panic = float(o[50])
    panic_on = o[51] > 0.5
    player_close = float(o[52])

    ndx = float(o[12]) * 16.0
    ndz = float(o[13]) * 16.0
    nd = float(o[14]) * 16.0
    has_mate = abs(ndx) + abs(ndz) > 0.02
    if not has_mate:
        nd = 999.0

    cdx = float(o[18]) * 24.0
    cdz = float(o[19]) * 24.0
    has_center = abs(cdx) + abs(cdz) > 0.02

    shore_x = float(o[56]) * 24.0
    shore_z = float(o[57]) * 24.0
    has_shore = abs(shore_x) + abs(shore_z) > 0.02

    pdx = float(o[28]) * 24.0
    pdz = float(o[29]) * 24.0
    pd = float(o[30]) * 24.0
    threat = o[32] > 0.5

    move_urge = float(o[44])
    look_cue = float(o[45])
    goal_dx, goal_dz = _unit(float(o[46]), float(o[47]))

    def away_from_mate(weight):
        if has_mate and nd > 1e-4:
            return (-ndx / nd) * weight, (-ndz / nd) * weight
        return 0.0, 0.0

    # --- Panic: sprint away from attacker/player.
    if panic_on or panic > 0.2:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = goal_dx if (abs(goal_dx) + abs(goal_dz) > 0.1) else (1.0, 0.0)
        if has_mate and nd < 1.3:
            sx, sz = away_from_mate(1.2)
            dx, dz = _unit(dx + sx, dz + sz)
        if in_water and has_shore:
            sx, sz = _unit(shore_x, shore_z)
            dx, dz = _unit(dx + 0.5 * sx, dz + 0.5 * sz)
        a[0], a[1], a[2] = dx, dz, 1.0
        a[8], a[9] = 0.0, 0.15
        return a

    # --- Water: chickens leave right away.
    if in_water:
        if has_shore:
            dx, dz = _unit(shore_x, shore_z)
        elif has_center:
            dx, dz = _unit(cdx, cdz)
        else:
            dx, dz = goal_dx, goal_dz
        a[0], a[1] = dx, dz
        a[2] = 0.9 if (deep or water_t > 0.4) else 0.55
        a[8], a[9] = 0.0, 0.0
        return a

    # --- Fast close player: sprint away.
    if threat:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = 1.0, 0.0
        a[0], a[1], a[2] = dx, dz, 1.0
        a[8], a[9] = 0.0, 0.1
        return a

    # --- Player within 5.0 blocks: calmly walk away.
    if pd < 5.0 or player_close > 0.1:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = 1.0, 0.0
        if has_mate and nd < 1.3:
            sx, sz = away_from_mate(1.0)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1] = dx, dz
        a[8] = _clamp(look_cue * 0.45, -0.5, 0.5)
        a[9] = 0.05
        return a

    # --- Night: rest calmly.
    if night:
        if has_mate and nd < 1.3:
            dx, dz = away_from_mate(1.0)
            a[0], a[1] = dx, dz
            return a
        a[7] = 1.0
        a[8], a[9] = 0.0, -0.25
        return a

    # --- Hungry (<= 0.35): peck at the ground! (Chickens DO NOT eat carrots.)
    if hunger <= HUNGRY_THRESH:
        if on_grass:
            a[0], a[1] = 0.0, 0.0
            a[3] = 1.0
            a[8], a[9] = 0.0, -0.85
            return a
        if abs(goal_dx) + abs(goal_dz) > 0.1:
            dx, dz = goal_dx, goal_dz
        else:
            dx, dz = _unit(1.0, 0.0)
        a[0], a[1] = dx, dz
        a[8], a[9] = 0.0, -0.2
        return a

    # --- Crowded: gently step apart.
    if has_mate and nd < 1.3:
        dx, dz = away_from_mate(1.0)
        a[0], a[1] = dx, dz
        return a

    # --- Calm & fed: stand still & turn head to look around.
    if move_urge < 0.5:
        a[0], a[1] = 0.0, 0.0
        a[8], a[9] = _idle_head_look(pd, pdx, pdz, has_mate, nd, ndx, ndz, look_cue)
        return a

    if abs(goal_dx) + abs(goal_dz) > 0.1:
        dx, dz = goal_dx, goal_dz
    elif has_center and math.hypot(cdx, cdz) > 3.5:
        dx, dz = _unit(cdx, cdz)
    else:
        a[0], a[1] = 0.0, 0.0
        a[8], a[9] = _idle_head_look(pd, pdx, pdz, has_mate, nd, ndx, ndz, look_cue)
        return a
    a[0], a[1] = dx, dz
    a[8], a[9] = 0.0, 0.0
    return a
