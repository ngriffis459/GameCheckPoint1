--!strict
-- Developer products, game passes and the paid-random-item policy gate.
-- Receipts are idempotent: a purchase id is granted once, recorded in the
-- profile, and only confirmed to Roblox after that record is saved.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local Buffs = require(script.Parent.Buffs)

type Profile = Types.PlayerProfile
type ProductHandler = (player: Player, profile: Profile) -> boolean

local MAX_RECEIPTS_KEPT = 200
local SAVE_WAIT_SECONDS = 20

local Purchases = {}

local monetization = ActiveGame.monetization
local productNameById: { [number]: string } = {}
local passNameById: { [number]: string } = {}
local handlers: { [string]: ProductHandler } = {}
local ownedPasses: { [Player]: { [string]: boolean } } = {}
local paidRandomRestricted: { [Player]: boolean } = {}

for name, def in monetization.developerProducts do
	if def.id ~= 0 then
		productNameById[def.id] = name
	end
end
for name, def in monetization.gamePasses do
	if def.id ~= 0 then
		passNameById[def.id] = name
	end
end

-- Systems register what a product does. Handlers must not yield and must
-- return true only if the grant happened.
function Purchases.registerProduct(name: string, handler: ProductHandler)
	assert(monetization.developerProducts[name], `Unknown developer product {name}`)
	handlers[name] = handler
end

function Purchases.hasPass(player: Player, passName: string): boolean
	local owned = ownedPasses[player]
	return owned ~= nil and owned[passName] == true
end

-- Roblox requires paid random items (Robux eggs) to be hidden where they
-- are restricted. Defaults to restricted until the policy check succeeds.
function Purchases.canBuyPaidRandomItems(player: Player): boolean
	return paidRandomRestricted[player] == false
end

-- True if this product or pass is a paid random item for policy purposes.
function Purchases.isPaidRandom(name: string): boolean
	local def = monetization.developerProducts[name] or monetization.gamePasses[name]
	return def ~= nil and def.paidRandom == true
end

local function grantPass(player: Player, passName: string)
	local owned = ownedPasses[player]
	if not owned or owned[passName] then
		return
	end
	owned[passName] = true
	local def = monetization.gamePasses[passName]
	if def and def.grantsBuff then
		Buffs.setExternal(player, `Pass_{passName}`, def.grantsBuff)
	end
	PlayerData.update(player, function(profile)
		if not table.find(profile.ownedPasses, passName) then
			table.insert(profile.ownedPasses, passName)
		end
	end)
	Events.PassOwned:Fire(player, passName)
end

local function checkPasses(player: Player, profile: Profile)
	ownedPasses[player] = {}
	for passId, passName in passNameById do
		local ok, owns = pcall(
			MarketplaceService.UserOwnsGamePassAsync,
			MarketplaceService,
			player.UserId,
			passId
		)
		-- If the API fails, fall back to the cached ownership in the profile.
		if (ok and owns) or (not ok and table.find(profile.ownedPasses, passName)) then
			grantPass(player, passName)
		end
	end
end

local function checkPolicy(player: Player)
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	if ok and typeof(info) == "table" then
		paidRandomRestricted[player] = info.ArePaidRandomItemsRestricted == true
	end
	-- UI reads this attribute to hide paid random items (Robux eggs, paid
	-- luck boosts). Defaults to hidden if the policy check failed.
	player:SetAttribute("PaidRandomAllowed", paidRandomRestricted[player] == false)
end

local function recordReceipt(profile: Profile, purchaseId: string)
	profile.processedReceipts[purchaseId] = true
	table.insert(profile.receiptOrder, purchaseId)
	while #profile.receiptOrder > MAX_RECEIPTS_KEPT do
		local oldest = table.remove(profile.receiptOrder, 1)
		if oldest then
			profile.processedReceipts[oldest] = nil
		end
	end
end

-- Waits until the receipt is in the last saved copy of the profile.
local function waitForSave(session: any, purchaseId: string): boolean
	if session.LastSavedData.processedReceipts[purchaseId] then
		return true
	end
	local saved = false
	local conn = session.OnAfterSave:Connect(function(lastSaved: any)
		if lastSaved.processedReceipts[purchaseId] then
			saved = true
		end
	end)
	session:Save()
	local deadline = os.clock() + SAVE_WAIT_SECONDS
	while not saved and session:IsActive() and os.clock() < deadline do
		task.wait(0.1)
	end
	conn:Disconnect()
	return saved
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local session = player and PlayerData.getSession(player)
	if not player or not session then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local purchaseId = tostring(receipt.PurchaseId)
	local profile = session.Data :: Profile

	if not profile.processedReceipts[purchaseId] then
		local productName = productNameById[receipt.ProductId]
		local handler = productName and handlers[productName]
		if not productName or not handler then
			warn(`[Purchases] no handler for product {receipt.ProductId}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local ok, granted = pcall(handler, player, profile)
		if not ok or not granted then
			warn(`[Purchases] grant failed for {productName}: {granted}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		recordReceipt(profile, purchaseId)
		PlayerData.markDirty(player)
		Events.ProductGranted:Fire(player, productName)
		Net.fire("Notify", player, "Purchase", productName)
	end

	if waitForSave(session, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Purchases.init()
	-- Products that grant a personal buff work with no extra code.
	-- Others (StarterPack, ServerLuck) are registered by the systems that own them.
	for name, def in monetization.developerProducts do
		local buffId = def.grantsBuff
		local buffDef = buffId and Buffs.getDef(buffId)
		if buffId and buffDef and buffDef.source == "Potion" then
			handlers[name] = function(player, _profile)
				return Buffs.grant(player, buffId)
			end
		end
	end

	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local passName = passNameById[passId]
		if purchased and passName then
			grantPass(player, passName)
		end
	end)

	PlayerData.Loaded:Connect(function(player, profile)
		checkPolicy(player)
		checkPasses(player, profile)
	end)

	Players.PlayerRemoving:Connect(function(player)
		ownedPasses[player] = nil
		paidRandomRestricted[player] = nil
	end)
end

return Purchases
