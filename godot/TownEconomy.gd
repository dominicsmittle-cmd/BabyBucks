extends RefCounted

const ROD_PRICE := 725
const RETAIL_OUTFITS := 3
const OUTFITS := [
	["Dockworker blues",425,6,3],["Orchard workwear",525,2,7],["Old Town evening wear",700,4,4],["Harbor Signal Jacket",0,1,2],
	["Nico’s brass-trim jacket",0,7,4],["Southside night shift",0,5,6],
]

var world: Node3D
var reinforced_rod := false
var outfits := 0
var outfit := -1

func setup(game: Node3D):
	world = game

func buy_rod_upgrade() -> bool:
	if reinforced_rod or not spend(ROD_PRICE): return false
	reinforced_rod = true
	return true

func spend(price: int) -> bool:
	var cash: int = world.cash_cents()
	if cash<price: return false
	world.recycling_cash = (cash-price)/100.0
	world.refresh_recycling_hud()
	return true

func outfit_colors(colors: Array) -> Array:
	return colors_for_outfit(colors,outfit)

static func colors_for_outfit(colors: Array, equipped: int) -> Array:
	if equipped in range(OUTFITS.size()):
		colors[0] = OUTFITS[equipped][2]
		colors[4] = OUTFITS[equipped][3]
	return colors

func show_wardrobe():
	var journal = world.technology
	journal.open_panel("Owned outfits","","Outfits from Trail Outfitters have no effect on movement.")
	journal.add_choice("Custom clothes",equip_from_pda.bind(-1),outfit<0)
	for i in range(OUTFITS.size()):
		if outfits&(1<<i): journal.add_choice(OUTFITS[i][0],equip_from_pda.bind(i),outfit==i)
	journal.add_choice("Back to pack",journal.show_pack)

func equip_from_pda(index: int):
	if not world.technology.field_safe(): return
	equip(index)
	show_wardrobe()

func equip(index: int):
	if index>=0 and (index>=OUTFITS.size() or outfits&(1<<index)==0): return
	outfit = index
	world.paint_player_appearance()

func snapshot() -> Dictionary:
	return {"gear":int(reinforced_rod),"outfits":outfits,"outfit":outfit}

func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary: return false
	var gear_bits: Variant = data.get("gear",0)
	var wardrobe: Variant = data.get("outfits",0)
	var equipped: Variant = data.get("outfit",-1)
	return gear_bits is int and gear_bits>=0 and wardrobe is int and wardrobe in range(1<<OUTFITS.size()) \
		and equipped is int and equipped in range(-1,OUTFITS.size()) and (equipped==-1 or wardrobe&(1<<equipped)!=0)

func restore(data: Dictionary):
	reinforced_rod = (int(data.get("gear",0))&1)!=0
	outfits = data.get("outfits",0)
	outfit = data.get("outfit",-1)
