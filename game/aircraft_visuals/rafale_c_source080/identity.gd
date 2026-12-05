extends RefCounted
# Exact saved-source/export binding. External normal-route admission is separate.
const DATA: Dictionary = {
	"aircraft_id": "rafale_c",
	"source_blend_sha256": "a79ddf36593dbce90d4ef725a95297a1b125a65bb9aafdb8a2ff1fed4ecb75bd",
	"source_blend_path": "design_v06/fighter_master080/rafale_c/rafale_c_master080.blend",
	"exporter_sha256": "c1be7e4ab94ff99c2c1176a5a8b1f12751d08b5d645b6e18b6eb028edfa87ed6",
	"exporter_path": "design_v06/fighter_master080/export_fighter_master080.py",
	"manifest_sha256": "a85cbdb22879f3b620b0f34715aee20c33ada01bfa36e7ff9b7c4974bcfc6ec6",
	"export_groups": [
		"fuselage",
		"glazing",
		"interior",
		"fin",
		"wing_left",
		"engine_left",
		"canard_left",
		"elevon_left_0",
		"elevon_left_1",
		"wing_right",
		"engine_right",
		"canard_right",
		"elevon_right_0",
		"elevon_right_1",
		"rudder",
		"stick",
		"throttle",
		"gear_left",
		"gear_right",
		"gear_nose",
		"nav_wing_left",
		"nav_wing_right",
		"nav_tail_vertical"
	],
	"optical_shader_sha256": "7375d41e04f3695a9344aadb8963911f670389d6ff8dc767400b72b841c496ca",
	"mechanical_snapshot": {
		"physical_contract": {
			"reference_id": "rafale_c",
			"geometry_revision": 1,
			"physics_revision": 1,
			"length": 15.3,
			"wingspan": 10.9,
			"height": 5.3,
			"cockpit_eye_game_xyz": [
				0,
				1.0,
				-3.92
			],
			"cockpit_pitch_rad": -0.2,
			"support_ids": [
				"gear_left",
				"gear_right",
				"gear_nose"
			],
			"legacy_contract_source_sha256": "35aeb0827a750d310da6b86616c1bb615f524a4deb554b4eec6720fc883967af",
			"no_physics_changes": true
		},
		"primary_controls": [
			{
				"group": "canard_left",
				"kind": "canard",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"pitch_gain": 0.28,
				"roll_gain": 0.09,
				"damage_component": "canard_left"
			},
			{
				"group": "elevon_left_0",
				"kind": "elevon",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"pitch_gain": -0.2,
				"roll_gain": 0.18,
				"flap_gain": 0.055
			},
			{
				"group": "elevon_left_1",
				"kind": "elevon",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"pitch_gain": -0.2,
				"roll_gain": 0.18,
				"flap_gain": 0.055
			},
			{
				"group": "canard_right",
				"kind": "canard",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"pitch_gain": 0.28,
				"roll_gain": -0.09,
				"damage_component": "canard_right"
			},
			{
				"group": "elevon_right_0",
				"kind": "elevon",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"pitch_gain": -0.2,
				"roll_gain": -0.18,
				"flap_gain": 0.055
			},
			{
				"group": "elevon_right_1",
				"kind": "elevon",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"pitch_gain": -0.2,
				"roll_gain": -0.18,
				"flap_gain": 0.055
			},
			{
				"group": "rudder",
				"kind": "rudder",
				"axis_game_xyz": [
					0,
					1,
					0
				],
				"yaw_gain": 0.29
			},
			{
				"group": "stick",
				"kind": "cockpit_stick",
				"pitch_gain": 0.22,
				"roll_gain": -0.25
			},
			{
				"group": "throttle",
				"kind": "cockpit_throttle",
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"travel_m": 0.24
			}
		],
		"gear": [
			{
				"id": "gear_left",
				"runtime_parent": "gear_left",
				"origin_game_xyz": [
					-1.440000057220459,
					-0.4300000071525574,
					1.1799999475479126
				],
				"wheel_center_game_xyz": [
					-1.440000057220459,
					-1.2799999713897705,
					1.1799999475479126
				],
				"wheel_radius_m": 0.37,
				"motion": "legacy_translation",
				"retraction_translation_m": 1.65,
				"visual_nose_tires": 1,
				"visual_retraction": {
					"authority": "source-authored approximate visual fold; physical root law unchanged",
					"axis_game_xyz": [
						0,
						0,
						1
					],
					"angle_retracted_rad": 1.5707963267948966,
					"cancel_parent_translation_m": 1.65,
					"fixed_bay_roof_owner": "fuselage",
					"parked_mesh_unchanged": true
				}
			},
			{
				"id": "gear_right",
				"runtime_parent": "gear_right",
				"origin_game_xyz": [
					1.440000057220459,
					-0.4300000071525574,
					1.1799999475479126
				],
				"wheel_center_game_xyz": [
					1.440000057220459,
					-1.2799999713897705,
					1.1799999475479126
				],
				"wheel_radius_m": 0.37,
				"motion": "legacy_translation",
				"retraction_translation_m": 1.65,
				"visual_nose_tires": 1,
				"visual_retraction": {
					"authority": "source-authored approximate visual fold; physical root law unchanged",
					"axis_game_xyz": [
						0,
						0,
						1
					],
					"angle_retracted_rad": -1.5707963267948966,
					"cancel_parent_translation_m": 1.65,
					"fixed_bay_roof_owner": "fuselage",
					"parked_mesh_unchanged": true
				}
			},
			{
				"id": "gear_nose",
				"runtime_parent": "gear_nose",
				"origin_game_xyz": [
					0.0,
					-0.4300000071525574,
					-4.179999828338623
				],
				"wheel_center_game_xyz": [
					0.0,
					-1.3899999856948853,
					-4.179999828338623
				],
				"wheel_radius_m": 0.26,
				"motion": "legacy_translation",
				"retraction_translation_m": 1.65,
				"visual_nose_tires": 2,
				"visual_retraction": {
					"authority": "source-authored approximate visual fold; physical root law unchanged",
					"axis_game_xyz": [
						1,
						0,
						0
					],
					"angle_retracted_rad": 1.5707963267948966,
					"cancel_parent_translation_m": 1.65,
					"fixed_bay_roof_owner": "fuselage",
					"parked_mesh_unchanged": true
				}
			}
		],
		"live_displays": [
			{
				"name": "CentralHeadLevelDisplay",
				"position_game_xyz": [
					0,
					0.49,
					-4.684
				],
				"size_m": [
					0.23,
					0.23
				],
				"uv_scale": [
					0.3333333333333333,
					1,
					1
				],
				"uv_offset": [
					0.0,
					0,
					0
				],
				"viewport_size": [
					1536,
					512
				],
				"canvas_script": "res://aircraft_visuals/family_instrument_display.gd"
			},
			{
				"name": "LeftLateralDisplay",
				"position_game_xyz": [
					-0.285,
					0.3,
					-4.684
				],
				"size_m": [
					0.19,
					0.18
				],
				"uv_scale": [
					0.3333333333333333,
					1,
					1
				],
				"uv_offset": [
					0.3333333333333333,
					0,
					0
				],
				"viewport_size": [
					1536,
					512
				],
				"canvas_script": "res://aircraft_visuals/family_instrument_display.gd"
			},
			{
				"name": "RightLateralDisplay",
				"position_game_xyz": [
					0.285,
					0.3,
					-4.684
				],
				"size_m": [
					0.19,
					0.18
				],
				"uv_scale": [
					0.3333333333333333,
					1,
					1
				],
				"uv_offset": [
					0.6666666666666666,
					0,
					0
				],
				"viewport_size": [
					1536,
					512
				],
				"canvas_script": "res://aircraft_visuals/family_instrument_display.gd"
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
					-5.41,
					0.04,
					2.84
				],
				"diameter_m": 0.04,
				"material": "red",
				"source_object": "SourceNavigation_wing_left"
			},
			{
				"group": "nav_wing_right",
				"component": "wing_right",
				"position_game_xyz": [
					5.41,
					0.04,
					2.84
				],
				"diameter_m": 0.04,
				"material": "green",
				"source_object": "SourceNavigation_wing_right"
			},
			{
				"group": "nav_tail_vertical",
				"component": "tail_vertical",
				"position_game_xyz": [
					0,
					3.6,
					5.31
				],
				"diameter_m": 0.035,
				"material": "white",
				"source_object": "SourceNavigation_tail_vertical"
			}
		],
		"runtime_only_geometry": [
			"CentralHeadLevelDisplay",
			"LeftLateralDisplay",
			"RightLateralDisplay"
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
				"runtime_parent": "ExteriorGlazing",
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
				"runtime_parent": "OccupiedInterior",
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
			"fin": {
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
			"canard_left": {
				"runtime_parent": "canard_left",
				"pivot_game_xyz": [
					-0.86,
					0.47,
					-2.63
				],
				"attach_offset_game_xyz": [
					0.86,
					-0.47,
					2.63
				],
				"runtime_node": "PitchRollHinge"
			},
			"elevon_left_0": {
				"runtime_parent": "wing_left",
				"pivot_game_xyz": [
					-1.1441,
					0.025,
					3.9663000000000004
				],
				"attach_offset_game_xyz": [
					1.1441,
					-0.025,
					-3.9663000000000004
				]
			},
			"elevon_left_1": {
				"runtime_parent": "wing_left",
				"pivot_game_xyz": [
					-3.0887,
					0.025,
					3.5841000000000003
				],
				"attach_offset_game_xyz": [
					3.0887,
					-0.025,
					-3.5841000000000003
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
			"canard_right": {
				"runtime_parent": "canard_right",
				"pivot_game_xyz": [
					0.86,
					0.47,
					-2.63
				],
				"attach_offset_game_xyz": [
					-0.86,
					-0.47,
					2.63
				],
				"runtime_node": "PitchRollHinge"
			},
			"elevon_right_0": {
				"runtime_parent": "wing_right",
				"pivot_game_xyz": [
					1.1441,
					0.025,
					3.9663000000000004
				],
				"attach_offset_game_xyz": [
					-1.1441,
					-0.025,
					-3.9663000000000004
				]
			},
			"elevon_right_1": {
				"runtime_parent": "wing_right",
				"pivot_game_xyz": [
					3.0887,
					0.025,
					3.5841000000000003
				],
				"attach_offset_game_xyz": [
					-3.0887,
					-0.025,
					-3.5841000000000003
				]
			},
			"rudder": {
				"runtime_parent": "tail_vertical",
				"pivot_game_xyz": [
					0,
					0.61,
					5.67
				],
				"attach_offset_game_xyz": [
					-0.0,
					-0.61,
					-5.67
				]
			},
			"stick": {
				"runtime_parent": "OccupiedInterior",
				"pivot_game_xyz": [
					0.39,
					0.24,
					-4.29
				],
				"attach_offset_game_xyz": [
					-0.39,
					-0.24,
					4.29
				]
			},
			"throttle": {
				"runtime_parent": "OccupiedInterior",
				"pivot_game_xyz": [
					-0.4,
					0.25,
					-4.43
				],
				"attach_offset_game_xyz": [
					0.4,
					-0.25,
					4.43
				]
			},
			"gear_left": {
				"runtime_parent": "gear_left",
				"pivot_game_xyz": [
					-1.440000057220459,
					-0.4300000071525574,
					1.1799999475479126
				],
				"attach_offset_game_xyz": [
					1.440000057220459,
					0.4300000071525574,
					-1.1799999475479126
				],
				"runtime_node": "SourceGear_left"
			},
			"gear_right": {
				"runtime_parent": "gear_right",
				"pivot_game_xyz": [
					1.440000057220459,
					-0.4300000071525574,
					1.1799999475479126
				],
				"attach_offset_game_xyz": [
					-1.440000057220459,
					0.4300000071525574,
					-1.1799999475479126
				],
				"runtime_node": "SourceGear_right"
			},
			"gear_nose": {
				"runtime_parent": "gear_nose",
				"pivot_game_xyz": [
					0.0,
					-0.4300000071525574,
					-4.179999828338623
				],
				"attach_offset_game_xyz": [
					-0.0,
					0.4300000071525574,
					4.179999828338623
				],
				"runtime_node": "SourceGear_nose"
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
