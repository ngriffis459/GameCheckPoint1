--!strict
-- First 5 minutes (design spec section 1). Steps come from config so each
-- game can reword them. Logs every step to the onboarding funnel so the
-- first session can be tuned in Creator Analytics.

local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ActiveGame = require(Shared.ActiveGame)
local Types = require(Shared.Types)
local Events = require(script.Parent.Parent.Events)
local Net = require(script.Parent.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)

type Trigger = "Hatch" | "FocusBreakable" | "EquipPet" | "UnlockArea" | "ClaimQuest"

local steps = ActiveGame.onboarding.steps

local Onboarding = {}

local function logStep(player: Player, index: number, step: Types.OnboardingStep)
	pcall(AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, player, index, step.id)
end

local function sendStep(player: Player, profile: Types.PlayerProfile)
	local step = steps[profile.onboardingStep]
	Net.fire(
		"Notify",
		player,
		"OnboardingStep",
		profile.onboardingStep,
		if step then step.text else nil
	)
end

function Onboarding.progress(player: Player, trigger: Trigger, amount: number?)
	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local step = steps[profile.onboardingStep]
	if not step or step.completeOn ~= trigger then
		return
	end
	local advanced = false
	PlayerData.update(player, function(p)
		p.onboardingProgress += amount or 1
		if p.onboardingProgress >= (step.count or 1) then
			logStep(player, p.onboardingStep, step)
			p.onboardingStep += 1
			p.onboardingProgress = 0
			advanced = true
		end
	end)
	if advanced then
		sendStep(player, profile)
	end
end

function Onboarding.isComplete(profile: Types.PlayerProfile): boolean
	return profile.onboardingStep > #steps
end

function Onboarding.init()
	Events.PetHatched:Connect(function(player)
		Onboarding.progress(player, "Hatch")
	end)
	Events.BreakableFocused:Connect(function(player)
		Onboarding.progress(player, "FocusBreakable")
	end)
	Events.PetEquipped:Connect(function(player)
		Onboarding.progress(player, "EquipPet")
	end)
	Events.AreaUnlocked:Connect(function(player)
		Onboarding.progress(player, "UnlockArea")
	end)
	Events.QuestClaimed:Connect(function(player)
		Onboarding.progress(player, "ClaimQuest")
	end)
	PlayerData.Loaded:Connect(function(player, profile)
		if not Onboarding.isComplete(profile) then
			sendStep(player, profile)
		end
	end)
end

return Onboarding
