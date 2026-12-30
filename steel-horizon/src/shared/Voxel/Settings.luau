--!strict
-- The block arenas: small battlefields made of blocks, for soldiers only.
return {
	CELL = 3, -- studs along the edge of a block
	SIZE = Vector3.new(72, 26, 88), -- blocks in one arena: x, y, z
	CORNER = Vector3.new(-108, 0, -132), -- the lowest corner in the world; BLUE is at -z, RED at +z
	GRAVITY = 150, JUMP = 49, -- a jump clears two blocks and a bit
	WALK = 20, SPRINT = 29, AIM = 12, CROUCH = 10, SLIDE = 40, SLIDE_TIME = 0.7, SLIDE_REST = 0.9,
	SHIELD = 2.5,
	REGEN_WAIT = 5, REGEN = 18, -- health comes back after so many seconds out of the fire, so much per second
	SMALL = 16, -- a piece of map with fewer blocks than this never stays hanging in the air
}
