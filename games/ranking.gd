extends RefCounted
# Each row defines units in comparison order. A minus sign prefers a lower value.
const ORDER=[
	["점","-실수"],["초","첫 충돌"],["점","-초"],["층","완벽"],["px","-착지"],
	["점","연속"],["점","마리"],["점","안정"],["점","-놓침"],["-ms","-실패"],
	["점","-시도"],["길이","-초"],["-초","-이동"],["-초","-표시"],["-초","-수정"],
	["-초","-삭제"],["-초","-이동"],["-회","-초"],["점","-오답"],["-초","-오답"],
	["점","연속"],["점","만점"],["점","보너스"],["점","스트라이크"],["-타","-초"],
	["결과","득실","선방"],["점","콤보"],["kg","-실패"],["px","차점"],["점","-타"]]

static func better(id,a,b):
	var order=ORDER[id-10]
	for j in order.size():
		if a[j]!=b[j]:
			return a[j]<b[j] if order[j].begins_with("-") else a[j]>b[j]
	return false

static func metric(unit,v):
	match unit:
		"결과":return ["패배","무승부","승리"][int(v)]
		"득실":return "득실 %+.0f"%v
		"차점":return "차점 %dpx"%v if v else "차점 없음"
		"초":return "%.3f초"%(v*.001)
		"안정","첫 충돌":return unit+" %.2f초"%(v*.001)
		"길이":return "길이 %d"%v
		"점","층","px","마리","ms","회","타","kg":return str(v)+unit
	return unit+" %d회"%v

static func measure(id,values,full):
	var order=ORDER[id-10]
	var parts=[]
	for j in order.size() if full else 1:
		parts.append(metric(order[j].trim_prefix("-"),values[j]))
	return "  ·  ".join(parts)
