extends RefCounted

const VOICES := {
	"vivian ashford": {
		"greeting":"The walk by this gate is the only bit of Westwood where I meet anyone new.",
		"rain":"Rain is good for the roses. I worry more about what the delivery trucks do to the roots.",
		"topics":[
			{"label":"Ask about the gardens","line":"We used to grow all our own roses. Now the caretaker asks before he changes a single bed.",
				"answers":[["Ask what she still plants","White roses by the front steps. My grandmother started those.","The white roses are still holding up.",1],["Ask about the fountain","That’s where I like to sit when there are guests.","Next visit I’ll point out the fountain.",1]]},
			{"label":"Ask about estate security","line":"The guards know the neighbors. It helps if they have a name before somebody wanders through the side hedge.",
				"answers":[["Ask how to visit properly","Get to know someone who lives here. I can add trusted guests to the front-gate list.","Glad you asked about visiting the right way.",1],["Say you prefer the side hedge","The guards will have an opinion about that.","I hope you’ve been keeping clear of the hedge.",-1]]}
		]},
	"tom": {
		"greeting":"If you’re here for coffee, give me a minute. I’m counting a delivery that hasn’t arrived.",
		"rain":"Rain like this makes the pump receipts turn into little white flags.",
		"topics":[
			{"label":"Ask about the delivery","line":"The tanker runs late when traffic backs up near the laundromat. I usually hear the driver before I see him.",
				"answers":[["Check the side road","That’s the first place I’d look. I’ll keep the apron clear.","You had a good hunch about the tanker and the side road.",1],["Tell him to take a break","Maybe after I count every gallon twice.","You told me to take a break. I still owe myself one.",0]]},
			{"label":"Talk about the old pumps","line":"See the pump with the crooked dial? It belonged to my dad. He called it reliable because it always stuck at the same number.",
				"answers":[["Keep it as a landmark","I like that. Everybody already gives directions from it.","You said I should keep Dad’s old pump.",1],["Get a new dial","A new dial costs more than the whole pump is worth.","You thought the old pump could use a new dial.",0]]},
			{"label":"Ask about night traffic","line":"Late at night, every pair of headlights looks like my last customer. Usually it’s the same patrol car.",
				"answers":[["Ask what time to head home","If the streetlights start warming up, I’m already sweeping the forecourt.","I hope you took my streetlight advice.",1],["Offer to count the cars","You’ll lose count as soon as the patrol starts making laps.","Did you ever finish counting those headlights?",0]]}
		]},
	"larry": {
		"greeting":"Machines one through six are for laundry. If you’re here for anything else, talk to me.",
		"rain":"Wet sidewalks, muddy cuffs. That’s a good day for the laundry.",
		"topics":[
			{"label":"Ask about the back room","line":"Spare parts, old records, and a chair that doesn’t match the others. Why do you ask?",
				"answers":[["Leave the subject alone","You and I can do business.","You know when to leave a subject alone. I remember that.",1],["Ask about the records","You’re curious. I hope you’re also good at minding your own business.","You were very interested in my paperwork.",-1]]},
			{"label":"Ask what a favor costs","line":"A favor costs me time. Most people remember what I did and forget what it cost.",
				"answers":[["Agree to be upfront","Then we’ll get along. I like terms everyone can repeat.","You said you like the terms upfront. So do I.",1],["Say favors should be free","Sure. You can open your own laundry and try that.","Still giving out free favors?",-1]]},
			{"label":"Ask about lost pockets","line":"I get buttons, loose change, and the occasional watch. If it matters, check your pockets before you start a load.",
				"answers":[["Ask where to sell a watch","Try the flea market. Tell them you found it yourself.","Did you try the flea market for that watch?",1],["Check your own pockets","That’s the first good business decision I’ve seen today.","Better check those pockets again.",0]]}
		]},
	"jack bennett": {
		"greeting":"I know who’s home by which garage doors are open. I’ve lived on this block a long time.",
		"rain":"Rain ruined my yard-sale signs once. The prices ran together and somebody offered me twelve hundred dollars.",
		"topics":[
			{"label":"Find a yard sale","line":"Watch for a table at the end of a driveway. People put the good boxes out early, before the sun warms up the pavement.",
				"answers":[["Ask what to look for","Old watches are worth a look. A seller might have a box full of them with the batteries taken out.","Hope you got first look at the yard-sale tables.",1],["Say you like browsing late","Then you’re in luck. Nobody has ever beaten you to a bent coat hanger.","Find any good leftovers at the yard sales?",0]]},
			{"label":"Ask about the Bennetts","line":"Emily and I used to race home from the bus stop. She still claims she won the last one.",
				"answers":[["Ask Emily for her version","Go ahead. Just don’t tell her I sent you.","Did Emily tell you she won that race?",1],["Side with Jack","Thanks. I’ll treasure your vote and never mention it in my house.","Good to see somebody remembers my side of the race.",1]]},
			{"label":"Ask why he stays here","line":"I had a chance to move. Then I realized I knew which front steps everybody sat on when they needed company.",
				"answers":[["Say that’s worth keeping","That’s what I thought. There’s room on ours if you need it.","There’s still room on the front step.",1],["Ask where he nearly moved","Same town, three bus stops away. It felt farther at the time.","Still think I should have taken that bus farther?",0]]}
		]},
	"emily bennett": {
		"greeting":"Jack will tell you he knows everyone on this street. I know who needs their casserole dish back.",
		"topics":[
			{"label":"Ask about Jack’s bus race","line":"He took the long way around the mailbox and still insists the course was unfair.",
				"answers":[["Declare Emily the winner","Finally. A ruling I can tape to the fridge.","I’m still counting your ruling in my favor.",1],["Call for a rematch","Only if I get to pick the mailbox.","Jack’s still pretending he didn’t hear about the rematch.",1]]},
			{"label":"Ask about the doorstep","line":"If a neighbor leaves a clean dish on your step, there’s a good chance they want cake.",
				"answers":[["Ask where to get cake","Try a community event. Somebody always brings a second tray.","Did you manage to find a slice of cake?",1],["Offer to return a dish","That’s how I lost my favorite bowl. There’s a painted pear on the bottom.","If you see a bowl with a painted pear, that’s mine.",1]]}
		]},
	"rowan": {
		"greeting":"Been to Pinewatch yet? The trail signs make more sense before dark.",
		"topics":[
			{"label":"Ask about bear country","line":"If the trail goes quiet all at once, head back toward the station. Bears get the whole forest. We get the marked trail.",
				"answers":[["Stick to marked paths","That’s what I do when nobody’s watching, too.","Keep following those Pinewatch trail signs.",1],["Ask about wildlife from town","Early mornings. Keep your distance and let them cross.","Seen any wildlife from a safe distance yet?",1]]},
			{"label":"Ask about the rescue station","line":"People remember the whistle and forget the dry socks. The dry socks do more for morale.",
				"answers":[["Ask what to pack","Water, a light, and something bright enough to see from the trail.","I hope you packed something bright for the trail.",1],["Ask how often he gets called","More after rain. Folks see a puddle where I see two wet boots.","Watch those low trails after rain.",0]]}
		]},
	"keeper june": {
		"greeting":"Maple Lake’s usually quiet by this bench. If a duck asks for your seat, you might as well move.",
		"topics":[
			{"label":"Ask about Maple Lake","line":"There are a few docks. Pick the one where you can see the water around the posts. That’s where I stop to listen.",
				"answers":[["Ask which side is quieter","Try the far side of the lake once the families pack up.","Did you get a quiet minute by the lake?",1],["Ask about the park paths","Follow the water and the paths will bring you back around.","Have you walked all the way around the lake yet?",1]]},
			{"label":"Ask about the ducks","line":"I counted twelve yesterday. Every time I started over, one moved behind a shrub.",
				"answers":[["Offer to count from the dock","Go ahead. I need a second opinion before I put it in my notebook.","Did you come up with a better duck count?",1],["Say to leave them guessing","Fair. If they can count me, I don’t need to count them.","I still think there are twelve ducks. Don’t tell them.",0]]}
		]},
	"wick": {
		"greeting":"If you’re new to Southside, take a look around before you buy anything. A good deal will still be here in five minutes.",
		"topics":[
			{"label":"Ask about Southside trades","line":"Everybody brings me something they can’t use and asks if I have the one thing they need. Sometimes I get to say yes.",
				"answers":[["Ask how to spot a fair offer","Start with what you can use today. The things you might use someday get expensive fast.","Did you find a trade that was actually useful?",1],["Ask what people never sell","A favorite tool. If somebody offers you theirs, ask why.","Still keeping an eye out for used tools?",0]]},
			{"label":"Ask about a day’s work","line":"Ask around Southside when there’s a crew out. They’re more likely to remember a face than a name on a sign.",
				"answers":[["Ask who to approach","Talk to whoever’s waiting nearby. They’ll tell you who’s really running things.","Did the crew have anything for you to do?",1],["Say you’ll look around first","Take your time. The same faces tend to come back.","Recognize anybody in Southside yet?",1]]}
		]},
	"pippin": {
		"greeting":"If the shoes don’t feel right in here, they won’t feel better two bus stops away.",
		"topics":[
			{"label":"Ask which shoes run fastest","line":"The Pace Pros are the quickest pair I sell. For most errands, the Canvas Walkers are plenty.",
				"answers":[["Ask whether upgrades stack","You wear your fastest pair. One foot in each box won’t do you any favors.","Still looking for a faster pair of shoes?",1],["Ask about mud","I sell dry-ground shoes. Try the outfitter for boots that can handle a wet trail.","Did you get those trail boots for the mud?",1]]},
			{"label":"Ask about the shop window","line":"I put my best runners on the mannequin. The only thing they’ve outrun is a dust rag.",
				"answers":[["Offer to race it","No, thanks. I don’t want to see it lose its confidence.","The mannequin says it’s ready for that race.",1],["Offer to dust the window","That might be a better use for the shoes I already have.","I finally dusted that window.",1]]}
		]},
	"mail carrier": {
		"greeting":"Every block has one mailbox that closes properly. I get a little thrill when I find it.",
		"topics":[
			{"label":"Ask about doorstep deliveries","line":"I like a clear path from the walk to the door. If I have to step over a planter, your package takes the scenic route.",
				"answers":[["Promise to clear the path","That’ll make you the most popular address on this block.","Thanks for thinking about the route up to your door.",1],["Ask about thank-you parcels","Try the post office. You can check back there for a reply.","Did the post office have a reply for you?",1]]},
			{"label":"Ask about the longest walk","line":"The houses near the river. I keep stopping to see whether the fish are jumping.",
				"answers":[["Suggest a fishing break","Maybe when I’ve got an empty bag and nobody’s waiting on a letter.","Have the fish been jumping by the river?",1],["Ask for a shortcut","I’ve got one, but it’s only a shortcut on the way back.","I’m still keeping that shortcut to myself.",0]]}
		]},
	"kit": {
		"greeting":"I came up here for the view. I stayed because I forgot to bring a drink and didn’t want to walk back.",
		"topics":[
			{"label":"Ask about the overlook","line":"Look down the valley from behind the rail. When the shops open, their windows catch the light one by one.",
				"answers":[["Ask which shop lights first","Usually the baker. Some mornings I beat them. I don’t bake anything, though.","Did you catch the first windows lighting up?",1],["Stay on the safe side","Good. I came to look at the town, not become its emergency bulletin.","Stick to the safe side of the rail up here.",1]]},
			{"label":"Talk about the crows","line":"There’s one that waits until I unwrap lunch. I think it knows the sound of wax paper.",
				"answers":[["Bring a better lunchbox","Great. It’ll learn the sound of a latch.","I tried a lunchbox. The crow now watches my hands.",1],["Ask what’s for lunch","It was a sandwich. By now it may be communal property.","The crow would like to know what you brought this time.",1]]}
		]}
}

