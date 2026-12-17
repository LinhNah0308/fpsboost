-- ==========================================
-- LIQUID GLASS FPS v12 - BOOST FPS v1 & v2
-- Gộp xoá map + xoá hiệu ứng + chống màn đỏ Blox Fruits + khôi phục 100%
-- ==========================================
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	task.wait()
	LocalPlayer = Players.LocalPlayer
end

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
if not IS_MOBILE then
	pcall(function()
		local plat = UserInputService:GetPlatform()
		if plat == Enum.Platform.IOS or plat == Enum.Platform.Android then
			IS_MOBILE = true
		end
	end)
end

local VirtualInputManager = nil
if not IS_MOBILE then
	pcall(function()
		VirtualInputManager = game:GetService("VirtualInputManager")
	end)
end

local function getUiParent()
	local target = nil
	pcall(function()
		if gethui then
			target = gethui()
		end
	end)
	if target then
		return target
	end
	local okCore = pcall(function()
		local _ = CoreGui.Name
	end)
	if okCore and CoreGui then
		return CoreGui
	end
	return PlayerGui
end

local CONFIG_FILE = "LiquidGlassFPS_Config.json"
local CONFIG_BACKUP_FILE = "LiquidGlassFPS_Config.bak.json"
local GUI_NAME = "LiquidGlassFPSGui"
local SCRIPT_TAG_ATTR = "IsLiquidGlassFPSMenu"
local SESSION_TOKEN_ATTR = "LiquidGlassFPSSession"
local MAX_SPAM_KEYS = 10

local CURRENT_SESSION = tostring(os.clock()) .. "_" .. tostring(math.random(100000, 999999))

local function cleanupOldOwnMenus()
	local containers = { PlayerGui }
	pcall(function()
		if gethui then
			table.insert(containers, gethui())
		end
	end)
	pcall(function()
		if CoreGui then
			table.insert(containers, CoreGui)
		end
	end)

	for _, container in ipairs(containers) do
		pcall(function()
			for _, child in ipairs(container:GetChildren()) do
				if child:IsA("ScreenGui") and (child.Name == GUI_NAME or child:GetAttribute(SCRIPT_TAG_ATTR) == true) then
					child:Destroy()
				end
			end
		end)
	end
end

cleanupOldOwnMenus()

local function isCurrentSession()
	return Workspace:GetAttribute(SESSION_TOKEN_ATTR) == CURRENT_SESSION
end

pcall(function()
	Workspace:SetAttribute(SESSION_TOKEN_ATTR, CURRENT_SESSION)
end)

local CONFIG = {
	BoostFpsV1Enabled = false,
	BoostFpsV2Enabled = false,
	AutoClickEnabled = false,
	AutoClickDelayMs = 140,
	BlackScreenEnabled = false,
	AutoExecOnTeleport = true,
	MenuMinimized = false,
	MenuPosX = IS_MOBILE and 14 or 40,
	MenuPosY = IS_MOBILE and 64 or 90,
	SpamKeyExpanded = not IS_MOBILE,
	SpamKeys = {
		{ key = "Z", delayMs = 2000, enabled = true },
	},
	PauseSpamOnBlackScreen = false,
	BlackScreenToggleKey = Enum.KeyCode.RightShift,
}

-- 1. Lưu & tải Config
local function sanitizeSpamKeys(list)
	local clean = {}
	if type(list) == "table" then
		for _, item in ipairs(list) do
			if #clean >= MAX_SPAM_KEYS then
				break
			end
			if type(item) == "table" then
				local k = tostring(item.key or "Z"):gsub("%s+", "")
				if #k == 1 then
					k = string.upper(k)
				end
				if k == "" then
					k = "Z"
				end
				local d = tonumber(item.delayMs) or 2000
				if d < 20 then
					d = 20
				end
				table.insert(clean, {
					key = k,
					delayMs = math.floor(d),
					enabled = item.enabled == true,
				})
			end
		end
	end
	if #clean == 0 then
		table.insert(clean, { key = "Z", delayMs = 2000, enabled = true })
	end
	return clean
end

local function buildConfigSnapshot()
	return {
		BoostFpsV1Enabled = CONFIG.BoostFpsV1Enabled == true,
		BoostFpsV2Enabled = CONFIG.BoostFpsV2Enabled == true,
		AutoClickEnabled = CONFIG.AutoClickEnabled == true,
		AutoClickDelayMs = math.max(tonumber(CONFIG.AutoClickDelayMs) or 140, 20),
		BlackScreenEnabled = CONFIG.BlackScreenEnabled == true,
		AutoExecOnTeleport = CONFIG.AutoExecOnTeleport == true,
		MenuMinimized = CONFIG.MenuMinimized == true,
		MenuPosX = math.floor(tonumber(CONFIG.MenuPosX) or (IS_MOBILE and 14 or 40)),
		MenuPosY = math.floor(tonumber(CONFIG.MenuPosY) or (IS_MOBILE and 64 or 90)),
		SpamKeyExpanded = CONFIG.SpamKeyExpanded == true,
		SpamKeys = sanitizeSpamKeys(CONFIG.SpamKeys),
	}
end

local function applyDecodedConfig(decoded)
	if type(decoded) ~= "table" then
		return false
	end
	if type(decoded.BoostFpsV1Enabled) == "boolean" then
		CONFIG.BoostFpsV1Enabled = decoded.BoostFpsV1Enabled
	end
	if type(decoded.BoostFpsV2Enabled) == "boolean" then
		CONFIG.BoostFpsV2Enabled = decoded.BoostFpsV2Enabled
	end
	if CONFIG.BoostFpsV1Enabled and CONFIG.BoostFpsV2Enabled then
		CONFIG.BoostFpsV1Enabled = false
	end
	if type(decoded.AutoClickEnabled) == "boolean" then
		CONFIG.AutoClickEnabled = decoded.AutoClickEnabled
	end
	if type(decoded.AutoClickDelayMs) == "number" then
		CONFIG.AutoClickDelayMs = math.max(math.floor(decoded.AutoClickDelayMs), 20)
	end
	if type(decoded.BlackScreenEnabled) == "boolean" then
		CONFIG.BlackScreenEnabled = decoded.BlackScreenEnabled
	end
	if type(decoded.AutoExecOnTeleport) == "boolean" then
		CONFIG.AutoExecOnTeleport = decoded.AutoExecOnTeleport
	end
	if type(decoded.MenuMinimized) == "boolean" then
		CONFIG.MenuMinimized = decoded.MenuMinimized
	end
	if type(decoded.MenuPosX) == "number" then
		CONFIG.MenuPosX = decoded.MenuPosX
	end
	if type(decoded.MenuPosY) == "number" then
		CONFIG.MenuPosY = decoded.MenuPosY
	end
	if type(decoded.SpamKeyExpanded) == "boolean" then
		CONFIG.SpamKeyExpanded = decoded.SpamKeyExpanded
	end
	if type(decoded.SpamKeys) == "table" then
		CONFIG.SpamKeys = sanitizeSpamKeys(decoded.SpamKeys)
	end
	return true
end

local function encodeCurrentConfig()
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(buildConfigSnapshot())
	end)
	if ok and type(encoded) == "string" then
		return encoded
	end
	return nil
end

local function saveConfig()
	local encoded = encodeCurrentConfig()
	if not encoded then
		return
	end
	pcall(function()
		if getgenv then
			getgenv()._LG_SAVED_CONFIG_JSON = encoded
		end
	end)
	if writefile then
		pcall(function()
			writefile(CONFIG_FILE, encoded)
		end)
		pcall(function()
			writefile(CONFIG_BACKUP_FILE, encoded)
		end)
	end
end

local function tryLoadFromJsonString(raw)
	if type(raw) ~= "string" or #raw == 0 then
		return false
	end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if ok and type(decoded) == "table" then
		return applyDecodedConfig(decoded)
	end
	return false
end

local function loadConfig()
	local loaded = false
	pcall(function()
		if getgenv and type(getgenv()._LG_SAVED_CONFIG_JSON) == "string" then
			loaded = tryLoadFromJsonString(getgenv()._LG_SAVED_CONFIG_JSON)
		end
	end)
	if loaded then
		return
	end
	if readfile and isfile then
		pcall(function()
			if isfile(CONFIG_FILE) then
				loaded = tryLoadFromJsonString(readfile(CONFIG_FILE))
			end
		end)
		if not loaded then
			pcall(function()
				if isfile(CONFIG_BACKUP_FILE) then
					tryLoadFromJsonString(readfile(CONFIG_BACKUP_FILE))
				end
			end)
		end
	end
end

loadConfig()
CONFIG.SpamKeys = sanitizeSpamKeys(CONFIG.SpamKeys)
saveConfig()

-- 2. Kiểm soát nhập liệu & tương tác người dùng
local lastChatOpenTime = 0
local lastUserPointerActivity = 0

local function isTypingOrChatting()
	local focused = nil
	pcall(function()
		focused = UserInputService:GetFocusedTextBox()
	end)
	if focused ~= nil then
		lastChatOpenTime = os.clock()
		return true
	end
	return (os.clock() - lastChatOpenTime) < 0.25
