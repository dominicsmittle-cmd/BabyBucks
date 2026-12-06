extends RefCounted

# Each stop lists a site, an action, and the evidence received there.
const QUESTS := [
	["Nico’s Million-Dollar Shoe",1,0,900,1,[
		[0,"Inspect Nico’s shoe","There’s a brass key sewn under the heel. Its tag reads B-12."],
		[1,"Open Unit B-12","The locker contains a rent ledger with a name circled: I. Bell."],
		[5,"Ask about I. Bell","The diner regulars send you to Bell’s old apartment."],
		[7,"Open Bell’s strongbox","The strongbox holds Bell’s emergency envelope. Nico insists on splitting it."],
		[0,"Give Nico his share","Nico keeps the key and trades you a shuttered-shop token."]]],
	["The Package Nobody Ordered",2,10,1100,3,[
		[4,"Sign for the humming parcel","The parcel makes the counter scale read backwards."],
		[6,"Check the parcel after dark","The club’s speaker pulls two notes out of the parcel. A technician recognizes the signal."],
		[8,"Isolate the signal","An alien contact crystal drops safely out of its shielding."],
		[4,"Close the delivery ticket","The depot lets you keep the crystal and pays the unclaimed delivery fee."]]],
	["The Night Southside Went Silent",3,20,1500,2,[
		[5,"Check the shuttered diner","The staff left in a hurry. Their chalkboard says to meet after dark."],
		[6,"Follow the last lights","The club is empty. A tape points to the abandoned apartments."],
		[7,"Find the missing residents","They’ve been waiting out the fog by an old emergency receiver."],
		[8,"Ground the receiver","The workshop routes the receiver through a grounded coil. The warning tone stops."],
		[5,"Tell the diner the way is clear","The regulars come back for breakfast and pass around a collection for you."]]],
	["Larry’s Last Favor",5,50,2500,4,[
		[9,"Hear Larry out","Larry has the original records linking the district’s forced buyouts to the investigation."],
		[1,"Recover the duplicate ledger","The duplicate proves who paid for the closures."],
		[7,"Interview a displaced tenant","Bell’s neighbor wants the records made public."],
		[9,"Decide who gets the ledger","Larry backs your decision to put the district businesses in charge."],
		[5,"Tell the block who’s in charge","The diner starts a new community ledger with space for every business."]]],
	["A Receipt for Sal",1,0,300,0,[[2,"Take the return slip","Sal has two receipts for the same broken radio."],[3,"Match the serial number","Lost Property finds the matching ticket."],[2,"Return the right ticket","Sal marks the other copy void and pays the finder’s fee."]]],
	["Lunch for the Yard",1,0,350,0,[[5,"Pick up the lunch tin","The cook packed the repairs crew’s usual lunch."],[0,"Deliver the lunch tin","Nico leaves a clean tray for the crew and passes you their tip."]]],
	["Mona’s Spare Buttons",1,0,300,0,[[10,"Pick up Mona’s swatches","Mona needs to match the blue fabric from an old coat."],[7,"Check the sewing basket","A tin of navy buttons is still in the empty apartment."],[10,"Deliver the buttons","Mona pays you and marks her stall as a good place to ask for directions."]]],
	["Crates for Wick",2,10,525,0,[[4,"Read Wick’s packing list","Three stamp colors identify the swap crates."],[10,"Sort the crates at the stall","Wick pays out and opens the night swap."]]],
	["The Spare Washer",2,10,550,0,[[9,"Take a washer to inspect","Larry hands you a deformed washer from the big machine."],[8,"Cut a replacement","The bench press makes a new washer from a spare blank."],[9,"Return the replacement","The laundromat gets its spin cycle back."]]],
	["Sal’s Radio Hour",2,20,625,0,[[2,"Collect the dead radio","Sal bets the radio only needs an aerial."],[8,"Test the radio at the bench","The radio still has power. The spare aerial fits."],[5,"Deliver the repaired radio","The diner tunes it to the local station."]]],
	["Unit 9 Has a Leak",2,20,700,0,[[1,"Read Unit 9’s work order","Rain has been coming in around the rear flashing."],[8,"Get the patch roll","There’s one usable roll beside the bench."],[1,"Patch Unit 9","The manager pays you the full maintenance rate."]]],
	["Lights Back On",3,20,850,1,[[6,"Read the club’s fault board","The club lost its exterior lantern circuit."],[8,"Test the spare relay","The spare relay passes a continuity check."],[6,"Fit the new relay","The lantern circuit comes back up."]]],
	["The Wrong Address",3,30,950,1,[[4,"Compare the address labels","A delivery was intercepted and returned with two different labels."],[7,"Find the old routing sheet","The abandoned mailbox contains the original route."],[4,"Correct the delivery record","The sender pays the fee to get the shipment back on the right route."]]],
	["The Brass Standard",4,30,1200,2,[[0,"Weigh the brass marker","The yard’s scale keeps losing its zero."],[8,"Calibrate the marker","The workshop engraves its true weight."],[0,"Set the yard’s scale","The next scrap loads get paid out at their real weight."]]],
	["Copies for Everybody",4,40,1300,2,[[9,"Pick up the closure orders","Larry gives you the signed originals."],[4,"Make a depot copy","A copy goes into the public delivery book."],[5,"Post copies at the diner","Every business on the block can finally read the orders."]]],
]

