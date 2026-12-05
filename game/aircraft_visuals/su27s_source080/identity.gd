extends RefCounted
# Exact saved-source/export binding. External normal-route admission is separate.
const DATA: Dictionary = {
	"aircraft_id": "su27s",
	"source_blend_sha256": "fb62deaeb1d9057da34244b7c69b0920c898711b693edb4cff41688ce1e365f2",
	"source_blend_path": "design_v06/fighter_master080/su27s/su27s_master080.blend",
	"exporter_sha256": "c1be7e4ab94ff99c2c1176a5a8b1f12751d08b5d645b6e18b6eb028edfa87ed6",
	"exporter_path": "design_v06/fighter_master080/export_fighter_master080.py",
	"manifest_sha256": "8a21ce160f048e65a683620d70dae8f78d8ba7cf352f8563b58cc5234ceeb4b2",
	"export_groups": [
		"fuselage",
		"glazing",
		"interior",
		"cockpit",
		"seat",
		"engine_left",
		"engine_right",
		"wing_left",
		"wing_right",
		"fin_left",
		"fin_right",
		"flaperon_left",
		"flaperon_right",
		"rudder_left",
		"tailplane_left",
		"rudder_right",
		"tailplane_right",
		"gear_left",
		"gear_left_door_0",
		"gear_left_door_1",
		"gear_right",
		"gear_right_door_0",
		"gear_right_door_1",
		"gear_nose",
		"gear_nose_door_0",
		"gear_nose_door_1",
		"stick",
		"throttle",
		"hud_combiner",
		"nav_wing_left",
		"nav_wing_right",
		"nav_tail_vertical"
	],
	"optical_shader_sha256": "7375d41e04f3695a9344aadb8963911f670389d6ff8dc767400b72b841c496ca",
	"mechanical_snapshot": {
		"physical_contract": {
			"reference_id": "su27s",
			"reference_variant": "Su-27S / Su-27SK basic land-based single-seat, clean unarmed exterior",
			"length": 21.9,
			"overall_length": 21.9,
			"wingspan": 14.7,
			"height": 5.9,
			"horizontal_tail_span": 9.1,
			"nose_z": -11.7,
			"tail_z": 10.2,
			"gear_height": 2.1,
			"cockpit_eye": [
				0,
				1.2,
				-5.82
			],
			"cockpit_pitch": -0.13,
			"exit": [
				-1.55,
				-0.45,
				-5.82
			],
			"exhaust_centers": [
				[
					-1.55,
					-0.48,
					9.005
				],
				[
					1.55,
					-0.48,
					9.005
				]
			],
			"fixed_nozzle_petals_per_engine": 24,
			"geometry_revision": 1,
			"physics_revision": 1,
			"save_outer_revision": 2,
			"save_model_revision": 3,
			"physics_changes": false,
			"collision_changes": false,
			"complete_contract_authority": "game/aircraft_visuals/su27s_aircraft.gd and su27s_profile.gd frozen snapshot"
		},
		"primary_controls": [
			{
				"group": "flaperon_left",
				"kind": "flaperon",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"roll_gain": 0.12,
				"pitch_gain": 0,
				"flap_gain": 0.14,
				"pivot_game_xyz": [
					-3,
					0.01,
					4.01
				]
			},
			{
				"group": "flaperon_right",
				"kind": "flaperon",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"roll_gain": -0.12,
				"pitch_gain": 0,
				"flap_gain": 0.14,
				"pivot_game_xyz": [
					3,
					0.01,
					4.01
				]
			},
			{
				"group": "rudder_left",
				"kind": "rudder",
				"axis_game_xyz": [
					0,
					1,
					0
				],
				"yaw_gain": 0.27,
				"roll_gain": 0,
				"pitch_gain": 0,
				"flap_gain": 0
			},
			{
				"group": "tailplane_left",
				"kind": "tailplane",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"roll_gain": 0.1,
				"pitch_gain": -0.28,
				"flap_gain": 0
			},
			{
				"group": "rudder_right",
				"kind": "rudder",
				"axis_game_xyz": [
					0,
					1,
					0
				],
				"yaw_gain": 0.27,
				"roll_gain": 0,
				"pitch_gain": 0,
				"flap_gain": 0
			},
			{
				"group": "tailplane_right",
				"kind": "tailplane",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"roll_gain": -0.1,
				"pitch_gain": -0.28,
				"flap_gain": 0
			},
			{
				"group": "gear_left_door_0",
				"kind": "gear_door",
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"extension_gain": -2.7,
				"extension_smoothstep": [
					0,
					0.45
				],
				"gear_id": "gear_left",
				"roll_gain": 0,
				"pitch_gain": 0,
				"flap_gain": 0
			},
			{
				"group": "gear_left_door_1",
				"kind": "gear_door",
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"extension_gain": -2.7,
				"extension_smoothstep": [
					0,
					0.45
				],
				"gear_id": "gear_left",
				"roll_gain": 0,
				"pitch_gain": 0,
				"flap_gain": 0
			},
			{
				"group": "gear_right_door_0",
				"kind": "gear_door",
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"extension_gain": -2.7,
				"extension_smoothstep": [
					0,
					0.45
				],
				"gear_id": "gear_right",
				"roll_gain": 0,
				"pitch_gain": 0,
				"flap_gain": 0
			},
			{
				"group": "gear_right_door_1",
				"kind": "gear_door",
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"extension_gain": -2.7,
				"extension_smoothstep": [
					0,
					0.45
				],
				"gear_id": "gear_right",
				"roll_gain": 0,
				"pitch_gain": 0,
				"flap_gain": 0
			},
			{
				"group": "gear_nose_door_0",
				"kind": "gear_door",
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"extension_gain": -1.27,
				"extension_smoothstep": [
					0,
					0.45
				],
				"gear_id": "gear_nose",
				"roll_gain": 0,
				"pitch_gain": 0,
				"flap_gain": 0
			},
			{
				"group": "gear_nose_door_1",
				"kind": "gear_door",
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"extension_gain": -1.27,
				"extension_smoothstep": [
					0,
					0.45
				],
				"gear_id": "gear_nose",
				"roll_gain": 0,
				"pitch_gain": 0,
				"flap_gain": 0
			},
			{
				"group": "stick",
				"kind": "stick",
				"runtime_driver": "legacy_stick",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"pitch_gain": 0.22,
				"roll_gain": -0.25,
				"flap_gain": 0
			},
			{
				"group": "throttle",
				"kind": "throttle",
				"runtime_driver": "legacy_collective",
				"travel_game_z": [
					-5.91,
					-5.62
				],
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"pitch_gain": 0,
				"roll_gain": 0,
				"flap_gain": 0
			}
		],
		"gear": [
			{
				"id": "gear_left",
				"pivot_game_xyz": [
					-2.119999885559082,
					-1.0,
					1.600000023841858
				],
				"wheel_center_game_xyz": [
					-2.119999885559082,
					-1.6200000047683716,
					1.600000023841858
				],
				"radius_m": 0.48,
				"half_width_m": 0.135,
				"source_groups": {
					"rigid": "gear_left",
					"doors": [
						"gear_left_door_0",
						"gear_left_door_1"
					]
				},
				"translation_game_xyz": [
					0,
					2.1,
					0
				],
				"kinematics": "inherit FamilyAircraft gear translation (1-g)*2.10 only; no078 solver",
				"door_axis_game_xyz": [
					0,
					0,
					1
				]
			},
			{
				"id": "gear_right",
				"pivot_game_xyz": [
					2.119999885559082,
					-1.0,
					1.600000023841858
				],
				"wheel_center_game_xyz": [
					2.119999885559082,
					-1.6200000047683716,
					1.600000023841858
				],
				"radius_m": 0.48,
				"half_width_m": 0.135,
				"source_groups": {
					"rigid": "gear_right",
					"doors": [
						"gear_right_door_0",
						"gear_right_door_1"
					]
				},
				"translation_game_xyz": [
					0,
					2.1,
					0
				],
				"kinematics": "inherit FamilyAircraft gear translation (1-g)*2.10 only; no078 solver",
				"door_axis_game_xyz": [
					0,
					0,
					1
				]
			},
			{
				"id": "gear_nose",
				"pivot_game_xyz": [
					0.0,
					-0.6200000047683716,
					-5.050000190734863
				],
				"wheel_center_game_xyz": [
					0.0,
					-1.7400000095367432,
					-5.050000190734863
				],
				"radius_m": 0.36,
				"half_width_m": 0.095,
				"source_groups": {
					"rigid": "gear_nose",
					"doors": [
						"gear_nose_door_0",
						"gear_nose_door_1"
					]
				},
				"translation_game_xyz": [
					0,
					2.1,
					0
				],
				"kinematics": "inherit FamilyAircraft gear translation (1-g)*2.10 only; no078 solver",
				"door_axis_game_xyz": [
					0,
					0,
					1
				]
			}
		],
		"live_displays": [
			{
				"name": "LiveSu27GameDisplay",
				"position_game_xyz": [
					0,
					0.66,
					-6.245
				],
				"size_m": [
					0.216,
					0.22
				],
				"viewport_px": [
					512,
					512
				],
				"runtime_only": true,
				"legacy_local_position": [
					0,
					0.83,
					-6.465
				],
				"legacy_parent_scale": [
					0.8,
					1,
					1
				],
				"legacy_parent_offset": [
					0,
					-0.17,
					0.22
				],
				"mapping_applied_once": true,
				"canvas": "res://aircraft_visuals/family_instrument_display.gd",
				"update_interval_s": 0.12
			}
		],
		"nozzles": [],
		"gear_doors": [],
		"cockpit_controls": [],
		"navigation_lights": [
			{
				"group": "nav_wing_left",
				"component": "wing_left",
				"position_game_xyz": [
					-7.32,
					0.045,
					3.78
				],
				"diameter_m": 0.05,
				"material": "red",
				"source_object": "SourceNavigation_wing_left"
			},
			{
				"group": "nav_wing_right",
				"component": "wing_right",
				"position_game_xyz": [
					7.32,
					0.045,
					3.78
				],
				"diameter_m": 0.05,
				"material": "green",
				"source_object": "SourceNavigation_wing_right"
			},
			{
				"group": "nav_tail_vertical",
				"component": "tail_vertical",
				"position_game_xyz": [
					1.57,
					3.76,
					7.45
				],
				"diameter_m": 0.04,
				"material": "white",
				"source_object": "SourceNavigation_tail_vertical"
			}
		],
		"runtime_only_geometry": [
			"LiveSu27GameDisplay"
		],
		"attachments": {
			"fuselage": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"glazing": {
				"runtime_parent": "glazing",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"interior": {
				"runtime_parent": "interior",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"cockpit": {
				"runtime_parent": "interior",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"seat": {
				"runtime_parent": "interior",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"engine_left": {
				"runtime_parent": "engine_0",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"engine_right": {
				"runtime_parent": "engine_1",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"wing_left": {
				"runtime_parent": "wing_left",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"wing_right": {
				"runtime_parent": "wing_right",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"fin_left": {
				"runtime_parent": "tail_vertical",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"fin_right": {
				"runtime_parent": "tail_vertical",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"flaperon_left": {
				"runtime_parent": "wing_left",
				"pivot_game_xyz": [
					-3,
					0.01,
					4.01
				],
				"attach_offset_game_xyz": [
					3.0,
					-0.01,
					-4.01
				]
			},
			"flaperon_right": {
				"runtime_parent": "wing_right",
				"pivot_game_xyz": [
					3,
					0.01,
					4.01
				],
				"attach_offset_game_xyz": [
					-3.0,
					-0.01,
					-4.01
				]
			},
			"rudder_left": {
				"runtime_parent": "tail_vertical",
				"pivot_game_xyz": [
					-1.59,
					0.55,
					7.62
				],
				"attach_offset_game_xyz": [
					1.59,
					-0.55,
					-7.62
				]
			},
			"tailplane_left": {
				"runtime_parent": "tail_horizontal",
				"pivot_game_xyz": [
					-2.22,
					-0.24,
					7.18
				],
				"attach_offset_game_xyz": [
					2.22,
					0.24,
					-7.18
				]
			},
			"rudder_right": {
				"runtime_parent": "tail_vertical",
				"pivot_game_xyz": [
					1.59,
					0.55,
					7.62
				],
				"attach_offset_game_xyz": [
					-1.59,
					-0.55,
					-7.62
				]
			},
			"tailplane_right": {
				"runtime_parent": "tail_horizontal",
				"pivot_game_xyz": [
					2.22,
					-0.24,
					7.18
				],
				"attach_offset_game_xyz": [
					-2.22,
					0.24,
					-7.18
				]
			},
			"gear_left": {
				"runtime_parent": "gear_left",
				"pivot_game_xyz": [
					-2.119999885559082,
					-1.0,
					1.600000023841858
				],
				"attach_offset_game_xyz": [
					2.119999885559082,
					1.0,
					-1.600000023841858
				]
			},
			"gear_left_door_0": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					-2.32,
					-1.07,
					1.6
				],
				"attach_offset_game_xyz": [
					2.32,
					1.07,
					-1.6
				]
			},
			"gear_left_door_1": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					-1.96,
					-1.07,
					1.6
				],
				"attach_offset_game_xyz": [
					1.96,
					1.07,
					-1.6
				]
			},
			"gear_right": {
				"runtime_parent": "gear_right",
				"pivot_game_xyz": [
					2.119999885559082,
					-1.0,
					1.600000023841858
				],
				"attach_offset_game_xyz": [
					-2.119999885559082,
					1.0,
					-1.600000023841858
				]
			},
			"gear_right_door_0": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					1.6,
					-1.07,
					1.6
				],
				"attach_offset_game_xyz": [
					-1.6,
					1.07,
					-1.6
				]
			},
			"gear_right_door_1": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					1.96,
					-1.07,
					1.6
				],
				"attach_offset_game_xyz": [
					-1.96,
					1.07,
					-1.6
				]
			},
			"gear_nose": {
				"runtime_parent": "gear_nose",
				"pivot_game_xyz": [
					0.0,
					-0.6200000047683716,
					-5.050000190734863
				],
				"attach_offset_game_xyz": [
					-0.0,
					0.6200000047683716,
					5.050000190734863
				]
			},
			"gear_nose_door_0": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					-0.245,
					-0.69,
					-5.05
				],
				"attach_offset_game_xyz": [
					0.245,
					0.69,
					5.05
				]
			},
			"gear_nose_door_1": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					0.0,
					-0.69,
					-5.05
				],
				"attach_offset_game_xyz": [
					-0.0,
					0.69,
					5.05
				]
			},
			"stick": {
				"runtime_parent": "interior",
				"pivot_game_xyz": [
					0,
					0.28,
					-5.99
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.28,
					5.99
				]
			},
			"throttle": {
				"runtime_parent": "interior",
				"pivot_game_xyz": [
					-0.47,
					0.44,
					-5.91
				],
				"attach_offset_game_xyz": [
					0.47,
					-0.44,
					5.91
				]
			},
			"hud_combiner": {
				"runtime_parent": "interior",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					0,
					0,
					0
				]
			},
			"nav_wing_left": {
				"runtime_parent": "wing_left",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"nav_wing_right": {
				"runtime_parent": "wing_right",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			},
			"nav_tail_vertical": {
				"runtime_parent": "tail_vertical",
				"pivot_game_xyz": [
					0,
					0,
					0
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.0,
					-0.0
				]
			}
		}
	}
}
