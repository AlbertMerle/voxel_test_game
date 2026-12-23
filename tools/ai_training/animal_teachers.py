"""Hand-designed teacher policies for pig and chicken behaviour cloning.

Each teacher reads the exact 59-value observation vector produced by the game
(scripts/pigs.lua, scripts/chickens.lua) and the training meadows
(scripts/training/train_pig_ai.lua / train_chicken_ai.lua), and returns the
8 continuous action channels the .pcnn model is trained to output.

Observation additions (48..58, shared by both species):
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


def teacher_pig(o):
    a = np.zeros(8, dtype=np.float32)
    hunger = float(o[1])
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

    # nearest wild carrot among the four reported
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

    # --- Water: never sleep here, only a brief shallow wallow, then get out.
    if in_water:
        if shallow and not deep and water_t < 0.85 and hunger <= 0.50 and fast_phase > 0.30:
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
    if near_carrot:
        a[4] = 1.0
        return a

    need_food = hunger > 0.35
    if need_food and has_carrot:
        if near_carrot or cdist < 1.2:
            a[4] = 1.0
            return a
        dx, dz = _unit(cdx, cdz)
        if has_pig:
            if nd < 1.45:
                sx, sz = away_from_mate(1.2)
                dx, dz = _unit(dx + sx, dz + sz)
            elif nd > 5.0 and nd < 900.0:
                sx, sz = toward_mate(0.35)
                dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1] = dx, dz
        if hunger > 0.78:
            a[2] = 0.6
        return a

    # Short trips to shallow water only when the wander clock invites it.
    if has_water and hunger <= 0.55 and fast_phase > 0.35 and math.hypot(wx, wz) < 18.0:
        dx, dz = _unit(wx, wz)
        if has_pig and nd < 1.45:
            sx, sz = away_from_mate(1.1)
            dx, dz = _unit(dx + sx, dz + sz)
        a[0], a[1] = dx, dz
        if hunger > 0.48:
            a[2] = 0.25
        return a

    # Give a flock mate space before grazing or wandering.
    if has_pig and (space > 0.42 or nd < 1.45):
        dx, dz = away_from_mate(1.0)
        dx, dz = _unit(dx + wander_x * 0.25, dz + wander_z * 0.25)
        a[0], a[1] = dx, dz
        return a

    if on_grass and hunger > 0.35 and (not has_pig or nd > 2.0):
        a[6] = 1.0
        return a

    if has_pig and nd > 4.2:
        dx, dz = _unit(ndx, ndz)
    elif has_herd and math.hypot(hx, hz) > 2.8:
        dx, dz = _unit(hx, hz)
        dx, dz = _blend(dx, dz, wander_x, wander_z, 0.25)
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
    hunger = float(o[1])
    night = o[3] > 0.5
    on_grass = o[6] > 0.5
    in_water = o[7] > 0.5
    deep = o[11] > 0.5
    water_t = float(o[48]) * 8.0
    panic = float(o[50])
    panic_on = o[51] > 0.5
    player_close = float(o[52])
    space = float(o[53])
    pecking = o[36] > 0.5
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
    if has_mate and (space > 0.45 or nd < 1.2):
        dx, dz = away_from_mate(1.0)
        dx, dz = _unit(dx + wander_x * 0.25, dz + wander_z * 0.25)
        a[0], a[1] = dx, dz
        return a

    # Peck grass when hungry (hysteresis via observed pecking flag).
    if on_grass and ((pecking and hunger > 0.12 and (not has_mate or nd > 1.25)) or
                     (hunger > 0.30 and (not has_mate or nd > 1.5))):
        a[3] = 1.0
        return a

    if has_mate and nd > 3.8:
        dx, dz = _unit(ndx, ndz)
    elif has_center and math.hypot(cdx, cdz) > 2.5:
        dx, dz = _unit(cdx, cdz)
        dx, dz = _blend(dx, dz, wander_x, wander_z, 0.25)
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
