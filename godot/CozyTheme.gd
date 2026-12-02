extends RefCounted

const INK := Color("#402e24")
const PAPER := Color("#fff0d1")
const LEAF := Color("#376657")
const BRASS := Color("#c98a54")

static func surface(fill: Color, edge: Color, radius: int = 13, margin: float = 8.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style

static func make() -> Theme:
	var skin := Theme.new()
	skin.default_font_size = 18
	for button in ["Button","OptionButton","MenuButton","CheckButton"]:
		skin.set_color("font_color",button,INK)
		skin.set_color("font_hover_color",button,INK)
		skin.set_color("font_focus_color",button,INK)
		skin.set_color("font_pressed_color",button,Color("#fff8e4"))
		skin.set_color("font_disabled_color",button,Color("#766957"))
		skin.set_stylebox("normal",button,surface(PAPER,Color("#bd8a5f"),17))
		skin.set_stylebox("hover",button,surface(Color("#ffe3a8"),BRASS,17))
		skin.set_stylebox("pressed",button,surface(LEAF,Color("#224c40"),17))
		skin.set_stylebox("disabled",button,surface(Color("#ddd2b7"),Color("#c1ae91"),17))
		var focus := surface(Color.TRANSPARENT,Color("#7ac3ae"),17,0)
		skin.set_stylebox("focus",button,focus)
	skin.set_stylebox("panel","PanelContainer",surface(Color("#f7e5c4"),Color("#bb875e"),15,13))
	skin.set_stylebox("panel","AcceptDialog",surface(Color("#f7e5c4"),Color("#bb875e"),15,14))
	skin.set_color("font_color","Label",INK)
	return skin
