extends RefCounted

const COUNT := 5
const AUTOSAVE := 0
const FIRST_MANUAL := 1
const HISTORY_PATH := "user://baby_bucks_save_history.cfg"
const LEGACY_PATHS := ["user://baby_bucks_save.cfg","user://baby_bucks_save.bak"]

var path := "user://baby_bucks_save_slots.cfg"

func blank() -> Dictionary:
	var slots: Array[Dictionary] = []
	for i in range(COUNT): slots.append({})
	return {"slots":slots,"archive":[],"latest":-1}

func read(valid_progress: Callable) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(path)==OK and config.has_section_key("saves","slots"):
		var data := blank()
		var slots: Variant = config.get_value("saves","slots",[])
		if slots is Array:
			for i in range(mini(slots.size(),COUNT)):
				if valid_entry(slots[i],valid_progress): data.slots[i] = slots[i]
		var archive: Variant = config.get_value("saves","archive",[])
		if archive is Array:
			for entry in archive:
				if valid_entry(entry,valid_progress): data.archive.append(entry)
		var latest: Variant = config.get_value("saves","latest",-1)
		if latest is int and latest in range(COUNT) and not data.slots[latest].is_empty():
			data.latest = latest
		return data
	return migrate(previous_entries(valid_progress))

func migrate(history: Array) -> Dictionary:
	var data := blank()
	var next_manual := FIRST_MANUAL
	for entry: Dictionary in history:
		var index := -1
		if str(entry.get("kind","")).to_lower().contains("autosave"):
			if data.slots[AUTOSAVE].is_empty(): index = AUTOSAVE
		elif next_manual<COUNT:
			index = next_manual
			next_manual += 1
		if index<0:
			data.archive.append(entry)
		else:
			data.slots[index] = entry
			if data.latest<0: data.latest = index
	return data

func previous_entries(valid_progress: Callable) -> Array[Dictionary]:
	var history: Array[Dictionary] = []
	var config := ConfigFile.new()
	if config.load(HISTORY_PATH)==OK:
		var entries: Variant = config.get_value("history","entries",[])
		if entries is Array:
			for entry in entries:
				if valid_entry(entry,valid_progress): history.append(entry)
		if not history.is_empty(): return history
	for i in range(LEGACY_PATHS.size()):
		config.clear()
		if config.load(LEGACY_PATHS[i])!=OK or not config.has_section("progress"): continue
		var progress := {}
		for field in config.get_section_keys("progress"):
			progress[field] = config.get_value("progress",field)
		if valid_progress.call(progress):
			history.append({"progress":progress,"kind":"Previous save" if i==0 else "Previous backup"})
	return history

func valid_entry(entry: Variant, valid_progress: Callable) -> bool:
	return entry is Dictionary and not entry.is_empty() and valid_progress.call(entry.get("progress"))

func write(index: int, progress: Dictionary, valid_progress: Callable) -> bool:
	if index not in range(COUNT) or not valid_progress.call(progress): return false
	var data := read(valid_progress)
	data.slots[index] = {
		"progress":progress,
		"saved_at":Time.get_datetime_string_from_system(false,true),
		"kind":"Autosave" if index==AUTOSAVE else "Manual save",
	}
	var config := ConfigFile.new()
	config.set_value("saves","slots",data.slots)
	config.set_value("saves","archive",data.archive)
	config.set_value("saves","latest",index)
	var temporary := path+".tmp"
	if config.save(temporary)!=OK: return false
	if DirAccess.rename_absolute(temporary,path)!=OK:
		DirAccess.remove_absolute(temporary)
		return false
	return true

func newest(data: Dictionary) -> Dictionary:
	if data.latest in range(COUNT): return data.slots[data.latest]
	var entry := {}
	for candidate: Dictionary in data.slots+data.archive:
		if candidate.is_empty(): continue
		if entry.is_empty() or str(candidate.get("saved_at",""))>str(entry.get("saved_at","")): entry = candidate
	return entry
