class_name RafaleCAircraft
extends "res://aircraft_visuals/rafale_c_source080/aircraft.gd"
const SOURCE_CONTRACT080=preload("res://aircraft_visuals/rafale_c_source080/contract.gd")
static func geometry_contract(profile:Dictionary)->Dictionary:return SOURCE_CONTRACT080.geometry_contract(profile)
