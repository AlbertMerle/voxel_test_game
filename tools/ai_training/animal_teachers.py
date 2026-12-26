"""Hand-designed teacher policies for pig, chicken and sheep behaviour cloning.

Each teacher reads the 59-value observation vector produced by the game
(scripts/pigs.lua, scripts/chickens.lua, scripts/sheep.lua) and the training
meadows (scripts/training/train_*_ai.lua), and returns the 8 continuous action
channels the .pcnn model is trained to output.

HUNGER SEMANTICS (all species):
  obs[1] is satiety/hunger 0..1 where 1.0 = 100% FULL and 0.0 = starving.
  Eating wild carrots raises it, grazing grass only raises it up to 0.65.
  Low hunger (< 0.72) means seek food. When full (>= 0.80) animals do not look
  for food: they stay with their group and wander/rest naturally.
  When hungry and no plant is visible, the teacher drifts EAST (+X) to find
  food, matching the request that hunger pulls animals toward the right side.

PLANT EATING:
  Game eating is a timed animation (~1.1 s pig/chicken, 1.6 s sheep) that locks
  the animal while its head bobs; the plant is removed when the timer ends.
  Teachers simply hold the eat/peck action on the nearest edible plant.

NO SPINNING:
  The slow wander phase (obs 46..47) rotates slowly (0.35 rad/s) and is used
  as a gentle steering bias; the training meadow additionally penalizes staying
  in one spot and excessive turning.

Shared observation additions (48..58):
 48 water_time_norm (0..1 over 8 s continuously in water)
 49 water_overstay  (0..1 after 1.2 s in water, saturates around 4.2 s)
 50 panic level     (0..1, timer / 5 s)
 51 panic active flag (0/1)
 52 player_close    (0..1, starts inside 3.2 blocks)
 53 space_pressure  (0..1, nearest flock mate closer than 2.0 blocks)
 54 crowd_count     (mates within 1.5 blocks / 3)
 55 water_sleep_risk (in water * sleepy/night drive)
 56..58 shore escape direction when in water (dx/24, dz/24, dist/24), else 0,0,0
"""
import math
import numpy as np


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
        if abs(dx) + abs(dz) > 0.02:
            if d < cdist:
                cdist = d
                cdx, cdz = dx, dz
    return cdx, cdz, cdist