end

local function isUserInteractingPointer()
	if (os.clock() - lastUserPointerActivity) < 0.35 then
		return true
	end
	if not IS_MOBILE then
		local pressed = false
		pcall(function()
			pressed = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
				or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		end)
		return pressed
	end
	return false
end

UserInputService.TextBoxFocused:Connect(function()
	lastChatOpenTime = os.clock()
end)

UserInputService.TextBoxFocusReleased:Connect(function()
	lastChatOpenTime = os.clock()
end)

UserInputService.InputBegan:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Slash or input.KeyCode == Enum.KeyCode.Return then
		lastChatOpenTime = os.clock()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.MouseButton2
		or input.UserInputType == Enum.UserInputType.MouseWheel
		or input.UserInputType == Enum.UserInputType.Touch then
		lastUserPointerActivity = os.clock()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.MouseButton2
		or input.UserInputType == Enum.UserInputType.Touch then
		lastUserPointerActivity = os.clock()
	end
end)

-- 3. Auto Click đánh thường
local IGNORE_REMOTE_KEYWORDS = {
	"shop", "buy", "sell", "trade", "settings", "redeem", "code", "gift", "spin", "summon", "gacha", "delete", "kick", "ban", "reset"
}

local ATTACK_REMOTE_KEYWORDS = {
	"combat", "attack", "m1", "swing", "slash", "punch", "basicattack", "normalattack", "melee", "weapon", "hit"
}

local cachedAttackRemotes = {}
local lastRemoteScanTime = 0

local function hasIgnoredKeyword(lowerName)
	for _, bad in ipairs(IGNORE_REMOTE_KEYWORDS) do
		if string.find(lowerName, bad, 1, true) then
			return true
		end
	end
	return false
end

local function matchesAnyKeyword(lowerName, list)
	for _, kw in ipairs(list) do
		if string.find(lowerName, kw, 1, true) then
			return true
		end
	end
	return false
end

local function refreshCombatRemotes(force)
	local now = os.clock()
	if not force and (now - lastRemoteScanTime) < 20 then
		return
	end
	lastRemoteScanTime = now

	local foundAttack = {}
	local roots = { ReplicatedStorage }
	if LocalPlayer.Character then
		table.insert(roots, LocalPlayer.Character)
	end

	for _, root in ipairs(roots) do
		pcall(function()
			for _, desc in ipairs(root:GetDescendants()) do
				if desc:IsA("RemoteEvent") or desc:IsA("RemoteFunction") then
					local lower = string.lower(desc.Name)
					if not hasIgnoredKeyword(lower) and matchesAnyKeyword(lower, ATTACK_REMOTE_KEYWORDS) then
						table.insert(foundAttack, desc)
					end
				end
			end
		end)
	end

	cachedAttackRemotes = foundAttack
end

local function performAutoBasicAttack()
	if isTypingOrChatting() or isUserInteractingPointer() then
		return
	end

	local char = LocalPlayer.Character
	if char then
		for _, child in ipairs(char:GetChildren()) do
			if child:IsA("Tool") then
				pcall(function()
					child:Activate()
				end)
			end
		end
	end

	if #cachedAttackRemotes == 0 then
		refreshCombatRemotes(false)
	end

	for _, remote in ipairs(cachedAttackRemotes) do
		if remote and remote.Parent then
			if remote:IsA("RemoteEvent") then
				pcall(function()
					remote:FireServer()
				end)
			elseif remote:IsA("RemoteFunction") then
				task.spawn(function()
					pcall(function()
						remote:InvokeServer()
					end)
				end)
			end
		end
	end

	if IS_MOBILE or isTypingOrChatting() or isUserInteractingPointer() then
		return
	end

	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local cx = math.floor(vp.X * 0.5)
	local cy = math.floor(vp.Y * 0.5)

	pcall(function()
		if isTypingOrChatting() or isUserInteractingPointer() then
			return
		end
		if VirtualInputManager and VirtualInputManager.SendMouseButtonEvent then
			VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
			task.wait(0.015)
			if not isUserInteractingPointer() then
				VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
			end
		elseif mouse1click then
			mouse1click()
		end
	end)
end

task.spawn(function()
	while isCurrentSession() do
		if CONFIG.AutoClickEnabled then
			performAutoBasicAttack()
			local waitSec = math.max((tonumber(CONFIG.AutoClickDelayMs) or 140) / 1000, 0.03)
			task.wait(waitSec)
		else
			task.wait(0.2)
		end
	end
end)

-- 4. Spam Key
local NUMBER_KEY_MAP = {
	["0"] = Enum.KeyCode.Zero,
	["1"] = Enum.KeyCode.One,
	["2"] = Enum.KeyCode.Two,
	["3"] = Enum.KeyCode.Three,
	["4"] = Enum.KeyCode.Four,
	["5"] = Enum.KeyCode.Five,
	["6"] = Enum.KeyCode.Six,
	["7"] = Enum.KeyCode.Seven,
	["8"] = Enum.KeyCode.Eight,
	["9"] = Enum.KeyCode.Nine,
}

local ALIAS_KEY_MAP = {
	["CTRL"] = Enum.KeyCode.LeftControl,
	["CONTROL"] = Enum.KeyCode.LeftControl,
	["LCTRL"] = Enum.KeyCode.LeftControl,
	["RCTRL"] = Enum.KeyCode.RightControl,
	["SHIFT"] = Enum.KeyCode.LeftShift,
	["LSHIFT"] = Enum.KeyCode.LeftShift,
	["RSHIFT"] = Enum.KeyCode.RightShift,
	["ALT"] = Enum.KeyCode.LeftAlt,
	["LALT"] = Enum.KeyCode.LeftAlt,
	["RALT"] = Enum.KeyCode.RightAlt,
	["SPACE"] = Enum.KeyCode.Space,
	["ENTER"] = Enum.KeyCode.Return,
	["RETURN"] = Enum.KeyCode.Return,
	["TAB"] = Enum.KeyCode.Tab,
	["ESC"] = Enum.KeyCode.Escape,
}

local function resolveKeyCode(rawKey)
	if type(rawKey) ~= "string" then
		return nil
	end
	local trimmed = rawKey:gsub("%s+", "")
	if trimmed == "" then
		return nil
	end
	local upper = string.upper(trimmed)
	if NUMBER_KEY_MAP[upper] then
		return NUMBER_KEY_MAP[upper]
	end
	if ALIAS_KEY_MAP[upper] then
		return ALIAS_KEY_MAP[upper]
	end
	if #upper == 1 and Enum.KeyCode[upper] then
		return Enum.KeyCode[upper]
	end
	for _, enumItem in ipairs(Enum.KeyCode:GetEnumItems()) do
		if string.upper(enumItem.Name) == upper then
			return enumItem
		end
	end
	return nil
end

local function triggerMobileSkillButton(upperKey)
	if not PlayerGui then
		return
	end
	pcall(function()
		for _, desc in ipairs(PlayerGui:GetDescendants()) do
			if desc:IsA("GuiButton") and desc.Visible then
				local btnName = string.upper(desc.Name)
				local lblText = ""
				if desc:IsA("TextButton") then
					lblText = string.upper(desc.Text or "")
				else
					local subText = desc:FindFirstChildWhichIsA("TextLabel", true)
					if subText then
						lblText = string.upper(subText.Text or "")
					end
				end
				if btnName == upperKey or lblText == upperKey or string.find(btnName, "SKILL" .. upperKey, 1, true) then
					if firesignal then
						pcall(firesignal, desc.MouseButton1Click)
						pcall(firesignal, desc.Activated)
					end
				end
			end
		end
	end)
end

local function sendSpamKeyPress(rawKey, keyCode)
	local upperKey = string.upper(tostring(rawKey or ""):gsub("%s+", ""))
	if upperKey ~= "" then
		local char = LocalPlayer.Character
		local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
		for _, container in ipairs({ char, backpack }) do
			if container then
				for _, item in ipairs(container:GetChildren()) do
					if item:IsA("Tool") then
						local toolUpper = string.upper(item.Name)
						if toolUpper == upperKey or string.find(toolUpper, "%[" .. upperKey .. "%]") or string.find(toolUpper, "^" .. upperKey .. "[^%w]") then
							pcall(function()
								item:Activate()
							end)
						end
					end
				end
			end
		end

		if IS_MOBILE then
			triggerMobileSkillButton(upperKey)
			return
		end
	end

	if IS_MOBILE or not keyCode or isTypingOrChatting() then
		return
	end

	pcall(function()
		if isTypingOrChatting() then
			return
		end
		if VirtualInputManager and VirtualInputManager.SendKeyEvent then
			VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
			task.wait(0.025)
			if not isTypingOrChatting() then
				VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
			end
		elseif keypress and keyrelease and keyCode.Value and keyCode.Value > 0 then
			keypress(keyCode.Value)
			task.wait(0.025)
			keyrelease(keyCode.Value)
		end
	end)
end

local slotTokens = {}

local function stopAllSpamLoops()
	for i = 1, MAX_SPAM_KEYS do
		slotTokens[i] = (slotTokens[i] or 0) + 1
	end
end

