extends RefCounted
## Batch086: geometry-free extraction of the frozen original static contract.
## Numeric literals, typed constructors, return types and absent keys are preserved.

const RealJetContracts = preload("e175_base.gd")
const SOURCE_ERP:=Vector3(-.53,.91,-10.08)
const ERP_SOURCE:="https://www.embraercommercialaviation.com/wp-content/uploads/2017/02/APM_E175.pdf"
const PANE_SOURCE:="https://www.ppg.com/en-US/aerospace/product/ejets-e170-e175-e190-e195/PLP0000016301"

static func geometry_contract(profile:Dictionary)->Dictionary:
	var c:=RealJetContracts.geometry_contract(profile)
	if c.is_empty():return c
	c.collision_components.append_array(preload("e175_forebody_contacts.gd").shapes())
	c.cockpit_eye=SOURCE_ERP
	c.reference_source_urls.append(ERP_SOURCE);c.reference_source_urls.append(PANE_SOURCE)
	c["cockpit_pane_count"]=4
	c["cockpit_eye_basis"]="APM Fig 4.5 static BOW-ground ERP: x=-0.53, y=3.91-3.0, z=-13+2.92. Authored local datum, not approach certification."
	c.detail_estimates[0]="Cockpit eye converts the OEM static ERP through the held visual datum; glass outlines and upper nose are photo/APM silhouette estimates."
	return c

static func e175_door_apertures()->Array[Dictionary]:
	return RealJetContracts.e175_door_apertures()