def teacher_pig(o):
    a = np.zeros(8, dtype=np.float32)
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
    space = float(o[53])

    cdx, cdz, cdist = _nearest_carrot(o)
    has_carrot = cdist < 900.0
    near_carrot = o[43] > 0.5

    wx = float(o[24]) * 24.0
    wz = float(o[25]) * 24.0
    has_water = (not shallow) and (abs(wx) + abs(wz) > 0.02)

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
    pspeed = float(o[38]) * 8.0
    threat = o[39] > 0.5

    shore_x = float(o[56]) * 24.0
    shore_z = float(o[57]) * 24.0
    has_shore = abs(shore_x) + abs(shore_z) > 0.02

    wander_x, wander_z = _unit(float(o[46]), float(o[47]))
    fast_phase = float(o[44])

    def away_from_mate(weight):
        if has_pig and nd > 1e-4:
            return (-ndx / nd) * weight, (-ndz / nd) * weight
        return 0.0, 0.0

    def toward_mate(weight):
        if has_pig and nd > 1e-4:
            return (ndx / nd) * weight, (ndz / nd) * weight
        return 0.0, 0.0

    def keep_spacing(dx, dz, away_w, toward_w):
        if has_pig:
            if nd < 1.45:
                sx, sz = away_from_mate(away_w)
                dx, dz = _unit(dx + sx, dz + sz)
            elif nd > 3.6:
                sx, sz = toward_mate(toward_w)
                dx, dz = _unit(dx + sx, dz + sz)
        return dx, dz

    # --- Panic: sprint away from the player, flock together but keep spacing.
    if panic_on or panic > 0.25:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0 and has_pig:
            dx, dz = _unit(-ndx, -ndz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = wander_x, wander_z
        if has_pig:
            if nd < 1.45:
                sx, sz = away_from_mate(1.6)
                dx, dz = _unit(dx + sx, dz + sz)
            elif nd > 2.4:
                sx, sz = toward_mate(0.55)
                dx, dz = _unit(dx + sx, dz + sz)
        if has_herd and math.hypot(hx, hz) > 2.6:
            mx, mz = _unit(hx, hz)
            dx, dz = _unit(dx + 0.25 * mx, dz + 0.25 * mz)
        if in_water and has_shore:
            sx, sz = _unit(shore_x, shore_z)
            dx, dz = _unit(dx + 0.4 * sx, dz + 0.4 * sz)
        a[0], a[1], a[2] = dx, dz, 1.0
        return a

    # --- Water: never sleep here, only a brief shallow wallow when well fed.
    if in_water:
        if shallow and not deep and water_t < 0.85 and hunger >= 0.45 and fast_phase > 0.30:
            a[3] = 1.0
            return a
        if has_shore:
            dx, dz = _unit(shore_x, shore_z)
        elif has_herd:
            dx, dz = _unit(hx, hz)
        else:
            dx, dz = wander_x, wander_z
        a[0], a[1] = dx, dz
        a[2] = 0.80 if water_t > 0.6 else 0.35
        return a

    # --- Fast-moving close player: run away.
    if threat:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = wander_x, wander_z
        if has_pig and nd < 1.35:
            sx, sz = away_from_mate(1.2)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1], a[2] = dx, dz, 1.0
        return a

    # --- Player too close: casually walk away, do not sleep or roll.
    if player_close > 0.15 or pd < 2.9:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = wander_x, wander_z
        if has_pig and nd < 1.35:
            sx, sz = away_from_mate(1.1)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1] = dx, dz
        return a

    # --- Night: sleep close together but keep personal space.
    if night:
        if has_pig:
            if nd < 1.45:
                dx, dz = away_from_mate(1.0)
                a[0], a[1] = dx, dz
                return a
            if nd > 2.6:
                dx, dz = toward_mate(1.0)
                a[0], a[1] = dx, dz
                return a
        elif has_herd and math.hypot(hx, hz) > 3.0:
            dx, dz = _unit(hx, hz)
            a[0], a[1] = dx, dz
            return a
        a[5] = 1.0
        return a

    # --- Daytime.
    if near_carrot and hunger < 0.80:
        a[4] = 1.0
        return a

    need_food = hunger < 0.72
    if need_food:
        if has_carrot:
            if near_carrot or cdist < 1.2:
                a[4] = 1.0
                return a
            dx, dz = _unit(cdx, cdz)
            dx, dz = keep_spacing(dx, dz, 1.2, 0.45)
            a[0], a[1] = dx, dz
            if hunger < 0.28:
                a[2] = 0.65
            return a
        # No plant in view: grazing tops up to 0.65, then search east (+X).
        if on_grass and hunger < 0.55 and (not has_pig or nd > 1.8):
            a[6] = 1.0
            return a
        dx, dz = _blend(1.0, 0.0, wander_x, wander_z, 0.55)
        dx, dz = keep_spacing(dx, dz, 1.3, 0.65)
        a[0], a[1] = dx, dz
        if hunger < 0.28:
            a[2] = 0.55
        return a

    # Full (hunger >= 0.72): no food drive. Keep together, space out, wallow
    # at shallow water in daytime, otherwise wander naturally.
    if shallow and not deep and water_t < 0.85 and fast_phase > 0.30:
        a[3] = 1.0
        return a
    if has_water and fast_phase > 0.45 and math.hypot(wx, wz) < 14.0:
        dx, dz = _unit(wx, wz)
        if has_pig and nd < 1.45:
            sx, sz = away_from_mate(1.1)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1] = dx, dz
        return a
    if has_pig and (space > 0.42 or nd < 1.45):
        dx, dz = away_from_mate(1.0)
        dx, dz = _blend(dx, dz, wander_x, wander_z, 0.35)
        a[0], a[1] = dx, dz
        return a
    if on_grass and hunger < 0.58 and (not has_pig or nd > 2.0):
        a[6] = 1.0
        return a
    if has_pig and nd > 3.8:
        dx, dz = _unit(ndx, ndz)
    elif has_herd and math.hypot(hx, hz) > 2.8:
        dx, dz = _unit(hx, hz)
        dx, dz = _blend(dx, dz, wander_x, wander_z, 0.30)
    else:
        dx, dz = wander_x, wander_z
        if has_pig and nd > 2.0:
            mx, mz = _unit(ndx, ndz)
            dx, dz = _blend(dx, dz, mx, mz, 0.35)
    if has_pig and nd < 1.9:
        sx, sz = away_from_mate(0.8)
        dx, dz = _unit(dx + sx, dz + sz)
    a[0], a[1] = dx, dz
    return a