local function restartSpamLoops()
	stopAllSpamLoops()
	for idx, entry in ipairs(CONFIG.SpamKeys) do
		local token = (slotTokens[idx] or 0) + 1
		slotTokens[idx] = token
		task.spawn(function()
			while isCurrentSession() and slotTokens[idx] == token do
				local currentEntry = CONFIG.SpamKeys[idx]
				if not currentEntry then
					break
				end
				if currentEntry.enabled and not (CONFIG.PauseSpamOnBlackScreen and CONFIG.BlackScreenEnabled) then
					local kc = resolveKeyCode(currentEntry.key)
					sendSpamKeyPress(currentEntry.key, kc)
					local waitSec = math.max((tonumber(currentEntry.delayMs) or 2000) / 1000, 0.02)
					task.wait(waitSec)
				else
					task.wait(0.15)
				end
			end
		end)
	end
end

-- ==========================================
-- 5. BOOST FPS v12: GỘP XOÁ MAP + XOÁ HIỆU ỨNG
-- - Boost Fps v1 [For Play Game]:
--     Map thành khối đơn giản đồ hoạ siêu cấp thấp của Roblox (SmoothPlastic, tắt texture/decal/mesh/detail, giữ vị trí đứng vững)
--     Xoá/tắt 95% hiệu ứng (giữ lại ~5% hiệu ứng nhẹ để nhìn rõ hướng/đòn đánh khi chơi)
--     Tắt -> khôi phục về nguyên bản (tránh lỗi màn đỏ Blox Fruits)
-- - Boost Fps v2 [For Afk Farm]:
--     Thay 100% map thành những khối tàng hình (Transparency = 1) đứng được đúng vị trí (CanCollide giữ nguyên/đứng được)
--     Xoá/tắt 100% hiệu ứng skill (ParticleEmitter, Trail, Beam, Fire, Smoke, Sparkles, Explosion, đèn)
--     Tắt -> khôi phục về nguyên bản (tránh lỗi màn đỏ Blox Fruits)
-- ==========================================
local trackedMapParts = setmetatable({}, { __mode = "k" })
local originalPartProps = setmetatable({}, { __mode = "k" })
local trackedMapVisuals = setmetatable({}, { __mode = "k" })
local originalMapVisualProps = setmetatable({}, { __mode = "k" })
local trackedEffects = setmetatable({}, { __mode = "k" })
local originalEffectProps = setmetatable({}, { __mode = "k" })

local originalLightingProps = nil
local originalLightingChildren = setmetatable({}, { __mode = "k" })
local originalTerrainProps = nil
local boostGen = 0
local effectCounter = 0

local function getActiveBoostMode()
	if CONFIG.BoostFpsV2Enabled then
		return 2
	elseif CONFIG.BoostFpsV1Enabled then
		return 1
	end
	return 0
end

local function isProtectedInstance(obj)
	if not obj then
		return true
	end
	if obj == Workspace or obj == Lighting or obj == Players or obj == CoreGui or obj == ReplicatedStorage then
		return true
	end
	if obj:IsA("Terrain") or obj:IsA("Camera") or obj:IsA("Player") or obj:IsA("PlayerGui") or obj:IsA("Backpack") then
		return true
	end
	if obj:FindFirstAncestorOfClass("Player") then
		return true
	end
	return false
end

local function isInsidePlayerCharacter(obj)
	local char = LocalPlayer.Character
	if char and (obj == char or obj:IsDescendantOf(char)) then
		return true
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character and (obj == plr.Character or obj:IsDescendantOf(plr.Character)) then
			return true
		end
	end
	return false
end

local function isInsideCharacterModel(obj)
	if isInsidePlayerCharacter(obj) then
		return true
	end
	local current = obj and obj.Parent
	while current and current ~= Workspace do
		if current:IsA("Model") and current:FindFirstChildOfClass("Humanoid") then
			return true
		end
		current = current.Parent
	end
	return false
end

local function isMapPartCandidate(obj)
	if not obj or not obj:IsA("BasePart") then
		return false
	end
	if isProtectedInstance(obj) or isInsideCharacterModel(obj) then
		return false
	end
	-- Không làm biến mất Tool trên tay nhân vật đang cầm
	if obj:FindFirstAncestorOfClass("Tool") then
		return false
	end
	return true
end

local function captureLightingOnce()
	if originalLightingProps == nil then
		pcall(function()
			originalLightingProps = {
				GlobalShadows = Lighting.GlobalShadows,
				EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
				EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
				Brightness = Lighting.Brightness,
				Ambient = Lighting.Ambient,
				OutdoorAmbient = Lighting.OutdoorAmbient,
				ColorShift_Top = Lighting.ColorShift_Top,
				ColorShift_Bottom = Lighting.ColorShift_Bottom,
				FogEnd = Lighting.FogEnd,
				FogStart = Lighting.FogStart,
				FogColor = Lighting.FogColor,
			}
		end)
	end

	for _, child in ipairs(Lighting:GetChildren()) do
		if child.Name ~= "LG_Boost_Neutral_CC" and originalLightingChildren[child] == nil then
			if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") then
				local snap = {}
				pcall(function()
					if child:IsA("PostEffect") then
						snap.Enabled = child.Enabled
					end
					if child:IsA("ColorCorrectionEffect") then
						snap.TintColor = child.TintColor
						snap.Saturation = child.Saturation
						snap.Contrast = child.Contrast
						snap.Brightness = child.Brightness
					elseif child:IsA("Atmosphere") then
						snap.Density = child.Density
						snap.Haze = child.Haze
						snap.Glare = child.Glare
						snap.Color = child.Color
						snap.Decay = child.Decay
					end
				end)
				originalLightingChildren[child] = snap
			end
		end
	end
end

-- Khôi phục Lighting sạch sẽ, tránh hiện tượng màn hình ám đỏ rực sau khi tắt Boost/Xoá map
local function sanitizeLightingAndRestore(mode)
	captureLightingOnce()
	pcall(function()
		local terrain = Workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			if originalTerrainProps == nil then
				originalTerrainProps = {
					WaterWaveSize = terrain.WaterWaveSize,
					WaterWaveSpeed = terrain.WaterWaveSpeed,
					WaterReflectance = terrain.WaterReflectance,
					WaterTransparency = terrain.WaterTransparency,
				}
			end
			if mode > 0 then
				terrain.WaterWaveSize = 0
				terrain.WaterWaveSpeed = 0
				terrain.WaterReflectance = 0
				terrain.WaterTransparency = 1
			elseif originalTerrainProps then
				terrain.WaterWaveSize = originalTerrainProps.WaterWaveSize
				terrain.WaterWaveSpeed = originalTerrainProps.WaterWaveSpeed
				terrain.WaterReflectance = originalTerrainProps.WaterReflectance
				terrain.WaterTransparency = originalTerrainProps.WaterTransparency
			end
		end

		if mode > 0 then
			Lighting.GlobalShadows = false
			Lighting.EnvironmentDiffuseScale = 0
			Lighting.EnvironmentSpecularScale = 0
			Lighting.ColorShift_Top = Color3.new(0, 0, 0)
			Lighting.ColorShift_Bottom = Color3.new(0, 0, 0)

			for _, child in ipairs(Lighting:GetChildren()) do
				if child.Name ~= "LG_Boost_Neutral_CC" then
					if child:IsA("PostEffect") then
						child.Enabled = false
					elseif child:IsA("Atmosphere") then
						child.Density = 0
						child.Haze = 0
						child.Glare = 0
					end
				end
			end

			local cc = Lighting:FindFirstChild("LG_Boost_Neutral_CC") or Instance.new("ColorCorrectionEffect")
			cc.Name = "LG_Boost_Neutral_CC"
			cc.TintColor = Color3.fromRGB(255, 255, 255)
			cc.Saturation = 0
			cc.Contrast = 0
			cc.Brightness = 0
			cc.Enabled = true
			cc.Parent = Lighting
		else
			local cc = Lighting:FindFirstChild("LG_Boost_Neutral_CC")
			if cc then
				cc.Enabled = false
				cc:Destroy()
			end

			if originalLightingProps then
				Lighting.GlobalShadows = originalLightingProps.GlobalShadows
				Lighting.EnvironmentDiffuseScale = originalLightingProps.EnvironmentDiffuseScale
				Lighting.EnvironmentSpecularScale = originalLightingProps.EnvironmentSpecularScale
				Lighting.Brightness = originalLightingProps.Brightness
				Lighting.Ambient = originalLightingProps.Ambient
				Lighting.OutdoorAmbient = originalLightingProps.OutdoorAmbient
				Lighting.ColorShift_Top = originalLightingProps.ColorShift_Top
				Lighting.ColorShift_Bottom = originalLightingProps.ColorShift_Bottom
				Lighting.FogEnd = originalLightingProps.FogEnd
				Lighting.FogStart = originalLightingProps.FogStart
				Lighting.FogColor = originalLightingProps.FogColor
			end

			for _, child in ipairs(Lighting:GetChildren()) do
				if child.Name ~= "LG_Boost_Neutral_CC" then
					local snap = originalLightingChildren[child]
					if snap then
						if child:IsA("PostEffect") and snap.Enabled ~= nil then
							child.Enabled = snap.Enabled
						end
						if child:IsA("ColorCorrectionEffect") then
							-- Nếu ColorCorrection cũ bị tint đỏ gắt (R cao, G/B thấp), đưa về trắng trung tính để không bị màn đỏ
							local t = snap.TintColor
							if t and t.R > 0.85 and t.G < 0.35 and t.B < 0.35 then
								child.TintColor = Color3.fromRGB(255, 255, 255)
							elseif t then
								child.TintColor = t
							end
							if snap.Saturation ~= nil then child.Saturation = snap.Saturation end
							if snap.Contrast ~= nil then child.Contrast = snap.Contrast end
							if snap.Brightness ~= nil then child.Brightness = snap.Brightness end
						elseif child:IsA("Atmosphere") then
							if snap.Density ~= nil then child.Density = snap.Density end
							if snap.Haze ~= nil then child.Haze = snap.Haze end
							if snap.Glare ~= nil then child.Glare = snap.Glare end
							if snap.Color then child.Color = snap.Color end
							if snap.Decay then child.Decay = snap.Decay end
						end
					elseif child:IsA("ColorCorrectionEffect") then
						child.TintColor = Color3.fromRGB(255, 255, 255)
					end
				end
			end
		end
	end)
