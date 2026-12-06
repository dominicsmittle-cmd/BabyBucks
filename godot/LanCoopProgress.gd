extends RefCounted

# Quest records travel with the town. Character inventory, house, route pin,
# disguise, police custody and repeatable jobs stay with the individual player.
const Story := preload("res://AlienAdventure.gd")
const Activities := preload("res://TownActivities.gd")
const Neith := preload("res://NeithNetwork.gd")
const Legacy := preload("res://TownLegacy.gd")
const Southside := preload("res://SouthsideStories.gd")
const STORY_FLAGS := ["recovered","installed","clues","orbit","ranger","ending","chapter_flags"]
const QUEST_GROUPS := {
	"dog":["dog","echo_follow"],
	"shift":["shift","coffee_tip","tab","shift_day"],
	"borrow":["borrow","borrow_face","borrow_truth"],
	"hunt":["hunt_week","hunt_step"],
}
const NETWORK_FIELDS := ["job","step","settled_day"]

static func select(data: Dictionary, keys: Array) -> Dictionary:
	var result := {}
	for key in keys:
		result[key] = data[key]
	return result

static func capture(world: Node3D) -> Dictionary:
	var story: Dictionary = world.adventure.snapshot()
	var goals: Dictionary = world.technology.goals.snapshot()
	var network: Dictionary = world.neith.snapshot()
	var quests := select(story,STORY_FLAGS)
	var legends := []
	for i in range(Legacy.LEGENDS.size()):
		legends.append([world.town_legacy.state.legend_steps[i],world.town_legacy.state.legend_due[i]])
	quests.merge({"ferry":story.ferry,"cases":story.cases,"ruins":story.ruins,
		"signals":story.signals,"bypass":story.quarry.bypass,"discovered":goals.discovered,
		"sewer":goals.sewer_log_read,"connected":network.connected,"assignment":select(network,NETWORK_FIELDS),
		"hatch":world.area51.hatch_discovered,"fog":world.area51.fog_known,
		"witness":world.bog_town.witness_snapshot(),"legends":legends,
		"old_town":world.old_town.flags,"southside":world.southside.steps.duplicate(),"southside_choice":world.southside.ledger_choice})
	for group in QUEST_GROUPS:
		quests[group] = select(world.town_activities.state,QUEST_GROUPS[group])
	return quests

static func apply(world: Node3D, quests: Dictionary):
	var story: Story = world.adventure
	var current := capture(world)
	if current == quests: return
	for key in STORY_FLAGS:
		match key:
			"orbit": story.orbit_complete = quests[key]
			"ranger": story.ranger_done = quests[key]
			"chapter_flags": story.chapters.flags = quests[key]
			_: story.set(key,quests[key])
	if current.ferry != quests.ferry:
		story.ferry_ending = quests.ferry
		story.ferry_lamp.visible = quests.ferry == 1
	if current.cases != quests.cases:
		story.casebook.records = quests.cases.duplicate(true)
		for index in range(story.casebook.CASES.size()):
			story.casebook.sync_station(index)
	if current.ruins != quests.ruins:
		story.ruins.scan_step = quests.ruins.trail
		story.ruins.routes = quests.ruins.routes
		story.ruins.catacombs.flags = quests.ruins.get("catacombs",0)
	if current.signals != quests.signals:
		story.signals.restore(quests.signals)
	if current.bypass != quests.bypass:
		story.quarry.bypass = quests.bypass
		story.quarry.update_shift()
	story.sync_parts()
	var goals = world.technology.goals
	goals.discovered = quests.discovered
	goals.sewer_log_read = quests.sewer
	if current.assignment != quests.assignment or current.connected != quests.connected:
		world.neith.connected = quests.connected
		for key in NETWORK_FIELDS:
			world.neith.set(key,quests.assignment[key])
		world.neith.update_sites()
	world.area51.hatch_discovered = quests.hatch
	world.area51.fog_known = quests.fog
	world.old_town.flags = quests.old_town
	if current.witness != quests.witness:
		world.bog_town.restore_witness(quests.witness,story.casebook.done(story.casebook.graywater_case))
	if current.legends != quests.legends:
		for i in range(Legacy.LEGENDS.size()):
			world.town_legacy.state.legend_steps[i] = quests.legends[i][0]
			world.town_legacy.state.legend_due[i] = quests.legends[i][1]
		world.town_legacy.refresh_world()
	for group in QUEST_GROUPS:
		world.town_activities.state.merge(quests[group],true)
	world.southside.steps = quests.southside.duplicate()
	world.southside.ledger_choice = quests.southside_choice
	goals.update_tracked_route(true)

