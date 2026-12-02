extends ColorRect

signal closed
signal crate_requested
signal dvd_ordered
signal price_changed(item: int, cents: int)

const INK := Color("#142026")
const PANEL := Color("#203039")
const TEXT := Color("#eef3ef")
const MUTED := Color("#b9cecb")
const ACCENT := Color("#a4efd9")

var pages: Array[Control] = []
var wallet_label: Label
var crate_button: Button
var order_button: Button
var stock_labels: Array[Label] = []
var price_labels: Array[Label] = []
var report_title: Label
var report_details: Label

func build(items: Array) -> void:
	color = Color("#091115d9")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 20
	var theme_style := Theme.new()
	theme_style.default_font_size = 20
	theme_style.set_color("font_color", "Label", TEXT)
	theme_style.set_color("font_color", "Button", TEXT)
	theme_style.set_color("font_hover_color", "Button", TEXT)
	theme_style.set_color("font_pressed_color", "Button", INK)
	theme_style.set_color("font_disabled_color", "Button", MUTED.darkened(.2))
	theme_style.set_stylebox("normal", "Button", surface(Color("#304650"), 8))
	theme_style.set_stylebox("hover", "Button", surface(Color("#405865"), 8))
	theme_style.set_stylebox("pressed", "Button", surface(ACCENT, 8))
	theme_style.set_stylebox("disabled", "Button", surface(INK, 8))
	theme = theme_style

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var monitor := PanelContainer.new()
	monitor.custom_minimum_size = Vector2(690, 410)
	var bezel := surface(INK, 20)
	bezel.set_border_width_all(5)
	bezel.border_color = Color("#3e5259")
	bezel.set_content_margin_all(18)
	monitor.add_theme_stylebox_override("panel", bezel)
	center.add_child(monitor)
	var desktop := VBoxContainer.new()
	desktop.add_theme_constant_override("separation", 12)
	monitor.add_child(desktop)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	desktop.add_child(bar)
	var title := label(bar, "Street Shop", 29, ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wallet_label = label(bar, "", 19)
	wallet_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button(bar, "Close").pressed.connect(func(): closed.emit())

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	desktop.add_child(tabs)
	var group := ButtonGroup.new()
	var body := PanelContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var body_style := surface(PANEL, 12)
	body_style.set_content_margin_all(16)
	body.add_theme_stylebox_override("panel", body_style)
	desktop.add_child(body)
	var tab_names := ["Stock Orders", "Set Prices", "Sales Report"]
	for i in range(tab_names.size()):
		var tab := button(tabs, tab_names[i])
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.toggle_mode = true
		tab.button_group = group
		tab.pressed.connect(show_page.bind(i))
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 9)
		body.add_child(page)
		pages.append(page)
		if i == 0: tab.set_pressed_no_signal(true)

	label(pages[0], "Stock on hand", 22, ACCENT)
	for item in items:
		stock_labels.append(label(pages[0], item, 18))
	label(pages[0], "DVD orders arrive with the mail carrier the next day.", 18, MUTED)
	var order_row := HBoxContainer.new()
	order_row.add_theme_constant_override("separation", 8)
	pages[0].add_child(order_row)
	crate_button = button(order_row, "Buy milk crate · $10.00")
	crate_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crate_button.pressed.connect(func(): crate_requested.emit())
	order_button = button(order_row, "Order 1 DVD")
	order_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order_button.pressed.connect(func(): dvd_ordered.emit())

	label(pages[1], "Asking prices", 22, ACCENT)
	for i in range(items.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		pages[1].add_child(row)
		var item_name := label(row, items[i], 20)
		item_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button(row, "−").pressed.connect(price_changed.emit.bind(i, -25))
		var price := label(row, "", 20)
		price.custom_minimum_size.x = 90
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		price_labels.append(price)
		button(row, "+").pressed.connect(price_changed.emit.bind(i, 25))

	report_title = label(pages[2], "", 24, ACCENT)
	report_details = label(pages[2], "", 20)
	report_details.add_theme_constant_override("line_spacing", 7)
	show_page(0)
	hide()

func refresh(cash: float, owned: bool, items: Array, stock: Array, ordered_dvds: int, prices: Array,
		dvd_cost: float, stock_limit: int, report: Dictionary) -> void:
	wallet_label.text = "Cash $%.2f" % cash
	crate_button.text = "Milk crate owned" if owned else "Buy milk crate · $10.00"
	crate_button.disabled = owned or cash < 10.0
	order_button.text = "Order 1 DVD · $%.2f" % dvd_cost
	order_button.disabled = cash < dvd_cost or int(stock[0]) + ordered_dvds >= stock_limit
	for i in range(items.size()):
		stock_labels[i].text = "%s    %d in stock" % [items[i], stock[i]]
		price_labels[i].text = "$%.2f" % (float(prices[i]) / 100.0)
	stock_labels[0].text += "    ·    %d on order" % ordered_dvds
	if report.is_empty():
		report_title.text = "No completed day yet"
		report_details.text = "Your sales report will be ready after the day ends."
		return
	var units: Array = report.units
	var revenue: float = float(report.revenue) / 100.0
	var cost: float = float(report.cost) / 100.0
	report_title.text = "Day %d sales" % report.day
	report_details.text = "%s × %d   ·   %s × %d   ·   %s × %d\nRevenue   $%.2f\nCost of goods sold   $%.2f\nProfit   %s$%.2f" % [
		items[0], units[0], items[1], units[1], items[2], units[2], revenue, cost,
		"−" if revenue < cost else "", absf(revenue - cost),
	]

func show_page(index: int) -> void:
	for i in range(pages.size()):
		pages[i].visible = i == index

func button(parent: Control, words: String) -> Button:
	var control := Button.new()
	control.text = words
	control.custom_minimum_size = Vector2(54, 48)
	parent.add_child(control)
	return control

func label(parent: Control, words: String, px: int, tint: Color = TEXT) -> Label:
	var control := Label.new()
	control.text = words
	control.add_theme_font_size_override("font_size", px)
	control.add_theme_color_override("font_color", tint)
	parent.add_child(control)
	return control

func surface(tint: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(radius)
	return style
