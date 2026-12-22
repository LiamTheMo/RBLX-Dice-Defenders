-- Schema-2 die profiles: every profile validates (schema, mesh/texture keys, caps on Full/Low/Reduced), layer ids match the
-- die's study.json (extra ids listed per die), clip keys and clip_track names exist in the generated ClipData.
-- Not covered (needs Studio): how the beats look.
local Effects = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers.Effects
local Logic = require(Effects.Dice.DiceVfxLogic)
local FxMeshes = require(Effects.FxMeshes)

-- die -> { study layer ids (study.json), extra ids, dropped = { id = reason } (W-163, cap pressure only) }
local STUDY = {
	XR04 = { -- old R04 study ids: now only the source of the R09 / R16 temp copies (R04 has its own profile, tests/luau/dicevfx_w1_rares.spec.luau)
		ids = "idle_glow idle_motes fire_core fire_sparks fire_glow fl_core fl_trail fl_sparks fl_glow hit_flash hit_core hit_sparks hit_ring spread_sparks spread_core st_embers mg_ring mg_stars mg_flash mg_motes sm_sparks sm_ring sm_glow", -- spread_nudge omitted: screen layers are refused for Rare
		extra = "idle_head1 idle_head3 fire_head3 spread_head1 spread_head3 fire_heads idle_spike idle_spike3 fire_arrow3 spread_core3 st_glow idle_arrow fire_arrow spread_arrow spread_glow hit_flash_heavy hit_core_heavy hit_sparks_heavy hit_ring_heavy hit_flash_boss hit_core_boss hit_sparks_boss hit_ring_boss",
		dropped = {
			fl_streak = "flight streak removed: Rare emitter cap",
			fl_arrow = "flight fix 5: one lance head replaces the mesh arrow, flank shafts and flank heads",
			fl_arrow3 = "flight fix 5: flank shaft removed (thin forward spikes)",
			fl_head1 = "flight fix 5: flank shard heads removed (shards ahead of the head)",
			fl_head3 = "flight fix 5: flank shard heads removed (shards ahead of the head)",
			spread_flash = "end cross flash removed: spread must fan three lanes (fix7)",
		},
	},
	L07 = { -- emitter-first (W-155): study lights, Highlights, the rewind ghost and merged layers have no schema-2 layer
		ids = "idle_hand idle_ticks idle_motes idle_hourglass fire_core fire_ring fire_sparks fire_flash flight_core flight_glow flight_sparks hit_flash hit_core hit_ring hit_sparks hit_shock hit_flare hit_shatter rift_expand rift_disc rift_dial rift_sparks rift_godrays rift_tint cycle_arc cycle_hand cycle_dashes cycle_tele_sparks cycle_dial_glow rw_ghost rw_trail rw_ring rw_flash rw_sparks st_ring st_dots st_badge rwd_pulse scorch merge_dust merge_motes merge_flare merge_ring merge_godray_pillar merge_hand sum_rings sum_flash sum_sparks sum_shock",
		extra = "hit_smoke_heavy hit_smoke_boss idle_face idle_glow fire_glow flight_streak hit_flash_heavy hit_core_heavy hit_sparks_heavy hit_shock_heavy hit_nudge_heavy hit_flash_boss hit_sparks_boss hit_shock_boss hit_nudge_boss st_glow st_ring_loop st_dots_loop st_badge_loop st_ring_end st_badge_end st_glow_end st_dots_end sum_glow scorch_ring rw_ghost2 rw_ghost3 cycle_rim sb_ring sb_glow sb_dots sb_ring_loop sb_dots_loop rift_flash",
		dropped = {
			rift_tint = "screen tint swapped for rift_flash (sheet FLASH at the trigger, 6-layer cap)",
			rw_sparks = "rewind sparks dropped: 6-emitter cap on the rewind beat",
			rwd_pulse = "rewind pulse dropped: 6-emitter cap",
			flight_trail = "engine Trail was an untextured hard wedge; flight_streak is the soft trail (fix6)",
		},
	},
	XL07 = { -- emitter-first (W-155/W-186): zero meshes; lights/badge/pillars/nudge/dust dropped for the 6-layer Legendary cap
		ids = "idle_light idle_glint idle_crack fire_light fire_crack fire_specks fire_flash fire5_light fire5_crack fire5_specks fire5_flash flight_core flight_trail flight_sparks flight_halo flight_glow hit_flash hit_slash hit_sparks hit_smoke hit_glow hit_light hit_ring hit_nudge ab_flash ab_crack ab_chunk ab_sparks ab_ring ab_glow ab_fissure ab_light ab_tint ab_nudge pip_core pip_glow pip_pulse pip_reset crack_decal merge_dust merge_sparks merge_flare merge_flash merge_ring merge_core merge_godrays merge_pillar merge_light merge_tint sum_shards sum_flash sum_ring sum_sparks sum_pillar",
		extra = "idle_glow fire_glow fire5_glow flight_trail2 hit_slash2 hit_ring_normal hit_flash_heavy hit_glow_heavy hit_slash_heavy hit_slash2_heavy hit_sparks_heavy hit_smoke_heavy hit_light_heavy hit_flash_boss hit_glow_boss hit_slash_boss hit_slash2_boss hit_sparks_boss hit_smoke_boss hit_light_boss hit_ring_boss ab_flash_boss ab_glow_boss ab_crack_boss ab_crack2_boss ab_sparks_boss ab_ring_boss ab_fissure_boss ab_tint_boss pip_core_loop pip_glow_loop pip_glow_end sum_glow ab_chunk_boss",
		dropped = {
			ab_sparks = "traded for the ab_chunk text label (6-layer cap)",
			ab_sparks_boss = "traded for the ab_chunk_boss text label (6-layer cap)",
			hit_nudge = "screen nudge dropped: heavy/boss hit beats are at the 6-layer Legendary cap",
			ab_chunk = "chunk badge: static text only (R15); LegendaryFx keeps the HP-bar drain",
			ab_light = "ability light dropped: 6-layer cap (flash/glow carry it)",
			ab_nudge = "folded into ab_tint (one screen layer carries tint + nudge)",
			pip_pulse = "status_full has no schema-2 slot (status = start/loop/stop)",
			crack_decal = "enemy-base leftover decal has no slot; ab_fissure is the ground crack",
			merge_dust = "merge dust dropped: 6-layer cap (tint kept, W-087)",
			merge_pillar = "pillar was a mesh; god-ray Streaks replace it",
			merge_light = "merge light dropped: 6-layer cap",
			sum_pillar = "pillar was a mesh; sum_glow replaces it",
		},
	},
	C15 = { -- emitter-first (W-155): the coin and mini-dice meshes became emitters; hit variants carry _heavy / _boss
		ids = "idle_glow fire_glow_gather fire_core_flick fire_sparks_flick flight_coin flight_glow flight_trail hit_burst hit_rays hit_stars hit_numeral_badge merge_ring merge_stars summon_mini_dice summon_sparks summon_glow",
		extra = "roll_flicker idle_glints hit_glow hit_ring hit_burst_heavy hit_rays_heavy hit_stars_heavy hit_glow_heavy hit_ring_heavy hit_burst_boss hit_rays_boss hit_stars_boss hit_glow_boss hit_ring_boss status_glow summon_mini_dice2 summon_pips4 summon_pips5 settle_face settle_pips settle_glow settle_face_hi settle_pips_hi settle_glow_hi status_numeral",
	},
	C07 = { -- emitter-first (W-155): orb, halo, smear, bloom and chain glows are emitters, the arc is the one Beam; hit variants carry _heavy / _boss
		ids = "idle_glow fire_gather fire_muzzle flight_core flight_glow flight_smear hit_core hit_glow hit_sparks proc_arc proc_extra_core proc_extra_glow merge_ring merge_sparks summon_core summon_smoke_dust summon_sparks",
		extra = "hit_core_heavy hit_glow_heavy hit_sparks_heavy hit_core_boss hit_glow_boss hit_sparks_boss fs_gather fs_flash fs_motes idle_arcs c07_fl_ribbon jump_arc jump_flash jump_sparks static_bolt static_glint flash_core flash_streaks thunder_bolt thunder_flash storm_arc storm_bolt storm_sparks",
	},
	C14 = { -- emitter-first (W-155/W-176): the slab mesh became stone HardGlow bars and the AnvilMark silhouette; every study id is present
		ids = "idle_glow fire_slab fire_rise fire_smoke_dust flight_slab flight_trail flight_glow hit_flash hit_sparks hit_smoke_dust status_badge merge_ring merge_stars summon_slab summon_smoke_dust summon_sparks",
		extra = "idle_embers flight_slab_glow status_glow status_mark hit_flash_heavy hit_sparks_heavy hit_smoke_dust_heavy hit_flash_boss hit_sparks_boss hit_smoke_dust_boss fs_slab_tint fs_halo fs_embers",
	},
	XC11 = { -- emitter-first (W-155): orb = HardGlow, star = SoftGlow + Star4 glint, sparks = Spike, marker = DashRing decal; hit variants carry _heavy / _boss
		ids = "idle_glow fire_glow fire_motes fire_muzzle flight_orb flight_hot flight_streak hit_star hit_sparks hit_decal proc_victim_sparks merge_ring merge_stars summon_glow summon_star summon_sparks",
		extra = "hit_shock hit_shock_heavy hit_shock_boss idle_motes flight_halo hit_star_in hit_embers proc_victim_glow proc_telegraph hit_star_heavy hit_star_in_heavy hit_sparks_heavy hit_embers_heavy hit_decal_heavy hit_star_boss hit_star_in_boss hit_sparks_boss hit_embers_boss hit_decal_boss",
		dropped = {
			hit_star_in = "Common 3-layer cap: the fireball and shockwave carry the flash",
			hit_star_in_heavy = "Common 3-layer cap: the fireball and shockwave carry the flash",
			hit_star_in_boss = "Common 3-layer cap: the fireball and shockwave carry the flash",
			hit_embers = "Common 3-layer cap: the shockwave ring took the slot",
			hit_embers_heavy = "Common 3-layer cap: the shockwave ring took the slot",
			hit_embers_boss = "Common 3-layer cap: the shockwave ring took the slot",
		},
	},
	C06 = { -- Ripple: water ring, current, and droplets; crystalline slow / freeze marks are retained
		ids = "idle_pool idle_current idle_drops fire_core_form fire_shards_in flight_core flight_halo flight_trail hit_flash hit_snowflake hit_shards proc_slow_mark proc_badge status_slow_mark status_shards_orbit merge_ring merge_sparks summon_core summon_flakes",
		extra = "fire_glow proc_glow proc_mist status_glow status_chips hit_halo hit_halo_heavy hit_halo_boss hit_flash_heavy hit_flash_boss hit_snowflake_heavy hit_snowflake_boss hit_shards_heavy hit_shards_boss status_loop_glow status_loop_orbit status_loop_flakes status_thaw_glow status_thaw_shards status_thaw_ring",
	},
	E11 = { -- emitter-first (W-155): scythe slash = Streak, arc = aimed Streak fan, souls = Wisp1, counter ring = RingDash + RingThick decal; study ids are prefixed per beat (they repeat across beats)
		ids = "idle_rim_glow idle_soul_wisps idle_edge_glint idle_ring fire_gather fire_flare flight_trail flight_arc_fan flight_glow flight_wisp_tail hit_flash hit_streak hit_shards hit_glow hit_wisps hit_inner_arc_heavy hit_flash_boss hit_streak_boss hit_shards_boss hit_inner_arc_boss hit_glow_boss chunk_sweep_arc chunk_wash chunk_flash chunk_inner chunk_tear windup_gather windup_pulse windup_ring status_pop status_pop_rays status_segment_pop status_segments_lit status_lit_motes status_ring_mark status_end_ring merge_swirl merge_stars merge_flare merge_motes merge_shock summon_ground_arc summon_ground_sparks summon_flare summon_wisps",
		extra = "chunk_text flight_core chunk_sweep_arc2 status_glow status_end_glow merge_glow hit_wisps_heavy hit_wisps_boss hit_flash_heavy hit_streak_heavy hit_shards_heavy hit_glow_heavy",
		dropped = {
			hit_inner_arc = "heavy / boss only (hit_inner_arc_heavy, hit_inner_arc_boss)",
			fire_arc_flick = "ref-fix: the sheet shows only gather + pale flare on shots 1-3; the long diagonal line was off-sheet",
			windup_arc_raise = "ref-fix: a diagonal line across the frame is not on the wind-up panel (gather + growing teal pulse)",
			light = "light layers dropped: layer cap 5 per beat (idle, hit_boss, chunk, merge)",
			nudge = "screen nudges dropped: layer cap 5 per beat",
			highlight = "chunk Highlight light dropped: layer cap 5 per beat",
			badge = "chunk badge plate does not show in captures (R15); HP ghost GUI carries the number",
			die_scale = "summon die scale is a mesh clip, no emitter equivalent",
		},
	},
	XC10 = { -- emitter-first (W-155/W-176): chain, bolt head, cuff ring and timer are ChainLink / RingDash / ArcCircle emitters; hit variants carry _heavy / _boss
		ids = "idle_glow fire_glow_charge fire_sparks_muzzle flight_head_chain flight_streak flight_shed hit_flash hit_spikes hit_smoke_dust proc_wrap proc_snap proc_badge status_disc status_ring status_timer status_mark merge_ring merge_stars summon_links summon_glint summon_glow",
		extra = "idle_ring fire_glow fire_links flight_halo flight_tip proc_wrap_links proc_wrap_glow proc_snap_glints status_links status_glow status_ticks summon_links2 hit_flash_heavy hit_spikes_heavy hit_smoke_dust_heavy hit_flash_boss hit_spikes_boss hit_smoke_dust_boss status_mark_link status_mark_glints status_mark_glow",
	},
	R05 = { -- emitter-first (W-155/W-180): crystals, dome and snowflake are Spike / Chip / HardGlow emitters; hit variants carry _heavy / _boss
		ids = "idle_glow idle_motes fire_glow fire_flecks fl_core fl_trail hit_core_flash hit_sparks hit_glow hit_flare slow_flecks snow_start snow_loop snow_motes snow_arc snow_end snow_arc_end freeze_tele freeze_shell freeze_crystals freeze_glow mg_ring mg_stars mg_flare mg_motes sm_core sm_spiral sm_flare",
		extra = "idle_orbit fire_crystal hit_fan hit_shards slow_glow snow_arm_b snow_arm_c freeze_ribs freeze_rim mg_glow sm_ring hit_core_flash_heavy hit_sparks_heavy hit_fan_heavy hit_glow_heavy hit_shards_heavy hit_flare_heavy hit_core_flash_boss hit_sparks_boss hit_fan_boss hit_glow_boss hit_shards_boss hit_flare_boss snow_loop_a snow_loop_b snow_loop_c snow_loop_glow snow_loop_motes snow_loop_arc fl_motes brittle_crack rime_crown rime_ice patch_ring patch_mist patch_fog fog_cast fog_wisps fog_mark fog_mist",
		dropped = {
			slow_nudge = "screen layers are refused for Rare",
			freeze_nudge = "screen layers are refused for Rare",
		},
	},
	XR01 = { -- old R01 study ids: source of the R11 temp copy only (R01 has its own profile, tests/luau/dicevfx_w1_rares.spec.luau); emitter-first (W-155/W-193): the hexagon is the FxTex_HexMark texture (core + flat ring), glows SoftGlow, ticks HardGlow dots; hit variants carry _heavy / _boss
		ids = "idle_glow idle_motes fire_core fire_sparks fire_glow fl_core fl_trail fl_glow fl_sparks hit_flash hit_core hit_ring hit_ticks mk_telegraph mk_pop mk_pop_flash st_start_marks st_start_ring st_loop_marks st_loop_ring st_marks_dissolve st_ring_fade mg_ring mg_stars mg_flash mg_motes sm_core sm_ring sm_glow",
		extra = "idle_hex st_start_glow st_loop_glow hit_flash_heavy hit_core_heavy hit_ring_heavy hit_ticks_heavy hit_flash_boss hit_core_boss hit_ring_boss hit_ticks_boss hx1_mark1 hx1_ring hx1_glow hx2_mark1 hx2_mark2 hx2_ring hx2_glow hx3_mark1 hx3_mark2 hx3_mark3 hx3_ring hx3_glow hx1_mark1_boss hx1_ring_boss hx1_glow_boss hx2_mark1_boss hx2_mark2_boss hx2_ring_boss hx2_glow_boss hx3_mark1_boss hx3_mark2_boss hx3_mark3_boss hx3_ring_boss hx3_glow_boss",
		dropped = { mk_nudge = "screen layers are refused for Rare" },
	},
	XR02 = { -- emitter-first (W-155/W-193): orb, star, sparks and flecks are emitters; chain beams are colour + width only; hit variants carry _heavy / _boss
		ids = "idle_glow idle_motes fire_core fire_inflow fire_glow fl_core fl_trail fl_glow fl_shed hit_flash hit_core hit_sparks hit_ring chain_forks chain_beam chain_halo marks mg_ring mg_stars mg_flash mg_motes sm_ring sm_cracks sm_glow",
		extra = "status_slash2 chain_halo2 chain_halo3 idle_orbit idle_core fl_trail2 hit_burst hit_ghost chain_beam_core status_slash status_glow mg_glow hit_flash_heavy hit_burst_heavy hit_core_heavy hit_ghost_heavy hit_sparks_heavy hit_ring_heavy hit_flash_boss hit_burst_boss hit_core_boss hit_ghost_boss hit_sparks_boss hit_ring_boss",
		dropped = { chain_nudge = "screen layers are refused for Rare" },
	},
	R06 = { -- emitter-first (W-155/W-180): orb, bubbles, droplets, splat and smoke are emitters; hit variants carry _heavy / _boss
		ids = "idle_glow idle_drips fire_core fire_drops fire_glow fire_base fly_core fly_trail fly_drops hit_flash hit_splat hit_cloud hit_mist stk_glow stk_pop stk_drops st_start_bubbles st_start_ring st_loop_drips st_loop_bob st_end_pop spr_swell spr_puff spr_beam spr_head mrg_ring mrg_stars mrg_flash mrg_motes sum_drop sum_splash sum_drops",
		extra = "fly_wing night_wing_left night_wing_right idle_bubbles hit_drops hit_bubbles mrg_glow spr_glow st_start_drips st_loop_glow st_end_drips st_end_glow sum_glow hit_flash_heavy hit_splat_heavy hit_drops_heavy hit_bubbles_heavy hit_cloud_heavy hit_mist_heavy hit_flash_boss hit_splat_boss hit_drops_boss hit_bubbles_boss hit_cloud_boss hit_mist_boss stk1_b1 stk1_glow stk2_b1 stk2_b2 stk2_glow stk3_b1 stk3_b2 stk3_b3 stk3_glow stk4_b1 stk4_b2 stk4_b3 stk4_b4 stk4_glow stk1_b1_boss stk1_glow_boss stk2_b1_boss stk2_b2_boss stk2_glow_boss stk3_b1_boss stk3_b2_boss stk3_b3_boss stk3_glow_boss stk4_b1_boss stk4_b2_boss stk4_b3_boss stk4_b4_boss stk4_glow_boss pop1_pop pop1_glow pop1_drops pop2_pop pop2_glow pop2_drops pop3_pop pop3_glow pop3_drops pop4_pop pop4_glow pop4_drops bloom_ring bloom_petals bloom_bite bloom_drops venom_sig venom_petal numb_lock numb_petals nightbloom_ring nightbloom_petals night_poison night_petals",
		dropped = { spr_nudge = "screen layers are refused for Rare" },
	},
	XR05 = { -- emitter-first (W-155/W-180): orb, strands, rings, mast lance are emitters, link bars are beams; hit variants carry _heavy / _boss
		ids = "idle_glow idle_motes fire_core fire_sparks fire_glow fl_core fl_trail fl_glow fl_sparks hit_flash hit_core hit_sparks hit_ring pre link_beam halo_start halo_loop halo_end mg_ring mg_stars mg_flash mg_motes sm_mast sm_ring sm_glints",
		extra = "idle_halo fl_trail2 fl_trail3 hit_flash_heavy hit_core_heavy hit_sparks_heavy hit_ring_heavy hit_flash_boss hit_core_boss hit_sparks_boss hit_ring_boss link_pulse link_ring link_motes aura_glow aura_motes link_beam_sustain link_flow halo_ring halo_motes halo_ring_loop halo_ring_inner halo_motes_loop halo_ring_end mg_glow sm_glow",
		dropped = { nudge = "screen layers are refused for Rare" },
	},
	E07 = { -- emitter-first (W-155): vortex/orbit are Spiral / RingDash emitters, moons are SoftGlow dots, stopwatch is RingThick + a Spike hand; hit variants carry _heavy / _boss
		ids = "orbit_ring moons rim_glow light gather flare shell core glow speed_lines hit_core ripple_1 ripple_2 enemy_highlight motes light_pulse cam_flare vortex turn ground_ring nudge face highlight hands streaks gravity_collapse stars ground_shockwave die_scale",
		extra = "fire_glow fl_sparks hit_core_boss hit_core_heavy hit_glow hit_glow_boss hit_glow_heavy hit_motes_boss hit_motes_heavy idle_moon2 idle_planet mg_flare mg_motes pull_flash pull_glow ripple_1_boss ripple_1_heavy ripple_2_boss ripple_2_heavy sm_flare sm_motes sm_ring status_end status_end_ring status_glow status_mark fill_ring_a fill_ring_b fill_ring_c fill_moon fill_glow tele_vortex tele_glow tele_motes rim_ring bossrim_glow",
		dropped = {
			light = "point lights are not a schema-2 emitter layer; the SoftGlow rim_glow carries the idle read",
			enemy_highlight = "Highlight on the enemy is not a schema-2 layer and the hit beat is at its 5-layer Epic cap",
			highlight = "Highlight on the boss is not a schema-2 layer; the status glow carries the read",
			light_pulse = "boss point light dropped: hit beat is at its 5-layer Epic cap",
			cam_flare = "camera flare dropped: 5-layer Epic cap (hit_core flash covers it)",
			nudge = "screen nudge dropped: pull beat is at its 5-layer Epic cap",
			die_scale = "the die scale pop is the board's, not an effect layer",
		},
	},
	XL02 = { -- emitter-first (W-155/W-186): diamond = Star4, drops = Spike, embers = Ember, rings/puddles/scorch = decals; hit variants carry _heavy / _boss
		ids = "idle_embers idle_diamond idle_halo fire_ring fire_smoke fire_core fire_embers fire_flash flight_core flight_trail flight_glow flight_sparks hit_flash hit_core hit_glow hit_drops hit_ring hit_sparks hit_smoke pip_flash pip_drops pip_halo tele_puddle tele_ring tele_drops tele_shafts spawn_flash spawn_core spawn_ring spawn_sparks spawn_steam spawn_godrays spawn_tint loop_glow end_ready_glint scorch_disc merge_dust merge_sparks merge_flare merge_ring merge_core merge_diamonds merge_godrays sm_puddle sm_core sm_flash sm_sparks sm_ring sm_pillar",
		extra = "hit_ring_normal pip_count flight_trail2 fire_halo hit_core_boss hit_core_heavy hit_embers_boss hit_embers_heavy hit_flash_boss hit_flash_heavy hit_glow_boss hit_glow_heavy hit_ring_boss hit_smoke_boss hit_sparks_boss loop_embers pip_flash_start status_end_embers status_end_glow status_start_embers status_start_glow gap_tag",
		dropped = {
			gap_tag = "invented GAP BAR label removed (not on the sheet)",
			idle_glow = "point light dropped: the SoftGlow halo carries the heat read",
			idle_pips = "badge pips do not show in captures (R15) and the merge counter is not on the event",
			fire_light = "point light dropped: fire_halo SoftGlow carries it (layer cap 6)",
			flight_light = "point light dropped: flight_glow SoftGlow carries it",
			hit_light = "point light dropped: layer cap 6 on heavy / boss",
			hit_nudge = "screen nudge dropped: layer cap 6 on heavy / boss",
			hit_godrays = "boss god-rays dropped: layer cap 6",
			pip_light = "badge pip light dropped (R15)",
			tele_light = "point light dropped: layer cap",
			spawn_pillar = "light pillar beam dropped: layer cap 6, spawn_godrays Streak rays carry it",
			spawn_light = "point light dropped: layer cap 6",
			gap_bar = "gap progress bar is a badge (R15) and a 5 s client timer",
			pips_steady = "badge pips dropped (R15); loop_glow carries the steady read",
			pips_reset = "badge pips dropped (R15)",
			merge_pillar = "light pillar beam dropped: layer cap 6, merge_godrays Streak rays carry it",
			merge_light = "point light dropped: layer cap 6",
			merge_tint = "merge screen tint dropped: layer cap 6 (spawn_tint keeps the ability tint)",
			sm_godrays = "god-ray shafts dropped: layer cap 6, sm_pillar Streak carries it",
		},
	},
	XL04 = { -- emitter-first (W-155/W-195): column bolt = upright Streak, cap / chips = squashed HardGlow, rays = vertical Streak, rings = RingThin / decals, column line = beam; hit variants carry _heavy / _boss
		ids = "idle_light idle_cap idle_groove idle_beamlet idle_dust fire_light fire_groove fire_cap fire_rise fire_flash flight_core flight_trail flight_glow flight_chips flight_motes hit_flash hit_core hit_sparks hit_ring hit_glow hit_spike hit_smoke hit_light hit_nudge hit_badge hit_tint act_flash act_run act_sparks act_ring act_halo act_tag act_tint act_nudge held_run held_light held_groove held_motes held_ring held_arcs deact_run deact_groove deact_light deact_chips deact_tag scorch merge_dust merge_sparks merge_flare merge_ring merge_core merge_pillar merge_light merge_tint sum_column sum_cap sum_ring sum_sparks sum_light",
		extra = "flight_body flight_light hit_flash_heavy hit_spike_boss hit_core_heavy hit_core_boss hit_sparks_heavy hit_sparks_boss hit_ring_heavy hit_rings hit_glow_heavy hit_glow_boss hit_flash_boss scorch_heavy scorch_boss act_peak_glow act_pillar flight_motes_b boost_glow act_pillar_up deact_fall hit_x2 hit_x2_boss held_beam deact_beam hit_spike_n flight_groove",
		dropped = {
			hit_x2 = "x2 text is not on the sheet",
			hit_x2_boss = "x2 text is not on the sheet",
			scorch = "swapped for hit_spike_n (sheet: light spike on every hit, 6-layer cap)",
			act_sparks = "traded for the act_tag text label (6-layer cap)",
			scorch_heavy = "traded for the hit_x2 text label (6-layer cap)",
			scorch_boss = "traded for the hit_x2_boss text label (6-layer cap)",
			hit_smoke = "neutral smoke dropped: heavy / boss glow ramps end neutral grey (layer cap, smoke must stay short)",
			hit_light = "point light dropped: layer cap, the SoftGlow carries it",
			hit_nudge = "screen nudge dropped: layer cap on heavy / boss",
			hit_badge = "x2 BADGE plate does not render (R15); the vertical ray fan marks the Brute / Boss bonus",
			hit_tint = "boss screen tint dropped: layer cap (tint stays on activation and merge)",
			act_tag = "BADGE plate does not render (R15); activation reads from the beam, glow pops, pillars and tint",
			act_nudge = "folded into act_tint (one screen layer carries tint + nudge)",
			held_arcs = "held arcs dropped: 5 held layers incl. beam and ring already carry the read (cap)",
			deact_groove = "folded into deact_light (light fade carries the groove dimming)",
			deact_tag = "BADGE plate does not render (R15)",
			merge_dust = "merge dust dropped: 6-layer cap (tint kept, W-087)",
			merge_light = "merge light dropped: 6-layer cap",
		},
	},
	XL05 = { -- emitter-first (W-155/W-195): tile = flat HardGlow card (squash_keys flip), snake = RingDash, ripple / rings = flat Shockwave emitters, flashes = SoftGlow; hit variants carry _heavy / _boss
		ids = "idle_light idle_glint idle_motes fire_light fire_core fire_sparks fire_flash flight_core flight_ribbon flight_scatter flight_light flight_sparks hit_flash hit_core hit_sparks hit_ring hit_glow hit_smoke hit_flare hit_light hit_nudge hit_rings on_ring on_tiles on_sparks on_glow on_flash on_tag on_tint on_nudge held_glow held_edge held_motes held_snake off_edge off_glow off_sparks left_tiles merge_dust merge_sparks merge_flare merge_ring merge_tiles merge_pillar merge_light merge_tint sum_tiles sum_ring sum_sparks sum_light",
		extra = "flight_scatter_b hit_core_b hit_core_c on_tag2 idle_glow idle_snake fire_glow flight_glow hit_flash_heavy hit_core_heavy hit_sparks_heavy hit_glow_heavy hit_ring_heavy hit_flash_boss hit_core_boss hit_sparks_boss hit_glow_boss hit_rings_b left_tiles_boss on_snake cell_light cell_glow cell_sparks held_light off_light sum_glow merge_tiles_b merge_tiles_c sum_tiles_b sum_tiles_c sum_tiles_d",
		dropped = {
			flight_light = "point light is not a travel layer (toTravel ignores lights); 6-layer cap goes to flight_rim",
			on_sparks = "traded for the second activation tag (6-layer cap)",
			merge_pillar = "pillar dropped: 6-emitter cap, three row layers build the 3x3 mosaic",
			sum_sparks = "summon sparks dropped: 6-layer cap, four fixed corner tile layers",
			sum_light = "summon light dropped: 6-layer cap, four fixed corner tile layers",
			hit_sparks = "normal hit: traded for the three single-colour tile layers (6-layer cap, r13d)",
			left_tiles = "normal hit: tiny ground dot dropped for the cap, hit_ring is a ground decal (r13d)",
			hit_flare = "camera-facing flare dropped: 6-layer cap on heavy / boss, the SoftGlow flash carries it",
			hit_light = "point light dropped: 6-layer cap on heavy / boss",
			hit_nudge = "screen nudge dropped: 6-layer cap on heavy / boss",
			on_tag = "BADGE plate does not render (R15); the activation reads from the ripple, tiles and tint",
			on_nudge = "folded into on_tint (one screen layer carries tint + nudge)",
			merge_dust = "merge dust dropped: 6-layer cap (merge tint kept, W-087)",
			merge_light = "merge point light dropped: 6-layer cap",
		},
	},
	XL06 = { -- emitter-first (W-155/W-195): gem bolt = HardGlow + squashed RingThick, shards = neon squashed HardGlow, halo = RingThin, star = C09_Star5; the ability is one beat per gem colour (count_up_n / count_down_n)
		ids = "idle_light idle_halo idle_star idle_motes fire_light fire_ring fire_sparks fire_flash flight_core flight_trail flight_glow flight_light flight_sparks hit_flash hit_core hit_sparks hit_ring hit_glow hit_shaft heavy_flash heavy_core heavy_sparks heavy_ring heavy_smoke heavy_glow boss_flash boss_core boss_sparks boss_rings boss_smoke boss_glow up_sparks up_core up_flash up_ring up_light up_tag up_screen down_core down_sparks down_ring down_light loop_star loop_sweep loop_motes mark_decal merge_dust merge_sparks merge_flare merge_ring merge_core merge_light merge_screen summon_halo summon_ring summon_sparks summon_light",
		extra = "idle_glow idle_gem_c idle_gem_l idle_gem_r fire_glow flight_ring hit_core_b hit_core_c hit_core_e heavy_core_b boss_core_b boss_core_c boss_ring_b merge_gems_b merge_pillar merge_tint up_spark_1 up_core_1 up_flash_1 up_ring_1 up_glow_1 up_spark_2 up_core_2 up_flash_2 up_ring_2 up_glow_2 up_spark_3 up_core_3 up_flash_3 up_ring_3 up_glow_3 up_spark_4 up_core_4 up_flash_4 up_ring_4 up_glow_4 up_spark_5 up_core_5 up_flash_5 up_ring_5 up_glow_5 up_ring2_5 loop_glow up_screen_3 up_screen_5 down_core_1 down_sparks_1 down_ring_1 down_glow_1 down_core_2 down_sparks_2 down_ring_2 down_glow_2 down_core_3 down_sparks_3 down_ring_3 down_glow_3 down_core_4 down_sparks_4 down_ring_4 down_glow_4 down_core_5 down_sparks_5 down_ring_5 down_glow_5 gf_glow_1 gf_sparks_1 gl_head_1 gl_trail_1 gh_flash_1 gh_shards_1 gh_ring_1 gf_glow_2 gf_sparks_2 gl_head_2 gl_trail_2 gh_flash_2 gh_shards_2 gh_ring_2 gf_glow_3 gf_sparks_3 gl_head_3 gl_trail_3 gh_flash_3 gh_shards_3 gh_ring_3 gf_glow_4 gf_sparks_4 gl_head_4 gl_trail_4 gh_flash_4 gh_shards_4 gh_ring_4 gf_glow_5 gf_sparks_5 gl_head_5 gl_trail_5 gh_flash_5 gh_shards_5 gh_ring_5 up_tag_1 up_tag_2 up_tag_3 up_tag_4 up_tag_5 loop_gem_c loop_gem_l loop_gem_r loop_gem_l2 loop_gem_r2 gf_core_1 gf_ring_1 gf_flash_1 gf_core_2 gf_ring_2 gf_flash_2 gf_core_3 gf_ring_3 gf_flash_3 gf_core_4 gf_ring_4 gf_flash_4 gf_core_5 gf_ring_5 gf_flash_5",
		dropped = {
			hit_sparks = "normal hit: traded for the per-gem shard layers (6-emitter cap, r13d)",
			hit_shaft = "normal hit: traded for the per-gem shard layers (6-emitter cap, r13d)",
			loop_sweep = "set_held: sweep traded for the 4th/5th gem (loop_gem_l2 / loop_gem_r2), 6-layer cap",
			loop_motes = "set_held: motes traded for the 4th/5th gem (loop_gem_l2 / loop_gem_r2), 6-layer cap",
			loop_glow = "set_held: the halo gems now carry the glow; layer traded for loop_gem_l / loop_gem_r (6-layer cap)",
			up_spark_3 = "muzzle sparks traded for the up_tag_3 text label (6-layer cap)",
			up_spark_5 = "muzzle sparks traded for the up_tag_5 text label (6-layer cap)",
			idle_motes = "idle motes dropped: 6-emitter cap, the gem twinkles carry it",
			hit_nudge = "screen nudge not a schema-2 layer here (hits are layer-capped)",
			boss_smoke = "boss smoke dropped: boss carries 2 rings + 3 gem-colour arms at the 6-layer cap, the glow ramp ends grey",
			merge_dust = "merge dust dropped: 6-layer cap (tint kept, W-087)",
			merge_light = "merge point light dropped: 6-layer cap",
			merge_screen = "renamed merge_tint",
			up_sparks = "split per gem colour: up_spark_1 .. up_spark_5",
			up_core = "split per gem colour: up_core_1 .. up_core_5",
			up_flash = "split per gem colour: up_flash_1 .. up_flash_5",
			up_ring = "split per gem colour: up_ring_1 .. up_ring_5",
			up_light = "per-die point light dropped: scene light cap (UNRULED 4); up_glow_n carries it",
			up_tag = "BADGE plate does not render (R15); the five gems and ring read the count",
			up_screen = "split: up_screen_3 and up_screen_5 only (no tint at n = 1, 2, 4)",
			down_core = "split per gem colour: down_core_1 .. down_core_5",
			down_sparks = "split per gem colour: down_sparks_1 .. down_sparks_5",
			down_ring = "split per gem colour: down_ring_1 .. down_ring_5",
			down_light = "per-die point light dropped: scene light cap; down_glow_n carries it",
		},
	},
	XR02a = { -- old R02 study ids: source of the R12 temp copy only (R02 has its own profile); emitter-first (W-155/W-193): the coin is a flat HardGlow oval, the 8-ray burst is a tilted Star4 + Streak rays, rings are RingThin, glints are Star4; hit variants carry _heavy / _boss
		ids = "idle_glow idle_motes fire_coin fire_gather fire_glow fl_coin fl_trail fl_sparks fl_glow hit_flash hit_core hit_rays hit_ring pay_tele pay_coins tail_glints mg_ring mg_stars mg_flash mg_motes sm_coin sm_ring sm_glints",
		extra = "pay_label fire_rim pay_rim sm_rim hit_star hit_glints pay_bonus pay_glints pay_glow status_glow sm_glow hit_flash_heavy hit_star_heavy hit_core_heavy hit_rays_heavy hit_glints_heavy hit_ring_heavy hit_flash_boss hit_star_boss hit_core_boss hit_rays_boss hit_glints_boss hit_ring_boss",
		dropped = {
			pay_nudge = "screen layers are refused for Rare",
			fl_rim = "flight coin sprite carries its own rim (flight fix 5)",
		},
	},
	XE13 = { -- emitter-first (W-155): the coin is a flat HardGlow oval over a darker rim, spikes are VelocityParallel Streaks, the timer is a flat RingThick; ids are this profile's own; hit variants carry _heavy / _boss
		ids = "idle_glow idle_ring idle_glint fire_gather fire_flare fire_stamp flight_coin flight_glow flight_streak_gold flight_streak_mint hit_flash hit_spikes hit_glow hit_smoke hit_chips_heavy hit_chips_boss pay_pop pay_coins pay_glints pay_trail tele_ring tele_glow st_start_ring st_start_fill st_ring st_fill st_end_ring merge_slash merge_rays merge_flare merge_motes merge_ring sm_flare sm_coins sm_ring sm_rays",
		extra = "flight_rim pay_ring tele_motes st_start_glow st_glow st_end_glow hit_flash_heavy hit_spikes_heavy hit_glow_heavy hit_smoke_heavy hit_flash_boss hit_spikes_boss hit_glow_boss hit_smoke_boss cap1_disc1 cap1_rim1 cap1_disc2 cap1_rim2 cap1_disc3 cap1_rim3 cap2_disc1 cap2_rim1 cap2_disc2 cap2_rim2 cap2_disc3 cap2_rim3 cap3_disc1 cap3_rim1 cap3_disc2 cap3_rim2 cap3_disc3 cap3_rim3 pay_mp",
		dropped = {
			idle_light = "point light dropped: the SoftGlow idle_glow carries it",
			boss_light = "boss point light dropped: not a schema-2 layer",
			boss_nudge = "screen nudge dropped (removed W-072)",
			pop_light = "payout light dropped: pay_pop SoftGlow carries it",
			merge_light = "point light dropped: layer cap",
			label = "the +MP badge plate does not render (R15); the HUD MpFlight carries the amount",
			cap_badge = "cap badge discs are a badge (R15)",
			die_scale = "the die scale pop is the board's, not an effect layer",
			coin_trail = "replaced by pay_trail (rising motes; the HUD owns the MP coin flight)",
			telegraph = "is ability[2] (tele_ring / tele_glow / tele_motes)",
			mint_ring_reset = "replaced by st_end_ring",
			mint_ring_in = "replaced by st_start_ring",
			fill_start = "replaced by st_start_fill",
			mint_ring = "replaced by idle_ring / st_ring",
			fill = "replaced by st_fill",
			coin_glint = "replaced by idle_glint",
			rim_glow = "replaced by idle_glow",
			gather = "replaced by fire_gather",
			flare = "replaced by fire_flare / merge_flare / sm_flare",
			stamp_spark = "replaced by fire_stamp",
			coin = "replaced by flight_coin / flight_rim",
			glow = "replaced by flight_glow / hit_glow",
			streak_gold = "replaced by flight_streak_gold",
			streak_mint = "replaced by flight_streak_mint",
			spikes = "replaced by hit_spikes",
			smoke = "replaced by hit_smoke",
			coin_chips = "replaced by hit_chips",
			pop = "replaced by pay_pop",
			coins = "replaced by pay_coins",
			glint = "replaced by pay_glints",
			stamp_slash = "replaced by merge_slash",
			rays = "replaced by merge_rays",
			motes = "replaced by merge_motes",
			ground_shockwave = "replaced by merge_ring",
			coin_pop = "replaced by sm_coins",
			ground_ring = "replaced by sm_ring",
			pop_rays = "replaced by sm_rays",
		},
	},
	XE12 = { -- emitter-first (W-155): the thread is the only beam, rings are flat RingThin / RingDash / Shockwave, the plate is a HexMark decal; ids are re-prefixed per beat (study ids repeat across beats); hit variants carry _heavy / _boss
		ids = "death_dashes death_dust death_motes death_snap fire_flare fire_flare_bloom fire_gather flight_core flight_glow flight_motes flight_tail form_bloom form_core form_glow form_nodes hit_flare_boss hit_flash hit_flash_boss hit_flash_heavy hit_glow hit_glow_boss hit_glow_heavy hit_smoke hit_smoke_boss hit_smoke_heavy hit_spikes hit_spikes_boss hit_spikes_heavy hit_spray_boss hit_spray_heavy idle_hum idle_nodes idle_rim loop_arc loop_glow loop_plate loop_rim loop_stem merge_flare merge_motes merge_shock merge_stars merge_weave_a merge_weave_b pulse_chevrons pulse_halo pulse_head pulse_swell status_arc status_flash status_plate status_rim status_stem stop_glow stop_motes stop_ring summon_flare summon_node1 summon_node2 summon_node3 summon_ring summon_tri",
		extra = "death_dashes_ring idle_node2 idle_node3 form_edge pulse_text",
		dropped = {
			light = "every point light dropped: not a schema-2 layer and the beats sit at the Epic caps",
			camera_flare = "boss camera flare light dropped; hit_flare_boss SoftGlow carries it",
			label = "share label BADGE dropped (R15: badge plates do not render); the server share rides ctx.share",
			die_scale = "the die scale pop is the board's, not an effect layer",
			idle_tri_ring = "ref-fix: idle is three corner nodes (idle_nodes / idle_node2 / idle_node3); the circular dashed ring is not on the sheet",
			fire_streak = "ref-fix: radial starburst on fire is not on the sheet (gather + flare only)",
			tri_lines = "triangle dash beam has no from / to parts on idle / summon; idle_tri_ring / summon_tri RingDash replace it",
			thread_weave = "three RingThin meshes became flat RingThin / RingDash emitters (merge_weave_a / b)",
			flow = "scrolling chevron beam overlay has no beam texture (flat colour + width only); pulse_chevrons Spike carries it",
			plate_fill = "plate fill glow folded into loop_glow / status_flash",
			plate_hex = "HexMark plate is the status_plate / loop_plate decal",
			plate_rim = "status_rim / loop_rim",
			stem = "status_stem / loop_stem",
			ring = "status_arc / loop_arc ArcCircle",
		},
	},
	XE14 = { -- emitter-first (W-155/W-186): the bolt / fork / column are upright FxTex_Bolt sprites, rings are RingDash / Shockwave, no beams; hit variants carry _heavy / _boss
		ids = "idle_glow idle_sparkles idle_orbit idle_orbit_tail fire_halo fire_converge fire_inflow fire_flash flight_bolt flight_trail flight_shed flight_halo hit_flash hit_bolt hit_streaks hit_ring hit_glow hit_dust_heavy hit_column_boss tele_glow tele_ring tele_sparks tele_mote strike_bolt strike_flash strike_ring strike_sparks status_ring_pop status_burst status_speed_ring status_lines status_glow status_end_ring status_end_glow status_scorch merge_dust merge_sparks merge_flare merge_motes merge_ring summon_ring summon_sparks summon_flash",
		extra = "idle_orbit2 idle_orbit3 status_lines2 status_lines3 status_lines4 hit_ring_b_boss fire_arc flight_core strike_fork strike_glow tele_bolt warn_ring warn_glow warn_sparks status_flash status_crackle merge_bolts summon_bolt summon_glow hit_flash_heavy hit_bolt_heavy hit_streaks_heavy hit_ring_heavy hit_glow_heavy hit_flash_boss hit_bolt_boss hit_streaks_boss hit_ring_boss",
		dropped = {
			hit_dust_boss = "ref-fix: boss hit swaps the grey dust for the second ring hit_ring_b_boss (6-emitter cap)",
			status_sparks = "ref-fix: four orbiting speed-line emitters replace the sparks (6-emitter cap on the status loop)",
			strike_fork = "fork dropped (XE14 fix 1): one bolt only, forks read as spider legs",
			merge_bolts = "merge bolts dropped (XE14 fix 1): spiral motes only",
			light = "every point light dropped: not a schema-2 layer and the beats sit at the 5-layer Epic cap",
			nudge = "strike screen nudge dropped: strike beat at its Epic cap",
			outline = "telegraph Highlight outline is not a schema-2 layer; tele_glow carries it",
			fill = "cooldown BADGE fill dropped (R15)",
			drop = "summon die drop is the board's plumbing, not an effect layer",
			bolt_down = "boss beam has no from / to parts; hit_column_boss (Bolt column) replaces it",
		},
	},
	E04 = { -- emitter-first (W-155): flame = Spike tongue, swirl = Spiral, rays = Streak, rings = flat RingDash emitters, embers = Ember; hit variants carry _heavy / _boss; ability = detonate / telegraph / fill
		ids = "rim_flame embers light gather flare swirl glow muzzle core wake ember_tail flash puff smoke ring motes fill_ring swell danger_ring flame star streaks nudge target_highlight tick flame_fade smoke_puff ember_vortex stars shockwave ground_ring die_scale",
		extra = "idle_glow flight_swirl flight_glow hit_embers flash_heavy smoke_heavy puff_heavy hit_embers_heavy ring_heavy flash_boss smoke_boss puff_boss hit_embers_boss ring_boss det_ring det_embers swell_flame status_flame_start status_core status_flame status_glow status_embers merge_flare merge_motes summon_flare summon_embers summon_glow",
		dropped = {
			light = "every point light dropped: not a schema-2 layer, beats sit at the 5-layer Epic cap",
			nudge = "detonation screen nudge dropped: detonate beat at its 5-layer Epic cap",
			target_highlight = "spread Highlight on the enemy is not a schema-2 layer",
			die_scale = "the die scale pop is the board's, not an effect layer",
		},
	},
	XM03 = { -- emitter-first (W-155/W-195): hammer head = squashed `square` slab, padlock = square + RingThin, crown = square band + Spike tines, stamps / rings / decree wave = flat emitters, chains = ChainLink; hit variants carry _heavy / _boss; Duel / Co-op = ability[1-3] / [4-6], decree held / end = ability[7-8], lock = status
		ids = "idle_chips idle_cracks idle_motes idle_light fire_gather fire_flare fire_light flight_head flight_face flight_glow flight_trail hit_spikes hit_core hit_glow hit_chips hit_ring hit_smoke d1_stamp d1_plate_charge d1_chain d1_suck d1_light d2_plate d2_trail d2_chain d2_glow d2_light d3_flash d3_slam d3_ring d3_chains d3_smoke c1_stamp c1_glyph c1_suck c1_light c2_wave c2_edge c2_dim c2_die_light c2_sparks c3_crown c3_rim c3_flare c3_burst c3_tint end_ring lock_slam lock_chains lock_dim lock_padlock lock_chain_ring lock_glint lock_break lock_chains_fall lock_undim dec_rim_loop dec_badge dec_motes dec_end_ring mb_ring mc_pillar mc_tint md_hammer md_impact md_stamp md_cracks summon_stamp summon_chips summon_sparks summon_light",
		extra = "flight_ghost fire_face d2_key c1_tine_l c1_tine_c c1_tine_r c2_wave2 c3_tine_l c3_tine_c c3_tine_r dec_tine_l dec_tine_c dec_tine_r dec_glow lock_dim_loop hit_spikes_heavy hit_spikes_boss hit_core_heavy hit_core_boss hit_glow_heavy hit_glow_boss hit_chips_heavy hit_chips_boss hit_ring_heavy hit_ring_boss hit_smoke_heavy hit_smoke_boss hit_ring2_boss hit_light_boss hit_tint_boss dec_shot_rim dec_shot_glow",
		dropped = {
			flight_light = "point light is not a travel layer (toTravel ignores lights); flight_glow carries it",
			hit_flash = "Highlight on the enemy is not a schema-2 layer; hit_spikes (FLASH) carries the pop",
			hit_light = "point light dropped: 6-layer Mythic cap on every hit beat, hit_glow carries it",
			hit_tint = "boss screen tint dropped: 6-layer cap (hit_spikes_boss + the bigger ring carry the boss read)",
			d3_sparks = "slam sparks dropped: 6-emitter cap, d3_chains already shed the shards",
			dec_crown = "folded into c3_crown / c3_tines (same 900-1400 ms peak beat, ability[6])",
			dec_rim = "folded into c3_rim (same peak beat) and dec_rim_loop (held)",
			ma_dust = "merge dust dropped: 6-layer cap (tint kept, W-087)",
			ma_sparks = "merge sparks dropped: 6-emitter cap, md_cracks carries the shards",
			ma_flare = "merge flare folded into md_impact (SoftGlow flash at the strike)",
			mb_motes = "merge motes dropped: 6-emitter cap, mc_pillar carries the rise",
			mb_light = "merge light dropped: 6-layer cap",
			c1_light = "telegraph light dropped: 3 separate crown tines need the 6-layer cap",
			c3_burst = "peak shards dropped: 3 separate crown tines need the 6-layer cap, c3_rim + c3_flare carry the pop",
			c3_tint = "peak board tint dropped: 3 separate crown tines need the 6-layer cap",
			dec_motes = "held motes dropped: 3 separate crown tines need the 6-layer cap, dec_glow carries the loop",
		},
	},
	XM04 = { -- emitter-first (W-155/W-195): diamond = builtin square at 45 deg, card flip = squash sweep in two opposite-phase emitters (magenta / teal), rings = Shockwave decals, lane crossing = beam; hit variants carry _heavy / _boss; ability = Duel tele / mark / card / flip = [1-4], Co-op [5-8], afterglow down / up = [9-10]
		ids = "idle_light idle_glow idle_dia_m idle_dia_t idle_flicker idle_bell_a idle_bell_b fire_light fire_gather_m fire_gather_t fire_glow fire_flare flight_card_m flight_glow flight_trail flight_light sum_card sum_dia sum_bell sum_glow sum_ring sum_light merge_snap merge_fan_m merge_conf_m merge_conf_t merge_bell merge_ring_m merge_light merge_tint hit_flash hit_core hit_glow hit_dia_m hit_dia_t hit_ring_m hit_flash_heavy hit_core_heavy hit_glow_heavy hit_dia_m_heavy hit_dia_t_heavy hit_ring_m_heavy hit_ring_t_heavy hit_flash_boss hit_core_boss hit_glow_boss hit_dia_m_boss hit_dia_t_boss hit_ring_m_boss hit_ring_t_boss duel_tele_suck_a duel_tele_suck_b duel_tele_glow duel_tele_light duel_mark_shiver duel_mark_jitter duel_mark_burst duel_card_m duel_card_t duel_trail duel_arrow duel_flip_sheen duel_flip_scramble duel_flip_flare duel_flip_ring duel_flip_down_m duel_flip_down_t duel_flip_smoke coop_tele_suck_a coop_tele_suck_b coop_tele_glow coop_tele_light coop_mark_shiver coop_mark_jitter coop_mark_burst coop_card_m coop_card_t coop_trail coop_arrow coop_flip_sheen coop_flip_scramble coop_flip_flare coop_flip_ring coop_flip_sparkle coop_flip_dia coop_flip_bell coop_flip_light dgl_glow dgl_flick dgl_arrow dgl_glow0 cgl_glow cgl_flick cgl_arrow cgl_glow0 coop_tint_screen coop_tint_ring coop_tint_glow dgl_glow_end dgl_arrow_end dgl_flick_end cgl_glow_end cgl_arrow_end cgl_flick_end",
		extra = "flight_deal duel_tele_fan coop_tele_fan",
		dropped = {
			hit_smoke = "7th emitter on hit.normal once the hit ring became a camera-facing emitter (6-emitter cap)",
		},
	},
	XM05 = { -- emitter-first (W-155/W-195): sack = tumbling brass `square`, coins = round HardGlow dots, portal = Spiral on a RingThick rim, claws = dark Spike fingers, rings = flat Shockwave / RingThin; hit variants carry _heavy / _boss; Duel = ability[1-4] (tele / portal / pour / close), Co-op = ability[5]
		ids = "idle_portal_swirl idle_motes idle_glint idle_light fire_gather fire_portal_flare fire_light flight_sack flight_stitch flight_glow flight_coins flight_light hit_flash hit_core hit_coins hit_glow hit_smoke hit_ring hit_flare hit_light hit_nudge send slit crackle ground_crack c1_light swirl flash hands spittle smoke tint_receiver nudge_receiver c2_light pour_burst pour_comet puff slit_seal telegraph_swell lift coin_stream trail counter_pulse label loot_light ma_dust ma_sparks ma_flare mb_motes mb_ground_ring mb_light mc_pillar mc_tint md_portal_open md_sack_burst md_hand_reach md_hold md_close me_fork portal_pop coins sparkle",
		extra = "recv_spit recv_puff fire_flash flight_rim flight_trail pour_dots close_swirl coin_glints md_coins summon_hands hit_flash_heavy hit_core_heavy hit_coins_heavy hit_glow_heavy hit_ring_heavy hit_smoke_heavy hit_flash_boss hit_core_boss hit_coins_boss hit_glow_boss hit_ring_boss hit_smoke_boss recv_tint flight_anchor mp_label",
		dropped = {
			flight_rim = "lime outline dropped: 6-emitter cap, flight_anchor (travelScale CORE) takes the slot; sheet red tie dropped",
			flight_light = "point light is not a travel layer (toTravel ignores lights); flight_glow carries it",
			hit_flare = "camera flare dropped: heavy / boss hit beats are at the 6-layer and 6-emitter Mythic cap (flash + blades carry it)",
			hit_light = "point light dropped: 6-layer Mythic cap on every hit beat, hit_glow carries it",
			hit_nudge = "screen nudge dropped: 6-layer cap on heavy / boss (the juice nudge belongs to wiring)",
			tint_receiver = "receiver screen tint dropped: raid_portal is at the 6-layer cap (6 roles incl. the ground decal); wiring may add it",
			nudge_receiver = "receiver camera nudge dropped: raid_portal 6-layer cap; wiring may add it",
			c2_light = "portal light dropped: raid_portal 6-layer cap, the flash and the lime rim carry it",
			counter_pulse = "UI frame scale pulse on the MP counter: a HUD tween in the wiring, BADGE plates never render (R15)",
			label = "+MP label: BADGE plate does not render (R15); the wiring draws the +Mr.Mp text on the HUD counter",
			ma_dust = "merge dust ring folded into mb_ground_ring: 6-emitter merge cap (one flat ring carries the read)",
			ma_sparks = "merge sparks dropped: 6-emitter cap, md_coins and the sack lumps carry the glints",
			mb_motes = "merge motes dropped: 6-emitter cap, the sack burst carries the rise",
			mc_pillar = "white-core pillar was a mesh: dropped (emitter-first, 6-emitter cap); the portal and the lime tint carry the pillar moment",
			md_hold = "folded into md_portal_open (size keys hold 4.0 from 350 to 1000 ms)",
			md_close = "folded into md_portal_open (size keys shrink 4.0 -> 0.4 from 1000 to 1400 ms); the close puff is dropped (6-emitter cap)",
			me_fork = "the mode fork is wiring: ability[1] SEND (Duel) or ability[5] loot stream (Co-op) is played at T+350 ms",
		},
	},
	XM02 = { -- emitter-first (W-155/W-195): navy sun disc = non-neon HardGlow, rims / corona / rings = flat RingThin / RingThick, sunburst = Streak fan, halo + lane dim = SoftGlow; ability = eclipse telegraph / active / fade = [1-3], status start / loop / stop; hit variants carry _heavy / _boss
		ids = "idle_ring_a idle_ring_b idle_core_glow idle_embers idle_light fire_gather fire_flare fire_disc fire_light flight_disc flight_rim flight_halo flight_comet hit_flash hit_core hit_glow hit_flecks hit_ring hit_smoke hit_light hit_nudge tele_dim tele_expand act_rim act_halo act_pulse act_drift act_dim act_open_flare act_light act_tint act_nudge fade_dim fade_rim fade_halo fade_drift st_flash st_glow st_ring st_motes st_label st_label_end st_ring_end merge_dust merge_sparks merge_flare merge_motes merge_ground_ring merge_light merge_pillar merge_tint merge_disc merge_bloom merge_ring merge_embers merge_ring2 sum_disc_pop sum_corona sum_sparks sum_light",
		extra = "boost_ring boost_ring_boss fire_glow flight_embers tele_glow st_glow_loop st_ring_loop st_motes_loop st_end_glow sum_glow hit_flash_heavy hit_core_heavy hit_glow_heavy hit_flecks_heavy hit_ring_heavy hit_smoke_heavy hit_flash_boss hit_core_boss hit_glow_boss hit_flecks_boss hit_ring_boss hit_smoke_boss boost_rise boost_glow boost_rise_boss boost_glow_boss boost_label boost_label_boss",
		dropped = {
			hit_core = "normal hit_core sunburst rays; heavy / boss are hit_core_heavy / hit_core_boss",
			hit_light = "point light dropped: 6-layer Mythic cap on every hit beat",
			hit_nudge = "screen nudge dropped: 6-layer cap on heavy / boss",
			act_light = "pulse light dropped: act beat is at the 6-layer cap (rim, halo, dim, drift, flare, tint)",
			act_nudge = "folded into act_tint (one screen layer carries tint + nudge)",
			st_label_end = "BADGE plate does not render (R15)",
			merge_dust = "merge dust dropped: 6-emitter merge cap, merge_ring carries the ground read",
			merge_sparks = "merge sparks dropped: 6-emitter cap, merge_embers carries them",
			merge_motes = "merge motes dropped: 6-emitter cap, merge_embers carries them",
			merge_ground_ring = "folded into merge_ring (one flat ground ring, 6-emitter cap)",
			merge_light = "merge light dropped: 6-layer cap",
			merge_pillar = "pillar was a mesh; dropped (emitter-first, 6-layer cap), merge_tint + bloom carry the moment",
		},
	},
	XL09 = { -- emitter-first (W-155/W-195): orb / nodes = SoftGlow / HardGlow, hexagons = HexMark (flat emitter or decal), strands = beams, hit core = Star4; web_form / ripple / boss_bounce / relink / expire = ability[1..5]; hit variants carry _heavy / _boss
		ids = "idle_light idle_orb idle_ring idle_motes fire_hex fire_nodes fire_inflow fire_flash fire_light flight_core flight_head flight_trail flight_glint flight_light hit_flash hit_core hit_ring hit_glow hit_sparks hit_smoke hit_flare hit_light hit_nudge form_nodes form_strands form_hex form_sparks form_light rip_bead rip_strand rip_arrive rip_badge bnc_bead bnc_flash bnc_ring rl_dead rl_lost rl_node rl_new ex_strands ex_nodes st_outline st_node scorch merge_dust merge_sparks merge_flare merge_ring merge_web merge_pillar merge_light merge_tint sum_nodes sum_strands sum_flash sum_shock sum_light",
		extra = "st_share idle_glow idle_nodes sum_nodes_b sum_nodes_c flight_glow rip_ring ex_glow st_ring st_loop_ring st_loop_node st_loop_glow st_end_node st_end_glow hit_flash_heavy hit_core_heavy hit_ring_heavy hit_shock_heavy hit_sparks_heavy hit_glow_heavy hit_flash_boss hit_core_boss hit_ring_boss hit_shock_boss hit_sparks_boss hit_glow_boss thin_nodes thin_strands thin_hex thin_sparks thin_strand thin_bead thin_arrive rip_share thin_share bnc_x_a bnc_x_b",
		dropped = {
			hit_sparks = "heavy / boss only (hit_sparks_heavy, hit_sparks_boss); the normal hit draws layers only (W-091)",
			hit_smoke = "neutral smoke dropped: heavy / boss are at the 6-layer Legendary cap; the glow ramp ends deep blue",
			hit_flare = "flare + god-ray shafts dropped: 6-layer cap on heavy / boss, flash + shockwave carry it",
			hit_light = "point light dropped: 6-layer cap on heavy / boss",
			hit_nudge = "screen nudge dropped: 6-layer cap on heavy / boss",
			rip_badge = "BADGE plate does not render (R15); the share text is the server share, owner list",
			merge_dust = "merge dust dropped: 6-layer cap (tint kept, W-087)",
			merge_light = "merge light dropped: 6-layer cap",
			sum_light = "summon light dropped: 6-layer cap (three node pairs, hex, flash, shock)",
		},
	},
	XL11 = { -- emitter-first (W-155/W-195): zero meshes; wedge = aimed Spike, coins = round HardGlow dots, wheel rim = C11_DashRing; ability = interest / cycle / powerup_tag = [1-3]; status start / loop / stop; hit variants carry _normal / _heavy / _boss
		ids = "idle_rim_glow idle_glint idle_light accent_rim accent_hub accent_spoke_a accent_spoke_b accent_spoke_c fire_gather fire_flare fire_light flight_wedge flight_glow flight_specks flight_light hit_flash_normal hit_burst_normal hit_glow_normal hit_smoke_normal hit_light_normal hit_flash_heavy hit_burst_heavy hit_glow_heavy hit_smoke_heavy hit_coins_heavy hit_ring_heavy hit_flare_heavy hit_light_heavy hit_nudge_heavy hit_flash_boss hit_burst_boss hit_glow_boss hit_smoke_boss hit_coins_boss hit_ring_boss hit_flare_boss hit_light_boss hit_nudge_boss hit_tint_boss pop coins glint spark_fly label_plus_n proc_light cycle_fill cycle_tele_glint pulse ticks label_minus_n under_start stars_start under_loop stars_loop under_end stars_end merge_dust merge_sparks merge_flash merge_ring merge_coins merge_pillar merge_light merge_tint summon_stack summon_pillar summon_flare summon_sparks summon_light",
		extra = "pt_label fire_glow flight_trail proc_glow summon_glow interest_paid hit_coins_normal hit_ring_normal",
		dropped = {
			idle_glint = "folded into accent_hub / idle_rim_glow: 6-layer idle cap (three spokes kept)",
			idle_light = "point light dropped: the SoftGlow halo carries it",
			fire_light = "point light dropped: fire_glow carries it",
			flight_light = "point light dropped: flight_glow carries it",
			hit_light_normal = "point light dropped: 6-layer cap parity, glow carries it",
			hit_light_heavy = "point light dropped: heavy is at the 6-layer cap",
			hit_light_boss = "point light dropped: boss is at the 6-layer cap",
			hit_flare_heavy = "flare dropped: 6-layer cap, flash + glow carry it",
			hit_flare_boss = "flare dropped: 6-layer cap, flash + glow carry it",
			hit_nudge_heavy = "screen nudge dropped: 6-layer cap",
			hit_nudge_boss = "screen nudge dropped: 6-layer cap",
			hit_tint_boss = "screen tint dropped: 6-layer cap",
			label_plus_n = "BADGE plate does not render (R15); the server payout is the HP/meter bubble, owner list",
			proc_light = "point light dropped: proc_glow carries it",
			label_minus_n = "BADGE plate does not render (R15); owner list",
			merge_light = "merge light dropped: 6-layer cap",
			merge_tint = "merge tint dropped: 6-layer cap",
			summon_light = "summon light dropped: summon_glow carries it",
		},
	},
	XL10 = { -- emitter-first (W-155/W-195): glass diamond = Star4, rays = Spike, blooms = SoftGlow, rings = flat RingThin, fan = three flat beams; hit variants carry _heavy / _boss; ability = proc / charge / fan / trigger = [1-4], status start / loop / stop
		ids = "idle_rim idle_glint idle_light acc_crystal acc_ring acc_glow acc_gem_b acc_gem_c acc_glint fire_gather fire_flare fire_light flight_core flight_orb flight_glow flight_trail flight_light hit_flash hit_core hit_rays hit_glow hit_smoke hit_flecks hit_light hit_ring hit_nudge cycle_fill charge_gather charge_glow charge_crystal charge_light fan_bloom fan_edge fan_core fan_origin proc_flash proc_sparks proc_glow proc_ring trig_flare trig_light trig_tint trig_nudge lock_plate lock_motes lock_label ma_dust ma_sparks ma_flare mb_motes mb_ring mb_light mc_pillar mc_godrays mc_tint md_spectrum md_flash sm_pillar sm_diamond sm_sparks sm_ring",
		extra = "flight_hot fire_glow fire_core flight_sparks hit_flash_heavy hit_core_heavy hit_rays_heavy hit_glow_heavy hit_smoke_heavy hit_flash_boss hit_core_boss hit_rays_boss hit_glow_boss hit_ring_boss hit_smoke_boss proc_diamond trig_pop charge_bands lock_glow lock_plate_loop lock_motes_loop lock_glow_loop lock_plate_end lock_motes_end mb_glow mb_core sm_glow cycle_fill_glow cycle_fill_motes lock_time",
		dropped = {
			idle_light = "point light dropped: the SoftGlow halo carries the violet read",
			acc_ring = "accent halo was a mesh ring: dropped, idle_rim is the flat rim",
			acc_glint = "folded into idle_glint (one glint layer)",
			fire_light = "point light dropped: fire_glow SoftGlow carries it",
			flight_light = "point light dropped: flight_glow SoftGlow carries it",
			hit_light = "point light dropped: 6-layer cap on heavy / boss, the glow carries it",
			hit_nudge = "screen nudge dropped: heavy / boss hit beats are at the 6-layer Legendary cap",
			charge_light = "point light dropped: charge_glow carries it",
			trig_nudge = "folded into trig_tint (one screen layer carries tint + nudge)",
			lock_label = "BADGE plate does not render (R15); the lock reads from the ring and motes",
			ma_dust = "merge dust dropped: 6-layer cap (tint kept, W-087)",
			ma_sparks = "merge sparks dropped: md_spectrum carries them",
			mb_light = "merge light dropped: 6-layer cap",
			mc_pillar = "pillar was a mesh; mc_godrays Streaks replace it",
			md_flash = "second merge flash dropped: ma_flare and mb_core carry it",
		},
	},
	XS01 = { -- emitter-first (W-155/W-195): flames = hand-painted FxTex_S01_PaintTongueA/B/C / PaintLick / PaintBed (tongues emit_dir Top, lenses VelocityParallel, beds drift), glows = SoftGlow, rings = flat RingThin, embers = PaintSparks, smoke = PaintSmoke; ability = pierce / pre / trigger / lane (loop) / burn_end = [1-5], status start / loop / stop; hit variants carry _heavy / _boss
		ids = "idle_heat idle_flame idle_embers idle_rim idle_light fire_gather fire_rim fire_muzzle fire_light flight_dart flight_body flight_long flight_embers flight_glow flight_light hit_flash hit_spikes hit_glow hit_embers hit_smoke hit_highlight hit_ring hit_light hit_flare hit_nudge pierce_flash pierce_spikes pierce_embers fill_arc pre_gather proc_disc proc_star proc_ring proc_embers proc_label proc_flare proc_light proc_tint proc_nudge lane_flame lane_base burnend_flames status_label status_puff loop_puff loop_embers end_puff ma_dust ma_sparks ma_flare mb_motes mb_ring mb_light mc_pillar mc_tint md_breath md_glow md_carpet md_embers summon_ring summon_flame_puff summon_core summon_embers",
		extra = "flight_tail fire_flare idle_flame2 pre_ring pre_flame burnend_puff status_flame summon_tongues pre_glow status_glow loop_glow hit_flash_heavy hit_spikes_heavy hit_glow_heavy hit_embers_heavy hit_smoke_heavy hit_ring_heavy hit_flash_boss hit_spikes_boss hit_glow_boss hit_embers_boss hit_ring_boss hit_ring2_boss st_label",
		dropped = {
			lane_core = "lane glow dropped: 24-emitter FxCore pool, 2 emitters per segment x 7",
			lane_flame2 = "lane tongues dropped: 12 overlapping one-emitter segments make the unbroken trail",
			lane_embers = "lane embers dropped: 24-emitter FxCore pool",
			burnend_embers = "burn_end embers dropped: 24-emitter FxCore pool",
			burnend_glow = "burn_end glow dropped: 24-emitter FxCore pool",
			flight_light = "point light dropped: flight_glow (SPARKS, locked to the head) carries it; 6-layer cap with flight_tail",
			hit_highlight = "enemy highlight is not a schema-2 layer kind",
			hit_ring = "heavy / boss only (hit_ring_heavy, hit_ring_boss)",
			hit_light = "heavy / boss point light dropped: 6-layer Secret cap",
			hit_flare = "heavy / boss flare dropped: 6-layer cap, hit_flash carries it",
			hit_nudge = "heavy / boss screen nudge dropped: 6-layer cap",
			fill_arc = "cooldown fill arc: ArcCircle texture not uploaded and a 5.4 s client timer, owner list",
			proc_label = "static BADGE plate never renders (R15); the HP-bar burn share carries it",
			proc_flare = "trigger flare dropped: 6-layer cap, proc_disc carries it",
			proc_nudge = "screen nudge dropped with proc_tint: 6-layer cap",
			proc_tint = "proc screen tint dropped: 6-layer cap (ref-fix round)",
			status_label = "static BADGE plate never renders (R15)",
			ma_dust = "merge dust ring dropped: 6-layer cap, mb_ring is the ground ring",
			ma_sparks = "merge sparks dropped: 6-layer cap, md_embers carries them",
			mb_motes = "merge motes dropped: 6-layer cap, md_embers carries them",
			mb_light = "merge light dropped: 6-layer cap",
			mc_pillar = "pillar was a mesh; dropped for the 6-layer cap",
			mc_tint = "merge tint dropped: 6-layer cap",
			lane_base = "dark smoke base dropped: 7 lane segments must stay under the 100 live-particle cap",
		},
	},
	XS02 = { -- emitter-first (W-155/W-195): rock = dark non-neon HardGlow + cyan SoftGlow / Sparkle4 veins, spikes / ticks = Streak, rings = flat RingThin, flashes = SoftGlow; ability = telegraph / strike / drain = [1-3], status start / loop / stop; hit variants carry _heavy / _boss
		ids = "idle_basering idle_veins idle_dust idle_light fire_gather fire_rim fire_flare fire_light flight_rock flight_veins flight_glow flight_core flight_tail hit_flash hit_spikes_a hit_spikes_b hit_ticks hit_glow hit_ring hit_smoke hit_light hit_flare hit_nudge tele_ring tele_inner tele_ticks_long tele_ticks_short tele_converge tele_core strike_flash strike_ring strike_sparks strike_glow strike_label strike_light strike_flare strike_tint strike_nudge drain_hit cd_under cd_ring cd_fill cd_core cd_reset ma_dust ma_sparks ma_flare mb_motes mb_ring mb_light mc_pillar mc_tint md_ring_in md_ticks md_flash md_motes md_glow summon_stamp summon_ticks summon_flash summon_motes",
		extra = "idle_glow idle_cracks drain_flash drain_ring drain_spikes cd_under_loop cd_ring_loop cd_fill_loop cd_core_loop cd_reset_glow hit_flash_heavy hit_spikes_a_heavy hit_ticks_heavy hit_glow_heavy hit_ring_heavy hit_smoke_heavy hit_flash_boss hit_spikes_a_boss hit_ticks_boss hit_glow_boss hit_ring_boss hit_smoke_boss drain_label",
		dropped = {
			hit_smoke = "heavy / boss only (hit_smoke_heavy, hit_smoke_boss); the normal hit keeps hit_spikes_b instead",
			hit_light = "heavy / boss point light dropped: 6-layer Secret cap",
			hit_flare = "heavy / boss flare dropped: 6-layer cap, hit_flash and the glow carry it",
			hit_nudge = "heavy / boss screen nudge dropped: 6-layer cap",
			strike_label = "static -N% badge plate never renders (R15); the HP-bar chunk drain carries the number",
			strike_flare = "flare dropped: 6-layer cap, strike_flash carries it",
			strike_nudge = "folded into strike_tint (one screen layer carries tint + nudge)",
			ma_dust = "merge stage A dust dropped: stages fold into one 6-layer merge beat",
			ma_sparks = "merge stage A sparks dropped: md_motes / md_ticks carry them",
			ma_flare = "merge stage A flare dropped: md_flash carries it",
			mb_motes = "merge stage B motes dropped: md_motes carries them",
			mb_light = "merge light dropped: 6-layer cap",
			mc_pillar = "pillar was a mesh part: dropped, md_glow + md_motes carry the rise",
			mc_tint = "merge tint dropped: 6-layer cap",
		},
	},
}

