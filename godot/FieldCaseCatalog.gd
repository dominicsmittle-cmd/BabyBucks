extends RefCounted

const WorldExpansion := preload("res://WorldExpansion.gd")

const Southside := preload("res://Southside.gd")

const GRAYWATER := {
	"id":"graywater_bypass","title":"The Graywater Bypass",
	"evidence":[
		{"name":"Pump tag","where":"Eastbank · West boardwalk entrance","at":(Vector3(138.35,0,-130.8)+WorldExpansion.EASTBANK_SHIFT),
			"directions":"Find the tag where the west boardwalk starts.",
			"text":"W-2 sends fog to the sewer. That’s the pump to stop."},
		{"name":"Pump note","where":"Eastbank · Main boardwalk","at":(Vector3(149.2,0,-112.6)+WorldExpansion.EASTBANK_SHIFT),
			"directions":"Follow the boardwalk south. Turn east at the fork.",
			"text":"Choose DRAIN to stop the fog. RECIRCULATE keeps it going."},
	],
	"terminal":{"name":"Pump controls","where":"Eastbank · North fork of the main boardwalk","at":(Vector3(175.15,0,-116.8)+WorldExpansion.EASTBANK_SHIFT),
		"text":"Which pump and setting will stop the fog by the sewer?"},
	"tasks":[{"choices":["W-2, then Drain","W-2, then Recirculate","Main pump, then Drain"],"answer":0}],
	"result":"The fog is clearing by the sewer. Visit the house by the pipe tomorrow morning.",
}