end

local function applyMapPartBoost(part, mode)
	if not isMapPartCandidate(part) then
		return
	end

	if originalPartProps[part] == nil then
		local snap = {
			Material = part.Material,
			Transparency = part.Transparency,
			Reflectance = part.Reflectance,
			CanCollide = part.CanCollide,
			CastShadow = part.CastShadow,
		}
		if part:IsA("Part") then
			snap.Shape = part.Shape
		end
		if part:IsA("MeshPart") then
			snap.TextureID = part.TextureID
		end
		originalPartProps[part] = snap
	end

	trackedMapParts[part] = true
	local orig = originalPartProps[part]

	if mode == 1 then
		-- Boost Fps v1 [For Play Game]:
		-- Chỉ biến thành những khối đơn giản đồ hoạ siêu thấp của Roblox, KHÔNG xoá/làm mất khối map
		part.Material = Enum.Material.SmoothPlastic
		part.Reflectance = 0
		part.CastShadow = false
		part.Transparency = orig.Transparency
		if part:IsA("MeshPart") then
			part.TextureID = ""
		end
	elseif mode == 2 then
		-- Boost Fps v2 [For Afk Farm]:
		-- Thay 100% map thành những khối tàng hình (Transparency = 1) đứng được đúng vị trí
		part.Material = Enum.Material.SmoothPlastic
		part.Reflectance = 0
		part.CastShadow = false
		part.Transparency = 1
		-- Nếu ban đầu là khối rắn thì giữ CanCollide = true để đứng vững đúng vị trí
		if orig.CanCollide == true then
			part.CanCollide = true
		end
	end
end

local function applyMapVisualBoost(obj, mode)
	if not obj or isProtectedInstance(obj) or isInsideCharacterModel(obj) then
		return
	end
	if obj:FindFirstAncestorOfClass("Tool") then
		return
	end

	if obj:IsA("Decal") or obj:IsA("Texture") then
		if originalMapVisualProps[obj] == nil then
			originalMapVisualProps[obj] = { Transparency = obj.Transparency }
		end
		trackedMapVisuals[obj] = true
		if mode == 1 or mode == 2 then
			obj.Transparency = 1
		end
	elseif obj:IsA("SpecialMesh") then
		if originalMapVisualProps[obj] == nil then
			originalMapVisualProps[obj] = { TextureId = obj.TextureId }
		end
		trackedMapVisuals[obj] = true
		if mode == 1 or mode == 2 then
			obj.TextureId = ""
		end
	end
end

local function isEffectInstance(obj)
	return obj:IsA("ParticleEmitter")
		or obj:IsA("Trail")
		or obj:IsA("Beam")
		or obj:IsA("Fire")
		or obj:IsA("Smoke")
		or obj:IsA("Sparkles")
		or obj:IsA("Explosion")
		or obj:IsA("PointLight")
		or obj:IsA("SpotLight")
		or obj:IsA("SurfaceLight")
end

local function applyEffectBoost(obj, mode)
	if not obj or not isEffectInstance(obj) then
		return
	end
	if isProtectedInstance(obj) then
		return
	end
	-- Không tắt hiệu ứng trên chính nhân vật của người chơi để tránh gây lỗi/màn đỏ
	if isInsidePlayerCharacter(obj) then
		return
	end

	if originalEffectProps[obj] == nil then
		local snap = {}
		if obj:IsA("ParticleEmitter") then
			snap.Enabled = obj.Enabled
			snap.Rate = obj.Rate
			snap.LightEmission = obj.LightEmission
			snap.Transparency = obj.Transparency
		elseif obj:IsA("Trail") or obj:IsA("Beam") then
			snap.Enabled = obj.Enabled
			snap.Transparency = obj.Transparency
			snap.LightEmission = obj.LightEmission
		elseif obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") or obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
			snap.Enabled = obj.Enabled
		elseif obj:IsA("Explosion") then
			snap.Visible = obj.Visible
		end
		originalEffectProps[obj] = snap
	end

	trackedEffects[obj] = true
	effectCounter = effectCounter + 1
	local origEff = originalEffectProps[obj]

	if mode == 2 then
		-- Boost Fps v2 [For Afk Farm]: Xoá/tắt 100% hiệu ứng skill
		if obj:IsA("ParticleEmitter") then
			obj.Enabled = false
			obj.Rate = 0
			obj.Transparency = NumberSequence.new(1)
			pcall(function() obj:Clear() end)
		elseif obj:IsA("Trail") or obj:IsA("Beam") then
			obj.Enabled = false
			obj.Transparency = NumberSequence.new(1)
		elseif obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") or obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
			obj.Enabled = false
		elseif obj:IsA("Explosion") then
			obj.Visible = false
			pcall(function() obj.BlastRadius = 0 end)
		end
	elseif mode == 1 then
		-- Boost Fps v1 [For Play Game]: Xoá/làm mờ 90% hiệu ứng (chỉ giữ lại 10% và làm mờ nhạt để đỡ rối mắt)
		local keepTenPercent = (effectCounter % 10 == 0)
		if obj:IsA("ParticleEmitter") then
			if keepTenPercent then
				local baseRate = origEff.Rate or 10
				obj.Rate = math.max(math.floor(baseRate * 0.1), 1)
				obj.LightEmission = 0
				obj.Transparency = NumberSequence.new(0.88, 0.96)
			else
				obj.Enabled = false
				obj.Rate = 0
				pcall(function() obj:Clear() end)
			end
		elseif obj:IsA("Trail") or obj:IsA("Beam") then
			if keepTenPercent then
				obj.Enabled = true
				obj.LightEmission = 0
				obj.Transparency = NumberSequence.new(0.88, 0.96)
			else
				obj.Enabled = false
			end
		elseif obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") or obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
			obj.Enabled = false
		elseif obj:IsA("Explosion") then
			obj.Visible = false
			pcall(function() obj.BlastRadius = 0 end)
		end
	end
end

local function restoreAllBoostChanges()
	for part in pairs(trackedMapParts) do
		local snap = originalPartProps[part]
		if snap and part and part.Parent then
			pcall(function()
				part.Material = snap.Material
				part.Transparency = snap.Transparency
				part.Reflectance = snap.Reflectance
				part.CanCollide = snap.CanCollide
				part.CastShadow = snap.CastShadow
				if snap.TextureID ~= nil and part:IsA("MeshPart") then
					part.TextureID = snap.TextureID
				end
			end)
		end
	end
	table.clear(trackedMapParts)

	for vis in pairs(trackedMapVisuals) do
		local snap = originalMapVisualProps[vis]
		if snap and vis and vis.Parent then
			pcall(function()
				if snap.Transparency ~= nil and (vis:IsA("Decal") or vis:IsA("Texture")) then
					vis.Transparency = snap.Transparency
				elseif snap.TextureId ~= nil and vis:IsA("SpecialMesh") then
					vis.TextureId = snap.TextureId
				end
			end)
		end
	end
	table.clear(trackedMapVisuals)

	for eff in pairs(trackedEffects) do
		local snap = originalEffectProps[eff]
		if snap and eff and eff.Parent then
			pcall(function()
				if eff:IsA("ParticleEmitter") then
					if snap.Rate ~= nil then eff.Rate = snap.Rate end
					if snap.LightEmission ~= nil then eff.LightEmission = snap.LightEmission end
					if snap.Transparency ~= nil then eff.Transparency = snap.Transparency end
					if snap.Enabled ~= nil then eff.Enabled = snap.Enabled end
				elseif eff:IsA("Trail") or eff:IsA("Beam") then
					if snap.LightEmission ~= nil then eff.LightEmission = snap.LightEmission end
					if snap.Transparency ~= nil then eff.Transparency = snap.Transparency end
					if snap.Enabled ~= nil then eff.Enabled = snap.Enabled end
				elseif snap.Enabled ~= nil and (eff:IsA("Fire") or eff:IsA("Smoke") or eff:IsA("Sparkles") or eff:IsA("PointLight") or eff:IsA("SpotLight") or eff:IsA("SurfaceLight")) then
					eff.Enabled = snap.Enabled
				elseif snap.Visible ~= nil and eff:IsA("Explosion") then
					eff.Visible = snap.Visible
				end
			end)
		end
	end
	table.clear(trackedEffects)
	sanitizeLightingAndRestore(0)
