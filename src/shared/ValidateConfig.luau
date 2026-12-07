--!strict
-- Cross-checks a game config: every id a file references must exist. Runs
-- at server start (errors in Studio, warns live), so a typo in a new game's
-- content shows up immediately instead of as a silent bug.

local Types = require(script.Parent.Types)

local function validate(config: Types.GameConfig): { string }
	local problems = {}
	local function check(ok: boolean, message: string)
		if not ok then
			table.insert(problems, message)
		end
	end

	local areas, pets, rarities, eggs, buffs, weathers, traits = {}, {}, {}, {}, {}, {}, {}
	for _, a in config.areas do
		areas[a.id] = true
	end
	for _, r in config.rarities do
		rarities[r.id] = true
	end
	for _, p in config.pets do
		check(pets[p.id] == nil, `duplicate pet id {p.id}`)
		pets[p.id] = true
		check(rarities[p.rarity] == true, `pet {p.id}: unknown rarity {p.rarity}`)
		check(p.basePower > 0, `pet {p.id}: basePower must be > 0`)
	end
	for _, b in config.buffs do
		buffs[b.id] = true
	end
	for _, t in config.traits do
		traits[t.id] = true
		for _, areaId in t.onlyFromAreas or {} do
			check(areas[areaId] == true, `trait {t.id}: unknown area {areaId}`)
		end
	end
	for _, w in config.weather do
		weathers[w.id] = true
		for _, areaId in w.areaIds do
			check(areas[areaId] == true, `weather {w.id}: unknown area {areaId}`)
		end
		check(w.buff == nil or buffs[w.buff] == true, `weather {w.id}: unknown buff {w.buff}`)
	end
	for _, e in config.eggs do
		eggs[e.id] = true
		check(areas[e.areaId] == true, `egg {e.id}: unknown area {e.areaId}`)
		check(#e.entries > 0, `egg {e.id}: no entries`)
		for _, entry in e.entries do
			check(pets[entry.petId] == true, `egg {e.id}: unknown pet {entry.petId}`)
			check(entry.weight > 0, `egg {e.id}: weight for {entry.petId} must be > 0`)
		end
		check(
			e.requiresWeather == nil or weathers[e.requiresWeather] == true,
			`egg {e.id}: unknown weather`
		)
		check(
			e.pity == nil or rarities[e.pity.guarantee] == true,
			`egg {e.id}: unknown pity rarity`
		)
	end
	for _, w in config.weather do
		check(
			w.opensEgg == nil or eggs[w.opensEgg] == true,
			`weather {w.id}: unknown egg {w.opensEgg}`
		)
	end
	for _, s in config.serverShop.stock do
		local known = if s.kind == "Egg" then eggs[s.itemId] else buffs[s.itemId]
		check(known == true, `server shop: unknown {s.kind} {s.itemId}`)
	end
	for _, boss in config.worldBoss.bosses do
		check(areas[boss.tierAreaId] == true, `boss {boss.id}: unknown area {boss.tierAreaId}`)
		for _, drop in boss.drops do
			check(pets[drop.petId] == true, `boss {boss.id}: unknown drop pet {drop.petId}`)
		end
	end
	for _, list in { config.quests.daily, config.quests.weekly } do
		for _, q in list do
			local any = false
			for areaId in q.countByArea do
				any = true
				check(areas[areaId] == true, `quest {q.id}: unknown area {areaId}`)
			end
			check(any, `quest {q.id}: countByArea is empty`)
			local f = q.filter
			check(
				f == nil or f.weatherId == nil or weathers[f.weatherId] == true,
				`quest {q.id}: unknown weather`
			)
			check(
				q.rewards.buffId == nil or buffs[q.rewards.buffId] == true,
				`quest {q.id}: unknown buff`
			)
		end
	end
	for _, track in { config.season.free, config.season.premium } do
		for tier, reward in track do
			check(
				reward.petId == nil or pets[reward.petId] == true,
				`season tier {tier}: unknown pet {reward.petId}`
			)
			check(
				reward.buffId == nil or buffs[reward.buffId] == true,
				`season tier {tier}: unknown buff`
			)
		end
	end
	for i, reward in config.indexRewards do
		check(buffs[reward.buff] == true, `index reward {i}: unknown buff {reward.buff}`)
	end
	for name, product in config.monetization.developerProducts do
		check(
			product.grantsBuff == nil or buffs[product.grantsBuff] == true,
			`product {name}: unknown buff`
		)
	end
	for name, pass in config.monetization.gamePasses do
		check(pass.grantsBuff == nil or buffs[pass.grantsBuff] == true, `pass {name}: unknown buff`)
	end
	check(
		config.monetization.developerProducts[config.season.premiumProduct] ~= nil,
		"season: unknown premium product"
	)
	check(
		config.weeklyEvent.buff == nil or buffs[config.weeklyEvent.buff] == true,
		"weekly event: unknown buff"
	)
	return problems
end

return validate