const CASES := [
	{
		"id":"quarry_pressure","title":"The Last Shift",
		"evidence":[
			{"name":"Shift incident report","where":"Amphitheatre service shed · West of the trailhead","at":Vector3(-95,0,87.7),
				"text":"The upper line carried air after the cave-in. Pressure stayed trapped in the lower line. Mara circled LOWER RETURN on the incident sheet."},
			{"name":"Pressure test chart","where":"Southside · Old Foundry Yard","at":Southside.FOUNDRY_CHART,
				"directions":"Follow Warehouse Road into Southside. Look for the two old brick furnaces on the north side of the road, opposite the warehouse yard. The chart is on the board facing the street.",
				"text":"The brass clamp opens at two bars. At one bar the gasket binds. At three bars the service latch stays shut."},
			{"name":"Drain inspection stamp","where":"Amphitheatre east path · Maple Lake approach","at":Vector3(-49,0,105.4),
				"text":"The return drain was fitted with a ceramic elbow. The repair note says the elbow must stay wet until the pressure settles."},
		],
		"terminal":{"name":"Clamp test stand","where":"Amphitheatre trailhead · Undercroft approach","at":Vector3(-84.5,0,94),
			"text":"A service line runs into the mine. Set up the clamp release here, then use either mine entrance."},
		"tasks":[
			{"prompt":"Which line should the test stand drain?","choices":["Upper line","Lower return","Both lines"],"answer":1},
			{"prompt":"Set the target pressure and choose how to protect the repaired elbow.","choices":["Two bars, wet elbow","One bar, wet elbow","Two bars, dry elbow"],"answer":0},
		],
		"result":"The service line releases the regulator’s safety clamp. The mine valves or the overnight bypass can now depressurize the housing.",
	},
	{
		"id":"ruins_archive","title":"The Buried Survey",
		"evidence":[
			{"name":"Survey index","where":"Historic Old Town · History Hall front wall","at":(Vector3(-225.4,0,-58.32)+WorldExpansion.OLD_TOWN_SHIFT),
				"text":"The original survey was stamped with a reed. Later public copies used a tower. Only the original can configure the hidden cradle."},
			{"name":"Ridge sighting stone","where":"Overgrown Ruins · West of the Sunken Garden","at":(Vector3(-135.1,0,-171.1)+WorldExpansion.RUINS_SHIFT),
				"text":"A channel and a well line up with the two survey slots. The channel was cut first. The well was added to correct drift in the far slot."},
			{"name":"Floodglass marker","where":"Overgrown Ruins · South of the watchtower","at":(Vector3(-90.3,0,-146.9)+WorldExpansion.RUINS_SHIFT),
				"text":"A calibration pane is green on one side and amber on the other. The amber face points downstream, away from the well."},
		],
		"terminal":{"name":"Survey calibration table","where":"Overgrown Ruins · Between the two courtyards","at":(Vector3(-115.6,0,-157.75)+WorldExpansion.RUINS_SHIFT),
			"text":"The table controls the cradle remotely. Select the original notch, align the channels, and match the colored glass."},
		"tasks":[
			{"prompt":"Which stamp and slot order belong to the original survey?","choices":["Tower, channel then well","Reed, well then channel","Reed, channel then well"],"answer":2},
			{"prompt":"Which direction should the amber face point?","choices":["Toward the well","Downstream from the well","Up toward the watchtower"],"answer":1},
		],
		"result":"The cradle accepts the original survey. Enter through the watchtower dials or the cistern trail to recover the flight computer.",
	},
	{
		"id":"cliff_harmonics","title":"The Third Echo",
		"evidence":[
			{"name":"Repeater service slip","where":"Northside Cliffs · Trail entrance","at":Vector3(-22.1,0,-84.5),
				"text":"The east repeater duplicates the strongest sound. When a pair arrives together, use the weaker reading. The strong reading is the echo."},
			{"name":"Wind ribbon log","where":"Northside Cliffs · Switchback Rest","at":Vector3(-24.7,0,-116.0),
				"text":"The tower’s fixed cable is marked inland. The cable marked open sky swings in the wind and doubles each pulse."},
			{"name":"Reference beat chart","where":"Northside Cliffs · East Ridge shelter","at":Vector3(43.1,0,-152.4),
				"text":"The calibration recording opens with a short beat, waits, then ends with a long beat. The reversed version was left by the backup beacon."},
		],
		"terminal":{"name":"Echo cancellation panel","where":"Northside Cliffs · Summit junction","at":Vector3(17.4,0,-178.4),
			"text":"This panel isolates the antenna from the town’s repeater. Use the three field notes to choose a reference and cable."},
		"tasks":[
			{"prompt":"Choose the recording to cancel the repeater’s false pulse.","choices":["Stronger, short then long","Weaker, long then short","Weaker, short then long"],"answer":2},
			{"prompt":"Connect the reference receiver to the fixed cable.","choices":["Inland lead","Open-sky lead","Both leads"],"answer":0},
		],
		"result":"The false echoes drop away. The sheltered winch and exposed relay can both release the antenna once you tune the true carrier.",
	},
	{
		"id":"eastbank_manifest","title":"Under the Waterline",
		"evidence":[
			{"name":"Night ferry waybill","where":"Eastbank · Foggy east boardwalk","at":(Vector3(213.46,0,-107.0)+WorldExpansion.EASTBANK_SHIFT),
				"text":"Rook’s repaired heat exchanger shipped as crate 27. The crew hid it under a shipment labeled gear housing, with a blue stripe on the crate."},
			{"name":"Sling load card","where":"Eastbank · West arm of the boardwalk","at":(Vector3(139.5,0,-112.65)+WorldExpansion.EASTBANK_SHIFT),
				"text":"Anything with an internal coil must travel upright. Tip it onto its side and the coil slides into the hinge."},
			{"name":"High-water repair note","where":"Eastbank · North fishing crossing","at":(Vector3(193.1,0,-153.5)+WorldExpansion.EASTBANK_SHIFT),
				"text":"During high water, the inner chain is jammed. Rook’s emergency note says to hoist from the outer chain after securing the crate."},
		],
		"terminal":{"name":"Transfer sling controls","where":"Eastbank · Eastern boardwalk fork","at":(Vector3(213.73,0,-138.5)+WorldExpansion.EASTBANK_SHIFT),
			"text":"A chain disappears under the boards. Enter the cargo mark and set the sling before opening the salvage rack or maintenance compartment."},
		"tasks":[
			{"prompt":"Which cargo mark should the sling select?","choices":["27, blue stripe","31, blue stripe","27, white stripe"],"answer":0},
			{"prompt":"How should the sling lift the heat exchanger?","choices":["Inner chain, upright","Outer chain, on its side","Outer chain, upright"],"answer":2},
		],
		"result":"The transfer sling raises crate 27. Follow the cargo tags or the knock trail to open its compartment and collect the radiator.",
	},
	{
		"id":"wrong_address","title":"Wrong Address","reward":"Pressed violet bookmark",
		"evidence":[
			{"name":"Unclaimed letter","where":"Post office · South entrance walkway","at":Vector3(45.5,0,37.4),
				"text":"A letter for Tessa says: ‘I still leave your violet on the library step.’ The number 16 has been crossed out twice."},
			{"name":"Renumbering notice","where":"Historic Old Town · History Hall front wall","at":(Vector3(-228.65,0,-58.32)+WorldExpansion.OLD_TOWN_SHIFT),
				"text":"The library closed years ago. Its keeper Tessa moved to the old reading room beside the community plaza."},
		],
		"terminal":{"name":"Reading room letterbox","where":"Community plaza · Along the north side of the green","at":Vector3(12.8,0,60.6),
			"text":"Tessa leaves a slot open for letters. A violet grows through the cover."},
		"tasks":[{"choices":["Deliver the letter to Tessa","Leave it on the old library step","Return it to the sender"],"answer":0}],
		"result":"Tessa takes the letter and reads it in her old chair. She gives you a violet bookmark from her last day at the library.",
	},
	{
		"id":"last_picture","title":"The Last Picture","reward":"Pinewatch photo print",
		"evidence":[
			{"name":"Camera trap sleeve","where":"Pinewatch · Along the ranger trail","at":(Vector3(133.6,0,78.3)+WorldExpansion.PINEWATCH_SHIFT),
				"text":"The last frame shows a crooked pine and two pale stones. The sleeve says it was taken at the station facing the rising sun."},
			{"name":"Trail photo guide","where":"Pinewatch · South of the first bend","at":(Vector3(115,0,93)+WorldExpansion.PINEWATCH_SHIFT),
				"text":"The East Glade has two pale stones and a bent pine. The old lookout has a lone fir. The creek has no trees on that bank."},
		],
		"terminal":{"name":"Ranger’s photo tray","where":"Pinewatch · Ranger desk clearing","at":(Vector3(145.0,0,72.6)+WorldExpansion.PINEWATCH_SHIFT),
			"text":"The ranger can recreate the exposure if you identify its location."},
		"tasks":[{"choices":["Print the East Glade frame","Print the lookout frame","Print the creek frame"],"answer":0}],
		"result":"The last shot shows a ranger teaching a child to point a camera at the morning light. The ranger makes you a copy.",
	},
	{
		"id":"bell_below","title":"The Bell Below","reward":"Brass ferry striker",
		"evidence":[
			{"name":"Bellmaker’s tally","where":"Eastbank · North boardwalk entrance","at":(Vector3(113.4,0,-143.4)+WorldExpansion.EASTBANK_SHIFT),
				"text":"The original bell cracked on the last crossing. This one is the practice bell the crew used to teach new deckhands."},
			{"name":"Deckhand’s note","where":"Eastbank · Western public boardwalk","at":(Vector3(138.3,0,-123.6)+WorldExpansion.EASTBANK_SHIFT),
				"text":"They boxed the spare during the flood. Two wishes were written on the lid: keep it at the water, or let the children ring it in town."},
		],
		"terminal":{"name":"Spare ferry bell","where":"Eastbank · Tackle shop turnout","at":(Vector3(207.1,0,-90.6)+WorldExpansion.EASTBANK_SHIFT),
			"text":"A salvaged crate holds the bell and two spare strikers. There is room on the lid for a destination."},
		"tasks":[{"choices":["Hang it at the landing","Send it to the community plaza"]}],
		"endings":["The bell goes back to the water. Its first ring carries over the boardwalk.","Children at the plaza ring the bell when the evening stalls close."],
	},
	{
		"id":"spare_seat","title":"The Spare Seat","reward":"Carved maple leaf",
		"evidence":[
			{"name":"Sunday picnic note","where":"Maple Lake · North picnic walk","at":Vector3(7.4,0,86.3),
				"text":"The extra chair was for a traveler who never knew where they would be on Sundays. The caretaker’s only request was to leave it by the water."},
			{"name":"Caretaker’s sketch","where":"Maple Lake · South shore trail","at":Vector3(22.3,0,138.1),
				"text":"The original bench was made from maple. A bench with a spare seat still stands by the southeast path, facing the lake."},
		],
		"terminal":{"name":"The vacant bench","where":"Maple Lake · Southeast shore","at":Vector3(157,0,162),
			"text":"There is space for an inscription or a simple sign asking people to leave one seat free."},
		"tasks":[{"choices":["Add the caretaker’s story","Keep the seat free and unmarked"]}],
		"endings":["You leave a small inscription for new travelers. There is still room to sit down.","You keep its story between you and the lake. The extra seat stays open."],
	},
	{
		"id":"blue_hour","title":"Blue Hour","reward":"Hand-painted sky card",
		"evidence":[
			{"name":"Painter’s color card","where":"Historic Old Town · By the well","at":(Vector3(-214.9,0,-58.7)+WorldExpansion.OLD_TOWN_SHIFT),
				"text":"The painter used slate for the hills and a warm edge for the final window. The window held on to sunset after the hill went blue."},
			{"name":"Evening sketch","where":"Northside Cliffs · Summit picnic area","at":Vector3(6.2,0,-182.4),
				"text":"The finished sketch leaves the hill quiet and cool. The window on the left is a warm amber. The right window was already dark."},
		],
		"terminal":{"name":"Painter’s display frame","where":"Historic Old Town · Main street","at":(Vector3(-206.5,0,-58.1)+WorldExpansion.OLD_TOWN_SHIFT),
			"text":"The empty frame is waiting for someone to finish the study."},
		"tasks":[{"choices":["Slate hills, amber left window","Amber hills, blue left window","Slate hills, amber right window"],"answer":0}],
		"result":"The completed study goes into the street-facing frame. Tucked inside is a sky card the painter left for whoever finished it.",
	},
	{
		"id":"lantern_keeper","title":"The Lantern Keeper","reward":"Green lantern lens",
		"evidence":[
			{"name":"Keeper’s inventory","where":"Cemetery · Main approach","at":Vector3(-211,0,15.3),
				"text":"The red lens meant a road was closed. The green lens meant the path was still open to anyone walking home."},
			{"name":"Evening memorial ribbon","where":"Cemetery · Outside the side gate","at":Vector3(-176.3,0,60.5),
				"text":"The keeper always left a green light for late workers. This ribbon was tied here by a night-shift family."},
		],
		"terminal":{"name":"Keeper’s lantern post","where":"Cemetery · Approach to the main gate","at":Vector3(-207.9,0,16.1),
			"text":"The lamp still works. Choose what it should signal to someone passing by after closing."},
		"tasks":[{"choices":["Light the green lens","Light the red lens","Put both lenses in the lamp"],"answer":0}],
		"result":"A green light comes on over the path. Behind the lamp you find a spare lens with the keeper’s initials etched into it.",
	},
	GRAYWATER,
]