end

local function applyBoostModeNow()
	boostGen = boostGen + 1
	local myGen = boostGen
	local mode = getActiveBoostMode()

	if mode == 0 then
		restoreAllBoostChanges()
		return
	end

	sanitizeLightingAndRestore(mode)

	task.spawn(function()
		local all = Workspace:GetDescendants()
		local batchSize = 1500
		for i = 1, #all do
			if not isCurrentSession() or boostGen ~= myGen or getActiveBoostMode() ~= mode then
				return
			end
			local obj = all[i]
			if isEffectInstance(obj) then
				pcall(applyEffectBoost, obj, mode)
			elseif obj:IsA("BasePart") then
				pcall(applyMapPartBoost, obj, mode)
			elseif obj:IsA("Decal") or obj:IsA("Texture") or obj:IsA("SpecialMesh") then
				pcall(applyMapVisualBoost, obj, mode)
			end
			if i % batchSize == 0 then
				task.wait()
			end
		end

		-- Với Boost Fps v2 (mode == 2), quét lặp lại nhẹ mỗi 0.4s để tắt triệt để hiệu ứng skill sinh ra liên tục
		while isCurrentSession() and boostGen == myGen and getActiveBoostMode() == 2 do
			task.wait(0.4)
			if not isCurrentSession() or boostGen ~= myGen or getActiveBoostMode() ~= 2 then
				return
			end
			for eff in pairs(trackedEffects) do
				if eff and eff.Parent then
					pcall(applyEffectBoost, eff, 2)
				end
			end
			local scanNow = Workspace:GetDescendants()
			for j = 1, #scanNow do
				if not isCurrentSession() or boostGen ~= myGen or getActiveBoostMode() ~= 2 then
					return
				end
				local item = scanNow[j]
				if isEffectInstance(item) then
					pcall(applyEffectBoost, item, 2)
				end
				if j % 2000 == 0 then
					task.wait()
				end
			end
		end
	end)
end

Workspace.DescendantAdded:Connect(function(desc)
	if not isCurrentSession() then
		return
	end
	local mode = getActiveBoostMode()
	if mode == 0 then
		return
	end
	if desc:IsA("BasePart") then
		task.defer(applyMapPartBoost, desc, mode)
	elseif desc:IsA("Decal") or desc:IsA("Texture") or desc:IsA("SpecialMesh") then
		task.defer(applyMapVisualBoost, desc, mode)
	elseif isEffectInstance(desc) then
		task.defer(applyEffectBoost, desc, mode)
	end
end)

-- 6. Tự chạy lại khi đổi server
local function getScriptSourceCode()
	local src = nil
	pcall(function()
		if script and script.Source and #script.Source > 0 then
			src = script.Source
		end
	end)
	if src then
		pcall(function()
			if getgenv then
				getgenv()._LG_SCRIPT_SOURCE = src
			end
		end)
		return src
	end
	pcall(function()
		if getgenv and type(getgenv()._LG_SCRIPT_SOURCE) == "string" and #getgenv()._LG_SCRIPT_SOURCE > 0 then
			src = getgenv()._LG_SCRIPT_SOURCE
		end
	end)
	if src then
		return src
	end
	if readfile and isfile then
		local paths = { "LiquidGlassFPS.lua", "Blackscreen.lua", "autoexec/LiquidGlassFPS.lua", "autoexec/Blackscreen.lua" }
		for _, path in ipairs(paths) do
			local ok, content = pcall(function()
				if isfile(path) then return readfile(path) end
				return nil
			end)
			if ok and type(content) == "string" and #content > 0 then
				return content
			end
		end
	end
	return nil
end

getScriptSourceCode()

local teleportQueued = false
LocalPlayer.OnTeleport:Connect(function(state)
	if not isCurrentSession() then
		return
	end
	if state == Enum.TeleportState.Started or state == Enum.TeleportState.InProgress then
		saveConfig()
		if CONFIG.AutoExecOnTeleport and not teleportQueued then
			local queueFn = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
			local sourceCode = getScriptSourceCode()
			if queueFn and sourceCode then
				teleportQueued = true
				local encodedConfig = encodeCurrentConfig() or "{}"
				local headerInject = string.format(
					"pcall(function() if getgenv then getgenv()._LG_SAVED_CONFIG_JSON = %q; getgenv()._LG_SCRIPT_SOURCE = %q end end)\n",
					encodedConfig,
					sourceCode
				)
				pcall(function()
					queueFn(headerInject .. sourceCode)
				end)
			end
		end
	elseif state == Enum.TeleportState.Failed then
		teleportQueued = false
		saveConfig()
	end
end)

-- 7. Giao diện Liquid Glass gọn nhẹ, phản hồi tức thì
local RunService = game:GetService("RunService")
local StatsService = game:GetService("Stats")

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui:SetAttribute(SCRIPT_TAG_ATTR, true)
gui.Parent = getUiParent()

-- Thanh hiển thị FPS & Ping ở phía trên cùng của giữa màn hình
local topPerfBar = Instance.new("Frame")
topPerfBar.Name = "TopFpsPingBar"
topPerfBar.AnchorPoint = Vector2.new(0.5, 0)
topPerfBar.Position = UDim2.new(0.5, 0, 0, IS_MOBILE and 8 or 10)
topPerfBar.Size = UDim2.fromOffset(IS_MOBILE and 164 or 190, IS_MOBILE and 28 or 30)
topPerfBar.BackgroundColor3 = Color3.fromRGB(16, 24, 42)
topPerfBar.BackgroundTransparency = 0.22
topPerfBar.BorderSizePixel = 0
topPerfBar.ZIndex = 30
topPerfBar.Parent = gui

local topPerfCorner = Instance.new("UICorner")
topPerfCorner.CornerRadius = UDim.new(0, 9)
topPerfCorner.Parent = topPerfBar

local topPerfStroke = Instance.new("UIStroke")
topPerfStroke.Color = Color3.fromRGB(45, 175, 255)
topPerfStroke.Thickness = 1.3
topPerfStroke.Transparency = 0.25
topPerfStroke.Parent = topPerfBar

local topPerfLabel = Instance.new("TextLabel")
topPerfLabel.Name = "PerfText"
topPerfLabel.Size = UDim2.fromScale(1, 1)
topPerfLabel.BackgroundTransparency = 1
topPerfLabel.Font = Enum.Font.GothamBold
topPerfLabel.TextSize = IS_MOBILE and 12 or 13
topPerfLabel.TextColor3 = Color3.fromRGB(225, 244, 255)
topPerfLabel.Text = "FPS: --  |  Ping: --ms"
topPerfLabel.ZIndex = 31
topPerfLabel.Parent = topPerfBar

task.spawn(function()
	local frames = 0
	local elapsed = 0
	local lastPingRead = 0
	local currentPingMs = nil

	local function readCurrentPing()
		local ping = nil
		pcall(function()
			local netItem = StatsService and StatsService.Network and StatsService.Network.ServerStatsItem
			if netItem and netItem["Data Ping"] then
				local rawVal = netItem["Data Ping"]:GetValue()
				if type(rawVal) == "number" and rawVal >= 0 then
					ping = math.floor(rawVal + 0.5)
				end
			end
		end)
		if ping == nil then
			pcall(function()
				local pingStr = StatsService and StatsService.PerformanceStats and StatsService.PerformanceStats.Ping and StatsService.PerformanceStats.Ping:GetValueString()
				if type(pingStr) == "string" then
					local num = tonumber(pingStr:match("[%d%.]+"))
					if num then
						ping = math.floor(num + 0.5)
					end
				end
			end)
		end
		return ping
	end

	RunService.RenderStepped:Connect(function(dt)
		if not isCurrentSession() or not topPerfLabel.Parent then
			return
		end
		frames += 1
		elapsed += dt
		if elapsed >= 0.4 then
			local fps = math.floor((frames / elapsed) + 0.5)
			frames = 0
			elapsed = 0

			local now = os.clock()
			if now - lastPingRead >= 1.0 then
				lastPingRead = now
				currentPingMs = readCurrentPing()
			end

			local pingStr = currentPingMs and (tostring(currentPingMs) .. "ms") or "--ms"
			topPerfLabel.Text = "FPS: " .. tostring(fps) .. "  |  Ping: " .. pingStr
		end
	end)
end)

local blackOverlay = Instance.new("Frame")
blackOverlay.Name = "BlackOverlay"
blackOverlay.Size = UDim2.fromScale(1, 1)
blackOverlay.Position = UDim2.fromScale(0, 0)
blackOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
blackOverlay.BackgroundTransparency = 0
blackOverlay.BorderSizePixel = 0
blackOverlay.Visible = CONFIG.BlackScreenEnabled
blackOverlay.ZIndex = 5
blackOverlay.Parent = gui

