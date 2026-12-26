-- Weather system: rare rain events (6% chance per day/night cycle), overcast clouds,
-- rain darkening, and multiplayer host-authoritative sync via net slot 1.
weather_always_rain = false
weather_rain_chance = 0.06
weather_raining = false
weather_rain = 0
weather_rain_delay = -1
weather_rain_dur = 0
weather_last_tod = -1
weather_cloud_cover = 0.4
weather_sync_t = 0
weather_eclipse_t = 0
weather_sound_on = false
weather_emitter_init = false
weather_mp_synced = false
weather_was_host = false
weather_net_t = 0
weather_last_packed = -1
weather_skybox_mode = nil

function weather_roll_cycle()
    if random.range(0, 1) < weather_rain_chance then
        weather_rain_delay = random.range(45, 360)
        weather_rain_dur = random.range(60, 110)
    else
        weather_rain_delay = -1
        weather_rain_dur = 0
    end
end

function weather_stop()
    weather_raining = false
    weather_rain = 0
    weather_rain_delay = -1
    weather_rain_dur = 0
    weather_last_tod = -1
    weather_eclipse_t = 0
    weather_sound_on = false
    weather_emitter_init = false
    weather_mp_synced = false
    weather_last_packed = -1
    weather_skybox_mode = nil
    stop_sound(26)
    particle.clear(14)
    particle.clear(15)
    weather.rain(0)
    weather.wind(0, 0)
    sky.eclipse(0.01, 0)
end

function weather_init()
    weather_always_rain = false
    weather_rain_chance = 0.06
    weather_stop()
    weather_sync_t = 0
    weather_net_t = 0
    weather_last_tod = var.get("tod")
    weather_was_host = mp_world_host()
    if weather_always_rain then
        weather_raining = true
        weather_rain = 1
        weather_rain_dur = 999
    elseif weather_was_host then
        -- Never rain on day 1; first roll happens when tod wraps to day 2
        if mp.in_game then
            weather_last_packed = 0
            net.set(1, 0)
        end
    end
    weather_apply(weather_rain)
end

function weather_apply(r)
    weather.rain(r)
    weather.wind(0.2 * r, 0)

    if r > 0.05 then
        if not weather_emitter_init then
            weather_emitter_init = true
            particle.box(15, 7, 2, 7)
            particle.life(15, 0.7)
            particle.size(15, 0.10, 0)
            particle.velocity(15, 0, -20, 0, 0.8)
            particle.color(15, 0.74, 0.88, 1.0, 0.9)
            particle.texture(15, -1)

            particle.box(14, 16, 3, 16)
            particle.life(14, 0.9)
            particle.size(14, 0.11, 0)
            particle.velocity(14, 0, -20, 0, 1.2)
            particle.color(14, 0.68, 0.84, 1.0, 0.8)
            particle.texture(14, -1)
        end
        particle.rate(15, 256 * r)
        particle.rate(14, 256 * r)
        if not weather_sound_on then
            weather_sound_on = true
            play_sound(26, 0.26 * r, 0, true)
        else
            set_sound_volume(26, 0.26 * r)
        end
    else
        particle.rate(15, 0)
        particle.rate(14, 0)
        if weather_sound_on then
            weather_sound_on = false
            stop_sound(26)
        end
    end

    local cov = weather_cloud_cover + (1.0 - weather_cloud_cover) * r
    if cov > 1.0 then cov = 1.0 end
    local op = 0.95 + 0.05 * r
    sky.cloud_layer(0, 210, 160, cov, op)

    local cg = 1.0 - 0.42 * r
    local cb = 1.0 - 0.38 * r
    sky.cloud_color(0, cg, cg, cb)

    if r > 0.05 then
        sky.cloud_show(1, 1)
        sky.cloud_layer(1, 245, 220, 1.0, r)
        sky.cloud_color(1, 0.54, 0.54, 0.58)
        sky.cloud_lod(0, 3)
        sky.cloud_lod(1, 3)
        sky.cloud_dome(0, 900, 90)
        sky.cloud_dome(1, 900, 100)
    else
        sky.cloud_show(1, 0)
        sky.cloud_lod(0, 2)
        sky.cloud_dome(0, 400, 30)
    end

    light.sun_strength(0.85 - 0.21 * r)
    light.ambient(0.75 - 0.05 * r, 0.12, 0.08 - 0.02 * r)
    light.palette(0, 0.52 - 0.18 * r, 0.72 - 0.27 * r, 0.95 - 0.35 * r)
    if r > 0.05 then
        -- One short eclipse at a time while rain lasts. The sky holds only 8
        -- active events; retriggering it every tick or for an hour overflowed
        -- the list and stopped the game with "sky event capacity exhausted".
        if weather_eclipse_t <= 0 then
            weather_eclipse_t = 4.0
            sky.eclipse(4.0, 0.25 * r)
        end
    elseif weather_eclipse_t > 0 then
        weather_eclipse_t = 0
        sky.eclipse(0.01, 0)
    end
