--!nonstrict
-- The small untidiness that makes a battle look alive: pieces of a wall do not all come off in the
-- same frame, nobody walks in step, a banner lands a little crooked now and then, and once in a
-- while a doll goes for a tumble. Only what this player sees and hears; nothing that decides a hit,
-- a score or a save ever asks this module.
local Q = {}
Q.on = true -- false: everything exactly on time
local rand = Random.new()

-- runs something for the eye now, or a few hundredths of a second later
function Q.late(share: number, most: number, fn, ...)
	if Q.on and rand:NextNumber() < share then
		task.delay(rand:NextNumber(0.01, most), fn, ...)
	else
		fn(...)
	end
end
-- 1, give or take
function Q.about(spread: number): number
	return if Q.on then 1 + rand:NextNumber(-spread, spread) else 1
end
-- true once in so many times
function Q.rare(n: number): boolean
	return Q.on and rand:NextInteger(1, n) == 1
end
return Q