local blackHint = Instance.new("TextLabel")
blackHint.Name = "BlackHint"
blackHint.Size = UDim2.new(1, -32, 0, 32)
blackHint.Position = UDim2.new(0, 16, 0.78, 0)
blackHint.BackgroundTransparency = 1
blackHint.TextColor3 = Color3.fromRGB(115, 165, 255)
blackHint.Font = Enum.Font.Code
blackHint.TextSize = IS_MOBILE and 13 or 15
blackHint.Text = IS_MOBILE
	and "BLACK SCREEN ON | Bấm nút Black Screen trên menu để tắt"
	or "BLACK SCREEN ON | RightShift: Tắt/Bật Black Screen"
blackHint.ZIndex = 6
blackHint.Parent = blackOverlay

local MENU_WIDTH = IS_MOBILE and 260 or 314
local MINI_SIZE = IS_MOBILE and UDim2.fromOffset(142, 34) or UDim2.fromOffset(172, 36)
local ROW_HEIGHT = IS_MOBILE and 31 or 36
local ROW_GAP = IS_MOBILE and 35 or 42
local START_ROW_Y = IS_MOBILE and 50 or 60
local SPAM_SECTION_Y = START_ROW_Y + (ROW_GAP * 5)
local currentExpandedHeight = SPAM_SECTION_Y + 86

local function clampPositionToScreen(x, y, w, h)
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 450)
	local maxX = math.max(8, vp.X - w - 8)
	local maxY = math.max(8, vp.Y - h - 8)
	return math.clamp(x, 8, maxX), math.clamp(y, 8, maxY)
end

local initX, initY = clampPositionToScreen(CONFIG.MenuPosX, CONFIG.MenuPosY, MENU_WIDTH, 250)
CONFIG.MenuPosX = initX
CONFIG.MenuPosY = initY

local mainGlass = Instance.new("Frame")
mainGlass.Name = "LiquidGlassMenu"
mainGlass.Size = UDim2.fromOffset(MENU_WIDTH, currentExpandedHeight)
mainGlass.Position = UDim2.fromOffset(CONFIG.MenuPosX, CONFIG.MenuPosY)
mainGlass.BackgroundColor3 = Color3.fromRGB(16, 24, 42)
mainGlass.BackgroundTransparency = 0.22
mainGlass.BorderSizePixel = 0
mainGlass.Active = true
mainGlass.ZIndex = 20
mainGlass.Parent = gui

local dragging = false
local dragInput = nil
local dragStart = nil
local startPos = nil

mainGlass.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = mainGlass.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
				saveConfig()
			end
		end)
	end
end)

mainGlass.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if input == dragInput and dragging and dragStart and startPos then
		local delta = input.Position - dragStart
		local cx, cy = clampPositionToScreen(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y, mainGlass.AbsoluteSize.X, mainGlass.AbsoluteSize.Y)
		mainGlass.Position = UDim2.fromOffset(cx, cy)
		CONFIG.MenuPosX = math.floor(cx)
		CONFIG.MenuPosY = math.floor(cy)
	end
end)

local glassCorner = Instance.new("UICorner")
glassCorner.CornerRadius = UDim.new(0, 14)
glassCorner.Parent = mainGlass

local glassStroke = Instance.new("UIStroke")
glassStroke.Color = Color3.fromRGB(45, 175, 255)
glassStroke.Thickness = 1.6
glassStroke.Transparency = 0.2
glassStroke.Parent = mainGlass

local bodyContainer = Instance.new("Frame")
bodyContainer.Name = "BodyContainer"
bodyContainer.Size = UDim2.fromScale(1, 1)
bodyContainer.BackgroundTransparency = 1
bodyContainer.BorderSizePixel = 0
bodyContainer.ZIndex = 20
bodyContainer.Parent = mainGlass

local miniBar = Instance.new("Frame")
miniBar.Name = "MiniBar"
miniBar.Size = UDim2.fromScale(1, 1)
miniBar.BackgroundTransparency = 1
miniBar.BorderSizePixel = 0
miniBar.Visible = false
miniBar.ZIndex = 21
miniBar.Parent = mainGlass

local miniTitle = Instance.new("TextLabel")
miniTitle.Size = UDim2.new(1, -38, 1, 0)
miniTitle.Position = UDim2.fromOffset(10, 0)
miniTitle.BackgroundTransparency = 1
miniTitle.TextXAlignment = Enum.TextXAlignment.Left
miniTitle.Font = Enum.Font.GothamBold
miniTitle.TextSize = 12
miniTitle.TextColor3 = Color3.fromRGB(220, 240, 255)
miniTitle.Text = "FPS BOOST"
miniTitle.ZIndex = 22
miniTitle.Parent = miniBar

local expandMenuBtn = Instance.new("TextButton")
expandMenuBtn.Size = UDim2.fromOffset(26, 24)
expandMenuBtn.Position = UDim2.new(1, -31, 0.5, -12)
expandMenuBtn.BackgroundColor3 = Color3.fromRGB(0, 165, 255)
expandMenuBtn.BackgroundTransparency = 0.15
expandMenuBtn.BorderSizePixel = 0
expandMenuBtn.Font = Enum.Font.GothamBold
expandMenuBtn.TextSize = 15
expandMenuBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
expandMenuBtn.Text = "+"
expandMenuBtn.ZIndex = 23
expandMenuBtn.Parent = miniBar

local expandMenuCorner = Instance.new("UICorner")
expandMenuCorner.CornerRadius = UDim.new(0, 7)
expandMenuCorner.Parent = expandMenuBtn

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -48, 0, 22)
titleLabel.Position = UDim2.fromOffset(12, 9)
titleLabel.BackgroundTransparency = 1
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = IS_MOBILE and 13 or 15
titleLabel.TextColor3 = Color3.fromRGB(220, 240, 255)
titleLabel.Text = "LIQUID GLASS • FPS BOOST"
titleLabel.ZIndex = 21
titleLabel.Parent = bodyContainer

local minimizeMenuBtn = Instance.new("TextButton")
minimizeMenuBtn.Size = UDim2.fromOffset(26, 24)
minimizeMenuBtn.Position = UDim2.new(1, -36, 0, 9)
minimizeMenuBtn.BackgroundColor3 = Color3.fromRGB(35, 58, 98)
minimizeMenuBtn.BackgroundTransparency = 0.25
minimizeMenuBtn.BorderSizePixel = 0
minimizeMenuBtn.Font = Enum.Font.GothamBold
minimizeMenuBtn.TextSize = 16
minimizeMenuBtn.TextColor3 = Color3.fromRGB(235, 245, 255)
minimizeMenuBtn.Text = "-"
minimizeMenuBtn.ZIndex = 23
minimizeMenuBtn.Parent = bodyContainer

local minMenuCorner = Instance.new("UICorner")
minMenuCorner.CornerRadius = UDim.new(0, 8)
minMenuCorner.Parent = minimizeMenuBtn

local subLabel = Instance.new("TextLabel")
subLabel.Size = UDim2.new(1, -24, 0, 15)
subLabel.Position = UDim2.fromOffset(12, 30)
subLabel.BackgroundTransparency = 1
subLabel.TextXAlignment = Enum.TextXAlignment.Left
subLabel.Font = Enum.Font.Gotham
subLabel.TextSize = IS_MOBILE and 10 or 11
subLabel.TextColor3 = Color3.fromRGB(150, 185, 230)
subLabel.Text = IS_MOBILE and "Mobile Lite • Auto lưu Config" or "Auto lưu Config • RightShift: Black Screen"
subLabel.ZIndex = 21
subLabel.Parent = bodyContainer

local function setMenuMinimized(state, skipSave)
	CONFIG.MenuMinimized = state == true
	bodyContainer.Visible = not CONFIG.MenuMinimized
	miniBar.Visible = CONFIG.MenuMinimized
	mainGlass.Size = CONFIG.MenuMinimized and MINI_SIZE or UDim2.fromOffset(MENU_WIDTH, currentExpandedHeight)
	glassCorner.CornerRadius = CONFIG.MenuMinimized and UDim.new(0, 10) or UDim.new(0, 14)
	local cx, cy = clampPositionToScreen(mainGlass.Position.X.Offset, mainGlass.Position.Y.Offset, mainGlass.Size.X.Offset, mainGlass.Size.Y.Offset)
	mainGlass.Position = UDim2.fromOffset(cx, cy)
	if not skipSave then
		saveConfig()
	end
end

minimizeMenuBtn.MouseButton1Click:Connect(function()
	setMenuMinimized(true, false)
end)

expandMenuBtn.MouseButton1Click:Connect(function()
	setMenuMinimized(false, false)
end)

local toggleUpdaters = {}

