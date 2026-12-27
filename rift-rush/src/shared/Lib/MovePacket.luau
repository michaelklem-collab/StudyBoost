--!strict
-- Creature positions, packed small. Ten bytes each, so a full rift fits well inside
-- one unreliable message (about 900 bytes at most).
--   u16 id, i16 x, i16 y, i16 z (tenths of a stud from the rift's centre), u8 facing, u8 moving

local MovePacket = {}

export type Move = { id: number, pos: Vector3, yaw: number, moving: boolean }

local SIZE = 10
MovePacket.MAX = 85

local function pack16(n: number): number
	return math.clamp(math.round(n * 10), -32768, 32767)
end

function MovePacket.write(origin: Vector3, moves: { Move }): buffer
	local count = math.min(#moves, MovePacket.MAX)
	local out = buffer.create(count * SIZE)
	for i = 1, count do
		local move = moves[i]
		local at = (i - 1) * SIZE
		local offset = move.pos - origin
		buffer.writeu16(out, at, move.id)
		buffer.writei16(out, at + 2, pack16(offset.X))
		buffer.writei16(out, at + 4, pack16(offset.Y))
		buffer.writei16(out, at + 6, pack16(offset.Z))
		buffer.writeu8(out, at + 8, math.floor((move.yaw % (2 * math.pi)) / (2 * math.pi) * 255 + 0.5))
		buffer.writeu8(out, at + 9, if move.moving then 1 else 0)
	end
	return out
end

function MovePacket.read(origin: Vector3, data: buffer): { Move }
	local moves: { Move } = {}
	for at = 0, buffer.len(data) - SIZE, SIZE do
		table.insert(moves, {
			id = buffer.readu16(data, at),
			pos = origin + Vector3.new(buffer.readi16(data, at + 2) / 10, buffer.readi16(data, at + 4) / 10, buffer.readi16(data, at + 6) / 10),
			yaw = buffer.readu8(data, at + 8) / 255 * 2 * math.pi,
			moving = buffer.readu8(data, at + 9) == 1,
		})
	end
	return moves
end

return MovePacket
