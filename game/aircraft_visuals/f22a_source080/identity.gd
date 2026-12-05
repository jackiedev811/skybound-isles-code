extends RefCounted
# Exact saved-source/export binding. External normal-route admission is separate.
const DATA: Dictionary = {
	"aircraft_id": "f22a",
	"source_blend_sha256": "53cdbbe974f4040ba211713e96fa156c06d204edd3c2db55affa50f9849c3ed0",
	"source_blend_path": "design_v06/fighter_master080/f22a/f22a_master080.blend",
	"exporter_sha256": "c1be7e4ab94ff99c2c1176a5a8b1f12751d08b5d645b6e18b6eb028edfa87ed6",
	"exporter_path": "design_v06/fighter_master080/export_fighter_master080.py",
	"manifest_sha256": "6b5f40e198ebc180fa237e31c31922d1a2b71289e0291afca272330e2b084b4f",
	"export_groups": [
		"fuselage",
		"glazing",
		"interior",
		"cockpit",
		"seat",
		"intake_left",
		"intake_right",
		"wing_left",
		"wing_right",
		"fin_left",
		"fin_right",
		"engine_left",
		"engine_right",
		"leading_left",
		"flaperon_left",
		"aileron_left",
		"leading_right",
		"flaperon_right",
		"aileron_right",
		"stabilator_left",
		"rudder_left",
		"stabilator_right",
		"rudder_right",
		"nozzle_left",
		"nozzle_right",
		"gear_left",
		"gear_left_door_left",
		"gear_left_door_right",
		"gear_right",
		"gear_right_door_left",
		"gear_right_door_right",
		"gear_nose",
		"gear_nose_door_left",
		"gear_nose_door_right",
		"sidestick",
		"throttle",
		"nav_wing_left",
		"nav_wing_right",
		"nav_tail_horizontal"
	],
	"optical_shader_sha256": "7375d41e04f3695a9344aadb8963911f670389d6ff8dc767400b72b841c496ca",
	"mechanical_snapshot": {
		"physical_contract": {
			"reference_id": "f22a",
			"reference_variant": "F-22A Raptor clean external configuration",
			"reference_geometry_revision": 1,
			"physics_revision": 1,
			"save_outer_version": 2,
			"save_model_version": 3,
			"length": 18.9,
			"wingspan": 13.56,
			"height": 5.08,
			"horizontal_tail_span": 8.84,
			"nose_z": -10.8,
			"tail_z": 8.1,
			"gear_height": 2.1,
			"cockpit_eye": [
				0,
				1.13,
				-5.72
			],
			"cockpit_pitch_rad": -0.13,
			"cabin_bounds_origin": [
				-0.08,
				1.09,
				-5.8
			],
			"cabin_bounds_size": [
				0.16,
				0.08,
				0.16
			],
			"cabin_entry": [
				0,
				1.13,
				-5.72
			],
			"door_exit": [
				-1.8,
				-0.45,
				-5.75
			],
			"support_order": [
				"gear_left",
				"gear_right",
				"gear_nose"
			],
			"engine_count": 2,
			"physics_changes": false,
			"collision_changes": false,
			"cg_rebase": false,
			"preserve_complete_runtime_contract": true,
			"frozen_legacy_visual_sha256": "1f3d7c95b524bc2390cd40909da320efdfd68aa0a65fdacfe526218ef712d361",
			"frozen_profile_sha256": "c1972d295bc5612fe835e6616687326b5055cfc8e1e5ddc68727aab2c704815a",
			"frozen_exhaust_sha256": "32c7f61354a5fb3de1924cdc03ae0bdb4fdafa14c512d63198864d913843ab11",
			"contract_authority": "Preserve complete baseline geometry, collision, profile and save dictionaries; this source metadata is not a replacement physics contract."
		},
		"primary_controls": [
			{
				"export": "leading_left",
				"kind": "leading_edge_flap",
				"axis_game_xyz": [
					0.758617639541626,
					-0.010114900767803192,
					-0.6514574885368347
				],
				"pivot_game_xyz": [
					-1.5299999713897705,
					0.04288436099886894,
					-2.631999969482422
				],
				"flap_gain": -0.035,
				"telemetry_key": "flap_extension"
			},
			{
				"export": "flaperon_left",
				"kind": "flaperon",
				"axis_game_xyz": [
					0.9979549646377563,
					-0.013306067325174809,
					-0.06251946091651917
				],
				"pivot_game_xyz": [
					-1.5299999713897705,
					0.053145915269851685,
					2.3405001163482666
				],
				"roll_gain": 0.19,
				"flap_gain": 0.1,
				"telemetry_key": "control_surfaces"
			},
			{
				"export": "aileron_left",
				"kind": "aileron",
				"axis_game_xyz": [
					0.9979550242424011,
					-0.01330606546252966,
					-0.06251949071884155
				],
				"pivot_game_xyz": [
					-4.343999862670898,
					0.09066591411828995,
					2.5167903900146484
				],
				"roll_gain": 0.19,
				"flap_gain": 0.1,
				"telemetry_key": "control_surfaces"
			},
			{
				"export": "leading_right",
				"kind": "leading_edge_flap",
				"axis_game_xyz": [
					0.758617639541626,
					0.010114900767803192,
					0.6514574885368347
				],
				"pivot_game_xyz": [
					1.5299999713897705,
					0.04288436099886894,
					-2.631999969482422
				],
				"flap_gain": -0.035,
				"telemetry_key": "flap_extension"
			},
			{
				"export": "flaperon_right",
				"kind": "flaperon",
				"axis_game_xyz": [
					0.9979549646377563,
					0.013306067325174809,
					0.06251946091651917
				],
				"pivot_game_xyz": [
					1.5299999713897705,
					0.053145915269851685,
					2.3405001163482666
				],
				"roll_gain": -0.19,
				"flap_gain": 0.1,
				"telemetry_key": "control_surfaces"
			},
			{
				"export": "aileron_right",
				"kind": "aileron",
				"axis_game_xyz": [
					0.9979550242424011,
					0.01330606546252966,
					0.06251949071884155
				],
				"pivot_game_xyz": [
					4.343999862670898,
					0.09066591411828995,
					2.5167903900146484
				],
				"roll_gain": -0.19,
				"flap_gain": 0.1,
				"telemetry_key": "control_surfaces"
			},
			{
				"export": "stabilator_left",
				"kind": "stabilator",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"pivot_game_xyz": [
					-1.399999976158142,
					0.03999999910593033,
					5.920000076293945
				],
				"pitch_gain": -0.3,
				"roll_gain": 0.1,
				"telemetry_key": "control_surfaces"
			},
			{
				"export": "rudder_left",
				"kind": "rudder",
				"axis_game_xyz": [
					-0.45172518491744995,
					0.8921571373939514,
					0.0
				],
				"pivot_game_xyz": [
					-1.4500000476837158,
					0.6000000238418579,
					6.039999961853027
				],
				"yaw_gain": 0.25,
				"telemetry_key": "control_surfaces"
			},
			{
				"export": "stabilator_right",
				"kind": "stabilator",
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"pivot_game_xyz": [
					1.399999976158142,
					0.03999999910593033,
					5.920000076293945
				],
				"pitch_gain": -0.3,
				"roll_gain": -0.1,
				"telemetry_key": "control_surfaces"
			},
			{
				"export": "rudder_right",
				"kind": "rudder",
				"axis_game_xyz": [
					0.45172518491744995,
					0.8921571373939514,
					0.0
				],
				"pivot_game_xyz": [
					1.4500000476837158,
					0.6000000238418579,
					6.039999961853027
				],
				"yaw_gain": 0.25,
				"telemetry_key": "control_surfaces"
			},
			{
				"export": "nozzle_left",
				"kind": "nozzle",
				"runtime_parent": "engine_0",
				"runtime_node": "PitchVectoringNozzle",
				"direct_child_required": true,
				"engine_index": 0,
				"pivot_game_xyz": [
					-1.1200000047683716,
					-0.07999999821186066,
					6.599999904632568
				],
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"telemetry_key": "nozzle_pitch_rad",
				"min_angle_rad": -0.3490658503988659,
				"max_angle_rad": 0.3490658503988659,
				"rate_limit_rad_s": 0.65,
				"exhaust_exit_local_xyz": [
					0,
					0,
					1.475
				]
			},
			{
				"export": "nozzle_right",
				"kind": "nozzle",
				"runtime_parent": "engine_1",
				"runtime_node": "PitchVectoringNozzle",
				"direct_child_required": true,
				"engine_index": 1,
				"pivot_game_xyz": [
					1.1200000047683716,
					-0.07999999821186066,
					6.599999904632568
				],
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"telemetry_key": "nozzle_pitch_rad",
				"min_angle_rad": -0.3490658503988659,
				"max_angle_rad": 0.3490658503988659,
				"rate_limit_rad_s": 0.65,
				"exhaust_exit_local_xyz": [
					0,
					0,
					1.475
				]
			}
		],
		"gear": [
			{
				"id": "gear_left",
				"gear_index": 0,
				"export": "gear_left",
				"source_groups": {
					"assembly": "gear_left"
				},
				"pivot_game_xyz": [
					-1.7200000286102295,
					-0.36000001430511475,
					0.800000011920929
				],
				"wheel_center_game_xyz": [
					-1.7200000286102295,
					-1.6699999570846558,
					0.800000011920929
				],
				"radius_m": 0.43,
				"half_width_m": 0.147,
				"fold_axis_game_xyz": [
					1,
					0,
					0
				],
				"fold_up_angle_rad": 1.4765485471872026,
				"retraction_translation_m": 0.32,
				"compression_max_m": 0.24,
				"steering_telemetry_key": "",
				"position_y_function": "(1-g)*.32+clamp(compression,0,.24)*g",
				"steering_function": "0",
				"restore_animated_basis_after_healthy_damage_update": true
			},
			{
				"id": "gear_right",
				"gear_index": 1,
				"export": "gear_right",
				"source_groups": {
					"assembly": "gear_right"
				},
				"pivot_game_xyz": [
					1.7200000286102295,
					-0.36000001430511475,
					0.800000011920929
				],
				"wheel_center_game_xyz": [
					1.7200000286102295,
					-1.6699999570846558,
					0.800000011920929
				],
				"radius_m": 0.43,
				"half_width_m": 0.147,
				"fold_axis_game_xyz": [
					1,
					0,
					0
				],
				"fold_up_angle_rad": 1.4765485471872026,
				"retraction_translation_m": 0.32,
				"compression_max_m": 0.24,
				"steering_telemetry_key": "",
				"position_y_function": "(1-g)*.32+clamp(compression,0,.24)*g",
				"steering_function": "0",
				"restore_animated_basis_after_healthy_damage_update": true
			},
			{
				"id": "gear_nose",
				"gear_index": 2,
				"export": "gear_nose",
				"source_groups": {
					"assembly": "gear_nose"
				},
				"pivot_game_xyz": [
					0.0,
					-0.36000001430511475,
					-6.099999904632568
				],
				"wheel_center_game_xyz": [
					0.0,
					-1.7899999618530273,
					-6.099999904632568
				],
				"radius_m": 0.31,
				"half_width_m": 0.147,
				"fold_axis_game_xyz": [
					1,
					0,
					0
				],
				"fold_up_angle_rad": -1.4765485471872026,
				"retraction_translation_m": 0.32,
				"compression_max_m": 0.24,
				"steering_telemetry_key": "wheel_steering_by_id",
				"position_y_function": "(1-g)*.32+clamp(compression,0,.24)*g",
				"steering_function": "wheel_steering_by_id.gear_nose*g",
				"restore_animated_basis_after_healthy_damage_update": true
			}
		],
		"live_displays": [
			{
				"name": "LiveGameMFD",
				"display_index": 0,
				"position_game_xyz": [
					-0.29,
					0.7,
					-6.571
				],
				"size_m": [
					0.215,
					0.1935
				],
				"viewport_px": [
					1024,
					1024
				],
				"uv_scale": [
					0.5,
					0.5
				],
				"uv_offset": [
					0.0,
					0.0
				],
				"canvas_script": "res://aircraft_visuals/f22a_instrument_display.gd",
				"runtime_only": true
			},
			{
				"name": "LiveGameMFD",
				"display_index": 1,
				"position_game_xyz": [
					0,
					0.74,
					-6.571
				],
				"size_m": [
					0.265,
					0.23850000000000002
				],
				"viewport_px": [
					1024,
					1024
				],
				"uv_scale": [
					0.5,
					0.5
				],
				"uv_offset": [
					0.5,
					0.0
				],
				"canvas_script": "res://aircraft_visuals/f22a_instrument_display.gd",
				"runtime_only": true
			},
			{
				"name": "LiveGameMFD",
				"display_index": 2,
				"position_game_xyz": [
					0.29,
					0.7,
					-6.571
				],
				"size_m": [
					0.215,
					0.1935
				],
				"viewport_px": [
					1024,
					1024
				],
				"uv_scale": [
					0.5,
					0.5
				],
				"uv_offset": [
					0.0,
					0.5
				],
				"canvas_script": "res://aircraft_visuals/f22a_instrument_display.gd",
				"runtime_only": true
			},
			{
				"name": "LiveGameMFD",
				"display_index": 3,
				"position_game_xyz": [
					0,
					0.42,
					-6.571
				],
				"size_m": [
					0.215,
					0.1935
				],
				"viewport_px": [
					1024,
					1024
				],
				"uv_scale": [
					0.5,
					0.5
				],
				"uv_offset": [
					0.5,
					0.5
				],
				"canvas_script": "res://aircraft_visuals/f22a_instrument_display.gd",
				"runtime_only": true
			}
		],
		"nozzles": [
			{
				"export": "nozzle_left",
				"kind": "nozzle",
				"runtime_parent": "engine_0",
				"runtime_node": "PitchVectoringNozzle",
				"direct_child_required": true,
				"engine_index": 0,
				"pivot_game_xyz": [
					-1.1200000047683716,
					-0.07999999821186066,
					6.599999904632568
				],
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"telemetry_key": "nozzle_pitch_rad",
				"min_angle_rad": -0.3490658503988659,
				"max_angle_rad": 0.3490658503988659,
				"rate_limit_rad_s": 0.65,
				"exhaust_exit_local_xyz": [
					0,
					0,
					1.475
				]
			},
			{
				"export": "nozzle_right",
				"kind": "nozzle",
				"runtime_parent": "engine_1",
				"runtime_node": "PitchVectoringNozzle",
				"direct_child_required": true,
				"engine_index": 1,
				"pivot_game_xyz": [
					1.1200000047683716,
					-0.07999999821186066,
					6.599999904632568
				],
				"axis_game_xyz": [
					1,
					0,
					0
				],
				"telemetry_key": "nozzle_pitch_rad",
				"min_angle_rad": -0.3490658503988659,
				"max_angle_rad": 0.3490658503988659,
				"rate_limit_rad_s": 0.65,
				"exhaust_exit_local_xyz": [
					0,
					0,
					1.475
				]
			}
		],
		"gear_doors": [
			{
				"export": "gear_left_door_left",
				"kind": "gear_door",
				"gear_id": "gear_left",
				"gear_index": 0,
				"pivot_game_xyz": [
					-1.7200000286102295,
					-0.54413902759552,
					0.800000011920929
				],
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"door_side": -1,
				"angle_function": "door_side*1.32*sin(gear_fraction*PI/2)"
			},
			{
				"export": "gear_left_door_right",
				"kind": "gear_door",
				"gear_id": "gear_left",
				"gear_index": 0,
				"pivot_game_xyz": [
					-1.0399999618530273,
					-0.7693971395492554,
					0.800000011920929
				],
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"door_side": 1,
				"angle_function": "door_side*1.32*sin(gear_fraction*PI/2)"
			},
			{
				"export": "gear_right_door_left",
				"kind": "gear_door",
				"gear_id": "gear_right",
				"gear_index": 1,
				"pivot_game_xyz": [
					1.0399999618530273,
					-0.7693971395492554,
					0.800000011920929
				],
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"door_side": -1,
				"angle_function": "door_side*1.32*sin(gear_fraction*PI/2)"
			},
			{
				"export": "gear_right_door_right",
				"kind": "gear_door",
				"gear_id": "gear_right",
				"gear_index": 1,
				"pivot_game_xyz": [
					1.7200000286102295,
					-0.54413902759552,
					0.800000011920929
				],
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"door_side": 1,
				"angle_function": "door_side*1.32*sin(gear_fraction*PI/2)"
			},
			{
				"export": "gear_nose_door_left",
				"kind": "gear_door",
				"gear_id": "gear_nose",
				"gear_index": 2,
				"pivot_game_xyz": [
					-0.30000001192092896,
					-0.7951322793960571,
					-6.099999904632568
				],
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"door_side": -1,
				"angle_function": "door_side*1.32*sin(gear_fraction*PI/2)"
			},
			{
				"export": "gear_nose_door_right",
				"kind": "gear_door",
				"gear_id": "gear_nose",
				"gear_index": 2,
				"pivot_game_xyz": [
					0.30000001192092896,
					-0.7951322793960571,
					-6.099999904632568
				],
				"axis_game_xyz": [
					0,
					0,
					1
				],
				"door_side": 1,
				"angle_function": "door_side*1.32*sin(gear_fraction*PI/2)"
			}
		],
		"cockpit_controls": {
			"sidestick": {
				"export": "sidestick",
				"rotation_game_xyz": "(pitch*.22,0,-roll*.25)"
			},
			"throttle": {
				"export": "throttle",
				"position_z": "-5.97+throttle*.22"
			},
			"display_refresh": "Family UPDATE_ONCE when elapsed>.12s; retain existing canvas lifecycle"
		},
		"navigation_lights": [
			{
				"group": "nav_wing_left",
				"component": "wing_left",
				"position_game_xyz": [
					-6.76,
					0.1,
					3.91
				],
				"diameter_m": 0.045,
				"material": "red",
				"source_object": "SourceNavigation_wing_left"
			},
			{
				"group": "nav_wing_right",
				"component": "wing_right",
				"position_game_xyz": [
					6.76,
					0.1,
					3.91
				],
				"diameter_m": 0.045,
				"material": "green",
				"source_object": "SourceNavigation_wing_right"
			},
			{
				"group": "nav_tail_horizontal",
				"component": "tail_horizontal",
				"position_game_xyz": [
					0,
					0.12,
					7.95
				],
				"diameter_m": 0.035,
				"material": "white",
				"source_object": "SourceNavigation_tail_horizontal"
			}
		],
		"runtime_only_geometry": [
			"LiveGameMFD",
			"LiveGameMFD",
			"LiveGameMFD",
			"LiveGameMFD"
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
			"intake_left": {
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
			"intake_right": {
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
			"leading_left": {
				"runtime_parent": "wing_left",
				"pivot_game_xyz": [
					-1.5299999713897705,
					0.04288436099886894,
					-2.631999969482422
				],
				"attach_offset_game_xyz": [
					1.5299999713897705,
					-0.04288436099886894,
					2.631999969482422
				],
				"runtime_node": "LeadingEdgeFlap"
			},
			"flaperon_left": {
				"runtime_parent": "wing_left",
				"pivot_game_xyz": [
					-1.5299999713897705,
					0.053145915269851685,
					2.3405001163482666
				],
				"attach_offset_game_xyz": [
					1.5299999713897705,
					-0.053145915269851685,
					-2.3405001163482666
				],
				"runtime_node": "Flaperon"
			},
			"aileron_left": {
				"runtime_parent": "wing_left",
				"pivot_game_xyz": [
					-4.343999862670898,
					0.09066591411828995,
					2.5167903900146484
				],
				"attach_offset_game_xyz": [
					4.343999862670898,
					-0.09066591411828995,
					-2.5167903900146484
				],
				"runtime_node": "Aileron"
			},
			"leading_right": {
				"runtime_parent": "wing_right",
				"pivot_game_xyz": [
					1.5299999713897705,
					0.04288436099886894,
					-2.631999969482422
				],
				"attach_offset_game_xyz": [
					-1.5299999713897705,
					-0.04288436099886894,
					2.631999969482422
				],
				"runtime_node": "LeadingEdgeFlap"
			},
			"flaperon_right": {
				"runtime_parent": "wing_right",
				"pivot_game_xyz": [
					1.5299999713897705,
					0.053145915269851685,
					2.3405001163482666
				],
				"attach_offset_game_xyz": [
					-1.5299999713897705,
					-0.053145915269851685,
					-2.3405001163482666
				],
				"runtime_node": "Flaperon"
			},
			"aileron_right": {
				"runtime_parent": "wing_right",
				"pivot_game_xyz": [
					4.343999862670898,
					0.09066591411828995,
					2.5167903900146484
				],
				"attach_offset_game_xyz": [
					-4.343999862670898,
					-0.09066591411828995,
					-2.5167903900146484
				],
				"runtime_node": "Aileron"
			},
			"stabilator_left": {
				"runtime_parent": "tail_horizontal",
				"pivot_game_xyz": [
					-1.399999976158142,
					0.03999999910593033,
					5.920000076293945
				],
				"attach_offset_game_xyz": [
					1.399999976158142,
					-0.03999999910593033,
					-5.920000076293945
				],
				"runtime_node": "LeftStabilator"
			},
			"rudder_left": {
				"runtime_parent": "tail_vertical",
				"pivot_game_xyz": [
					-1.4500000476837158,
					0.6000000238418579,
					6.039999961853027
				],
				"attach_offset_game_xyz": [
					1.4500000476837158,
					-0.6000000238418579,
					-6.039999961853027
				],
				"runtime_node": "LeftRudder"
			},
			"stabilator_right": {
				"runtime_parent": "tail_horizontal",
				"pivot_game_xyz": [
					1.399999976158142,
					0.03999999910593033,
					5.920000076293945
				],
				"attach_offset_game_xyz": [
					-1.399999976158142,
					-0.03999999910593033,
					-5.920000076293945
				],
				"runtime_node": "RightStabilator"
			},
			"rudder_right": {
				"runtime_parent": "tail_vertical",
				"pivot_game_xyz": [
					1.4500000476837158,
					0.6000000238418579,
					6.039999961853027
				],
				"attach_offset_game_xyz": [
					-1.4500000476837158,
					-0.6000000238418579,
					-6.039999961853027
				],
				"runtime_node": "RightRudder"
			},
			"nozzle_left": {
				"runtime_parent": "engine_0",
				"pivot_game_xyz": [
					-1.1200000047683716,
					-0.07999999821186066,
					6.599999904632568
				],
				"attach_offset_game_xyz": [
					1.1200000047683716,
					0.07999999821186066,
					-6.599999904632568
				],
				"runtime_node": "PitchVectoringNozzle"
			},
			"nozzle_right": {
				"runtime_parent": "engine_1",
				"pivot_game_xyz": [
					1.1200000047683716,
					-0.07999999821186066,
					6.599999904632568
				],
				"attach_offset_game_xyz": [
					-1.1200000047683716,
					0.07999999821186066,
					-6.599999904632568
				],
				"runtime_node": "PitchVectoringNozzle"
			},
			"gear_left": {
				"runtime_parent": "gear_left",
				"pivot_game_xyz": [
					-1.7200000286102295,
					-0.36000001430511475,
					0.800000011920929
				],
				"attach_offset_game_xyz": [
					1.7200000286102295,
					0.36000001430511475,
					-0.800000011920929
				]
			},
			"gear_left_door_left": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					-1.7200000286102295,
					-0.54413902759552,
					0.800000011920929
				],
				"attach_offset_game_xyz": [
					1.7200000286102295,
					0.54413902759552,
					-0.800000011920929
				],
				"runtime_node": "WheelWellDoor"
			},
			"gear_left_door_right": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					-1.0399999618530273,
					-0.7693971395492554,
					0.800000011920929
				],
				"attach_offset_game_xyz": [
					1.0399999618530273,
					0.7693971395492554,
					-0.800000011920929
				],
				"runtime_node": "WheelWellDoor"
			},
			"gear_right": {
				"runtime_parent": "gear_right",
				"pivot_game_xyz": [
					1.7200000286102295,
					-0.36000001430511475,
					0.800000011920929
				],
				"attach_offset_game_xyz": [
					-1.7200000286102295,
					0.36000001430511475,
					-0.800000011920929
				]
			},
			"gear_right_door_left": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					1.0399999618530273,
					-0.7693971395492554,
					0.800000011920929
				],
				"attach_offset_game_xyz": [
					-1.0399999618530273,
					0.7693971395492554,
					-0.800000011920929
				],
				"runtime_node": "WheelWellDoor"
			},
			"gear_right_door_right": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					1.7200000286102295,
					-0.54413902759552,
					0.800000011920929
				],
				"attach_offset_game_xyz": [
					-1.7200000286102295,
					0.54413902759552,
					-0.800000011920929
				],
				"runtime_node": "WheelWellDoor"
			},
			"gear_nose": {
				"runtime_parent": "gear_nose",
				"pivot_game_xyz": [
					0.0,
					-0.36000001430511475,
					-6.099999904632568
				],
				"attach_offset_game_xyz": [
					-0.0,
					0.36000001430511475,
					6.099999904632568
				]
			},
			"gear_nose_door_left": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					-0.30000001192092896,
					-0.7951322793960571,
					-6.099999904632568
				],
				"attach_offset_game_xyz": [
					0.30000001192092896,
					0.7951322793960571,
					6.099999904632568
				],
				"runtime_node": "WheelWellDoor"
			},
			"gear_nose_door_right": {
				"runtime_parent": "fuselage",
				"pivot_game_xyz": [
					0.30000001192092896,
					-0.7951322793960571,
					-6.099999904632568
				],
				"attach_offset_game_xyz": [
					-0.30000001192092896,
					0.7951322793960571,
					6.099999904632568
				],
				"runtime_node": "WheelWellDoor"
			},
			"sidestick": {
				"runtime_parent": "interior",
				"pivot_game_xyz": [
					0.4300000071525574,
					0.44999998807907104,
					-5.679999828338623
				],
				"attach_offset_game_xyz": [
					-0.4300000071525574,
					-0.44999998807907104,
					5.679999828338623
				],
				"runtime_node": "PilotSidestick"
			},
			"throttle": {
				"runtime_parent": "interior",
				"pivot_game_xyz": [
					-0.4300000071525574,
					0.46000000834465027,
					-5.860000133514404
				],
				"attach_offset_game_xyz": [
					0.4300000071525574,
					-0.46000000834465027,
					5.860000133514404
				],
				"runtime_node": "TwinThrottle"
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
			"nav_tail_horizontal": {
				"runtime_parent": "tail_horizontal",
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