local function createGlassToggle(labelText, yPos, initialState, onChanged)
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, -20, 0, ROW_HEIGHT)
	row.Position = UDim2.fromOffset(10, yPos)
	row.BackgroundColor3 = Color3.fromRGB(25, 42, 72)
	row.BackgroundTransparency = 0.35
	row.BorderSizePixel = 0
	row.Text = ""
	row.AutoButtonColor = false
	row.ZIndex = 21
	row.Parent = bodyContainer

	local rowCorner = Instance.new("UICorner")
	rowCorner.CornerRadius = UDim.new(0, 10)
	rowCorner.Parent = row

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -66, 1, 0)
	nameLbl.Position = UDim2.fromOffset(10, 0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.Font = Enum.Font.GothamSemibold
	nameLbl.TextSize = IS_MOBILE and 11 or 12
	nameLbl.TextColor3 = Color3.fromRGB(235, 245, 255)
	nameLbl.Text = labelText
	nameLbl.ZIndex = 22
	nameLbl.Parent = row

	local stateBadge = Instance.new("TextLabel")
	stateBadge.Size = UDim2.fromOffset(44, IS_MOBILE and 20 or 22)
	stateBadge.Position = UDim2.new(1, -52, 0.5, IS_MOBILE and -10 or -11)
	stateBadge.Font = Enum.Font.GothamBold
	stateBadge.TextSize = 10.5
	stateBadge.BorderSizePixel = 0
	stateBadge.ZIndex = 22
	stateBadge.Parent = row

	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(0, 7)
	badgeCorner.Parent = stateBadge

	local currentState = initialState

	local function refreshVisual(state)
		currentState = state
		if state then
			stateBadge.Text = "BẬT"
			stateBadge.BackgroundColor3 = Color3.fromRGB(0, 165, 255)
			stateBadge.BackgroundTransparency = 0.1
			stateBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			stateBadge.Text = "TẮT"
			stateBadge.BackgroundColor3 = Color3.fromRGB(55, 70, 95)
			stateBadge.BackgroundTransparency = 0.25
			stateBadge.TextColor3 = Color3.fromRGB(185, 200, 225)
		end
	end

	refreshVisual(currentState)

	row.MouseButton1Click:Connect(function()
		currentState = not currentState
		refreshVisual(currentState)
		onChanged(currentState)
		saveConfig()
	end)

	return row, refreshVisual
end

local function setBlackScreen(state)
	CONFIG.BlackScreenEnabled = state
	blackOverlay.Visible = state
	if setfpscap then
		pcall(function()
			setfpscap(state and 15 or 60)
		end)
	end
	if toggleUpdaters.blackScreen then
		toggleUpdaters.blackScreen(state)
	end
	saveConfig()
end

local _, updBoostV1 = createGlassToggle("Boost Fps v1[For Play Game]", START_ROW_Y, CONFIG.BoostFpsV1Enabled, function(state)
	CONFIG.BoostFpsV1Enabled = state
	if state and CONFIG.BoostFpsV2Enabled then
		CONFIG.BoostFpsV2Enabled = false
		if toggleUpdaters.boostV2 then
			toggleUpdaters.boostV2(false)
		end
	end
	applyBoostModeNow()
end)
toggleUpdaters.boostV1 = updBoostV1

local _, updBoostV2 = createGlassToggle("Boost Fps v2[For Afk Farm]", START_ROW_Y + ROW_GAP, CONFIG.BoostFpsV2Enabled, function(state)
	CONFIG.BoostFpsV2Enabled = state
	if state and CONFIG.BoostFpsV1Enabled then
		CONFIG.BoostFpsV1Enabled = false
		if toggleUpdaters.boostV1 then
			toggleUpdaters.boostV1(false)
		end
	end
	applyBoostModeNow()
end)
toggleUpdaters.boostV2 = updBoostV2

local _, updBlackScreen = createGlassToggle(IS_MOBILE and "Black Screen" or "Black Screen (RightShift)", START_ROW_Y + ROW_GAP * 2, CONFIG.BlackScreenEnabled, function(state)
	setBlackScreen(state)
end)
toggleUpdaters.blackScreen = updBlackScreen

local _, updAutoExec = createGlassToggle("Autoexec khi đổi Server", START_ROW_Y + ROW_GAP * 3, CONFIG.AutoExecOnTeleport, function(state)
	CONFIG.AutoExecOnTeleport = state
end)
toggleUpdaters.autoExec = updAutoExec

local _, updAutoClick = createGlassToggle("Auto Click đánh thường", START_ROW_Y + ROW_GAP * 4, CONFIG.AutoClickEnabled, function(state)
	CONFIG.AutoClickEnabled = state
	if state then
		refreshCombatRemotes(true)
	end
end)
toggleUpdaters.autoClick = updAutoClick

-- ==========================================
-- MỤC SPAM KEY
-- ==========================================
local spamSection = Instance.new("Frame")
spamSection.Name = "SpamKeySection"
spamSection.Position = UDim2.fromOffset(10, SPAM_SECTION_Y)
spamSection.Size = UDim2.new(1, -20, 0, 32)
spamSection.BackgroundColor3 = Color3.fromRGB(22, 37, 65)
spamSection.BackgroundTransparency = 0.3
spamSection.BorderSizePixel = 0
spamSection.ZIndex = 21
spamSection.Parent = bodyContainer

local spamSecCorner = Instance.new("UICorner")
spamSecCorner.CornerRadius = UDim.new(0, 11)
spamSecCorner.Parent = spamSection

local spamHeaderTitle = Instance.new("TextLabel")
spamHeaderTitle.Size = UDim2.new(1, -50, 0, 32)
spamHeaderTitle.Position = UDim2.fromOffset(10, 0)
spamHeaderTitle.BackgroundTransparency = 1
spamHeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
spamHeaderTitle.Font = Enum.Font.GothamBold
spamHeaderTitle.TextSize = IS_MOBILE and 11.5 or 13
spamHeaderTitle.TextColor3 = Color3.fromRGB(225, 242, 255)
spamHeaderTitle.Text = "Spam Key"
spamHeaderTitle.ZIndex = 22
spamHeaderTitle.Parent = spamSection

local spamToggleExpandBtn = Instance.new("TextButton")
spamToggleExpandBtn.Name = "SpamToggleExpand"
spamToggleExpandBtn.Size = UDim2.fromOffset(24, 20)
spamToggleExpandBtn.Position = UDim2.new(1, -31, 0, 6)
spamToggleExpandBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 240)
spamToggleExpandBtn.BackgroundTransparency = 0.2
spamToggleExpandBtn.BorderSizePixel = 0
spamToggleExpandBtn.Font = Enum.Font.GothamBold
spamToggleExpandBtn.TextSize = 14
spamToggleExpandBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
spamToggleExpandBtn.Text = CONFIG.SpamKeyExpanded and "-" or "+"
spamToggleExpandBtn.ZIndex = 23
spamToggleExpandBtn.Parent = spamSection

local spamExpCorner = Instance.new("UICorner")
spamExpCorner.CornerRadius = UDim.new(0, 6)
spamExpCorner.Parent = spamToggleExpandBtn

local spamInner = Instance.new("Frame")
spamInner.Name = "SpamInner"
spamInner.Position = UDim2.fromOffset(6, 33)
spamInner.Size = UDim2.new(1, -12, 0, 86)
spamInner.BackgroundTransparency = 1
spamInner.Visible = CONFIG.SpamKeyExpanded
spamInner.ZIndex = 22
spamInner.Parent = spamSection

