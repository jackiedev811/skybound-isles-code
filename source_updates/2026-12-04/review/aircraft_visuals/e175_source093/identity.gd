extends RefCounted
const DATA := {
  "e175_original": {
    "manifest_sha256": "c638fbe4a2fd06e77a54de292840ece5cb5c3b6074579abca76343dfed8c12d2",
    "mechanics_contract_sha256": "71489ed9eaa79cf8fbaa4733fc199ccd860141776be65fca8c1755c6219397ec",
    "export_groups": [
      "fuselage",
      "wing_left",
      "wing_right",
      "tail_vertical",
      "tail_horizontal",
      "glazing",
      "interior",
      "forward_passenger",
      "forward_service",
      "aft_passenger",
      "aft_service",
      "forward_hold",
      "aft_hold",
      "flap_left",
      "aileron_left",
      "elevator_left",
      "flap_right",
      "aileron_right",
      "elevator_right",
      "rudder",
      "engine_0",
      "fan_0",
      "engine_1",
      "fan_1",
      "gear_left",
      "gear_right",
      "gear_nose",
      "yoke_left",
      "yoke_right",
      "throttle_0",
      "throttle_1"
    ],
    "source_blend_path": "design_v06/e175_master093/e175_original_master092.blend",
    "source_blend_sha256": "358907c48806b9f2b722b59194b1570d8c3cf5901dbd4dd58a054d16e279a588",
    "exporter_path": "design_v06/e175_master093/export_saved_jet_master092.py",
    "exporter_sha256": "5cc49bee34c1c2c9b5a6e0c8cb6539f043682c62403014c52b0b6d9d04c6f23d",
    "derived_sourcejp1": {
      "schema": "e175.source_derivation.jp1.v1",
      "kind": "self_contained_pinned_glb_recipe",
      "legacy_source_metadata_scope": "archival_original_master_not_new_export_source",
      "legacy_blend_used": false,
      "parent_product227_sha256": "17cefb3dfe24b66f8cf252dc7d8552eb2d0fe763893cda1c624d8563845acc7d",
      "recipe_path": "res://assets/original/e175_master093/e175_original/aileron_recipe_jp1.json",
      "recipe_sha256": "d9f6f8767682208571e306f2398533a5d18ee36cf11ddd2259f5d54201b28f66",
      "exporter_path": "res://assets/original/e175_master093/e175_original/derive_ailerons_jp1.py",
      "exporter_sha256": "895d43130b99ffefe1ec58511e8e554f4bd68a21c29033be065bd19a89437726",
      "changed_groups": [
        "aileron_left",
        "aileron_right"
      ],
      "inputs": {
        "aileron_left": {
          "sha256": "15919f2ba79a52712c7019d062bb38c758cf2f4c276e034bbdc226a3b6b066e9",
          "bytes": 67916
        },
        "aileron_right": {
          "sha256": "37241d1567cc1e54c361cd1ea0425f208aa41cbf1a67e4cc855f92797503b41a",
          "bytes": 67916
        }
      },
      "dimensions": {
        "leading_blend_normal_width_m": 0.25,
        "leading_plus_z_retreat_m": 0.01663,
        "inboard_outward_x_trim_m": 0.01635,
        "outboard_inward_x_trim_m": 0.01071
      },
      "max_static_displacement_m": 0.0275461044252906,
      "maximum_local_chord_percent": 4.004808955975461,
      "game_geometry_not_oem": true,
      "full_motion_fixed_wing_distance_lower_bound_m": 0.002011577840620604,
      "full_motion_flap_distance_lower_bound_m": 0.0020244695143247704
    },
    "derived_fan28": {"schema":"e175.cf34_8e.visual_diameter_and_static_case_trial.v1","history":{"schema":"e175.fan28.continuous_outline_native.v2","parent_pck_sha256":"e2aac616a055aee30e8e3da4bfa0211e8827e0d202e682047863b64ffd4fa10b","parent_manifest_sha256":"d3e049c9bea84bb1df35400f71a9fc474c61fab0f830a6fe64bb051e66c0065a","history":{"schema":"e175.fan28.native_derivative.v1","parent_manifest_sha256":"e738c237458dd308b9a3c568c9349adaf49a636f7d9657aa711b5be72fb64c00","native_path":"res://assets/original/e175_master093/e175_original/fan28_source/E175_FAN28.blend","native_sha256":"c93995fe261ff1211abcd5b197984288532254561e221b31c586ace1e3bded40","exporter_path":"res://assets/original/e175_master093/e175_original/fan28_source/export_fan28.py","exporter_sha256":"4a9bff5d3fc5d8b1599a0fb264f183475a29b5277630e0a854c70e4caf7c2359","changed_groups":["fan_0","fan_1"],"outputs":{"fan_0":{"sha256":"f1466d6410ab33fc578185fc753112e8899bcac7447343f93a774f49dc38b0bd","bytes":157364,"triangles":1032,"export_meshes":2},"fan_1":{"sha256":"d721c35a199ceaed51a36fcb59f59f97f866866fe7b70340a3548b148bf9c144","bytes":157360,"triangles":1032,"export_meshes":2}},"legacy_source_scope":"Archival master excludes fan28 and prior JP1 aileron derivatives; pinned fan-only native is fan geometry authority","geometric_scope":{"fan_0":{"original_input_sha256":"af5a0cd757abdb8a49af23a27aa6268951a2048066963dbbf88e4a1fada03ea2","old_blade_count":20,"new_blade_count":28,"blade_triangles_each":12,"closed_blade_components":28,"foreign_static_and_blade_self_intersections":0,"central_mounting_overlap_retained":true},"fan_1":{"original_input_sha256":"f7de385249811a97c8b40277863685a4a62c9c247f0460072d83d0ada49c7032","old_blade_count":20,"new_blade_count":28,"blade_triangles_each":12,"closed_blade_components":28,"foreign_static_and_blade_self_intersections":0,"central_mounting_overlap_retained":true}},"not_oem_blade_airfoil":true,"runtime_axis_speed_unchanged_game_authored":true},"changed_groups":["fan_0","fan_1"],"native_path":"res://assets/original/e175_fan_outline_revision/source/final/E175_FAN28_OUTLINE_NATIVE.blend","native_sha256":"714ac11a0cc94cd27fa0fc3b4ac6f9085bd890b7921c4e8aef06509bf7d0c12c","exporter_path":"res://assets/original/e175_fan_outline_revision/source/source/export_native.py","exporter_sha256":"a6ad10cb683f12f4843f607e33d236100b4b47341b2f84dab9c1e0bcdf00c512","outputs":{"fan_0":{"sha256":"1e1c36ed865a0c882d675f56cd00d061e37abf23a0b1eaba555557bc8582c18d","bytes":1295836,"triangles":7480,"export_meshes":2},"fan_1":{"sha256":"f9955d6d7c57c7aafff8ad6752131f29dce38cb72a1aa681cc62ca79add1f457","bytes":1295832,"triangles":7480,"export_meshes":2}},"geometry_authority":"New pinned fan-only native mesh POSITION and canonical CORNER NORMAL/UV/TANGENT read by exporter; original GLB inputs supply immutable materials/container and protection comparisons. Not old native or whole-aircraft master re-export.","geometric_scope":{"fan_0":{"original_input_sha256":"f1466d6410ab33fc578185fc753112e8899bcac7447343f93a774f49dc38b0bd","old_blade_count":28,"new_blade_count":28,"blade_triangle_counts":[256,224,224,256,256,224,256,256,224,256,256,224,224,256,256,224,224,256,256,224,256,256,224,256,256,224,224,256],"closed_blade_components":28,"foreign_static_and_blade_self_intersections":0,"original_spinner_dark_all_attributes_exact":true,"central_mounting_overlap_retained":true,"full_radial_and_axial_envelopes_unchanged":true},"fan_1":{"original_input_sha256":"d721c35a199ceaed51a36fcb59f59f97f866866fe7b70340a3548b148bf9c144","old_blade_count":28,"new_blade_count":28,"blade_triangle_counts":[256,224,224,256,256,224,256,256,224,256,256,224,224,256,256,224,224,256,256,224,256,256,224,256,256,224,224,256],"closed_blade_components":28,"foreign_static_and_blade_self_intersections":0,"original_spinner_dark_all_attributes_exact":true,"central_mounting_overlap_retained":true,"full_radial_and_axial_envelopes_unchanged":true}},"not_oem_blade_airfoil":true,"runtime_axis_speed_unchanged_game_authored":true,"historical_source_retained":true,"visual_scope":"Bounded CF34-8E continuous-skin and subtle-edge low-poly refinement. Original56 blades already had positive skins and zero self-intersection; no claim of repairing that nonexistent defect."},"parent_manifest_sha256":"8159c547ca0be074f85769a2299dff07f897e4110c574add0603b7aa66204b3c","native_path":"res://assets/original/e175_diameter_trial_source/E175_Dual_Fan_Editable_Trial.blend","native_sha256":"91c31a0bb487fe1f91deb95bec11698ec3d8c1314d81b43d484983532a8e1f5e","exporter_path":"res://assets/original/e175_diameter_trial_source/stage_group_derivatives.py","exporter_sha256":"e1e95dddd10da078e21cc25aa16b6fd43863f01749a0753696332466bb60e3dc","changed_groups":["engine_0","engine_1","fan_0","fan_1"],"outputs":{"engine_0":{"sha256":"3f43b70e8d961da61012befc79cd29900b509625799b53ee812aa813ae8da1dd","bytes":443208,"triangles":4488,"export_meshes":4},"engine_1":{"sha256":"72d53e8519905c7cd101c0d267201e5f3adc3618592df7b6b8fe134005cc069d","bytes":443200,"triangles":4488,"export_meshes":4},"fan_0":{"sha256":"96731c76589f37feb9e0e0bc806ac5841630be3a50bbc5a16cbfe6c10cc124b1","bytes":1168456,"triangles":7480,"export_meshes":2},"fan_1":{"sha256":"436448eaba0576e2b0a166f5a6e5e06a1b7b66a3ba593fc6fe59d5fb129abd71","bytes":1168452,"triangles":7480,"export_meshes":2}},"visual_scope":"game visual only: 1.17348 m rotor; case stays with engine; original game shaft axis, spools and physics unchanged"},
    "derived_tread": {
      "schema": "e175.original_gear.tread_only.v1",
      "parent_manifest_sha256": "d2cc707c1c7f885b85622137b9e26caef5b42b6607d93235a729f13d55294b33",
      "native_path": "res://assets/original/e175_master093/e175_original/tread_source/E175_MAIN_TREAD.blend",
      "native_sha256": "4d058917081f3bff1812f1b696c412b6e707399372843632a5c7516d4784a2fd",
      "exporter_path": "res://assets/original/e175_master093/e175_original/tread_source/export_native.py",
      "exporter_sha256": "01e02a105d7b90274105974453bf2ea852c82503a94852a478530ef4e878e851",
      "changed_groups": [
        "gear_left",
        "gear_right"
      ],
      "only_rubber_primitive_replaced": true,
      "nonrubber_original_binary_and_scene_preserved": true,
      "no_wheel_spacing_door_or_motion_changes": true,
      "authored_grooves_per_main_tire": 2,
      "nominal_depth_m": 0.002,
      "surface_bound_m": 0.002001,
      "original_retraction_limitations_preserved": true,
      "OEM_tread_specification": false,
      "original_input_hashes": {
        "left": "11906f135ebf758232dad7b6af8d2555ca4a3deff101d7f6ee2e52d11269d35d",
        "right": "3f8983e12ad35b7136ee3d7a0cbcaf35e83452a78c5db402e4cc963be4deddb8"
      },
      "outputs": {
        "gear_left": {
          "sha256": "9df82e652f4999b1b450d553d6f19d5033737175cbd32c587479e42dc31d3c0c",
          "bytes": 759088,
          "triangles": 3616,
          "export_meshes": 4
        },
        "gear_right": {
          "sha256": "9b935c86a7e47515139600c4f62c53e41dd08ad495b4b78260252e49ce433eab",
          "bytes": 759100,
          "triangles": 3616,
          "export_meshes": 4
        }
      }
    }
  }
}
