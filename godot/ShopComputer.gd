extends ColorRect

signal closed

const Design := preload("res://CozyTheme.gd")
const Catalog := preload("res://HouseCatalog.gd")
const HomeLot := preload("res://HomeLot.gd")
const DARK := Color("#233c37")
const MUTED := Color("#654e40")

var world: Node3D
var page := 0
var group := 0
var page_content: VBoxContainer
var address: Label
var funds: Label
var bank_amount: LineEdit
var savings_balance: Label
var feedback: Label
var bank_button: Button
var house_button: Button
var selected_structure := false

func build(game: Node3D):
	world = game
	color = Color("#222a2196")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 36
	theme = Design.make()
	var canvas := CenterContainer.new()
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var window := PanelContainer.new()
	window.custom_minimum_size = Vector2(800,470)
	window.add_theme_stylebox_override("panel",Design.surface(Color("#fff3d7"),Color("#9e7954"),22,16))
	canvas.add_child(window)
	var desktop := VBoxContainer.new()
	desktop.add_theme_constant_override("separation",9)
	window.add_child(desktop)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",8)
	desktop.add_child(header)
	bank_button = action(header,"Bank",46)
	bank_button.pressed.connect(show_site.bind(0))
	house_button = action(header,"House Co",46)
	house_button.pressed.connect(show_site.bind(1))
	address = label(header,"",17,MUTED)
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	address.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	address.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	funds = label(header,"",17,DARK)
	funds.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action(header,"×",46).pressed.connect(func(): closed.emit())

	page_content = VBoxContainer.new()
	page_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_content.add_theme_constant_override("separation",9)
	desktop.add_child(page_content)
	hide()

func open(site: int = 0):
	show_site(site)
	show()

func show_site(site: int):
	page = site
	rebuild()

func label(parent: Control, text: String, size: int, tint: Color = DARK) -> Label:
	var entry := Label.new()
	entry.text = text
	entry.add_theme_font_size_override("font_size",size)
	entry.add_theme_color_override("font_color",tint)
	parent.add_child(entry)
	return entry