# Apply independent discoveries together. For a choice or a mutually exclusive
# transition, keep the first change the host accepted from that exact state.
static func merge(current: Dictionary, base: Dictionary, proposed: Dictionary) -> Dictionary:
	var next := current.duplicate(true)
	for key in current:
		if proposed.get(key) == base.get(key) or not proposed.has(key) or not base.has(key):
			continue
		match key:
			"clues","recovered","installed","discovered","old_town","chapter_flags":
				next[key] = current[key] | proposed[key]
			"orbit","ranger","sewer","connected","hatch","fog":
				next[key] = current[key] or proposed[key]
			"southside":
				for i in range(Southside.QUESTS.size()):
					if current.southside[i]==base.southside[i] and proposed.southside[i]>base.southside[i]:
						next.southside[i] = proposed.southside[i]
						if i==3: next.southside_choice = proposed.southside_choice
			"southside_choice":
				pass
			"legends":
				for i in range(Legacy.LEGENDS.size()):
					if current.legends[i] == base.legends[i]:
						next.legends[i] = proposed.legends[i].duplicate()
			"ruins":
				next.ruins.trail = maxi(current.ruins.trail,proposed.ruins.trail)
				next.ruins.routes = current.ruins.routes|proposed.ruins.routes
				next.ruins.catacombs = current.ruins.get("catacombs",0)|proposed.ruins.get("catacombs",0)
			"cases":
				for id in proposed.cases:
					var old: Dictionary = base.cases.get(id,{"evidence":0,"step":0,"choice":-1})
					var candidate: Dictionary = proposed.cases[id]
					if candidate == old: continue
					var record: Dictionary = next.cases.get(id,old.duplicate())
					record.evidence |= candidate.evidence
					if record.step == old.step and record.choice == old.choice:
						record.step = candidate.step
						record.choice = candidate.choice
					next.cases[id] = record
			_:
				if current[key] == base[key]:
					next[key] = proposed[key]
	return next

static func valid(world: Node3D, quests: Variant, day: int) -> bool:
	if not quests is Dictionary: return false
	var current := capture(world)
	if quests.size() != current.size(): return false
	for key in current:
		if not quests.has(key) or typeof(quests[key]) != typeof(current[key]): return false
	if not world.southside.valid_story(quests.southside,quests.southside_choice): return false
	var story := select(quests,STORY_FLAGS + ["ferry","cases","ruins","signals"])
	story.quarry = {"bypass":quests.bypass}
	if not world.adventure.valid_snapshot(story) or not world.old_town.valid_flags(quests.old_town): return false
	if quests.legends.size() != Legacy.LEGENDS.size(): return false
	var legends := {"legend_steps":[],"legend_due":[]}
	for chapter in quests.legends:
		if not chapter is Array or chapter.size()!=2: return false
		legends.legend_steps.append(chapter[0])
		legends.legend_due.append(chapter[1])
	if not world.town_legacy.valid_snapshot(legends,day): return false
	# The casebook validator knows the domain of each record. Reject extra IDs.
	var known := {}
	for entry in world.adventure.casebook.CASES:
		known[entry.id] = true
	for id in quests.cases:
		if not known.has(id): return false
	var activities: Dictionary = Activities.STATE_DEFAULTS.duplicate()
	for group in QUEST_GROUPS:
		if quests[group].size() != QUEST_GROUPS[group].size(): return false
		for key in QUEST_GROUPS[group]:
			if not quests[group].has(key): return false
			activities[key] = quests[group][key]
	var relay := {"connected":quests.connected}
	if quests.assignment.size() != NETWORK_FIELDS.size(): return false
	for key in NETWORK_FIELDS:
		if not quests.assignment.has(key): return false
		relay[key] = quests.assignment[key]
	return world.town_activities.valid_snapshot(activities,day) \
		and world.neith.valid_snapshot(relay,day) and world.bog_town.valid_witness(quests.witness,day) \
		and world.technology.goals.valid_snapshot({"discovered":quests.discovered,"sewer_log_read":quests.sewer})

static func rewards(before: Dictionary, after: Dictionary, proposed: Dictionary, day: int) -> Dictionary:
	var cash := 0
	var shards := 0
	var souvenirs := 0
	var outfits := 0
	if before.dog.dog == Activities.Dog.REUNITE and after.dog.dog == Activities.Dog.ECHO and proposed.dog == after.dog: cash += 400
	if before.shift.shift == Activities.Shift.TAB and after.shift.shift == Activities.Shift.PAID and proposed.shift == after.shift:
		cash += 500 + int(after.shift.coffee_tip)
	if before.borrow.borrow == Activities.Borrow.RETURN and after.borrow.borrow == Activities.Borrow.DONE and proposed.borrow == after.borrow: cash += 200
	if before.hunt.hunt_step == 2 and after.hunt.hunt_step == 3 and proposed.hunt == after.hunt: souvenirs += 1
	var job: int = before.assignment.job
	if job >= 0 and after.assignment.job == -1 and after.assignment.settled_day == day and proposed.assignment == after.assignment:
		shards = Neith.JOBS[job].pay
	if before.ferry == 0 and after.ferry != 0 and proposed.ferry == after.ferry:
		outfits = 1<<Story.FERRY_OUTFIT
	for i in range(Legacy.LEGENDS.size()):
		var final_chapter: int = Legacy.LEGENDS[i].sites.size()
		if before.legends[i][0]==final_chapter and after.legends[i][0]==final_chapter+1 \
			and proposed.legends[i]==after.legends[i]:
			cash += int(Legacy.LEGENDS[i].reward)
	return {"cash":cash,"shards":shards,"souvenirs":souvenirs,"outfits":outfits}