def teacher_chicken(o):
    a = np.zeros(8, dtype=np.float32)
    hunger = float(o[1])          # 1 = full, 0 = starving
    night = o[3] > 0.5
    on_grass = o[6] > 0.5
    in_water = o[7] > 0.5
    deep = o[11] > 0.5
    water_t = float(o[48]) * 8.0
    panic = float(o[50])
    panic_on = o[51] > 0.5
    player_close = float(o[52])
    space = float(o[53])
    resting = o[38] > 0.5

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
    pspeed = float(o[31]) * 8.0
    threat = o[32] > 0.5

    # obs 40..42: nearest edible plant vector (dx/24, dz/24, dist/24)
    # obs 43: near-plant flag
    pldx = float(o[40]) * 24.0
    pldz = float(o[41]) * 24.0
    pld = float(o[42]) * 24.0
    has_plant = (abs(pldx) + abs(pldz) > 0.02) and pld < 900.0
    near_plant = o[43] > 0.5

    wander_x, wander_z = _unit(float(o[46]), float(o[47]))

    def away_from_mate(weight):
        if has_mate and nd > 1e-4:
            return (-ndx / nd) * weight, (-ndz / nd) * weight
        return 0.0, 0.0

    def toward_mate(weight):
        if has_mate and nd > 1e-4:
            return (ndx / nd) * weight, (ndz / nd) * weight
        return 0.0, 0.0

    # --- Panic: run away as a tight but spaced flock.
    if panic_on or panic > 0.25:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0 and has_mate:
            dx, dz = _unit(-ndx, -ndz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = wander_x, wander_z
        if has_mate:
            if nd < 1.15:
                sx, sz = away_from_mate(1.6)
                dx, dz = _unit(dx + sx, dz + sz)
            elif nd > 2.1:
                sx, sz = toward_mate(0.65)
                dx, dz = _unit(dx + sx, dz + sz)
        if has_center and math.hypot(cdx, cdz) > 2.4:
            mx, mz = _unit(cdx, cdz)
            dx, dz = _unit(dx + 0.25 * mx, dz + 0.25 * mz)
        if in_water and has_shore:
            sx, sz = _unit(shore_x, shore_z)
            dx, dz = _unit(dx + 0.4 * sx, dz + 0.4 * sz)
        a[0], a[1], a[2] = dx, dz, 1.0
        return a

    # --- Water: chickens leave right away, never rest or peck in it.
    if in_water:
        if has_shore:
            dx, dz = _unit(shore_x, shore_z)
        elif has_center:
            dx, dz = _unit(cdx, cdz)
        else:
            dx, dz = wander_x, wander_z
        a[2] = 0.9 if (deep or water_t > 0.4) else 0.55
        a[0], a[1] = dx, dz
        return a

    # --- Player: sprint only if fast and very close, otherwise casually walk off.
    if threat or (pd < 2.2 and pspeed > 4.5):
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = wander_x, wander_z
        if has_mate and nd < 1.15:
            sx, sz = away_from_mate(1.1)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1], a[2] = dx, dz, 1.0
        return a
    if player_close > 0.15 or pd < 2.8:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = wander_x, wander_z
        if has_mate and nd < 1.15:
            sx, sz = away_from_mate(1.0)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1] = dx, dz
        return a

    # --- Night: settle close together, but not on top of each other.
    if night:
        if has_mate:
            if nd < 1.25:
                dx, dz = away_from_mate(1.0)
                a[0], a[1] = dx, dz
                return a
            if nd > 2.3:
                dx, dz = toward_mate(1.0)
                a[0], a[1] = dx, dz
                return a
        elif has_center and math.hypot(cdx, cdz) > 2.5:
            dx, dz = _unit(cdx, cdz)
            a[0], a[1] = dx, dz
            return a
        a[7] = 1.0
        return a

    # --- Daytime.
    if near_plant and hunger < 0.82:
        a[3] = 1.0
        return a

    need_food = hunger < 0.72
    if need_food:
        if has_plant:
            if near_plant or pld < 1.2:
                a[3] = 1.0
                return a
            dx, dz = _unit(pldx, pldz)
            if has_mate:
                if nd < 1.15:
                    sx, sz = away_from_mate(1.1)
                    dx, dz = _unit(dx + sx, dz + sz)
                elif nd > 3.6:
                    sx, sz = toward_mate(0.45)
                    dx, dz = _unit(dx + sx, dz + sz)
            a[0], a[1] = dx, dz
            if hunger < 0.28:
                a[2] = 0.55
            return a
        # No plant visible: peck grass up to 0.65, otherwise seek east (+X).
        if on_grass and hunger < 0.55 and (not has_mate or nd > 1.5):
            a[3] = 1.0
            return a
        dx, dz = _blend(1.0, 0.0, wander_x, wander_z, 0.55)
        if has_mate:
            if nd < 1.15:
                sx, sz = away_from_mate(1.1)
                dx, dz = _unit(dx + sx, dz + sz)
            elif nd > 3.6:
                sx, sz = toward_mate(0.65)
                dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1] = dx, dz
        if hunger < 0.28:
            a[2] = 0.45
        return a

    # Full: no food drive - hang out with flock, keep space, wander.
    if has_mate and (space > 0.45 or nd < 1.2):
        dx, dz = away_from_mate(1.0)
        dx, dz = _blend(dx, dz, wander_x, wander_z, 0.35)
        a[0], a[1] = dx, dz
        return a
    if on_grass and hunger < 0.58 and (not has_mate or nd > 1.8):
        a[3] = 1.0
        return a
    if has_mate and nd > 3.4:
        dx, dz = _unit(ndx, ndz)
    elif has_center and math.hypot(cdx, cdz) > 2.5:
        dx, dz = _unit(cdx, cdz)
        dx, dz = _blend(dx, dz, wander_x, wander_z, 0.30)
    else:
        dx, dz = wander_x, wander_z
        if has_mate and nd > 1.8:
            mx, mz = _unit(ndx, ndz)
            dx, dz = _blend(dx, dz, mx, mz, 0.35)
    if has_mate and nd < 1.6:
        sx, sz = away_from_mate(0.8)
        dx, dz = _unit(dx + sx, dz + sz)
    a[0], a[1] = dx, dz
    if has_mate and nd > 6.0:
        a[2] = 0.2
    return a