end

function weather_update(dt)
    local tod = var.get("tod")
    local is_host = mp_world_host()

    if is_host then
        -- Handle host migration cleanly in multiplayer
        if mp.in_game and not weather_was_host then
            weather_was_host = true
            local wv = net.get(1)
            weather_raining = (wv >= 1000)
            if weather_raining then
                if weather_rain_dur <= 0 then
                    weather_rain_dur = random.range(45, 110)
                end
                weather_rain_delay = -1
            else
                weather_rain_delay = -1
                weather_rain_dur = 0
            end
        end

        if weather_always_rain then
            weather_raining = true
        else
            -- New day/night cycle starts when tod wraps from 24 back to 0
            if weather_last_tod >= 0 and tod < weather_last_tod then
                if not weather_raining then
                    weather_roll_cycle()
                end
            end

            if weather_raining then
                weather_rain_dur = weather_rain_dur - dt
                if weather_rain_dur <= 0 then
                    weather_raining = false
                    weather_rain_dur = 0
                end
            elseif weather_rain_delay >= 0 then
                weather_rain_delay = weather_rain_delay - dt
                if weather_rain_delay <= 0 then
                    weather_rain_delay = -1
                    weather_raining = true
                    if weather_rain_dur <= 0 then
                        weather_rain_dur = random.range(60, 150)
                    end
                end
            end
        end
    else
        weather_was_host = false
        local wv = net.get(1)
        weather_raining = (wv >= 1000)
        if not weather_mp_synced then
            weather_mp_synced = true
            if wv > 0 then
                weather_rain = (wv % 1000) / 100
                if weather_rain > 1 then weather_rain = 1 end
            end
        end
    end

    weather_last_tod = tod

    local target = weather_raining and 1 or 0
    local changed = false
    if weather_rain < target then
        weather_rain = weather_rain + dt * 0.35
        if weather_rain > target then weather_rain = target end
        changed = true
    elseif weather_rain > target then
        weather_rain = weather_rain - dt * 0.35
        if weather_rain < target then weather_rain = target end
        changed = true
    end

    if mp.in_game and is_host then
        local packed = (weather_raining and 1000 or 0) + math.floor(weather_rain * 100 + 0.5)
        weather_net_t = weather_net_t + dt
        local state_flipped = (weather_last_packed < 0) or ((packed >= 1000) ~= (weather_last_packed >= 1000))
        if packed ~= weather_last_packed and (state_flipped or weather_net_t >= 0.25) then
            weather_net_t = 0
            weather_last_packed = packed
            net.set(1, packed)
        end
    end

    if weather_rain > 0.05 then
        local px = player.get(0)
        local py = player.get(1)
        local pz = player.get(2)
        particle.place(15, px, py + 9, pz)
        particle.place(14, px, py + 13, pz)
    end

    weather_sync_t = weather_sync_t + dt
    if weather_eclipse_t > 0 then
        weather_eclipse_t = weather_eclipse_t - dt
        if weather_eclipse_t < 0 then weather_eclipse_t = 0 end
    end
    if changed or weather_sync_t >= 0.25 then
        weather_sync_t = 0
        weather_apply(weather_rain)
    end
end
