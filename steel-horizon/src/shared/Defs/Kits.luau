--!nonstrict
-- Soldier kits: what a player on foot carries. Slots 1 to 3 are weapons, then grenades.
-- Everybody also has a hammer (slot 4) and building supplies; engineers have more of them.
-- The first is free (Shop.STARTER); the others cost a few credits (never Robux). {id, nation, tier, ...}
local K = { ORDER = {}, DEFAULT = "Custom" } :: any
local function kit(id, nation, tier, name, role, arms, frags, smokes, text, supplies)
	K[id] = { supplies = supplies or 100, id = id, nation = nation, tier = tier, name = name, role = role, arms = arms, frags = frags, smokes = smokes, text = text, class = "infantry" }
	table.insert(K.ORDER, id)
end
kit("Rifleman", "RUS", 1, "Rifleman", "Russian motor rifles", { "AK74", "RPG7", "Makarov" }, 3, 1, "Good at everything. The rocket launcher stops light armour.")
kit("GI", "USA", 1, "US Rifleman", "United States infantry", { "M4A1", "M72", "M9" }, 3, 1, "Fast, accurate rifle and a light launcher that reloads quickly.")
kit("Conscript", "SOV", 1, "Conscript", "Soviet infantry", { "AKM", "RPG7", "Makarov" }, 4, 1, "The AKM kicks hard and hits hard.")
kit("Raider", "GER", 1, "Raider", "Close quarters", { "MP5", "M72", "P8" }, 5, 3, "Submachine gun and a bag of grenades for clearing houses.")
kit("Sapper", "RUS", 1, "Combat Engineer", "Builder", { "Bizon", "RPG7", "Makarov" }, 3, 2, "Twice the building supplies, and they come back faster. Press 4 for the hammer.", 220)
kit("Pionier", "GER", 1, "Pionier", "Builder", { "MP7", "M72", "P8" }, 3, 2, "Twice the building supplies, and they come back faster. Press 4 for the hammer.", 220)
kit("GunnerRPK", "SOV", 1, "Machine Gunner RPK", "Fire support", { "RPK", "Makarov" }, 3, 1, "A 75-round drum on a gun you can still run with.")
kit("Panzerjaeger", "GER", 2, "Panzerjäger", "Tank hunter", { "G36", "Pzf3", "P8" }, 2, 2, "The Panzerfaust 3 goes through the side of any tank.")
kit("PLA", "PRC", 2, "PLA Grenadier", "Chinese infantry", { "QBZ95", "PF98", "QSZ92" }, 3, 1, "Heavy 120 mm launcher with a long reach.")
kit("Breacher", "USA", 2, "Breacher", "House clearing", { "M1014", "CarlGustaf", "M9" }, 4, 2, "Shotgun for rooms, Carl Gustaf for walls.")
kit("GunnerPKM", "SOV", 2, "Machine Gunner PKM", "Fire support", { "PKM", "Makarov" }, 2, 2, "A hundred rounds before you have to reload.")
kit("GunnerSAW", "USA", 2, "Machine Gunner SAW", "Fire support", { "M249", "M9" }, 2, 2, "Light machine gun with a 150-round box.")
kit("Ratnik", "RUS", 2, "Ratnik", "Russian special forces", { "AK12", "RPG7", "Makarov" }, 4, 2, "The AK-12 with a red-dot sight stays on target in long bursts.")
kit("KSK", "GER", 2, "KSK Operator", "German special forces", { "HK416", "Pzf3", "P8" }, 4, 2, "Fast, steady rifle and a launcher that opens tanks.")
kit("Ranger", "USA", 2, "Ranger", "United States special forces", { "SCARH", "M72", "DEagle" }, 4, 2, "Heavy rifle, heavy pistol.")
kit("Gebirgsjaeger", "GER", 2, "Gebirgsjäger", "Mountain infantry", { "G3A3", "CarlGustaf", "P8" }, 3, 2, "Three hits from the G3 are always enough.")
kit("GunnerMG3", "GER", 3, "Machine Gunner MG3", "Fire support", { "MG3Foot", "P8" }, 2, 2, "Nothing on foot fires faster.")
kit("GunnerM240", "USA", 3, "Machine Gunner M240", "Fire support", { "M240Foot", "DEagle" }, 2, 2, "Long-range machine gun that hits hard.")
kit("ShockTrooper", "RUS", 3, "Shock Trooper", "House clearing", { "Saiga12", "RPG7", "Makarov" }, 5, 2, "A shotgun that fires as fast as you can click.")
kit("Grenadier", "USA", 3, "Grenadier", "Heavy weapons", { "MGL", "M4A1", "M9" }, 6, 1, "Six grenades in the drum, eighteen in the bag.")
kit("Marksman", "USA", 3, "Marksman M110", "Marksman", { "M110", "DEagle" }, 2, 2, "Twenty quick, exact shots.")
kit("SniperQBU", "PRC", 3, "Sharpshooter QBU-88", "Marksman", { "QBU88", "QSZ92" }, 2, 2, "Light rifle with a 4x sight.")
kit("SniperSVD", "SOV", 3, "Sharpshooter SVD", "Marksman", { "SVD", "Makarov" }, 2, 2, "Semi-automatic rifle with a 4x sight.")
kit("StingerTeam", "USA", 3, "Stinger Team", "Air defence", { "M4A1", "FIM92", "M9" }, 2, 1, "Heat-seeking missiles against jets and helicopters.")
kit("IglaTeam", "RUS", 3, "Igla Team", "Air defence", { "AK74", "IglaS", "Makarov" }, 2, 1, "Heat-seeking missiles against jets and helicopters.")
kit("Vampir", "RUS", 4, "Vampir Team", "Tank hunter", { "AK74", "RPG29", "Makarov" }, 2, 2, "Tandem warhead: the strongest rocket a soldier can carry.")
kit("SniperM82", "USA", 4, "Sniper M82", "Marksman", { "M82", "M9" }, 2, 2, "The .50 stops a man with one shot and cracks light vehicles.")
kit("JavelinTeam", "USA", 4, "Javelin Team", "Tank hunter", { "M4A1", "Javelin", "M9" }, 2, 1, "Lock on to a tank, fire, hide. The missile comes down on its roof.")
kit("SniperG22", "GER", 4, "Sniper G22", "Marksman", { "G22", "P8" }, 2, 2, "The most exact rifle in the game.")
kit("Juggernaut", "USA", 5, "Juggernaut", "Heavy weapons", { "Minigun", "DEagle" }, 3, 1, "Four hundred rounds and six barrels. Slow, but nobody argues.")
-- The loadout from the armoury. What it holds is the player's own choice (Defs/Gear); these are
-- the standard-issue things it starts with. Free for everybody and first on the list.
K.Custom = { supplies = 140, id = "Custom", nation = "RUS", tier = 1, name = "My loadout", role = "Built in the armory", arms = { "AK74", "RPG7", "Makarov" }, frags = 3, smokes = 2, text = "Your own weapons, attachments and skins. Change them in the ARMORY.", class = "infantry", custom = true }
return K