def teacher_sheep(o):
    """Sheep: like pigs they flock and eat carrots/grass, but they NEVER roll
    or wallow in water (pig-only behaviour) and leave water immediately."""
    a = np.zeros(8, dtype=np.float32)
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
    space = float(o[53])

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
    pspeed = float(o[38]) * 8.0
    threat = o[39] > 0.5

    shore_x = float(o[56]) * 24.0
    shore_z = float(o[57]) * 24.0
    has_shore = abs(shore_x) + abs(shore_z) > 0.02

    wander_x, wander_z = _unit(float(o[46]), float(o[47]))

    def away_from_mate(weight):
        if has_sheep and nd > 1e-4:
            return (-ndx / nd) * weight, (-ndz / nd) * weight
        return 0.0, 0.0

    def toward_mate(weight):
        if has_sheep and nd > 1e-4:
            return (ndx / nd) * weight, (ndz / nd) * weight
        return 0.0, 0.0

    def keep_spacing(dx, dz, away_w, toward_w):
        if has_sheep:
            if nd < 1.5:
                sx, sz = away_from_mate(away_w)
                dx, dz = _unit(dx + sx, dz + sz)
            elif nd > 3.8:
                sx, sz = toward_mate(toward_w)
                dx, dz = _unit(dx + sx, dz + sz)
        return dx, dz

    # --- Panic: run away from player with flock spacing.
    if panic_on or panic > 0.25:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0 and has_sheep:
            dx, dz = _unit(-ndx, -ndz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = wander_x, wander_z
        if has_herd and math.hypot(hx, hz) > 2.6:
            mx, mz = _unit(hx, hz)
            dx, dz = _unit(dx + 0.25 * mx, dz + 0.25 * mz)
        if in_water and has_shore:
            sx, sz = _unit(shore_x, shore_z)
            dx, dz = _unit(dx + 0.4 * sx, dz + 0.4 * sz)
        dx, dz = keep_spacing(dx, dz, 1.6, 0.55)
        a[0], a[1], a[2] = dx, dz, 1.0
        return a

    # --- Water: sheep leave right away, never wallow or roll.
    if in_water:
        if has_shore:
            dx, dz = _unit(shore_x, shore_z)
        elif has_herd:
            dx, dz = _unit(hx, hz)
        else:
            dx, dz = wander_x, wander_z
        a[0], a[1] = dx, dz
        a[2] = 0.85 if (deep or water_t > 0.5) else 0.50
        return a

    # --- Fast-moving close player: run away.
    if threat:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = wander_x, wander_z
        if has_sheep and nd < 1.4:
            sx, sz = away_from_mate(1.2)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1], a[2] = dx, dz, 1.0
        return a

    # --- Player too close: casually walk away.
    if player_close > 0.15 or pd < 2.9:
        dx, dz = _unit(-pdx, -pdz)
        if dx == 0.0 and dz == 0.0:
            dx, dz = wander_x, wander_z
        if has_sheep and nd < 1.4:
            sx, sz = away_from_mate(1.1)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1] = dx, dz
        return a

    # --- Night: sleep close together with personal space.
    if night:
        if has_sheep:
            if nd < 1.5:
                dx, dz = away_from_mate(1.0)
                a[0], a[1] = dx, dz
                return a
            if nd > 2.7:
                dx, dz = toward_mate(1.0)
                a[0], a[1] = dx, dz
                return a
        elif has_herd and math.hypot(hx, hz) > 3.0:
            dx, dz = _unit(hx, hz)
            a[0], a[1] = dx, dz
            return a
        a[5] = 1.0
        return a

    # --- Daytime.
    if near_carrot and hunger < 0.80:
        a[4] = 1.0
        return a

    need_food = hunger < 0.72
    if need_food:
        if has_carrot:
            if near_carrot or cdist < 1.2:
                a[4] = 1.0
                return a
            dx, dz = _unit(cdx, cdz)
            dx, dz = keep_spacing(dx, dz, 1.25, 0.45)
            a[0], a[1] = dx, dz
            if hunger < 0.28:
                a[2] = 0.6
            return a
        if on_grass and hunger < 0.55 and (not has_sheep or nd > 1.9):
            a[6] = 1.0
            return a
        dx, dz = _blend(1.0, 0.0, wander_x, wander_z, 0.55)
        dx, dz = keep_spacing(dx, dz, 1.3, 0.65)
        a[0], a[1] = dx, dz
        if hunger < 0.28:
            a[2] = 0.5
        return a

    # Full: hang out with the flock, keep space, wander gently, graze a little.
    if has_sheep and (space > 0.42 or nd < 1.5):
        dx, dz = away_from_mate(1.0)
        dx, dz = _blend(dx, dz, wander_x, wander_z, 0.35)
        a[0], a[1] = dx, dz
        return a
    if on_grass and hunger < 0.58 and (not has_sheep or nd > 2.0):
        a[6] = 1.0
        return a
    if has_sheep and nd > 3.8:
        dx, dz = _unit(ndx, ndz)
    elif has_herd and math.hypot(hx, hz) > 2.8:
        dx, dz = _unit(hx, hz)
        dx, dz = _blend(dx, dz, wander_x, wander_z, 0.30)
    else:
        dx, dz = wander_x, wander_z
        if has_sheep and nd > 2.0:
            mx, mz = _unit(ndx, ndz)
            dx, dz = _blend(dx, dz, mx, mz, 0.35)
    if has_sheep and nd < 1.9:
        sx, sz = away_from_mate(0.8)
        dx, dz = _unit(dx + sx, dz + sz)
    a[0], a[1] = dx, dz
    return a