func action(parent: Control, text: String, height: float = 45.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = height
	parent.add_child(button)
	return button

func rebuild():
	for child in page_content.get_children():
		page_content.remove_child(child)
		child.queue_free()
	bank_button.disabled = page==0
	house_button.disabled = page==1
	address.text = "bank.town  /  account" if page==0 else "houseco.town  /  catalog"
	refresh_funds()
	if page==0: build_bank()
	else: build_store()

func refresh_funds():
	funds.text = "Cash  $%.2f" % (world.cash_cents()/100.0)

func build_bank():
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	page_content.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation",10)
	row.add_child(left)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",Design.surface(Color("#ddeadd"),Color("#94b39e"),14,16))
	left.add_child(card)
	var profile := VBoxContainer.new()
	card.add_child(profile)
	label(profile,"Bank",30)
	label(profile,"Savings balance",17)
	savings_balance = label(profile,"",35)

	bank_amount = LineEdit.new()
	bank_amount.placeholder_text = "Amount in dollars"
	bank_amount.custom_minimum_size.y = 52
	bank_amount.max_length = 12
	bank_amount.virtual_keyboard_enabled = false
	bank_amount.add_theme_color_override("font_color",DARK)
	bank_amount.add_theme_color_override("font_placeholder_color",MUTED)
	bank_amount.add_theme_stylebox_override("normal",Design.surface(Color("#fffefa"),Color("#9e7954")))
	left.add_child(bank_amount)
	var transfers := HBoxContainer.new()
	transfers.add_theme_constant_override("separation",9)
	left.add_child(transfers)
	for deposit in [true,false]:
		var button := action(transfers,"Deposit" if deposit else "Withdraw",52)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(transfer.bind(deposit))
	feedback = label(left,"Enter an amount using the keypad.",17,MUTED)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var keypad := GridContainer.new()
	keypad.columns = 3
	keypad.add_theme_constant_override("h_separation",7)
	keypad.add_theme_constant_override("v_separation",7)
	row.add_child(keypad)
	for key in ["1","2","3","4","5","6","7","8","9",".","0","⌫"]:
		var button := action(keypad,key,53)
		button.name = "Key"+("Delete" if key=="⌫" else "Decimal" if key=="." else key)
		button.custom_minimum_size.x = 73
		button.pressed.connect(enter_bank_key.bind(key))
	action(keypad,"Clear",47).pressed.connect(func(): bank_amount.clear())
	action(keypad,"All cash",47).pressed.connect(fill_bank_amount.bind(true))
	action(keypad,"Savings",47).pressed.connect(fill_bank_amount.bind(false))
	refresh_bank_balance()

func enter_bank_key(key: String):
	var previous := bank_amount.text
	if key=="⌫":
		bank_amount.text = previous.left(previous.length()-1) if not previous.is_empty() else ""
		return
	if key=="." and ("." in previous or "," in previous): return
	if previous.length()>=bank_amount.max_length: return
	var fraction := previous.replace(",",".").split(".")
	if fraction.size()==2 and fraction[1].length()>=2: return
	bank_amount.text = ("0" if key=="." and previous.is_empty() else previous)+key
	bank_amount.caret_column = bank_amount.text.length()

func fill_bank_amount(cash: bool):
	var amount: int = world.cash_cents() if cash else world.bank_cents
	bank_amount.text = "%.2f" % (amount/100.0)
	bank_amount.caret_column = bank_amount.text.length()

func refresh_bank_balance():
	savings_balance.text = "$%.2f" % (world.bank_cents/100.0)
	refresh_funds()

static func parse_cents(value: String) -> int:
	var amount := value.strip_edges().trim_prefix("$").strip_edges().replace(",",".")
	if amount.length()>12: return 0
	var chunks := amount.split(".",true)
	if chunks.is_empty() or chunks.size()>2: return 0
	for chunk in chunks:
		for character in chunk:
			if not character in "0123456789": return 0
	var cents := int(chunks[0])*100
	if chunks.size()==2:
		var tail := chunks[1]
		if tail.length()>2: return 0
		if not tail.is_empty(): cents += int(tail)*(10 if tail.length()==1 else 1)
	return cents

func transfer(deposit: bool):
	var cents := parse_cents(bank_amount.text)
	if cents<=0:
		feedback.text = "Enter an amount like 2.50."
		return
	if not world.transfer_bank(cents,deposit):
		feedback.text = "There’s not enough in %s." % ("cash" if deposit else "savings")
		return
	bank_amount.clear()
	refresh_bank_balance()
	feedback.text = "%s $%.2f." % ["Deposited" if deposit else "Withdrew",cents/100.0]

func build_store():
	if not world.starter_home:
		label(page_content,"House Co",29,Color("#845232"))
		label(page_content,"Starter tent and computer",22)
		label(page_content,"House Co will set up both at your lot for free.",17,MUTED)
		action(page_content,"Claim starter package").pressed.connect(claim_starter_package)
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation",7)
	page_content.add_child(head)
	var title := label(head,"House Co",29,Color("#845232"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(3):
		var choice := action(head,["Inside","Outside","Buildings"][i],43)
		choice.disabled = (i==2 and selected_structure) or (not selected_structure and i==int(group/5.0))
		choice.pressed.connect(section.bind(i))
	if selected_structure:
		build_structure()
		return
	var selectors := HBoxContainer.new()
	selectors.add_theme_constant_override("separation",6)
	page_content.add_child(selectors)
	for i in range(5):
		var id := (5 if group>=5 else 0)+i
		var chip := action(selectors,Catalog.GROUPS[id],40)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.disabled = id==group
		chip.pressed.connect(category.bind(id))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",9)
	grid.add_theme_constant_override("v_separation",8)
	page_content.add_child(grid)
	for slot in range(5):
		var id := group*5+slot
		var entry: Array = Catalog.PRODUCTS[id]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(240,121)
		card.add_theme_stylebox_override("panel",Design.surface(Color("#fff9e9"),Color("#d4b487"),14,9))
		grid.add_child(card)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation",6)
		card.add_child(body)
		var paint := ColorRect.new()
		paint.custom_minimum_size.y = 12
		paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paint.color = Color(entry[2])
		body.add_child(paint)
		label(body,entry[0],17)
		label(body,Catalog.DETAILS[id],14,MUTED)
		var installed: bool = int(world.house_installed.get(Catalog.slot(id),-1))==id
		var owned: bool = world.house_owned.has(id)
		var msg := "Installed" if installed else "Install" if owned else "Buy  $%.2f" % (int(entry[1])/100.0)
		var button := action(body,msg,38)
		button.disabled = installed or not owned and world.cash_cents()<int(entry[1])
		button.pressed.connect(choose_product.bind(id))
	feedback = label(page_content,"Buying installs the item. You can reinstall purchases for free.",15,MUTED)

func claim_starter_package():
	if not world.claim_starter_home(): return
	rebuild()
	feedback.text = "Tent and computer set up. Ellis gave you a DVD to sell at the Community Center. Check your PDA for directions."

func section(index: int):
	selected_structure = index==2
	if not selected_structure: group = index*5
	rebuild()

func category(index: int):
	group = index
	rebuild()

func choose_product(id: int):
	if world.buy_house_product(id):
		rebuild()
		feedback.text = Catalog.PRODUCTS[id][0]+" installed."

func build_structure():
	var home: HomeLot = world.lot
	var tiers := HBoxContainer.new()
	tiers.add_theme_constant_override("separation",8)
	page_content.add_child(tiers)
	for i in range(home.NAMES.size()):
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel",Design.surface(Color("#fff9e9"),Color("#d4b487"),12,9))
		tiers.add_child(card)
		var tier := VBoxContainer.new()
		card.add_child(tier)
		label(tier,home.NAMES[i],17)
		var status := "Current home" if i==home.level else ("Previous tier" if i<home.level else "$%.2f cash" % home.CASH[i-1])
		label(tier,status,15,MUTED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	page_content.add_child(row)
	if home.level<home.NAMES.size()-1:
		label(row,"Next  ·  "+home.NAMES[home.level+1],18)
		var pick := action(row,"Buy for $%.2f" % home.CASH[home.level])
		pick.disabled = not home.can_upgrade(false)
		pick.pressed.connect(upgrade.bind(false))
		var salvage := action(row,"$%.2f + %d %s" % [home.SALVAGE_CASH[home.level],home.MATERIAL[home.level],"cardboard" if home.level==0 else "scrap"])
		salvage.disabled = not home.can_upgrade(true)
		salvage.pressed.connect(upgrade.bind(true))
	var old := HBoxContainer.new()
	old.add_theme_constant_override("separation",8)
	page_content.add_child(old)
	var path := action(old,"Stepping stones · Installed" if home.fixtures&home.PATH else "Lay stones   $2 or 3 cardboard")
	path.disabled = bool(home.fixtures&home.PATH) or world.cash_cents()<200 and world.collected_litter[2]<3
	path.pressed.connect(fixture.bind(home.PATH))
	var lamp := action(old,"Porch lantern · Installed" if home.fixtures&home.LANTERN else "Porch lantern   $4 or 2 scrap")
	lamp.disabled = bool(home.fixtures&home.LANTERN) or world.cash_cents()<400 and world.collected_litter[3]<2
	lamp.pressed.connect(fixture.bind(home.LANTERN))
	feedback = label(page_content,"%d cardboard  •  %d scrap metal" % [world.collected_litter[2],world.collected_litter[3]],17,MUTED)

func upgrade(salvage: bool):
	world.lot.upgrade(salvage)
	rebuild()

func fixture(kind: int):
	if kind==world.lot.PATH: world.lot.add_path()
	else: world.lot.add_lamp()
	rebuild()
