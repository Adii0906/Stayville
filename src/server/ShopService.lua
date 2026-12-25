-- STAYVILLE: real-money purchases (Robux). Game pass: VIP. Developer products: Revive, coin packs.
-- Product receipts are recorded in the player's profile so nothing is ever granted twice.
-- Set the IDs in Config.Shop after creating the items on create.roblox.com.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local S = Config.Shop

local ShopService = {}
local DataService, ReviveService, remotes

local function checkVIP(player)
	if S.GAMEPASS_VIP == 0 or player.UserId <= 0 then
		return
	end
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, S.GAMEPASS_VIP)
	end)
	if ok and owns then
		player:SetAttribute("VIP", true)
	end
end

local function grant(player, productId)
	if productId == S.PRODUCT_REVIVE then
		local p = DataService.Get(player)
		p.ReviveTokens = p.ReviveTokens + 1
		DataService.Publish(player)
		-- if they're a ghost right now, use it straight away
		if player:GetAttribute("Alive") == false then
			ReviveService.UseToken(player)
		else
			DataService.Notify(player, "Revive token saved for later.", "good")
		end
		return true
	elseif productId == S.PRODUCT_COINS_SMALL then
		DataService.AddCoins(player, S.COIN_PACKS.small)
		DataService.Notify(player, "+" .. S.COIN_PACKS.small .. " coins. Thank you!", "good")
		return true
	elseif productId == S.PRODUCT_COINS_BIG then
		DataService.AddCoins(player, S.COIN_PACKS.big)
		DataService.Notify(player, "+" .. S.COIN_PACKS.big .. " coins. Thank you!", "good")
		return true
	end
	return false
end

local function processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local p = DataService.Get(player)
	if not p then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if p.Purchases[info.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local ok, granted = pcall(grant, player, info.ProductId)
	if not ok or not granted then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	p.Purchases[info.PurchaseId] = true
	-- keep the receipt list short
	local n = 0
	for _ in pairs(p.Purchases) do
		n = n + 1
	end
	if n > 60 then
		p.Purchases = { [info.PurchaseId] = true }
	end
	DataService.Save(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function ShopService.Init(deps)
	DataService = deps.DataService
	ReviveService = deps.ReviveService
	remotes = deps.Remotes
	MarketplaceService.ProcessReceipt = processReceipt
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(checkVIP, p)
	end
	Players.PlayerAdded:Connect(checkVIP)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased and passId == S.GAMEPASS_VIP then
			player:SetAttribute("VIP", true)
			DataService.Notify(player, "Welcome to VIP!", "good")
		end
	end)
end

return ShopService