# Title, site, leads, activity, and what a witness can do.
const EVENTS := [
	["Police questioning",10,3,2,"RADIO","Listen to the officer’s request for a delivery witness."],
	["An argument over change",5,0,1,"ARGUE","Check the two receipts and show which one is doubled."],
	["Nico’s lucky find",0,2,1,"BROWSE","Help Nico mark the bin where he found the good scrap."],
	["A van at the wrong bay",4,1,3,"WORK","Point out the loading number printed under the shipping label."],
	["An unpaid jacket",2,1,0,"STARTLED","Pick up the dropped price tag as Sal hurries after the buyer."],
	["Mona’s empty pitch",10,0,2,"READ","Read Mona’s note and pass her new pickup spot along."],
	["Larry’s emergency meeting",9,3,1,"HUDDLE","Learn which businesses volunteered their backup radios."],
	["Lantern outage",6,3,2,"REPAIR","Hold the spare lamp while the crew checks the fuse."],
	["A midnight dance-off",6,0,1,"LAUGH","Vote for the dancer who stayed on the beat."],
	["A safe behind the depot",4,2,3,"BROWSE","Read the shipping stencil and get a salvage tip for finding it."],
	["Scrap scale dispute",0,2,1,"ARGUE","Find the loose weight under the scale."],
	["The diner’s last slice",5,1,2,"EAT","Share the last pie slice and sweep up the crumbs."],
	["A coat for the fog",10,0,2,"WORK","Help stack the coats being set aside for the fog watch."],
	["Apartment mail drop",7,1,0,"READ","Match the mail to the apartment numbers on the list."],
	["A workshop demonstration",8,3,1,"REPAIR","Test the repaired handcart on the lane."],
	["Storage inspection",1,3,0,"BROWSE","Read the chalked numbers on the tagged storage doors."],
	["A bag of mismatched socks",9,2,0,"LAUGH","Pair the socks and put the orphaned ones in Lost Property."],
	["A found keyring",3,1,2,"TALK","Identify the owner from the depot tag."],
	["Investigators at the depot",4,3,1,"RADIO","Read the public manifest before the clerk files it."],
	["Farewell breakfast",5,3,0,"EAT","Help set an extra table for the last shift."],
]

static func done(steps: Array, id: int) -> bool:
	return steps[id]>=QUESTS[id][5].size()

static func reputation(steps: Array) -> int:
	var total := 0
	for i in range(QUESTS.size()):
		if done(steps,i): total += 5 if i>=4 else 10
	return total

static func newly_done(before: Array, after: Array) -> int:
	var mask := 0
	for i in range(QUESTS.size()):
		if not done(before,i) and done(after,i): mask |= 1<<i
	return mask

static func valid_steps(steps: Variant) -> bool:
	if not steps is Array or steps.size()!=QUESTS.size(): return false
	for i in range(QUESTS.size()):
		if not steps[i] is int or steps[i]<0 or steps[i]>QUESTS[i][5].size(): return false
	return true

static func outfit(id: int) -> int:
	if id==0: return 1<<4
	if id==3: return 1<<5
	return 0