const LOCAL_GREETS := {
	"home":["I’ve got a little time before I head back inside.","I usually take the long way around the block. Today I’ve only made it to here.","Give me a second. I’m trying to remember if I locked the door."],
	"shops":["I get a minute to myself between customers.","If you’re passing through, the interesting stuff is usually outside the window.","It’s different here before the regulars turn up."],
	"trail":["Take your time out here. The trail looks different on the walk back.","I can tell who’s new around here by how often they stop to look around.","If I keep walking I’ll miss half the things I came to see."]
}
const LOCAL_TOPICS := {
	"home":[
		{"label":"Ask who lives nearby","line":"You’ll meet more people on their front walks than you will knocking on doors. Try when folks are coming out in the morning.",
			"answers":[["Say you’re new here","Pick one street and learn the names first. The rest will come.","How many neighbors have you met since we talked?",1],["Ask who’s usually outside","Depends which houses have a spot in the shade.","Did you find anyone out on the front walk?",0]]},
		{"label":"Ask about weekend plans","line":"I’m sorting the boxes by the door. Half of it is stuff I borrowed and the other half is stuff I want back.",
			"answers":[["Ask about yard sales","There’ll be somebody setting up a table when the weather clears. Look for the driveways with boxes.","I kept an eye out for a yard-sale table, like we talked about.",1],["Offer an empty box","I might take you up on that. A good box always gets spoken for.","You offered a box. I’m still making room for one.",1]]},
		{"label":"Talk about the town bus","line":"You can learn a lot about this place by watching which stops people get off at.",
			"answers":[["Ask where to start","Try the neighborhood stop. Then ride somewhere you haven’t walked to yet.","Did you take that first ride out of the neighborhood?",1],["Say you prefer walking","Then you’ll get to know every curb in town.","How’s the walking tour coming along?",0]]},
		{"label":"Ask about the mailbox","line":"My mailbox lid squeaks. If I get a delivery before breakfast, half the street hears it.",
			"answers":[["Ask what’s coming","A thank-you card, hopefully. The last thing I got was a bill for the mailbox.","Still waiting on the good kind of mail.",1],["Say it’s a useful doorbell","I’d call it a feature and charge extra for it.","The mailbox doorbell is still working.",1]]}
	],
	"shops":[
		{"label":"Ask about busy hours","line":"Everybody thinks they’re beating the rush until they all arrive at once.",
			"answers":[["Ask when to come back","Early, if you can. I have more time to talk before the first line forms.","You picked a good time to stop in again.",1],["Ask who comes in first","Usually someone grabbing something on the way to work.","Still studying who gets here first?",0]]},
		{"label":"Ask about local work","line":"In this town people ask for work in person. Listen for someone calling you over.",
			"answers":[["Ask where to look","Try the residential streets. Folks step out when they have something they need done.","Have you found work out on the residential streets?",1],["Say you’re saving for home","That gives you a reason to keep the small jobs, too.","How’s the money for your place coming along?",1]]},
		{"label":"Ask where to take old finds","line":"Somebody brought in a watch so old it didn’t even have a place for a battery.",
			"answers":[["Ask about the flea market","That’s where I’d get it looked at. Anybody there will tell you what they think it’s worth.","Did the flea market help with your old finds?",1],["Ask if it still worked","It did twice a day, if you read it right.","I’ve still got that stuck clock joke in my head.",1]]}
	],
	"trail":[
		{"label":"Ask about the water","line":"I like looking at the river from the bank. It moves quicker than it looks, especially after rain.",
			"answers":[["Ask where to fish","Try the tackle shop. They'll know which spots you can reach from the bank.","Did you find a spot to fish from the bank?",1],["Say you’ll stick to bridges","Good. You can see quite a bit from up there.","I hope the bridges have been treating you well.",1]]},
		{"label":"Ask where the path goes","line":"The town signs get you to the big places. The little paths are good when you already know where you want to end up.",
			"answers":[["Ask about bus stops","When you spot a shelter, remember where it is. The walk back always feels longer.","Have you been spotting bus shelters on your walks?",1],["Say you’re exploring","Give yourself time to come back before dark. It gets hard to see the turnoffs.","Find a good walk since we last talked?",1]]},
		{"label":"Ask what they’re looking for","line":"If I stop somewhere quiet for a few minutes, I usually spot something I’d have walked right past.",
			"answers":[["Ask what they found last time","A duck in the reeds. I only saw it when it started complaining.","Any good duck sightings since we spoke?",1],["Say you’ll try that","It works better if you put the map away first.","Did you find a quiet place to stop?",1]]}
	]
}

static func voice(id: String, title: String, household: bool) -> Dictionary:
	var name_key := title.to_lower().trim_prefix("ranger ")
	if VOICES.has(name_key): return VOICES[name_key]
	var group := "trail" if id.begins_with("bog_") or id.begins_with("lookout_") or id in ["park","wick"] else "shops"
	if household or id.begins_with("walker_"): group = "home"
	var greets: Array = LOCAL_GREETS[group]
	return {"greeting":greets[posmod(id.hash(),greets.size())],"topics":LOCAL_TOPICS[group]}
