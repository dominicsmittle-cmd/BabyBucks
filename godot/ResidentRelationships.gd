extends RefCounted

const PERSONALITIES := ["Outgoing","Curious","Reserved","Blunt"]
const OCCUPATIONS := ["Shop assistant","Office clerk","Handyperson","Home gardener",
	"Freelance artist","Delivery worker","Retired","Kitchen worker"]
const MEANS := ["On a tight budget","Getting by","Comfortable"]
const DEPARTURES := [3.0,13.0,27.0,41.0]
const ROUTINES := ["Early-morning walks","Late-morning errands","Midday walks","Afternoon walks"]
const EVENTS := ["gift","helped","let_down","gathering","stole"]

var contacts := {}
var gathering := {}
var guest_day := 0
var last_invitation := 0

static func describe(id: String, household: bool) -> Dictionary:
	var seed := absi(id.hash())
	var personality := seed%PERSONALITIES.size()
	var routine := (seed/19)%ROUTINES.size()
	var roles := {"shop_0":"Gas station owner","shop_1":"Laundry owner","estate_host":"Westwood estate owner",
		"mail":"Mail carrier","ranger":"Forest ranger","park":"Park keeper","wick":"Trader"}
	var occupation: String = roles.get(id,"")
	if occupation.is_empty():
		if id.begins_with("office_"): occupation = "Office worker"
		elif id.begins_with("counter_"): occupation = "Counter staff"
		elif household: occupation = OCCUPATIONS[(seed/7)%OCCUPATIONS.size()]
		else: occupation = "Local resident"
	var means: String = MEANS[(seed/13)%MEANS.size()]
	if id=="estate_host": means = "Wealthy"
	if id in ["shop_0","shop_1"]: means = "Business owner"
	return {"personality":PERSONALITIES[personality],"occupation":occupation,"means":means,
		"routine":routine,"routine_name":ROUTINES[routine] if household else ""}

func contact(id: String) -> Dictionary:
	if not contacts.has(id):
		contacts[id] = {"days":0,"last":0,"event":"","event_day":0,"gift_day":0}
	return contacts[id]

func meet(id: String, day: int):
	var entry := contact(id)
	if entry.last>=day: return
	entry.last = day
	entry.days = mini(31,entry.days+1)

func remember(id: String, event: String, day: int):
	var entry := contact(id)
	entry.event = event
	entry.event_day = day

func gift_available(id: String, day: int) -> bool:
	var entry: Dictionary = contacts.get(id,{})
	return int(entry.get("gift_day",0))!=day

func gave_gift(id: String, day: int):
	contact(id).gift_day = day
	remember(id,"gift",day)

func trusted(id: String, opinion: int) -> bool:
	return opinion>=3 and int(contacts.get(id,{}).get("days",0))>=2

func standing(id: String, opinion: int) -> String:
	if opinion<=-3: return "At odds"
	if opinion<0: return "Wary"
	if trusted(id,opinion) and opinion>=5: return "Close friend"
	if trusted(id,opinion): return "Trusted"
	return "Acquaintance" if int(contacts.get(id,{}).get("days",0))>0 else "Stranger"

func reminder(id: String, day: int) -> String:
	var entry: Dictionary = contacts.get(id,{})
	if int(entry.get("event_day",day))>=day: return ""
	match str(entry.get("event","")):
		"gift": return "I still remember the gift you brought me."
		"helped": return "Thanks for coming through for me the other day."
		"let_down": return "I was counting on you last time. I remember."
		"gathering": return "It was good seeing you at our get-together."
		"stole": return "The estate staff remember what happened on your last visit."
	return ""

func snapshot() -> Dictionary:
	return {"contacts":contacts.duplicate(true),"gathering":gathering.duplicate(),
		"guest_day":guest_day,"last_invitation":last_invitation}

func valid(data: Variant, day: int, profiles: Dictionary) -> bool:
	if not data is Dictionary: return false
	for key in ["guest_day","last_invitation"]:
		var value: Variant = data.get(key,0)
		if not value is int or value<0 or value>day: return false
	var entries: Variant = data.get("contacts",{})
	if not entries is Dictionary or entries.size()>profiles.size(): return false
	for id in entries:
		var entry: Variant = entries[id]
		if not id is String or not profiles.has(id) or not entry is Dictionary: return false
		for key in ["days","last","event_day","gift_day"]:
			var number: Variant = entry.get(key)
			if not number is int or number<0: return false
			if key=="days" and (number>31 or number>day): return false
			if key!="days" and number>day: return false
		var event: Variant = entry.get("event")
		if not event is String or (not event.is_empty() and event not in EVENTS): return false
	var booking: Variant = data.get("gathering",{})
	if not booking is Dictionary: return false
	if booking.is_empty(): return true
	var host: Variant = booking.get("host")
	var date: Variant = booking.get("day")
	return host is String and profiles.has(host) and int(profiles[host].resident)>=0 \
		and date is int and date>=day and date<=day+1

func restore(data: Dictionary, legacy_conversations: Dictionary):
	contacts = data.get("contacts",{}).duplicate(true)
	if data.is_empty():
		for id in legacy_conversations:
			var entry: Dictionary = legacy_conversations[id]
			meet(id,entry.day)
	gathering = data.get("gathering",{}).duplicate()
	guest_day = data.get("guest_day",0)
	last_invitation = data.get("last_invitation",0)