local addKeyBtn = Instance.new("TextButton")
addKeyBtn.Name = "AddKeyButton"
addKeyBtn.Size = UDim2.new(1, 0, 0, 25)
addKeyBtn.Position = UDim2.fromOffset(0, 0)
addKeyBtn.BackgroundColor3 = Color3.fromRGB(0, 145, 235)
addKeyBtn.BackgroundTransparency = 0.2
addKeyBtn.BorderSizePixel = 0
addKeyBtn.Font = Enum.Font.GothamBold
addKeyBtn.TextSize = 11.5
addKeyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
addKeyBtn.Text = "Thêm key + (" .. tostring(#CONFIG.SpamKeys) .. "/" .. tostring(MAX_SPAM_KEYS) .. ")"
addKeyBtn.ZIndex = 23
addKeyBtn.Parent = spamInner

local addKeyCorner = Instance.new("UICorner")
addKeyCorner.CornerRadius = UDim.new(0, 7)
addKeyCorner.Parent = addKeyBtn

local keysListContainer = Instance.new("ScrollingFrame")
keysListContainer.Name = "KeysListContainer"
keysListContainer.Position = UDim2.fromOffset(0, 29)
keysListContainer.Size = UDim2.new(1, 0, 0, 32)
keysListContainer.BackgroundTransparency = 1
keysListContainer.BorderSizePixel = 0
keysListContainer.ScrollBarThickness = 3
keysListContainer.ScrollBarImageColor3 = Color3.fromRGB(90, 190, 255)
keysListContainer.CanvasSize = UDim2.fromOffset(0, 32)
keysListContainer.ZIndex = 22
keysListContainer.Parent = spamInner

local rebuildSpamKeyRows

local function updateLayoutHeights()
	local rowCount = #CONFIG.SpamKeys
	local maxVisibleRows = IS_MOBILE and 3 or 5
	local visibleRows = math.min(math.max(rowCount, 1), maxVisibleRows)
	local totalContentHeight = math.max(rowCount, 1) * 32

	addKeyBtn.Text = "Thêm key + (" .. tostring(rowCount) .. "/" .. tostring(MAX_SPAM_KEYS) .. ")"
	spamToggleExpandBtn.Text = CONFIG.SpamKeyExpanded and "-" or "+"
	spamInner.Visible = CONFIG.SpamKeyExpanded

	local sectionHeight = 32
	if CONFIG.SpamKeyExpanded then
		local listHeight = visibleRows * 32
		keysListContainer.Size = UDim2.new(1, 0, 0, listHeight)
		keysListContainer.CanvasSize = UDim2.fromOffset(0, totalContentHeight)
		local innerHeight = 29 + listHeight + 4
		spamInner.Size = UDim2.new(1, -12, 0, innerHeight)
		sectionHeight = 33 + innerHeight + 4
	end

	spamSection.Size = UDim2.new(1, -20, 0, sectionHeight)
	currentExpandedHeight = SPAM_SECTION_Y + sectionHeight + 8

	if not CONFIG.MenuMinimized then
		mainGlass.Size = UDim2.fromOffset(MENU_WIDTH, currentExpandedHeight)
		local cx, cy = clampPositionToScreen(mainGlass.Position.X.Offset, mainGlass.Position.Y.Offset, MENU_WIDTH, currentExpandedHeight)
		mainGlass.Position = UDim2.fromOffset(cx, cy)
	end
end

rebuildSpamKeyRows = function()
	for _, child in ipairs(keysListContainer:GetChildren()) do
		child:Destroy()
	end

	local keyBoxW = IS_MOBILE and 54 or 78
	local delayBoxW = IS_MOBILE and 78 or 96
	local delayBoxX = keyBoxW + 8

	for idx, entry in ipairs(CONFIG.SpamKeys) do
		local rowFrame = Instance.new("Frame")
		rowFrame.Size = UDim2.new(1, -4, 0, 28)
		rowFrame.Position = UDim2.fromOffset(0, (idx - 1) * 32)
		rowFrame.BackgroundColor3 = Color3.fromRGB(16, 28, 50)
		rowFrame.BackgroundTransparency = 0.25
		rowFrame.BorderSizePixel = 0
		rowFrame.ZIndex = 23
		rowFrame.Parent = keysListContainer

		local rfCorner = Instance.new("UICorner")
		rfCorner.CornerRadius = UDim.new(0, 7)
		rfCorner.Parent = rowFrame

		local keyBox = Instance.new("TextBox")
		keyBox.Size = UDim2.fromOffset(keyBoxW, 20)
		keyBox.Position = UDim2.fromOffset(4, 4)
		keyBox.BackgroundColor3 = Color3.fromRGB(30, 48, 82)
		keyBox.BorderSizePixel = 0
		keyBox.Font = Enum.Font.GothamBold
		keyBox.TextSize = 11
		keyBox.TextColor3 = Color3.fromRGB(240, 248, 255)
		keyBox.PlaceholderText = "Key"
		keyBox.PlaceholderColor3 = Color3.fromRGB(130, 160, 200)
		keyBox.Text = tostring(entry.key or "")
		keyBox.ClearTextOnFocus = false
		keyBox.ZIndex = 24
		keyBox.Parent = rowFrame

		local kbCorner = Instance.new("UICorner")
		kbCorner.CornerRadius = UDim.new(0, 5)
		kbCorner.Parent = keyBox

		local delayBox = Instance.new("TextBox")
		delayBox.Size = UDim2.fromOffset(delayBoxW, 20)
		delayBox.Position = UDim2.fromOffset(delayBoxX, 4)
		delayBox.BackgroundColor3 = Color3.fromRGB(30, 48, 82)
		delayBox.BorderSizePixel = 0
		delayBox.Font = Enum.Font.GothamSemibold
		delayBox.TextSize = 10.5
		delayBox.TextColor3 = Color3.fromRGB(220, 240, 255)
		delayBox.PlaceholderText = "Delay"
		delayBox.PlaceholderColor3 = Color3.fromRGB(130, 160, 200)
		delayBox.Text = tostring(entry.delayMs or 2000) .. "ms"
		delayBox.ClearTextOnFocus = false
		delayBox.ZIndex = 24
		delayBox.Parent = rowFrame

		local dbCorner = Instance.new("UICorner")
		dbCorner.CornerRadius = UDim.new(0, 5)
		dbCorner.Parent = delayBox

		local toggleBtn = Instance.new("TextButton")
		toggleBtn.Size = UDim2.fromOffset(42, 20)
		toggleBtn.Position = UDim2.new(1, -68, 0, 4)
		toggleBtn.BorderSizePixel = 0
		toggleBtn.Font = Enum.Font.GothamBold
		toggleBtn.TextSize = 10
		toggleBtn.ZIndex = 24
		toggleBtn.Parent = rowFrame

		local tbCorner = Instance.new("UICorner")
		tbCorner.CornerRadius = UDim.new(0, 5)
		tbCorner.Parent = toggleBtn

		local function refreshRowToggle()
			if entry.enabled then
				toggleBtn.Text = "BẬT"
				toggleBtn.BackgroundColor3 = Color3.fromRGB(0, 165, 255)
				toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			else
				toggleBtn.Text = "TẮT"
				toggleBtn.BackgroundColor3 = Color3.fromRGB(65, 80, 108)
				toggleBtn.TextColor3 = Color3.fromRGB(190, 205, 230)
			end
		end

		refreshRowToggle()

		local delBtn = Instance.new("TextButton")
		delBtn.Size = UDim2.fromOffset(20, 20)
		delBtn.Position = UDim2.new(1, -23, 0, 4)
		delBtn.BackgroundColor3 = Color3.fromRGB(150, 48, 65)
		delBtn.BackgroundTransparency = 0.2
		delBtn.BorderSizePixel = 0
		delBtn.Font = Enum.Font.GothamBold
		delBtn.TextSize = 10.5
		delBtn.TextColor3 = Color3.fromRGB(255, 230, 235)
		delBtn.Text = "X"
		delBtn.ZIndex = 24
		delBtn.Parent = rowFrame

		local delCorner = Instance.new("UICorner")
		delCorner.CornerRadius = UDim.new(0, 5)
		delCorner.Parent = delBtn

		keyBox.FocusLost:Connect(function()
			local cleaned = keyBox.Text:gsub("%s+", "")
			if #cleaned == 1 then
				cleaned = string.upper(cleaned)
			end
			if cleaned == "" then
				cleaned = "Z"
			end
			entry.key = cleaned
			keyBox.Text = cleaned
			saveConfig()
		end)

		delayBox.Focused:Connect(function()
			delayBox.Text = tostring(entry.delayMs or 2000)
		end)

		delayBox.FocusLost:Connect(function()
			local numStr = delayBox.Text:match("%d+")
			local ms = tonumber(numStr) or entry.delayMs or 2000
			if ms < 20 then
				ms = 20
			end
			entry.delayMs = math.floor(ms)
			delayBox.Text = tostring(entry.delayMs) .. "ms"
			saveConfig()
		end)

		toggleBtn.MouseButton1Click:Connect(function()
			entry.enabled = not entry.enabled
			refreshRowToggle()
			saveConfig()
		end)

		delBtn.MouseButton1Click:Connect(function()
			if #CONFIG.SpamKeys > 1 then
				table.remove(CONFIG.SpamKeys, idx)
			else
				CONFIG.SpamKeys[1] = { key = "Z", delayMs = 2000, enabled = false }
			end
			saveConfig()
			rebuildSpamKeyRows()
			restartSpamLoops()
		end)
	end

	updateLayoutHeights()
end

spamToggleExpandBtn.MouseButton1Click:Connect(function()
	CONFIG.SpamKeyExpanded = not CONFIG.SpamKeyExpanded
	updateLayoutHeights()
	saveConfig()
end)

addKeyBtn.MouseButton1Click:Connect(function()
	if #CONFIG.SpamKeys >= MAX_SPAM_KEYS then
		addKeyBtn.Text = "Đã đạt tối đa 10 key!"
		task.delay(1, function()
			if addKeyBtn.Parent then
				updateLayoutHeights()
			end
		end)
		return
	end

	local defaultCycle = { "Z", "X", "C", "V", "E", "F", "1", "2", "3", "4" }
	local nextKey = defaultCycle[#CONFIG.SpamKeys + 1] or "Z"
	table.insert(CONFIG.SpamKeys, {
		key = nextKey,
		delayMs = 2000,
		enabled = true,
	})
	saveConfig()
	rebuildSpamKeyRows()
	restartSpamLoops()
end)

rebuildSpamKeyRows()
setMenuMinimized(CONFIG.MenuMinimized, true)
restartSpamLoops()

captureLightingOnce()
setBlackScreen(CONFIG.BlackScreenEnabled)
if getActiveBoostMode() > 0 then
	applyBoostModeNow()
end

if not IS_MOBILE then
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not isCurrentSession() then
			return
		end
		if gameProcessed or isTypingOrChatting() then
			return
		end
		if input.KeyCode == CONFIG.BlackScreenToggleKey then
			setBlackScreen(not CONFIG.BlackScreenEnabled)
		end
	end)
end
