-- STAYVILLE: bestiary entries and the notes hidden around town. Shared by server and client.
local Lore = {}

Lore.CREATURES = {
	{ id = "Smiler", name = "The Smiler", text = "Comes into town at dusk looking like a lost traveller. At night the face changes. Knocks, tries handles, peeks through windows, pretends to leave.", survive = "Lock BOTH doors. Close the curtains. Never open the door at night." },
	{ id = "Watcher", name = "The Watcher", text = "A tall shape standing where you can just see it. It never attacks.", survive = "Don't stare. Walk toward it and it's gone. Every time it sees you, the others come for you first." },
	{ id = "Listener", name = "The Listener", text = "Blind. Faster than anyone can run. It lives in the woods and hunts by sound.", survive = "Crouch (C) or stand still. It cannot open doors." },
	{ id = "Mimic", name = "The Mimic", text = "Knocks with a friend's name and a friend's voice: 'It's me, open up!'", survive = "Check the survivors list. If your friend isn't outside, it isn't your friend." },
	{ id = "Crawler", name = "The Crawler", text = "Lives under the floorboards. The boards creak a few seconds before it comes up.", survive = "When the floor creaks, get on a bed, a table or the stairs. Under the bed is the worst place to be." },
	{ id = "Lantern", name = "The Lantern Lady", text = "Walks the streets with a lamp. Its light holds you in place.", survive = "Stay out of her light. Streetlamps make you easy to find." },
	{ id = "Twins", name = "The Twins", text = "Two of them. One stands where you can see it and giggles. The other is already behind you.", survive = "If you can only see one, turn around." },
	{ id = "Dogs", name = "The Hollow Dogs", text = "A pack in the woods that follows your scent. They don't come into town.", survive = "Cross the creek or reach the streets. Never cross the forest alone at night." },
	{ id = "Wedding", name = "The Wedding Party", text = "On the last night the bells ring and a procession walks down the streets. Anyone outside joins the line.", survive = "When the bells ring: inside, doors shut, and stay away from the windows." },
}

Lore.NOTES = {
	{ id = "n1", text = "Day 3. The roads all bend back. We drove south for an hour and passed the diner twice." },
	{ id = "n2", text = "Whatever knocks at night knows our names. It used Margaret's voice. Margaret has been dead since spring." },
	{ id = "n3", text = "Lock the back door too. They always try the back door." },
	{ id = "n4", text = "The truck at the gas station still runs, I swear it. It just needs parts. Battery, fuel, fuses, plugs." },
	{ id = "n5", text = "Don't make noise in the woods. The thing out there doesn't need eyes." },
	{ id = "n6", text = "The tall one in the trees doesn't hurt you. But every time I see it, it's closer to the house." },
	{ id = "n7", text = "Kids playing in the street at midnight. Two of them. We don't have any kids in town." },
	{ id = "n8", text = "The floor creaked under the bed last night. I'm sleeping on the kitchen table from now on." },
	{ id = "n9", text = "The bells. On the fifth night, the bells. Don't be outside. Don't watch them pass." },
	{ id = "n10", text = "Somebody got out once. Drove that truck straight down Route 9. The sign said WELCOME BACK the next morning." },
	{ id = "n11", text = "Charms work. Hang one on a door and they pass it by. They don't last though." },
	{ id = "n12", text = "If you're reading this, you're the next ones. I'm sorry. Keep the lights on. Keep each other alive." },
}

function Lore.Creature(id)
	for _, c in ipairs(Lore.CREATURES) do
		if c.id == id then
			return c
		end
	end
	return nil
end

return Lore
