extends RefCounted
const NAMES = ["Margaret","Frank","Derek","June","Sam","Alex","Robin","Taylor","Morgan","Casey","Jamie","Riley"]
const TRAITS = ["Bargain hunter","Liar","Regular","Gossiper","Reseller","Guilt tripper","Forgetful","Investor","Distractor","Copycat","Collector","Competitor","Inspector","Debtor","Secret millionaire","Troublemaker"]
var residents: Array[Dictionary] = []
var rumors: Array[Dictionary] = []
func initialize():
	if not residents.is_empty():
		return
	for i in range(48):
		var traits := TRAITS.duplicate()
		traits.shuffle()
		residents.append({"id":i,"name":NAMES[i % NAMES.size()] + " " + str(i / 12 + 1),"traits":traits.slice(0,2),"trust":50,"visits":0,"budget":randf_range(0.25,15.0),"patience":randf_range(5.0,25.0),"generosity":randf(),"manipulation":randf(),"favorite":randi_range(0,2),"friends":[(i+1)%48,(i+7)%48],"last_price":-1.0,"debt":0.0,"mood":"Neutral"})
func encounter(id: int, day: int, asking: float) -> Dictionary:
	var r: Dictionary = residents[id]
	r.visits += 1
	r.mood = ["Cheerful","Mad","Sad","Unpredictable","In a hurry","Neutral"].pick_random()
	var available: float = r.budget * (1.5 if day % 7 == 0 else 1.0)
	var offer: float = minf(available,asking * randf_range(0.4,1.2))
	if "Liar" in r.traits or "Guilt tripper" in r.traits:
		offer *= 0.65
	return {"id":id,"offer":snappedf(offer,0.01),"mood":r.mood,"item":r.favorite,"patience":r.patience,"budget":available}
func record_sale(id: int, paid: float, asking: float):
	var r: Dictionary = residents[id]
	r.last_price = paid
	r.trust = clampi(int(r.trust)+2,0,100)
	if paid < asking * 0.7:
		for friend in r.friends:
			rumors.append({"resident":friend,"price":paid,"source":id})
func journal() -> Array[Dictionary]:
	var discovered: Array[Dictionary] = []
	for r in residents:
		if r.visits > 0:
			discovered.append({"name":r.name,"visits":r.visits,"trust":r.trust,"last_price":r.last_price,"known_trait":r.traits[0] if r.visits >= 3 else "Unknown"})
	return discovered
