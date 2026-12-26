# Voxel Game sound credits

All 32 sound assets in this folder were generated with Stability AI's
**Stable Audio 3 Small SFX** model (post-trained weights) and then trimmed,
faded, loop-seam-crossfaded and level-matched for gameplay.

- Model family: Stable Audio 3 (Small SFX) — https://huggingface.co/stabilityai/stable-audio-3-small-sfx
- Weights used: `stabilityai/stable-audio-3-optimized` (`onnx/sa3-sm-sfx/dit.onnx`)
- Reference code: https://github.com/Stability-AI/stable-audio-3
- Generation: Google Colab, NVIDIA A100, 8-step pingpong sampler, 44.1 kHz
- Prompt adherence ranking: LAION CLAP (`laion/larger_clap_general`, not shipped)

**Attribution notice (Stability AI Community License):**
This Stability AI Model is licensed under the Stability AI Community License,
Copyright © Stability AI Ltd. All Rights Reserved. Powered by Stability AI.
See `STABILITY_AI_COMMUNITY_LICENSE.md` in this folder for the full license.

The Stability AI Community License permits commercial use free of charge for
individuals and organizations with less than US $1,000,000 in annual revenue,
subject to its terms (including registering commercial use with Stability AI
at https://stability.ai/community-license). Organizations at or above that
threshold need an Enterprise license from Stability AI.

## Slot map

| Slot | File | Kind | Sound |
|---:|---|---|---|
| 0 | `step_grass.wav` | effect | footstep on grass/dirt |
| 1 | `step_stone.wav` | effect | footstep on stone |
| 2 | `step_wood.wav` | effect | footstep on wood |
| 3 | `step_sand.wav` | effect | footstep on sand/gravel |
| 4 | `mine_dirt.wav` | effect | shovel/pick hit into dirt (also sand, pitched) |
| 5 | `mine_stone.wav` | effect | pickaxe hit on stone |
| 6 | `mine_wood.wav` | effect | axe chop into wood |
| 7 | `break_dirt.wav` | effect | dirt block crumbling |
| 8 | `break_stone.wav` | effect | stone block crumbling |
| 9 | `break_wood.wav` | effect | wood block splitting |
| 10 | `break_sand.wav` | effect | sand/gravel pouring apart |
| 11 | `place_block.wav` | effect | placing a solid block |
| 12 | `door_open.wav` | effect | wooden door creak open (also gate, pitched) |
| 13 | `door_close.wav` | effect | wooden door closing (also gate/chest, pitched) |
| 14 | `chest_open.wav` | effect | chest lid opening |
| 15 | `chicken_cluck.wav` | effect | chicken cluck (also peck, pitched) |
| 16 | `chicken_hurt.wav` | effect | chicken hurt squawk |
| 17 | `chicken_death.wav` | effect | chicken death squawk |
| 18 | `chicken_flap.wav` | effect | wing flap |
| 19 | `pig_oink.wav` | effect | pig oink/grunt (pitched for variation) |
| 20 | `pig_hurt.wav` | effect | pig hurt squeal |
| 21 | `pig_death.wav` | effect | pig death squeal |
| 22 | `water_splash.wav` | effect | water splash |
| 23 | `water_swim.wav` | effect | swimming stroke |
| 24 | `player_bone_crack.wav` | effect | dropped-in and death bone cracks (coded with pinecone_make_sound) |
| 25 | `water_flow.wav` | ambience | flowing stream loop |
| 26 | `rain_loop.wav` | ambience | rain loop |
| 27 | `wind_breeze.wav` | ambience | gentle wind/breeze loop |
| 28 | `wind_gust.wav` | ambience | gusty wind loop |
| 29 | `wind_howl.wav` | ambience | howling wind loop |
| 30 | `night_crickets.wav` | ambience | night crickets loop |
| 31 | `day_birds.wav` | ambience | daytime birds loop |
