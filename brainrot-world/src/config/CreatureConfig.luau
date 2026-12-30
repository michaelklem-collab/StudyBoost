--!nonstrict
-- Every creature in the game: name, rarity, what it earns, and its entry in the encyclopedia.
-- Shapes and movement are in Shared/Creatures under the same id.
--   Kind    how to get it: Wild, Fusion, Catwalk, Egg, Fish or Trophy (see FindConfig)
--   Coins   Meme Coins a second while it lives in a park
--   Weight  wild ones only: how often it turns up in its World ("Meadow" if nothing else is said)
local C = {}

C.RARITY = { "Common", "Rare", "Epic", "Legendary", "Mythic" }
C.RANK = {}
for i, r in C.RARITY do
	C.RANK[r] = i
end
C.COLOR = {
	Common = Color3.fromRGB(120, 214, 110),
	Rare = Color3.fromRGB(76, 164, 255),
	Epic = Color3.fromRGB(190, 104, 255),
	Legendary = Color3.fromRGB(255, 178, 40),
	Mythic = Color3.fromRGB(255, 78, 140),
}

C.LIST = {
	-- Meme Meadows
	{ Id = "Dino", Name = "Dizzy Dino", Kind = "Wild", Rarity = "Common", Coins = 1, Weight = 20, Personality = "Clumsy", Description = "Roars at its own tail. Loses every time." },
	{ Id = "Toaster", Name = "Toasty Tim", Kind = "Wild", Rarity = "Common", Coins = 1, Weight = 20, Personality = "Jumpy", Description = "Goes DING when it is happy, scared or hungry. So always." },
	{ Id = "Jelly", Name = "Wobbly Wanda", Kind = "Wild", Rarity = "Common", Coins = 1, Weight = 20, Personality = "Dreamy", Description = "Forgot that jellyfish live in the sea. Nobody has told her." },
	{ Id = "Banana", Name = "Boogie Banana", Kind = "Wild", Rarity = "Common", Coins = 1, Weight = 20, Personality = "Show-off", Description = "Wears shades at night. Slips on nobody but itself." },
	{ Id = "Cat", Name = "Captain Biscuit", Kind = "Wild", Rarity = "Common", Coins = 1, Weight = 20, Personality = "Bossy", Description = "Outranks you. Backflips when nobody is looking." },
	{ Id = "Penguin", Name = "Waddle Wally", Kind = "Wild", Rarity = "Common", Coins = 1, Weight = 20, Personality = "Hopeful", Description = "Practises flying every day. Today is the day!" },
	{ Id = "Robot", Name = "Beep Bolton", Kind = "Wild", Rarity = "Rare", Coins = 3, Weight = 9, Personality = "Polite", Description = "Says sorry to doors. His head turns all the way round." },
	{ Id = "Shark", Name = "Grumpy Gus", Kind = "Wild", Rarity = "Rare", Coins = 3, Weight = 9, Personality = "Grumpy", Description = "Not angry, that is just his face. Well, a bit angry." },
	{ Id = "Television", Name = "Telly Nelly", Kind = "Wild", Rarity = "Rare", Coins = 3, Weight = 9, Personality = "Chatty", Description = "Has 400 channels and all of them are her." },
	{ Id = "Pizza", Name = "Peppy Roni", Kind = "Wild", Rarity = "Rare", Coins = 3, Weight = 9, Personality = "Cheesy", Description = "Tells jokes until somebody melts." },
	{ Id = "Turtle", Name = "Speedy Todd", Kind = "Wild", Rarity = "Rare", Coins = 3, Weight = 9, Personality = "Relaxed", Description = "Holds the world record for being nearly there." },
	{ Id = "Alien", Name = "Zorp", Kind = "Wild", Rarity = "Epic", Coins = 8, Weight = 3.4, Personality = "Curious", Description = "Came to study humans. Got stuck on memes." },
	{ Id = "Ghost", Name = "Boo Boo", Kind = "Wild", Rarity = "Epic", Coins = 8, Weight = 3.4, Personality = "Shy", Description = "Practises saying boo in the mirror. There is nobody in the mirror." },
	{ Id = "Spaceship", Name = "Ufo Fofo", Kind = "Wild", Rarity = "Epic", Coins = 8, Weight = 3.4, Personality = "Dizzy", Description = "Knows three directions: up, round and oops." },
	{ Id = "Volcano", Name = "Burpy Mountain", Kind = "Wild", Rarity = "Legendary", Coins = 20, Weight = 1.1, Personality = "Hot-headed", Description = "Ate something spicy a million years ago." },
	{ Id = "Lightning", Name = "Zippy Zap", Kind = "Wild", Rarity = "Legendary", Coins = 20, Weight = 1.1, Personality = "Hyper", Description = "Has never sat down. Charges your phone if you ask nicely." },
	-- Candy Catastrophe
	{ Id = "Donut", Name = "Dozy Donut", Kind = "Wild", World = "Candy", Rarity = "Common", Coins = 2, Weight = 20, Personality = "Sleepy", Description = "There is a hole in its story. And in its middle." },
	{ Id = "Frog", Name = "Froggo von Hop", Kind = "Wild", World = "Candy", Rarity = "Common", Coins = 2, Weight = 20, Personality = "Noble", Description = "Kiss him and he turns into a slightly bigger frog." },
	{ Id = "Cupcake", Name = "Cuppy Cakes", Kind = "Wild", World = "Candy", Rarity = "Common", Coins = 2, Weight = 20, Personality = "Sweet", Description = "Lifts the icing when it says hello. Very good manners." },
	{ Id = "Duck", Name = "Sir Quacks", Kind = "Wild", World = "Candy", Rarity = "Common", Coins = 2, Weight = 20, Personality = "Angry", Description = "Wears boots to be ready for puddles and for war." },
	{ Id = "Capybara", Name = "Capy Barry", Kind = "Wild", World = "Candy", Rarity = "Common", Coins = 2, Weight = 20, Personality = "Unbothered", Description = "The orange has been there since Tuesday. He does not mind." },
	{ Id = "IceCream", Name = "Brain Freeze", Kind = "Wild", World = "Candy", Rarity = "Rare", Coins = 5, Weight = 9, Personality = "Chilly", Description = "Thinks so fast that its head hurts." },
	{ Id = "Bear", Name = "Gummy Gary", Kind = "Wild", World = "Candy", Rarity = "Rare", Coins = 5, Weight = 9, Personality = "Bouncy", Description = "Gives soft hugs. You will be sticky all day." },
	{ Id = "Axolotl", Name = "Axel Lottle", Kind = "Wild", World = "Candy", Rarity = "Rare", Coins = 5, Weight = 9, Personality = "Smiley", Description = "Has never had a bad day. Does not know what one is." },
	{ Id = "Unicorn", Name = "Sparkle Steve", Kind = "Wild", World = "Candy", Rarity = "Epic", Coins = 12, Weight = 3.4, Personality = "Fabulous", Description = "Yes, he is real. Yes, his name is Steve." },
	{ Id = "Boombox", Name = "Bass Bob", Kind = "Wild", World = "Candy", Rarity = "Epic", Coins = 12, Weight = 3.4, Personality = "Loud", Description = "WHAT? SORRY, CAN YOU SAY THAT AGAIN?" },
	{ Id = "Star", Name = "Twinkle", Kind = "Wild", World = "Candy", Rarity = "Epic", Coins = 12, Weight = 3.4, Personality = "Bright", Description = "Fell from the sky and decided to stay for dessert." },
	{ Id = "Dragon", Name = "Tiny Blaze", Kind = "Wild", World = "Candy", Rarity = "Legendary", Coins = 30, Weight = 1.1, Personality = "Fierce", Description = "Breathes warm air and calls it fire." },
	-- made in the fusion machine
	{ Id = "Catloaf", Name = "Catloaf", Kind = "Fusion", Rarity = "Rare", Coins = 5, Personality = "Cosy", Description = "Sits like a loaf because it is one. Always lands butter side up." },
	{ Id = "Dinoster", Name = "Dinoster", Kind = "Fusion", Rarity = "Rare", Coins = 5, Personality = "Crunchy", Description = "Breakfast from 66 million years ago. The tail is the plug." },
	{ Id = "RoboJelly", Name = "RoboJelly", Kind = "Fusion", Rarity = "Epic", Coins = 10, Personality = "Precise", Description = "Wobbles at exactly 4.2 wobbles a second." },
	{ Id = "Pengutron", Name = "Pengu-Tron", Kind = "Fusion", Rarity = "Epic", Coins = 10, Personality = "Determined", Description = "Built its own propeller. Penguins can fly now, thank you." },
	{ Id = "SharkVision", Name = "SharkVision", Kind = "Fusion", Rarity = "Epic", Coins = 14, Personality = "Dramatic", Description = "Live from the deep, in 8K. K stands for teeth." },
	{ Id = "CosmicBanana", Name = "Cosmic Banana", Kind = "Fusion", Rarity = "Epic", Coins = 20, Personality = "Wise", Description = "Peeled once and saw the whole galaxy." },
	{ Id = "AstroCat", Name = "AstroCat", Kind = "Fusion", Rarity = "Epic", Coins = 20, Personality = "Brave", Description = "One small step for cat. Then a nap." },
	{ Id = "PhantomPizza", Name = "Phantom Pizza", Kind = "Fusion", Rarity = "Legendary", Coins = 26, Personality = "Spooky", Description = "The slice you forgot in the box. It did not forget you." },
	{ Id = "StaticSpook", Name = "Static Spook", Kind = "Fusion", Rarity = "Legendary", Coins = 26, Personality = "Sneaky", Description = "Do not sit so close to the screen." },
	{ Id = "LavaPenguin", Name = "Lava Penguin", Kind = "Fusion", Rarity = "Legendary", Coins = 48, Personality = "Fiery", Description = "Melted its iceberg. Says it was already like that." },
	{ Id = "ThunderTorto", Name = "Thunder Torto", Kind = "Fusion", Rarity = "Mythic", Coins = 56, Personality = "Mighty", Description = "First you see him. Much, much later you hear him." },
	{ Id = "Eruptosaur", Name = "Eruptosaur", Kind = "Fusion", Rarity = "Mythic", Coins = 56, Personality = "Explosive", Description = "Went extinct, was not in the mood, came back." },
	{ Id = "Turtlecake", Name = "Turtlecake", Kind = "Fusion", Rarity = "Rare", Coins = 7, Personality = "Festive", Description = "It is always somebody's birthday. Today it is yours!" },
	{ Id = "Cupfroggo", Name = "Cupfroggo", Kind = "Fusion", Rarity = "Rare", Coins = 7, Personality = "Fluffy", Description = "Baked at 180 degrees until it said ribbit." },
	{ Id = "Capydonut", Name = "Capydonut", Kind = "Fusion", Rarity = "Rare", Coins = 8, Personality = "Zen", Description = "Floats through life in a donut. Goals." },
	{ Id = "Duckosaurus", Name = "Duckosaurus", Kind = "Fusion", Rarity = "Rare", Coins = 8, Personality = "Fearsome", Description = "QUOAR! That means bread, please." },
	{ Id = "Sharkbet", Name = "Sharkbet", Kind = "Fusion", Rarity = "Epic", Coins = 16, Personality = "Frosty", Description = "You take a bite. Then it takes a bite." },
	{ Id = "Pengelato", Name = "Pengelato", Kind = "Fusion", Rarity = "Epic", Coins = 16, Personality = "Elegant", Description = "Never melts. Spins on one toe to stay cool." },
	{ Id = "DJQuack", Name = "DJ Quack", Kind = "Fusion", Rarity = "Epic", Coins = 18, Personality = "Cool", Description = "Drops the bass, then drops the bread." },
	{ Id = "Axobot", Name = "Axobot", Kind = "Fusion", Rarity = "Epic", Coins = 18, Personality = "Friendly", Description = "Smile mode: ON. Other modes: none." },
	{ Id = "UFrog", Name = "U.F.Frog", Kind = "Fusion", Rarity = "Epic", Coins = 22, Personality = "Hoppy", Description = "Goes to other planets. Mostly for the flies." },
	{ Id = "Meowicorn", Name = "Meowicorn", Kind = "Fusion", Rarity = "Epic", Coins = 24, Personality = "Magical", Description = "Grants wishes. Only its own." },
	{ Id = "Bassbear", Name = "Bassbear", Kind = "Fusion", Rarity = "Epic", Coins = 24, Personality = "Booming", Description = "His tummy rumbles in four different keys." },
	{ Id = "Pizzacorn", Name = "Pizzacorn", Kind = "Fusion", Rarity = "Legendary", Coins = 34, Personality = "Cheerful", Description = "Extra cheese, extra sparkle, no pineapple. Do not ask." },
	{ Id = "BooBox", Name = "Boo Box", Kind = "Fusion", Rarity = "Legendary", Coins = 38, Personality = "Haunting", Description = "Plays the songs you were too scared to hear." },
	{ Id = "Starjelly", Name = "Starjelly", Kind = "Fusion", Rarity = "Legendary", Coins = 42, Personality = "Dreamy", Description = "Swallowed a star by accident. Kept it on purpose." },
	{ Id = "Dragonana", Name = "Dragonana", Kind = "Fusion", Rarity = "Legendary", Coins = 46, Personality = "Slippery", Description = "Unpeels its wings and slips into the sky." },
	{ Id = "Magmadrake", Name = "Magmadrake", Kind = "Fusion", Rarity = "Mythic", Coins = 90, Personality = "Furious", Description = "Is not breathing fire. Fire is breathing him." },
	{ Id = "MechaDrake", Name = "Mecha Drake", Kind = "Fusion", Rarity = "Mythic", Coins = 90, Personality = "Unstoppable", Description = "Knight not included. Batteries not needed." },
	{ Id = "Galaxicorn", Name = "Galaxicorn", Kind = "Fusion", Rarity = "Mythic", Coins = 110, Personality = "Cosmic", Description = "Some say the night sky is just its shadow." },
	-- the brainrots: an animal and a thing in one. How to get them is in FindConfig
	{ Id = "Granchio", Name = "Granchio Pancakio", Kind = "Fish", Rarity = "Rare", Coins = 6, Personality = "Hungry", Description = "Walks sideways so that the syrup stays on." },
	{ Id = "Balena", Name = "Balena Teierina", Kind = "Fish", Rarity = "Rare", Coins = 6, Personality = "Polite", Description = "One lump or two? She holds four hundred cups." },
	{ Id = "Calamaro", Name = "Calamaro Lampadaro", Kind = "Fish", Rarity = "Epic", Coins = 14, Personality = "Glamorous", Description = "Hangs over dinner tables. Nobody ever hung him up there." },
	{ Id = "Cavalluccio", Name = "Cavalluccio Violinuccio", Kind = "Fish", Rarity = "Legendary", Coins = 34, Personality = "Musical", Description = "Plays himself. Very well, he says." },
	{ Id = "Lumaca", Name = "Lumachina Valigina", Kind = "Catwalk", Rarity = "Rare", Coins = 6, Personality = "Adventurous", Description = "Left for the holidays in spring. Has almost reached the gate." },
	{ Id = "Struzzo", Name = "Struzzo Ombrelluzzo", Kind = "Catwalk", Rarity = "Epic", Coins = 15, Personality = "Careful", Description = "Does not put his head in the sand. It might rain." },
	{ Id = "Fenicotto", Name = "Fenicotta Biciclotta", Kind = "Catwalk", Rarity = "Epic", Coins = 16, Personality = "Sporty", Description = "Stands on one wheel when she sleeps." },
	{ Id = "Leone", Name = "Leone Fisarmonicone", Kind = "Catwalk", Rarity = "Legendary", Coins = 36, Personality = "Grand", Description = "King of the jungle and of every wedding." },
	{ Id = "Pulcino", Name = "Pulcino Orologino", Kind = "Egg", Rarity = "Rare", Coins = 6, Personality = "Punctual", Description = "Hatched at exactly twelve o'clock. Tells everybody." },
	{ Id = "Gufetto", Name = "Gufetto Libretto", Kind = "Egg", Rarity = "Rare", Coins = 7, Personality = "Clever", Description = "Has read himself twice and still cries at the end." },
	{ Id = "Volpina", Name = "Volpina Lanternina", Kind = "Egg", Rarity = "Epic", Coins = 16, Personality = "Warm", Description = "Is not afraid of the dark. The dark is afraid of her." },
	{ Id = "Pavone", Name = "Pavone Ventaglione", Kind = "Egg", Rarity = "Legendary", Coins = 36, Personality = "Vain", Description = "Has a fan for every occasion and is his own biggest one." },
	{ Id = "Castoro", Name = "Castoro Martelloro", Kind = "Trophy", Rarity = "Epic", Coins = 18, Personality = "Busy", Description = "If you have a hammer for a tail, everything is a drum." },
	{ Id = "Ghepardo", Name = "Ghepardo Skatardo", Kind = "Trophy", Rarity = "Epic", Coins = 20, Personality = "Fast", Description = "Faster on foot. Cooler on the board." },
	{ Id = "Procione", Name = "Procione Lentone", Kind = "Trophy", Rarity = "Legendary", Coins = 38, Personality = "Suspicious", Description = "Solves crimes that he did himself. A perfect record." },
	{ Id = "Fenice", Name = "Fenice Fornice", Kind = "Trophy", Rarity = "Mythic", Coins = 75, Personality = "Glowing", Description = "Rises from the ashes. And from the oven, golden brown." },
	{ Id = "Camperella", Name = "Tartarella Camperella", Kind = "Fusion", Rarity = "Epic", Coins = 20, Personality = "Free", Description = "Always at home, wherever she is. Parking is hard." },
	{ Id = "Magufo", Name = "Magufo Grimogufo", Kind = "Fusion", Rarity = "Legendary", Coins = 36, Personality = "Mysterious", Description = "Knows a thousand spells. All of them make snacks." },
	{ Id = "Gelatotto", Name = "Fenicotta Gelatotta", Kind = "Fusion", Rarity = "Legendary", Coins = 42, Personality = "Delicious", Description = "Please do not lick the flamingo." },
	{ Id = "Cometella", Name = "Volpestella Cometella", Kind = "Fusion", Rarity = "Mythic", Coins = 85, Personality = "Wishful", Description = "Five tails, five wishes. She has used four of them on naps." },
}
local BRAINROT = { Fish = true, Catwalk = true, Egg = true, Trophy = true, Camperella = true, Magufo = true, Gelatotto = true, Cometella = true }
for i, c in C.LIST do
	c.Order = i
	c.Brainrot = BRAINROT[c.Kind] or BRAINROT[c.Id] or false
	if c.Kind == "Wild" and not c.World then
		c.World = "Meadow"
	end
	C[c.Id] = c
end

return C