local function each(profile, f)
	for _, entry in Logic.beatList(profile) do
		f(entry.name, entry.beat)
	end
end

-- C04 Venomfang and C05 Deadeye (overhaul profiles): tests/luau/dicevfx_w1_commons2.spec.luau; R01-R04: tests/luau/dicevfx_w1_rares.spec.luau; L02, M01: tests/luau/dicevfx_w1_legmyth.spec.luau
local TEMP_FROM = { -- TEMP profiles (copies of an old die's profile) -> the STUDY entry of that old die
	E05 = "E04",
	E06 = "E01",
	E08 = "XE13",
	E09 = "XE14",
	E10 = "E11",
	E12 = "XE14",
	L05 = "XL07",
	L06 = "XL09",
	L08 = "XL02",
	S01 = "XS01",
	S02 = "XS02",
}
for id, from in TEMP_FROM do
	STUDY[id] = STUDY[from]
end
-- Current Epic profiles have unique ability motifs and no longer reuse the retired donor layer lists.
STUDY.E04 = {
	ids = "beast_floor beast_mane beast_rim core danger_ring det_embers det_ring e04_fl_ribbon ember_tail ember_vortex embers fill_ring flame flame_fade flare flash flash_boss flash_heavy flight_glow flight_swirl ground_ring hit_embers hit_embers_boss hit_embers_heavy lick merge_flare merge_motes motes muzzle nova_bloom nova_crown nova_ring nova_sparks pool_floor pool_rim pool_sparks puff puff_boss puff_heavy rain rain_hit rain_wave rim_flame ring ring_boss ring_heavy rush rush_sparks merge_crown sky_ascend sky_ignition smoke smoke_boss smoke_heavy smoke_puff spiral_fire spiral_link spiral_twist star stars status_core status_embers status_flame status_flame_start status_glow streaks summon_embers summon_flare summon_glow swell swell_flame swirl tick wake",
	extra = "",
}
STUDY.E05 = {
	ids = "absolution_strip_floor absolution_strip_rim axe crush curse curse_links debris drag_links e05_mg_flash e05_mg_motes e05_mg_plate e05_mg_ring e05_mg_ring2 e05_sm_glow e05_sm_motes e05_sm_plate falling_stone flail_glint flecks flight_chips flight_core flight_tail idle_grit idle_left idle_right idle_seal impact impact_boss impact_chips impact_chips_boss impact_chips_heavy impact_heavy impact_wave impact_wave_boss impact_wave_heavy links quake_floor quake_rim quake_rocks shock shot_fl_ribbon stamp tether vigil_chain vigil_glint vigil_seal",
	extra = "stone_veins",
}
STUDY.E06 = {
	ids = "e06_mg_flash e06_mg_motes e06_mg_plate e06_mg_ring e06_mg_ring2 e06_sm_glow e06_sm_motes e06_sm_plate first flight_chips flight_core flight_tail gash_cross gash_down gash_up gash_wind idle_draft idle_drift idle_wisps impact impact_boss impact_chips impact_chips_boss impact_chips_heavy impact_heavy impact_wave impact_wave_boss impact_wave_heavy recoil recoil_fall release release_wind repeat_cut repeat_wave ruin_cut ruin_leaves ruin_vortex scent_drag scent_mark scent_wisp shot_fl_ribbon",
	extra = "ruin_crosswind",
}
STUDY.E07 = {
	ids = "bossrim_glow face fill_glow fill_moon fill_ring_a fill_ring_b fill_ring_c fire_collapse flare flight_chips flight_core flight_tail gather gravity_collapse grip_bands grip_lock ground_ring ground_shockwave hands hit_core hit_core_boss hit_core_heavy hit_glow hit_glow_boss hit_glow_heavy hit_motes_boss hit_motes_heavy idle_moon2 idle_planet mg_flare mg_motes moons motes orbit_ring pull_flash pull_glow rescue_pop rescue_pull rescue_trace rim_ring ripple_1 ripple_1_boss ripple_1_heavy ripple_2 ripple_2_boss ripple_2_heavy shot_fl_ribbon sm_flare sm_motes sm_ring stars status_end status_end_ring status_glow status_mark streaks tele_glow tele_motes tele_vortex throw_burst throw_pull throw_release throw_tether turn vortex well_floor well_lock well_rim well_shell well_traces",
	extra = "grip_helix",
}
STUDY.E08 = {
	ids = "duet_first duet_notes duet_second e08_mg_flash e08_mg_motes e08_mg_plate e08_mg_ring e08_mg_ring2 e08_sm_glow e08_sm_motes e08_sm_plate encore_flash encore_halo encore_notes finale_choir finale_chord finale_chorus finale_echo finale_notes finale_thread finale_wave flecks flight_chips flight_core flight_tail haunt_slow haunt_wisps idle_resonance idle_score idle_souls impact impact_boss impact_chips impact_chips_boss impact_chips_heavy impact_heavy impact_wave impact_wave_boss impact_wave_heavy note_gain note_pulse recital_chord recital_ghost recital_notes recital_portraits recital_strike recital_voice shot_fl_ribbon struck verse_note verse_soul vibration",
	extra = "encore_stars finale_curl",
}
STUDY.E09 = {
	ids = "bubble_shell bubble_wave burst_pop burst_spray burst_wave compressed crater_stones daze dent_shell droplets e09_mg_flash e09_mg_motes e09_mg_plate e09_mg_ring e09_mg_ring2 e09_sm_glow e09_sm_motes e09_sm_plate flight_chips flight_core flight_tail fracture idle_bubbles idle_foam idle_pressure impact impact_boss impact_chips impact_chips_boss impact_chips_heavy impact_heavy impact_wave impact_wave_boss impact_wave_heavy quake_blow quake_crater_floor quake_crater_rim quake_fall quake_jab rush_sparks rush_wave shot_fl_ribbon snap snap_foam",
	extra = "quake_dust dent_contact",
}
STUDY.E10 = {
	ids = "bite_eyes bite_pulse claws e10_mg_flash e10_mg_motes e10_mg_plate e10_mg_ring e10_mg_ring2 e10_sm_glow e10_sm_motes e10_sm_plate flight_chips flight_core flight_tail flood_curls flood_floor flood_rim idle_left idle_right idle_shadow idle_smoke impact impact_boss impact_chips impact_chips_boss impact_chips_heavy impact_heavy impact_wave impact_wave_boss impact_wave_heavy jaw_snap jaw_wisps jaws nue_dive nue_strike nue_wave pack pack_smoke pounce_dust pounce_fang shot_fl_ribbon toad_grip toad_snap toad_tongue",
	extra = "pack_surge",
}
STUDY.E11 = {
	ids = "chunk_flash chunk_inner chunk_sweep_arc chunk_sweep_arc2 chunk_tear chunk_text chunk_wash fire_palm fire_threads flight_chips flight_core flight_tail hit_flash hit_flash_boss hit_flash_heavy hit_glow hit_glow_boss hit_glow_heavy hit_inner_arc_boss hit_inner_arc_heavy hit_shards hit_shards_boss hit_shards_heavy hit_streak hit_streak_boss hit_streak_heavy hit_wisps hit_wisps_boss hit_wisps_heavy idle_shroud idle_sigil idle_souls merge_flare merge_glow merge_motes merge_shock merge_stars merge_swirl remold_break remold_grasp remold_palm remold_seal remold_souls remold_thread shot_fl_ribbon status_end_glow status_end_ring status_glow status_lit_motes status_pop status_pop_rays status_ring_mark status_segment_pop status_segments_lit stitch_gain stitch_knot stitch_wisps summon_flare summon_ground_arc summon_ground_sparks summon_wisps touch_hand touch_mark touch_star unmake_cloud unmake_cross unmake_shards windup_gather windup_pulse windup_ring",
	extra = "remold_coil",
}
STUDY.E12 = {
	ids = "calm_cut1 calm_cut2 calm_cut3 calm_cut4 calm_cut5 calm_lift calm_seal deep_bolts deep_rim deep_void e12_mg_flash e12_mg_motes e12_mg_plate e12_mg_ring e12_mg_ring2 e12_sm_glow e12_sm_motes e12_sm_plate fire_black fire_bolt fire_star flash_arcs flash_black flash_hot flight_chips flight_core flight_tail idle_arc idle_black idle_fuchsia impact impact_boss impact_chips impact_chips_boss impact_chips_heavy impact_heavy impact_wave impact_wave_boss impact_wave_heavy quake_bolts quake_fork quake_wave rush_arc rush_rise shot_fl_ribbon",
	extra = "deep_echo quake_column",
}
STUDY.C08 = {
	ids = "idle_fang_arc idle_glint fire_glint flight_cut c08_fl_ribbon c08_sum_glow c08_sum_sparks c08_merge_ring c08_merge_sparks hit_slash hit_cross hit_chips heavy_slash heavy_cross heavy_chips boss_slash boss_cross boss_chips",
	extra = "flight_second_edge scissor_slash scissor_cross scissor_chips ambush_slash ambush_cross ambush_chips gore_marks charge_slash charge_cross charge_chips",
}
STUDY.R07 = {
	ids = "idle_ring idle_pips fire_drum fire_wave fl_head fl_trail fl_beats r07_sm_glow r07_sm_motes r07_mg_ring r07_mg_motes normal_ring normal_sparks normal_hit heavy_ring heavy_sparks heavy_hit boss_ring boss_sparks boss_hit",
	extra = "fl_rim r07_merge_cross bomb_ring bomb_chips finale_inner finale_outer finale_drum finale_victim_ring finale_victim_sparks finale_victim_hit cadence_tick cadence_chips encore_ring encore_tone tempo_chevrons score_first score_second score_third score_hit1 score_hit2 score_hit3 score_chip",
}
STUDY.R08 = {
	ids = "idle_ring idle_flame idle_leaf fire_pink fire_leaf fl_head fl_tail fl_leaves r08_sm_glow r08_sm_motes r08_mg_ring r08_mg_motes normal_flame normal_leaves normal_ring heavy_flame heavy_leaves heavy_ring boss_flame boss_leaves boss_ring",
	extra = "slow_leaf slow_ring slow_release bite_jaws bite_lower bite_bind spark_ring spark_petals spark_victim_flame spark_victim_petals bloodfire_ring bloodfire_petals bloodfire_victim_flame bloodfire_victim_petals nap_halo nap_leaf rage_flame rage_leaf rage_victim_flame rage_victim_petals",
}
-- C09-C20 use their current model/moveset concept sheets, replacing the retired
-- donor studies. Keep the stable common-layer IDs and enumerate every distinct
-- ability layer so missing or accidental effects still fail the study check.
local function currentCommonStudy(id, abilities)
	local prefix = id:lower()
	return {
		ids = (if id:sub(1, 1) == "R" then "idle_signature " else "idle_motif motif_fl_ribbon ")
			.. "fire_motif flight_head flight_trace normal_shape normal_motifs "
			.. "heavy_shape heavy_motifs boss_shape boss_motifs "
			.. prefix
			.. "_merge_ring "
			.. prefix
			.. "_merge_sparks "
			.. prefix
			.. "_sum_glow "
			.. prefix
			.. "_sum_sparks "
			.. abilities,
		extra = "",
	}
end
STUDY.C09 = currentCommonStudy(
	"C09",
	"mark_reticle mark_feather peck_swoop warn_call flock_dive_swoop peck_shape peck_motifs caw_pulse caw_motifs warn_pulse warn_motifs flock_cast_pulse flock_cast_motifs flock_dive_shape flock_dive_motifs"
)
STUDY.C10 = currentCommonStudy(
	"C10",
	"sweep_outer sweep_inner bounce_shape bounce_motifs carry_shape carry_motifs heartstring_cast_pulse heartstring_cast_motifs heartstring_sweep_shape heartstring_sweep_motifs"
)
STUDY.C11 = currentCommonStudy(
	"C11",
	"surge_shape surge_motifs dash_shape dash_motifs relay_pulse relay_motifs scramble_pulse scramble_motifs lap_cast_pulse lap_cast_motifs lap_hit_shape lap_hit_motifs"
)
STUDY.C12 = currentCommonStudy(
	"C12",
	"shove_shape shove_motifs slam_shape slam_motifs rescue_ring rescue_arcs snatch_ring snatch_lower snatch_arcs crush_ring crush_lower crush_arcs crush_zone_echo crush_zone_pulse crush_zone_motifs"
)
STUDY.C13 = currentCommonStudy(
	"C13",
	"tag_paper tag_stamp scribe_pulse scribe_motifs scatter_shape scatter_motifs seal_paper seal_stamp rain_cast_pulse rain_cast_motifs rain_tag_paper rain_tag_stamp rain_slip"
)
STUDY.C14 = currentCommonStudy(
	"C14",
	"lucky_pulse lucky_motifs punt_shape punt_motifs bounty_pulse bounty_motifs giant_gold giant_tickets giant_stars jackpot_star jackpot_pulse jackpot_motifs"
)
STUDY.C15 = currentCommonStudy(
	"C15",
	"c15_merge_violet flight_blob_core normal_roll heavy_roll boss_roll reroll_blob reroll_shape hot_pulse hot_motifs gift_pulse gift_motifs sevens_rolls sevens_burst"
)
STUDY.C16 = currentCommonStudy(
	"C16",
	"echo_impact echo_rebound ghost_impact ghost_rebound drum_impact drum_rebound drum_third afterglow_pulse afterglow_motifs chorus_impact chorus_rebound"
)
STUDY.C17 = currentCommonStudy(
	"C17",
	"ring_first ring_second shout_cast_pulse shout_cast_motifs shout_target_first shout_target_second reverb_first reverb_second heel_shape heel_motifs heel_cage bellow_cast_pulse bellow_cast_motifs bellow_target_first bellow_target_second"
)
STUDY.C18 = currentCommonStudy(
	"C18",
	"throw_shape throw_motifs momentum_pulse momentum_motifs spin_first spin_second spin_hit_shape spin_hit_motifs"
)
STUDY.C19 = currentCommonStudy(
	"C19",
	"c19_merge_cross patch_haste reversal_hands patch_ring patch_plus reverse_pulse reverse_motifs mend_ring mend_plus reversal_ring reversal_plus"
)
STUDY.C20 = currentCommonStudy(
	"C20",
	"curse_sigil curse_thread hammer_shape hammer_motifs spread_sigil spread_thread rain_cast_pulse rain_cast_motifs rain_target_sigil rain_target_thread rain_nail hammer_floor"
)
for _, id in { "C09", "C10", "C11", "C12", "C15", "C16", "C17", "C20" } do
	STUDY[id].extra = "idle_orbit"
end
STUDY.C10.extra ..= " heartstring_heart"
STUDY.C15.extra ..= " imprint_pulse imprint_motifs"
STUDY.C16.extra ..= " normal_knuckles heavy_knuckles boss_knuckles afterglow_knuckles"
STUDY.C19.extra = "stitch_pulse stitch_motifs"
STUDY.R09 = currentCommonStudy(
	"R09",
	"normal_curl heavy_curl boss_curl whip_thread whip_snap flip_shape flip_motifs flip_curl bind_pulse bind_motifs knot_wrap_shape knot_wrap_motifs knot_wrap_curl knot_thread knot_loop ballet_cast_pulse ballet_cast_motifs ballet_hit_shape ballet_hit_motifs ballet_hit_curl"
)
STUDY.R10 = currentCommonStudy(
	"R10",
	"normal_shade heavy_shade boss_shade gaze_eye gaze_hex scald_shape scald_motifs steam_cloud steam_ring steam_target_shape steam_target_motifs grudge_eye grudge_hex omen_cast_pulse omen_cast_motifs omen_target_eye omen_target_hex"
)
STUDY.R11 = currentCommonStudy(
	"R11",
	"normal_note heavy_note boss_note heavy_drop_chevrons heavy_drop_ring heavy_target_shape heavy_target_motifs heavy_target_note well_ring well_pull well_haze weight_chevrons weight_ring crescendo_shape crescendo_motifs crescendo_note finale_cast_pulse finale_cast_motifs finale_target_shape finale_target_motifs finale_target_note"
)
STUDY.R12 = currentCommonStudy(
	"R12",
	"normal_canopy heavy_canopy boss_canopy throw_shape throw_motifs throw_canopy skewer_shape skewer_motifs skewer_canopy return_shape return_motifs shelter_canopy shelter_drips ghosts_cast_pulse ghosts_cast_motifs ghosts_hit_shape ghosts_hit_motifs ghosts_hit_canopy rain_canopy rain_drops rain_splash"
)
local function currentRareStudy(id, identity)
	local prefix = id:lower()
	return {
		ids = "flight_core flight_tail flight_chips shot_fl_ribbon impact impact_wave impact_chips "
			.. "impact_heavy impact_wave_heavy impact_chips_heavy impact_boss impact_wave_boss impact_chips_boss "
			.. prefix
			.. "_mg_ring "
			.. prefix
			.. "_mg_motes "
			.. prefix
			.. "_sm_glow "
			.. prefix
			.. "_sm_motes "
			.. identity,
		extra = "",
	}
end
STUDY.R13 = currentRareStudy(
	"R13",
	"idle_embers idle_oath fire_tip fire_flecks piercing_arrow_line piercing_arrow_tip piercing_arrow_drops piercing_follow_line piercing_follow_tip piercing_follow_drops charged_arrow_line charged_arrow_tip charged_arrow_drops blood_pool_floor blood_pool_rim pool_drops comet_charge comet_flare comet_fragments comet_hit_line comet_hit_tip comet_hit_drops"
)
STUDY.R14 = currentRareStudy(
	"R14",
	"idle_dust idle_shadow fire_seal fire_star fire_flecks drop_floor drop_rim drop_mist hush_seal hush_star hush_flecks dim_seal dim_star dim_flecks fold_seal fold_star fold_flecks wide_floor wide_rim wide_mist nightfall_cast_seal nightfall_cast_star nightfall_cast_flecks nightfall_field_floor nightfall_field_rim nightfall_field_mist"
)
STUDY.R15 = currentRareStudy(
	"R15",
	"idle_ticks idle_rhythm fire_clap fire_clap_back fire_pulse fire_chips clap_chain_clap clap_chain_clap_back clap_chain_pulse clap_chain_chips swap_pair_ring swap_pair_echo swap_pair_echo_back swap_pair_flecks again_pair_ring again_pair_echo again_pair_echo_back again_pair_flecks row_slide_ring row_slide_echo row_slide_echo_back row_slide_flecks slam_chain_clap slam_chain_clap_back slam_chain_pulse slam_chain_chips encore_pair_ring encore_pair_echo encore_pair_echo_back encore_pair_flecks"
)
STUDY.R16 = currentRareStudy(
	"R16",
	"idle_coin_glints idle_coin_ring fire_strike fire_shock fire_fragments vow_cost_coin vow_cost_oath vow_cost_coins vow_strike_strike vow_strike_shock vow_strike_fragments tithe_coin tithe_oath tithe_coins forfeit_cost_coin forfeit_cost_oath forfeit_cost_coins forfeit_strike_strike forfeit_strike_shock forfeit_strike_fragments"
)
STUDY.R09.extra = "motif_fl_ribbon bind_left bind_right"
STUDY.R10.extra = "motif_fl_ribbon omen_eye"
STUDY.R11.extra = "motif_fl_ribbon"
STUDY.R12.extra = "motif_fl_ribbon shelter_dome"
STUDY.R14.extra = "idle_mist nightfall_veil"
STUDY.R16.extra = "forfeit_ray vow_return_strike vow_return_shock vow_return_fragments"
-- Ripple now has its own moves while the temporary copies keep the original study.
STUDY.C06 = table.clone(STUDY.C06)
STUDY.C06.ids = STUDY.C06.ids:gsub(" proc_badge", "")
STUDY.C06.extra ..= " ribbon_ripple ribbon_spray undertow_current undertow_mist squall_flake squall_shards whirlpool_current whirlpool_wake"
for _, id in { "L05", "L06", "L07", "L08", "S01", "S02" } do -- SECRET identity profiles (tests/luau/dicevfx_lms_secret.spec.luau) / LEG_B identity profiles: new layer ids, no study set (tests/luau/dicevfx_lms_legb.spec.luau)
	STUDY[id] = nil
end
for key in STUDY do
	if key:sub(1, 1) == "X" then
		STUDY[key] = nil
	end
end

for id, study in STUDY do
	local profile = require(Effects.Dice.Profiles[id])
	local okClip, clips = pcall(function() -- emitter-only dice have no clips
		return require(Effects.Dice.ClipData[id])
	end)
	if not okClip then
		clips = {}
	end

	test(id .. ": validates on every tier", function()
		expectEq(Logic.validate(id, profile), nil)
	end)

	test(id .. ": layer ids = study ids (+ declared extras), none missing", function()
		local want = {}
		for w in (study.ids .. " " .. study.extra):gmatch("%S+") do
			want[w] = true
		end
		local seen = {}
		each(profile, function(_, beat)
			for _, l in beat.layers do
				expect(want[l.id], "unexpected layer id " .. l.id)
				seen[l.id] = true
			end
		end)
		for w in pairs(want) do
			expect(seen[w] or (study.dropped and study.dropped[w]), "study layer missing: " .. w)
		end
	end)

	test(id .. ": mesh keys exist, clips and tracks exist", function()
		each(profile, function(name, beat)
			if beat.clip then
				expect(clips[beat.clip], name .. ": no clip " .. beat.clip)
			end
			for _, l in beat.layers do
				if l.mesh then
					expect(FxMeshes[l.mesh], name .. ": mesh " .. l.mesh)
				end
				if l.clip_track then
					expect(clips[beat.clip].Tracks[l.clip_track], name .. ": track " .. l.clip_track)
				end
			end
		end)
	end)
end

test("Common move accents follow each victim, control direction and merge motif", function()
	local function layer(id, key)
		local found
		each(require(Effects.Dice.Profiles[id]), function(_, beat)
			for _, l in beat.layers do
				if l.id == key then
					found = l
				end
			end
		end)
		expect(found, id .. " missing " .. key)
		return found
	end
	local moves = require(Effects.Dice.DiceMoves)
	for _, route in { { "C06", "ribbon" }, { "C10", "sweep" }, { "C10", "bounce" } } do
		local step = moves.steps(route[1], route[2])[1]
		expectEq(step.from, "chain", route[2] .. " routes an endpoint pair to RippleRibbon")
	end
	expectEq(layer("C12", "crush_zone_pulse").texture, "FxTex_RingThin")
	expectEq(layer("R05", "fog_mark").anchor, "enemy")
	expectEq(layer("R06", "numb_lock").texture, "FxTex_CK_Chain")
	expectEq(layer("C12", "snatch_ring").emit_dir, "Bottom")
	expectEq(layer("C12", "snatch_lower").emit_dir, "Top")
	expectEq(layer("C12", "crush_zone_echo").start_ms, 500)
	expectEq(layer("C13", "rain_slip").emit_dir, "Bottom")
	expectEq(layer("C20", "rain_nail").emit_dir, "Bottom")
	expect(layer("C15", "c15_merge_ring").rot_speed[1] * layer("C15", "c15_merge_violet").rot_speed[1] < 0)
	expectEq(layer("C19", "c19_merge_cross").texture, "FxTex_KA_Plus")
	expect(layer("C18", "spin_first").rot_speed[1] > 0)
	expectEq(layer("R08", "bite_jaws").emit_dir, "Bottom")
	expectEq(layer("R08", "bite_lower").emit_dir, "Top")
end)

-- L07 remains emitter-first. A small full-quality geometry allowance supports animated talismans and seals.
test("L07: emitter-first layer mix", function()
	local profile = require(Effects.Dice.Profiles.L07)
	local total, first, meshes = 0, 0, 0
	each(profile, function(_, beat)
		for _, l in beat.layers do
			total += 1
			if l.kind == "mesh" then
				meshes += 1
				expect(l.tier == "full" and l.id:match("^grand_"), l.id .. " optional geometry")
			elseif l.kind ~= "light" and l.kind ~= "badge" then
				first += 1
			end
		end
	end)
	expect(meshes <= 12, ("optional meshes %d/12"):format(meshes))
	expect(first / total >= 0.75, ("emitter-first share %d/%d"):format(first, total))
end)

test("L07: chips and ticks never span exactly 90 degrees (W-154)", function()
	local profile = require(Effects.Dice.Profiles.L07)
	each(profile, function(_, beat)
		for _, l in beat.layers do
			if l.texture == "FxTex_Chip" or l.texture == "FxTex_TickRing" then
				local r = l.rot
				expect(r == nil or r[2] - r[1] ~= 90, l.id .. ": a 90 degree rot span reads as a plus")
			end
		end
	end)
end)

-- Schema-2 emitter pass-through fields: squash, rot, rot_speed, orient (pure logic).
local function passProfile(extra)
	local layer = {
		id = "chip",
		role = "SPARKS",
		kind = "emitter",
		tier = "low",
		texture = "FxTex_SoftGlow",
		start_ms = 0,
		dur_ms = 300,
		curves = { size = "linear", alpha = "linear" },
		colors = { "#FFFFFF" },
		size_studs = { 1, 1, 1 },
		count = 4,
	}
	for k, v in extra do
		layer[k] = v
	end
	return {
		schema = 2,
		id = "C01",
		name = "t",
		palette = { hot = "#FFFFFF", mid = "#888888", cool = "#000000" },
		beats = { idle = { dur_ms = 400, layers = { layer } } },
	}
end

test("passthrough: valid fields validate and reach the emitter layer", function()
	local p = passProfile({ squash = 0.45, rot = { 0, 90 }, rot_speed = { 90, 220 }, orient = "VelocityParallel" })
	expectEq(Logic.validate("C01", p), nil)
	local phase = Logic.toPhase(p.beats.idle, "Full", false, {})
	local l = phase.layers.chip
	expectEq(l.squash, 0.45)
	expectEq(l.rotation[2], 90)
	expectEq(l.rotSpeed[1], 90)
	expectEq(l.orientation, "VelocityParallel")
end)

test("passthrough: omitted fields stay nil", function()
	local phase = Logic.toPhase(passProfile({}).beats.idle, "Full", false, {})
	local l = phase.layers.chip
	expectEq(l.squash, nil)
	expectEq(l.rotation, nil)
	expectEq(l.rotSpeed, nil)
	expectEq(l.orientation, nil)
end)

test("passthrough: invalid values are rejected", function()
	local cases = {
		{ squash = "x" },
		{ squash = 3 },
		{ rot = 5 },
		{ rot = { 90, 0 } },
		{ rot = { 0 } },
		{ rot_speed = { 0, 9999 } },
		{ rot_speed = { "a", 1 } },
		{ orient = "Sideways" },
	}
	for _, bad in cases do
		expect(Logic.validate("C01", passProfile(bad)) ~= nil, "accepted " .. next(bad))
	end
end)

test("passthrough2: locked_to_part, size_start, light_emission, shape levers, speed_range", function()
	local p = passProfile({
		locked_to_part = true,
		size_start = 0.5,
		light_emission = 0.4,
		shape = "Disc",
		shape_style = "Surface",
		shape_in_out = "Inward",
		shape_partial = 0.5,
		yaw = 90,
		arc_start = 120,
		speed_range = { 2, 6 },
	})
	expectEq(Logic.validate("C01", p), nil)
	local l = Logic.toPhase(p.beats.idle, "Full", false, {}).layers.chip
	expectEq(l.lockedToPart, true)
	expectEq(l.lightEmission, 0.4)
	expectEq(l.size[1][2], 0.5)
	expectEq(l.shape, "Disc")
	expectEq(l.shapeStyle, "Surface")
	expectEq(l.shapeInOut, "Inward")
	expectEq(l.shapePartial, 0.5)
	expectEq(l.yaw, 90)
	expectEq(l.arcStart, 120)
	expectEq(l.speed[2], 6)
end)

test("passthrough2: flipbook passes through and is validated", function()
	local fb = { layout = "Grid2x2", mode = "Loop", fps = 16 }
	expectEq(Logic.validate("C01", passProfile({ flipbook = fb })), nil)
	expectEq(Logic.toPhase(passProfile({ flipbook = fb }).beats.idle, "Full", false, {}).layers.chip.flipbook, fb)
	expectEq(Logic.toPhase(passProfile({}).beats.idle, "Full", false, {}).layers.chip.flipbook, nil)
	for _, bad in { { layout = "Grid3x3", mode = "Loop", fps = 12 }, { layout = "Grid2x2", mode = "Loop" }, "x" } do
		expect(Logic.validate("C01", passProfile({ flipbook = bad })) ~= nil, "accepted bad flipbook")
	end
end)

test("passthrough2: omitted keep defaults, invalid rejected", function()
	local l = Logic.toPhase(passProfile({}).beats.idle, "Full", false, {}).layers.chip
	expectEq(l.lockedToPart, nil)
	expectEq(l.shape, nil)
	expectEq(l.size[1][2], 0)
	expectEq(l.lightEmission, 1)
	local cases = {
		{ locked_to_part = "yes" },
		{ size_start = -1 },
		{ size_start = 41 },
		{ light_emission = 2 },
		{ shape = "Cone" },
		{ shape_style = "x" },
		{ shape_in_out = 1 },
		{ shape_partial = 2 },
		{ yaw = 400 },
		{ arc_start = "a" },
		{ speed_range = { 5, 1 } },
		{ speed_range = { 1 } },
	}
	for _, bad in cases do
		expect(Logic.validate("C01", passProfile(bad)) ~= nil, "accepted " .. next(bad))
	end
end)

test("passthrough3: direction, motion, keypoint and carrier keys reach the emitter layer", function()
	local p = passProfile({
		emit_dir = "Front",
		accel = { 0, 5, 0 },
		drag = 2,
		z_offset = 0.5,
		velocity_inherit = 0.5,
		orient = "FacingCameraWorldUp",
		size_keys = { { 0, 0 }, { 0.5, 2 }, { 1, 0 } },
		alpha_keys = { { 0, 1 }, { 1, 0 } },
		squash_keys = { { 0, 0 }, { 1, -0.5 } },
		color_keys = { { 0, "#FF0000" }, { 1, "#0000FF" } },
		att_angles = { 0, 0, -14 },
		att_offset = { 0, 0.3, 0 },
		aim = true,
		upright = true,
	})
	expectEq(Logic.validate("C01", p), nil)
	local l = Logic.toPhase(p.beats.idle, "Full", false, {}).layers.chip
	expectEq(l.emissionDirection, "Front")
	expectEq(l.drag, 2)
	expectEq(l.zOffset, 0.5)
	expectEq(l.velocityInheritance, 0.5)
	expectEq(l.orientation, "FacingCameraWorldUp")
	expectEq(l.size[2][2], 2)
	expectEq(#l.transparency, 2)
	expectEq(l.squash[2][2], -0.5)
	expectEq(#l.color, 2)
	expectEq(l.attAngles[3], -14)
	expectEq(l.attOffset[2], 0.3)
	expectEq(l.aim, true)
	expectEq(l.upright, true)
end)

test("passthrough3: omitted stay nil, invalid rejected", function()
	local l = Logic.toPhase(passProfile({}).beats.idle, "Full", false, {}).layers.chip
	for _, f in
		{ "emissionDirection", "accel", "drag", "velocityInheritance", "attAngles", "attOffset", "aim", "upright" }
	do
		expectEq(l[f], nil)
	end
	local cases = {
		{ emit_dir = "Up" },
		{ accel = { 0, 99, 0 } },
		{ accel = { 0, 0 } },
		{ drag = 21 },
		{ z_offset = 6 },
		{ velocity_inherit = 2 },
		{ size_keys = { { 0, 0 } } },
		{ size_keys = { { 0, 0 }, { 0.5, 41 }, { 1, 0 } } },
		{ size_keys = { { 0, 0 }, { 0.6, 1 }, { 0.5, 1 }, { 1, 0 } } },
		{ size_keys = { { 0.1, 0 }, { 1, 1 } } },
		{ alpha_keys = { { 0, 2 }, { 1, 0 } } },
		{ squash_keys = { { 0, -3 }, { 1, 0 } } },
		{ color_keys = { { 0, "red" }, { 1, "#000000" } } },
		{ att_angles = { 0, 0, 200 } },
		{ att_offset = { 0, 7, 0 } },
		{ aim = "yes" },
		{ upright = 1 },
	}
	for _, bad in cases do
		expect(Logic.validate("C01", passProfile(bad)) ~= nil, "accepted " .. next(bad))
	end
end)

-- S03 Revenant and S04 Sanguine (overhaul profiles): tests/luau/dicevfx_w1_secrets.spec.luau

-- r11 needle rule: a VelocityParallel sprite points its bright head along the particle velocity and spans +-size about its
-- attachment. Aimed trails therefore emit Front (head toward the shot) with att_offset z (= behind) of about size x (0.85 - 0.75 x squash) (measured: half-length grows as squash goes negative), capped at the schema's 6.
test(
	"flight trails: aimed Streak sprites emit Front and sit a half-length behind the head (no forward needle)",
	function()
		local native = { C02 = true, C03 = true, C05 = true }
		for _, id in { "C02", "C03", "C05", "C06", "C07", "C09", "L04", "L06", "R02", "M01", "M02" } do
			local n = 0
			for _, l in require(Effects.Dice.Profiles[id]).beats.flight.layers do
				if native[id] and l.kind == "trail" and l.role == "TRAIL" then
					n += 1
					expect(l.lifetime > 0 and l.size_studs[1] > 0, id .. " has a visible carrier trail")
				end
				if l.aim and l.orient == "VelocityParallel" and l.att_offset and l.att_offset[3] > 0.5 then
					n += 1
					expect(
						l.emit_dir ~= "Back",
						id .. " " .. l.id .. " emits Back: sprite head would point behind the shot"
					)
					local size = l.size_start or (l.size_studs and l.size_studs[1]) or 0
					for _, k in l.size_keys or {} do
						size = math.max(size, k[2])
					end
					expect(
						l.texture:find("StreakRev")
							or l.att_offset[3]
								>= math.min(6, size * (0.85 - 0.75 * math.min(l.squash or 0, 0)) * 0.95),
						id .. " " .. l.id .. " att_offset z too small: tip ahead of the head"
					)
				end
			end
			expect(n > 0, id .. " has no aimed or carrier trail layer")
		end
	end
)

-- M04 idle (orbs on a figure-8 clip, Low / reduced rules): tests/luau/dicevfx_lms_mythic.spec.luau
local Quality = require(Effects.Dice.Quality)
local FxAnimLogic = require(Effects.Dice.FxAnimLogic)

test("pointOf: lookAt accepts parts and bare Vector3 points (crit sweep passed Vector3)", function()
	local v = Vector3.new(1, 2, 3)
	expect(Logic.pointOf(v) == v, "Vector3 passes through")
	expect(Logic.pointOf({ Position = v }) == v, "part reads Position")
end)
