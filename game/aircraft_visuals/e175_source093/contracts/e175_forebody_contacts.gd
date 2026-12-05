extends RefCounted
## Authored conservative E175 forebody supplement. No force/mass/gear changes.
## R11 exact-shape audit: <=30 mm triangle coverage; sampled outward excess ~201 mm.
static func shapes()->Array[Dictionary]:
	return [
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0,0.68,-9.94),"b":Vector3(0,0.73,-8.6),"radius":0.9835},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.64,-0.4,-10.6),"b":Vector3(-0.65,-0.14,-9),"radius":0.8835},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.64,-0.4,-10.6),"b":Vector3(0.65,-0.14,-9),"radius":0.8835},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0,-0.85,-11.53),"b":Vector3(0,-0.81,-9.2),"radius":0.9235},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0,-0.86,-12.15),"b":Vector3(0,-0.85,-11.6),"radius":0.7235},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.3,-0.65,-12.1),"b":Vector3(-0.6,-0.5,-11.1),"radius":0.6735},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.3,-0.65,-12.1),"b":Vector3(0.6,-0.5,-11.1),"radius":0.6735},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0,-0.64,-12.65),"b":Vector3(0,-0.66,-12.45),"radius":0.4685},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.68,0.8,-10.2),"b":Vector3(-0.75,0.85,-9.5),"radius":0.6135},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.68,0.8,-10.2),"b":Vector3(0.75,0.85,-9.5),"radius":0.6135},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0,-0.03,-9.5),"b":Vector3(0,0,-8.4),"radius":1.6735},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.25,-0.15,-11.8),"b":Vector3(-0.35,-0.1,-11.1),"radius":0.6535},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.5,-0.85,-11),"b":Vector3(-0.7,-0.75,-10),"radius":0.7435},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.25,-0.15,-11.8),"b":Vector3(0.35,-0.1,-11.1),"radius":0.6535},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.5,-0.85,-11),"b":Vector3(0.7,-0.75,-10),"radius":0.7435},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.95,0.2,-11.05),"b":Vector3(-1.08,0.28,-10.45),"radius":0.3835},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.95,0.2,-11.05),"b":Vector3(1.08,0.28,-10.45),"radius":0.3835},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.35,-0.9,-11.95),"b":Vector3(-0.55,-0.92,-11.1),"radius":0.5815},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.35,-0.9,-11.95),"b":Vector3(0.55,-0.92,-11.1),"radius":0.5815},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0,0.16,-11.65),"b":Vector3(0,0.3,-11.25),"radius":0.4325},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.0383961326391904,0.640477772549568,-11.1770593231231),"b":Vector3(-1.09910386736081,0.640477772549568,-10.5825843231231),"radius":0.3335},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.0383961326391904,0.945477772549568,-10.9120593231231),"b":Vector3(-1.00410386736081,0.945477772549568,-10.3672343231231),"radius":0.3335},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.0383961326391904,0.640477772549568,-11.1770593231231),"b":Vector3(1.09910386736081,0.640477772549568,-10.5825843231231),"radius":0.3335},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.0383961326391904,0.945477772549568,-10.9120593231231),"b":Vector3(1.00410386736081,0.945477772549568,-10.3672343231231),"radius":0.3335},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.75,-0.28,-11.75),"b":Vector3(-0.9,-0.23,-11.3),"radius":0.3975},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.75,-0.28,-11.75),"b":Vector3(0.9,-0.23,-11.3),"radius":0.3975},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(-0.5,0.25,-11.45),"b":Vector3(-0.7,0.39,-10.9),"radius":0.3225},
		{"id":"fuselage","group":"fuselage","role":"body","shape":"capsule","a":Vector3(0.5,0.25,-11.45),"b":Vector3(0.7,0.39,-10.9),"radius":0.3225},
	]
