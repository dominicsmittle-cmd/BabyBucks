extends ColorRect

signal closed

const Design := preload("res://CozyTheme.gd")
const Catalog := preload("res://HouseCatalog.gd")
const DARK := Color("#233c37")
const MUTED := Color("#654e40")

var world: Node3D
var page := 0
var group := 0
var page_content: VBoxContainer
var address: Label
var funds: Label
var bank_amount: LineEdit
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
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",Design.surface(Color("#ddeadd"),Color("#94b39e"),14,16))
	page_content.add_child(card)
	var profile := VBoxContainer.new()
	card.add_child(profile)
	label(profile,"Bank",31)
	label(profile,"Savings balance",17)
	label(profile,"$%.2f" % (world.bank_cents/100.0),36)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",9)
	page_content.add_child(row)
	bank_amount = LineEdit.new()
	bank_amount.placeholder_text = "Amount in dollars"
	bank_amount.custom_minimum_size = Vector2(184,48)
	bank_amount.max_length = 12
	bank_amount.add_theme_color_override("font_color",DARK)
	bank_amount.add_theme_color_override("font_placeholder_color",MUTED)
	bank_amount.add_theme_stylebox_override("normal",Design.surface(Color("#fffefa"),Color("#9e7954")))
	row.add_child(bank_amount)
	action(row,"Deposit",48).pressed.connect(transfer.bind(true))
	action(row,"Withdraw",48).pressed.connect(transfer.bind(false))
	feedback = label(page_content,"Move money between cash and savings.",17,MUTED)

static func parse_cents(value: String) -> int:
	var chunks := value.strip_edges().split(".",true)
	if chunks.is_empty() or chunks.size()>2 or not chunks[0].is_valid_int() or int(chunks[0])<0: return 0
	for character in chunks[0]:
		if not character in "0123456789": return 0
	var cents := int(chunks[0])*100
	if chunks.size()==2:
		var tail := chunks[1]
		if tail.length()>2: return 0
		for character in tail:
			if not character in "0123456789": return 0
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
	rebuild()
	feedback.text = "%s $%.2f." % ["Deposited" if deposit else "Withdrew",cents/100.0]

func build_store():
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
		var installed: bool = int(world.house_installed.get(group,-1))==id
		var owned: bool = world.house_owned.has(id)
		var msg := "Installed" if installed else "Install" if owned else "Buy  $%.2f" % (int(entry[1])/100.0)
		var button := action(body,msg,38)
		button.disabled = installed or not owned and world.cash_cents()<int(entry[1])
		button.pressed.connect(choose_product.bind(id))
	feedback = label(page_content,"Buying installs the item. You can reinstall purchases for free.",15,MUTED)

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
	var home: Control = world.lot
	label(page_content,home.home_name(),22)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	page_content.add_child(row)
	if home.level<3:
		label(page_content,"Next home  ·  "+home.NAMES[home.level+1],18)
		var pick := action(row,"Buy for $%.2f" % home.CASH[home.level])
		pick.disabled = not home.can_upgrade(false)
		pick.pressed.connect(upgrade.bind(false))
		var salvage := action(row,"$%.2f + %d %s" % [home.SALVAGE_CASH[home.level],home.MATERIAL[home.level],"cardboard" if home.level==0 else "scrap"])
		salvage.disabled = not home.can_upgrade(true)
		salvage.pressed.connect(upgrade.bind(true))
	var old := HBoxContainer.new()
	old.add_theme_constant_override("separation",8)
	page_content.add_child(old)
	var path := action(old,"Lay stones   $2 or 3 cardboard")
	path.disabled = bool(home.fixtures&home.PATH) or world.cash_cents()<200 and world.collected_litter[2]<3
	path.pressed.connect(fixture.bind(home.PATH))
	var lamp := action(old,"Porch lantern   $4 or 2 scrap")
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
