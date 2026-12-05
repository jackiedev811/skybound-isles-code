extends RefCounted
## Shared by the two civil builders only. Each physical ring has one vertex
## chain, so adjacent longitudinal cells cannot leave different chord edges.
static func chain(low:float,high:float,grid:Array[float])->Array[float]:
	for a in grid:
		if absf(a-low)<.000002:low=a
		if absf(a-high)<.000002:high=a
	var result:Array[float]=[low]
	for a in grid:
		if a>low+.000001 and a<high-.000001:result.append(a)
	if high-low>.000001:result.append(high)
	return result
static func strip(za:float,zb:float,a0:float,a1:float,b0:float,b1:float,ga:Array[float],gb:Array[float])->Array:
	var a:=chain(a0,a1,ga);var b:=chain(b0,b1,gb);var result:Array=[];var i:=0;var j:=0
	while i<a.size()-1 or j<b.size()-1:
		var advance_a:bool=j==b.size()-1 or (i<a.size()-1 and (a[i+1]-a0)/maxf(.000001,a1-a0)<=(b[j+1]-b0)/maxf(.000001,b1-b0))
		if advance_a:
			result.append([Vector2(za,a[i]),Vector2(za,a[i+1]),Vector2(zb,b[j])]);i+=1
		else:
			result.append([Vector2(za,a[i]),Vector2(zb,b[j+1]),Vector2(zb,b[j])]);j+=1
	return result
static func sorted_unique(values:Array[float])->Array[float]:
	values.sort();var result:Array[float]=[]
	for a in values:
		if result.is_empty() or a-result.back()>.000001:result.append(a)
	return result
