--!nonstrict
-- Soldier kits: what a player on foot carries. Slots 1 to 3 are weapons, then grenades.
-- Tier I is free; the others cost a few credits (never Robux). {id, nation, tier, ...}
local K = { ORDER = {}, DEFAULT = "Rifleman" } :: any
local function kit(id, nation, tier, name, role, arms, frags, smokes, text)
	K[id] = { id = id, nation = nation, tier = tier, name = name, role = role, arms = arms, frags = frags, smokes = smokes, text = text, class = "infantry" }
	table.insert(K.ORDER, id)
end
kit("Rifleman", "RUS", 1, "Rifleman", "Russian motor rifles", { "AK74", "RPG7", "Makarov" }, 3, 1, "Good at everything. The rocket launcher stops light armour.")
kit("GI", "USA", 1, "US Rifleman", "United States infantry", { "M4A1", "M72", "M9" }, 3, 1, "Fast, accurate rifle and a light launcher that reloads quickly.")
kit("Conscript", "SOV", 1, "Conscript", "Soviet infantry", { "AKM", "RPG7", "Makarov" }, 4, 1, "The AKM kicks hard and hits hard.")
kit("Raider", "GER", 1, "Raider", "Close quarters", { "MP5", "M72", "P8" }, 5, 3, "Submachine gun and a bag of grenades for clearing houses.")
kit("Panzerjaeger", "GER", 2, "Panzerjäger", "Tank hunter", { "G36", "Pzf3", "P8" }, 2, 2, "The Panzerfaust 3 goes through the side of any tank.")
kit("PLA", "PRC", 2, "PLA Grenadier", "Chinese infantry", { "QBZ95", "PF98", "QSZ92" }, 3, 1, "Heavy 120 mm launcher with a long reach.")
kit("Breacher", "USA", 2, "Breacher", "House clearing", { "M1014", "CarlGustaf", "M9" }, 4, 2, "Shotgun for rooms, Carl Gustaf for walls.")
kit("GunnerPKM", "SOV", 2, "Machine Gunner PKM", "Fire support", { "PKM", "Makarov" }, 2, 2, "A hundred rounds before you have to reload.")
kit("GunnerSAW", "USA", 2, "Machine Gunner SAW", "Fire support", { "M249", "M9" }, 2, 2, "Light machine gun with a 150-round box.")
kit("GunnerMG3", "GER", 3, "Machine Gunner MG3", "Fire support", { "MG3Foot", "P8" }, 2, 2, "Nothing on foot fires faster.")
kit("SniperSVD", "SOV", 3, "Sharpshooter SVD", "Marksman", { "SVD", "Makarov" }, 2, 2, "Semi-automatic rifle with a 4x sight.")
kit("StingerTeam", "USA", 3, "Stinger Team", "Air defence", { "M4A1", "FIM92", "M9" }, 2, 1, "Heat-seeking missiles against jets and helicopters.")
kit("IglaTeam", "RUS", 3, "Igla Team", "Air defence", { "AK74", "IglaS", "Makarov" }, 2, 1, "Heat-seeking missiles against jets and helicopters.")
kit("Vampir", "RUS", 4, "Vampir Team", "Tank hunter", { "AK74", "RPG29", "Makarov" }, 2, 2, "Tandem warhead: the strongest rocket a soldier can carry.")
kit("SniperM82", "USA", 4, "Sniper M82", "Marksman", { "M82", "M9" }, 2, 2, "The .50 stops a man with one shot and cracks light vehicles.")
return K
