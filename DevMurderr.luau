--[[
	Dev-Murder Explorer (DM-Archive)
	Rayfield Gen2 — v7.2.3-cobalt (English UI, Cobalt Theme Default)

	Tabs:
	  1. Home               — Compact Theme-Reactive "Dev-Murder Archive" Banner (Serif + Luau *** rules), Intro/Good-Luck Text, Full-Body Avatar, Telemetry, Story, Hub Auto Load
	  2. Search             — Executable-Only Results, Key-Gated Providers Skipped Until Configured, Exact Page Count
	  3. Quick List         — Persistent Favorites + Execute All + Code Preview
	  4. dev-murder-console — Loadstring/require with print/warn capture, Isolated Logs, Backdoor Scanner
	  5. Tools & Spies      — Infinity Yield, Cobalt (ScriptBlox), Hydroxide, SimpleSpy v3
	  6. Settings & Credits — Cobalt Default Theme, Page Size, 1-Frame Skin Rebuild, API Key How-To + Inputs, Kill Switch
]]

-- ============================================================================
-- 1. BOOTSTRAP
-- ============================================================================
local loadstring = loadstring or load
if type(loadstring) ~= "function" then
	pcall(function()
		warn("[DM-Archive] loadstring/load unavailable; aborting.")
	end)
	return
end

-- ============================================================================
-- 2. SAFE SERVICE ACCESS
-- ============================================================================
local function safeGetService(name)
	local ok, svc = pcall(function()
		return game:GetService(name)
	end)
	if not ok or not svc then
		return nil
	end
	if type(cloneref) == "function" then
		local okClone, cloned = pcall(cloneref, svc)
		if okClone and cloned then
			return cloned
		end
	end
	return svc
end

local HttpService        = safeGetService("HttpService")
local Players            = safeGetService("Players")
local LogService         = safeGetService("LogService")
local ReplicatedStorage  = safeGetService("ReplicatedStorage")
local StarterGui         = safeGetService("StarterGui")
local StarterPlayer      = safeGetService("StarterPlayer")
local RunService         = safeGetService("RunService")
local MarketplaceService = safeGetService("MarketplaceService")
local CoreGui            = safeGetService("CoreGui")

-- ============================================================================
-- 3. CONFIG
-- ============================================================================
local Config = {
	HubName           = "Dev-Murder Explorer",
	HubSubtitle       = "Home • 10 Aggregators • dev-murder-console",
	CollapsedPillName = "DM-Archive",
	Version           = "v7.2.3-cobalt",
	DefaultTheme      = "cobalt",
	Themes            = { "cobalt", "frost", "ember", "amethyst", "rose", "default" },
	BannerTitleText   = "Dev-Murder Archive",

	Icons = {
		Home     = 80387863064905,
		Search   = 100604009889706,
		Quick    = 125626312718314,
		Console  = 125823673784681,
		Tools    = 129180860773723,
		Settings = 129180860773723,
		Close    = 83277910885129,
		Check    = 125626312718314,
	},

	ConfigFileName   = "DevMurderExplorer_V7",
	CacheFolder      = "DM_Archive_Cache",
	QuickExecFile    = "DM_Archive_Cache/quick_list.json",
	ProviderKeysFile = "DM_Archive_Cache/provider_keys.json",
	SecureFlagFile   = "DM_Archive_Cache/rayfield_secure.flag",
	AutoLoadFlagFile = "DM_Archive_Cache/auto_load.flag",
	AutoLoadUrlFile  = "DM_Archive_Cache/hub_autoload_source.txt",
	AutoExecScript   = "autoexec/DM_Archive_AutoLoad.lua",

	ScriptsPageSize = 15,
	MinPageSize     = 5,
	MaxPageSize     = 20,
	SearchDebounce  = 0.25,
	GuiPrefix       = "DM_",
	MaxConsoleLines = 350,

	Aggregators = {
		"All 10 Aggregators",
		"ScriptBlox",
		"RoScripts",
		"HaxHell",
		"RobloxScripts",
		"RScripts",
		"WeAreDevs",
		"ScriptRB",
		"RobloxScriptArchive",
		"ScriptPastebin",
		"RbxScripts",
	},

	Credits = {
		Name            = "Dev-Murder Explorer (DM-Archive)",
		Author          = "DMurder",
		AggregatorsList = "ScriptBlox, RoScripts (roscripts.io), HaxHell, RobloxScripts.com, RScripts, WeAreDevs, ScriptRB, RobloxScriptArchive, ScriptPastebin, RbxScripts",
		Notes           = "Powered by Rayfield Gen2, ScriptBlox.com, RoScripts.io, HaxHell.com, RobloxScripts.com, RScripts.net, WeAreDevs.net & ScriptRB.com.",
	},
}

-- Optional secure-mode flag (must precede Rayfield Gen2 load)
pcall(function()
	if type(isfile) == "function" and type(readfile) == "function" and type(getgenv) == "function" then
		if isfile(Config.SecureFlagFile) and tostring(readfile(Config.SecureFlagFile)) == "1" then
			getgenv().RAYFIELD_SECURE = true
		end
	end
end)

-- ============================================================================
-- 4. STATE
-- ============================================================================
local State = {
	unloaded           = false,
	initializing       = true,
	currentTheme       = Config.DefaultTheme,
	pageSize           = Config.ScriptsPageSize,
	skinRebuildOnStop  = true,
	autoLoadEnabled    = false,
	autoLoadSource     = "",
	teleportHooked     = false,
	isRebuildingSkin   = false,
	isUpdatingSearchUI = false,
	consolePaused      = false,
	isolateConsoleLogs = true,
	suppressLogEcho    = false,

	activeScripts       = {},
	trackedGuis         = {},
	hubGuis             = {},
	connections         = {},
	quickList           = {},
	selectedQuickIndex  = 1,
	resolvedSourceCache = {},
	placeNameCache      = {},
	skinSnapshot        = nil,
	lastExecWindowEnd   = 0,
	lastExecTitle       = nil,
	lastExecId          = nil,

	providerKeys = {
		rscriptsApiKey        = "",
		scriptrbApiKey        = "",
		archiveCustomEndpoint = "",
	},

	gameInfo = {
		placeId    = 0,
		universeId = 0,
		name       = "",
		loaded     = false,
	},

	search = {
		query              = "",
		provider           = "All 10 Aggregators",
		page               = 1,
		totalPages         = 1,
		mode               = "all",
		sortBy             = "accuracy",
		strict             = false,
		verifiedOnly       = false,
		excludePatched     = false,
		universalOnly      = false,
		currentGameOnly    = false,
		isLoading          = false,
		stale              = true,
		sourceLabel        = "Ready",
		lastResults        = {},
		requestToken       = 0,
		debounceToken      = 0,
		cacheKey           = "",
		buffer             = {},
		seenKeys           = {},
		nextApiPage        = 1,
		providerPages      = {},
		providerBatchSizes = {},
		rawFetchedCount    = 0,
		filteredCount      = 0,
		hasMoreRemote      = false,
		lastTags           = "",
	},

	console = {
		lines             = {},
		lastRequireResult = nil,
		scannedItems      = {},
		highRiskFound     = {},
		genericFound      = {},
	},

	ui = {
		rayfield       = nil,
		window         = nil,
		tabs           = { home = nil, search = nil, quick = nil, console = nil, tools = nil, settings = nil },
		tags           = {},
		elements       = {},
		banner         = nil,
		searchPool     = nil,
		slotsBound     = false,
		refreshQuickUI = nil,
	},
}

-- Forward declarations
local appendConsoleLine
local forceStopExternalScript
local performExecute
local fetchAndRenderUnifiedSearch
local scheduleSearchRefresh
local refreshQuickListTab

-- ============================================================================
-- 5. CORE HELPERS
-- ============================================================================
local function trimString(s)
	return (tostring(s or ""):match("^%s*(.-)%s*$")) or ""
end

local function truncateLabel(s, maxLen)
	local str = trimString(tostring(s or ""))
	local cap = tonumber(maxLen) or 42
	if #str <= cap then
		return str
	end
	return string.sub(str, 1, math.max(1, cap - 3)) .. "..."
end

local function isSafeHttpUrl(url)
	if type(url) ~= "string" then
		return false
	end
	return string.match(trimString(url), "^https://[%w%.%-_]+") ~= nil
end

local function normalizeUrlWithDomain(rawUrl, baseDomain)
	if type(rawUrl) ~= "string" then
		return nil
	end
	local u = trimString(rawUrl)
	if #u == 0 then
		return nil
	end
	if string.sub(u, 1, 2) == "//" then
		u = "https:" .. u
	elseif string.sub(u, 1, 1) == "/" and type(baseDomain) == "string" then
		u = baseDomain .. u
	end
	if isSafeHttpUrl(u) then
		return u
	end
	return nil
end

local function isCallableObject(obj)
	local t = type(obj)
	if t == "function" then
		return true
	end
	if t == "table" then
		local mt = getmetatable(obj)
		return mt ~= nil and type(mt.__call) == "function"
	end
	return false
end

local function safeCall(obj, methodName, ...)
	if obj == nil or type(methodName) ~= "string" then
		return false, "Invalid object or method"
	end
	local method
	local hasProp = pcall(function()
		method = obj[methodName]
	end)
	if not hasProp or not isCallableObject(method) then
		return false, "Method '" .. methodName .. "' unavailable"
	end
	local args = { ... }
	return pcall(function()
		return method(obj, table.unpack(args))
	end)
end

local function readInputSafe(inputHandle, fallback)
	local val = fallback
	if inputHandle then
		pcall(function()
			if type(inputHandle.value) == "string" then
				val = inputHandle.value
			end
		end)
	end
	return tostring(val or "")
end

local function urlEncode(str)
	local s = tostring(str or "")
	if HttpService and type(HttpService.UrlEncode) == "function" then
		local ok, enc = pcall(function()
			return HttpService:UrlEncode(s)
		end)
		if ok and type(enc) == "string" then
			return enc
		end
	end
	s = string.gsub(s, "\n", "\r\n")
	s = string.gsub(s, "([^%w%-_%.~ ])", function(c)
		return string.format("%%%02X", string.byte(c))
	end)
	return (string.gsub(s, " ", "+"))
end

local function formatCompactNumber(num)
	local n = tonumber(num)
	if n == nil then
		return "N/A"
	end
	local absN = math.abs(n)
	local sign = n < 0 and "-" or ""
	if absN >= 1e9 then
		return string.format("%s%.1fB", sign, absN / 1e9)
	elseif absN >= 1e6 then
		return string.format("%s%.1fM", sign, absN / 1e6)
	elseif absN >= 1e3 then
		return string.format("%s%.1fK", sign, absN / 1e3)
	end
	return tostring(math.floor(n))
end

local function formatClockTime()
	local ok, t = pcall(os.date, "%H:%M:%S")
	return (ok and type(t) == "string") and t or "00:00:00"
end

local function generateInternalId()
	local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	local parts = { Config.GuiPrefix }
	for _ = 1, 10 do
		local idx = math.random(1, #chars)
		table.insert(parts, string.sub(chars, idx, idx))
	end
	return table.concat(parts)
end

local function extractDropdownChoice(selectedOrValue, fallback)
	if type(selectedOrValue) == "table" then
		if selectedOrValue[1] ~= nil then
			return tostring(selectedOrValue[1])
		end
		return fallback
	elseif selectedOrValue ~= nil then
		return tostring(selectedOrValue)
	end
	return fallback
end

local function normalizeFilterModeChoice(s)
	if s == "No-Key Only" then
		return "keyless"
	elseif s == "Key Only" then
		return "key"
	end
	return "all"
end

local function filterModeToLabel(mode)
	if mode == "keyless" then
		return "No-Key Only"
	elseif mode == "key" then
		return "Key Only"
	end
	return "All Scripts"
end

local SortLabels = {
	accuracy  = "Accuracy",
	views     = "Views",
	likeCount = "Likes",
	createdAt = "Newest",
	updatedAt = "Updated",
}

local SortChoiceToField = {
	["Accuracy"] = "accuracy",
	["Views"]    = "views",
	["Likes"]    = "likeCount",
	["Newest"]   = "createdAt",
	["Updated"]  = "updatedAt",
}

local function normalizeSortField(choiceOrField, defaultField)
	local raw = tostring(choiceOrField or "")
	if SortChoiceToField[raw] then
		return SortChoiceToField[raw]
	end
	if SortLabels[raw] then
		return raw
	end
	return defaultField or "accuracy"
end

-- ============================================================================
-- 6. HTTP / JSON / FILES
-- ============================================================================
local function hasFileApi()
	return type(writefile) == "function" and type(readfile) == "function"
end

local function ensureFolderSafe(folderName)
	if type(makefolder) == "function" and type(isfolder) == "function" then
		pcall(function()
			if not isfolder(folderName) then
				makefolder(folderName)
			end
		end)
	end
end

local function writeCacheFile(path, content)
	if not hasFileApi() or type(content) ~= "string" then
		return false
	end
	ensureFolderSafe(Config.CacheFolder)
	return pcall(writefile, path, content) == true
end

local function readCacheFile(path)
	if not hasFileApi() then
		return nil
	end
	if type(isfile) == "function" then
		local ok, exists = pcall(isfile, path)
		if not ok or not exists then
			return nil
		end
	end
	local ok, data = pcall(readfile, path)
	return (ok and type(data) == "string") and data or nil
end

local function encodeJson(tbl)
	if not HttpService then
		return nil
	end
	local ok, enc = pcall(function()
		return HttpService:JSONEncode(tbl)
	end)
	return ok and enc or nil
end

local function decodeJson(str)
	if not HttpService or type(str) ~= "string" or #str == 0 then
		return nil
	end
	local ok, dec = pcall(function()
		return HttpService:JSONDecode(str)
	end)
	return ok and dec or nil
end

local function getExecutorRequestFn()
	if type(request) == "function" then return request end
	if type(http_request) == "function" then return http_request end
	if type(syn) == "table" and type(syn.request) == "function" then return syn.request end
	if type(fluxus) == "table" and type(fluxus.request) == "function" then return fluxus.request end
	return nil
end

local function isHtmlResponsePage(body)
	local lower = string.lower(string.sub(tostring(body or ""), 1, 1500))
	return string.find(lower, "<!doctype html", 1, true) ~= nil
		or string.find(lower, "<html", 1, true) ~= nil
		or string.find(lower, "just a moment", 1, true) ~= nil
		or string.find(lower, "cf-browser-verification", 1, true) ~= nil
		or string.find(lower, "access denied", 1, true) ~= nil
end

local function httpGetRaw(url, customHeaders)
	if not isSafeHttpUrl(url) then
		return false, "Invalid or non-HTTPS URL"
	end

	local lastErr = "HTTP request failed"
	local reqFn = getExecutorRequestFn()
	if reqFn then
		local okReq, resp = pcall(function()
			return reqFn({
				Url     = url,
				Method  = "GET",
				Headers = customHeaders or { ["User-Agent"] = "Mozilla/5.0" },
			})
		end)
		if okReq and type(resp) == "table" and type(resp.Body) == "string" and #resp.Body > 0 then
			local code = tonumber(resp.StatusCode) or 200
			if resp.Success ~= false and code >= 200 and code < 300 then
				return true, resp.Body
			end
			lastErr = "HTTP " .. tostring(resp.StatusCode or "err")
		end
	end

	if not customHeaders and type(game.HttpGet) == "function" then
		local ok, body = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and type(body) == "string" and #body > 0 then
			return true, body
		end
	end

	if HttpService then
		local okHttp, body = pcall(function()
			return HttpService:GetAsync(url, false, customHeaders)
		end)
		if okHttp and type(body) == "string" and #body > 0 then
			return true, body
		end
	end

	return false, lastErr
end

-- ============================================================================
-- 7. PERSISTENCE — Quick List, Provider Keys & Hub Auto Load
-- ============================================================================
local function loadProviderKeys()
	local dec = decodeJson(readCacheFile(Config.ProviderKeysFile))
	if type(dec) == "table" then
		State.providerKeys.rscriptsApiKey        = tostring(dec.rscriptsApiKey or "")
		State.providerKeys.scriptrbApiKey        = tostring(dec.scriptrbApiKey or "")
		State.providerKeys.archiveCustomEndpoint = tostring(dec.archiveCustomEndpoint or "")
	end
end

local function saveProviderKeys()
	writeCacheFile(Config.ProviderKeysFile, encodeJson(State.providerKeys) or "{}")
end

local function saveQuickList()
	writeCacheFile(Config.QuickExecFile, encodeJson(State.quickList) or "[]")
end

local function loadQuickList()
	local dec = decodeJson(readCacheFile(Config.QuickExecFile))
	State.quickList = type(dec) == "table" and dec or {}
	State.selectedQuickIndex = math.clamp(State.selectedQuickIndex, 1, math.max(1, #State.quickList))
end

local function loadAutoLoadConfig()
	State.autoLoadEnabled = (trimString(readCacheFile(Config.AutoLoadFlagFile)) == "1")
	State.autoLoadSource  = trimString(readCacheFile(Config.AutoLoadUrlFile) or "")
	if #State.autoLoadSource == 0 and type(getgenv) == "function" then
		pcall(function()
			local env = getgenv()
			if type(env) == "table" and type(env.DM_ARCHIVE_LOADER_URL) == "string" then
				State.autoLoadSource = trimString(env.DM_ARCHIVE_LOADER_URL)
			end
		end)
	end
end

local function getQueueOnTeleportFn()
	if type(queue_on_teleport) == "function" then return queue_on_teleport end
	if type(syn) == "table" and type(syn.queue_on_teleport) == "function" then return syn.queue_on_teleport end
	if type(fluxus) == "table" and type(fluxus.queue_on_teleport) == "function" then return fluxus.queue_on_teleport end
	return nil
end

local function buildAutoLoaderPayload(rawSrc)
	local s = trimString(tostring(rawSrc or ""))
	if #s == 0 then
		return nil
	end
	if isSafeHttpUrl(s) then
		return string.format('loadstring(game:HttpGet(%q))()', s)
	end
	return s
end

local function syncHubAutoLoadState(enabled, sourceStr)
	State.autoLoadEnabled = (enabled == true)
	if sourceStr ~= nil then
		State.autoLoadSource = trimString(tostring(sourceStr))
		writeCacheFile(Config.AutoLoadUrlFile, State.autoLoadSource)
	end
	writeCacheFile(Config.AutoLoadFlagFile, State.autoLoadEnabled and "1" or "0")

	local payload = buildAutoLoaderPayload(State.autoLoadSource)
	local wroteAutoExec = false
	local armedTeleport = false

	if State.autoLoadEnabled then
		if payload and type(writefile) == "function" then
			local okWrite = pcall(function()
				ensureFolderSafe("autoexec")
				writefile(Config.AutoExecScript, "-- Dev-Murder Archive Auto-Load\ntask.wait(2)\n" .. payload)
			end)
			wroteAutoExec = (okWrite == true)
		end
		local qot = getQueueOnTeleportFn()
		if payload and qot and not State.teleportHooked and Players and Players.LocalPlayer then
			State.teleportHooked = true
			local okConn = pcall(function()
				local tpConn = Players.LocalPlayer.OnTeleport:Connect(function()
					if State.autoLoadEnabled and not State.unloaded then
						local activePayload = buildAutoLoaderPayload(State.autoLoadSource)
						if activePayload then
							pcall(qot, activePayload)
						end
					end
				end)
				table.insert(State.connections, tpConn)
			end)
			armedTeleport = (okConn == true)
		elseif payload and qot and State.teleportHooked then
			armedTeleport = true
		end
	else
		if type(delfile) == "function" and type(isfile) == "function" then
			pcall(function()
				if isfile(Config.AutoExecScript) then
					delfile(Config.AutoExecScript)
				end
			end)
		end
	end

	return wroteAutoExec, armedTeleport
end

-- ============================================================================
-- 8. GAME INFO & PLACE NAME RESOLUTION
-- ============================================================================
local function resolvePlaceName(placeIdNum)
	local pid = tonumber(placeIdNum)
	if not pid or pid <= 0 then
		return nil
	end
	if State.placeNameCache[pid] ~= nil then
		return State.placeNameCache[pid] ~= "" and State.placeNameCache[pid] or nil
	end
	local resolved = ""
	if MarketplaceService then
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(pid)
		end)
		if ok and type(info) == "table" and type(info.Name) == "string" then
			resolved = trimString(info.Name)
		end
	end
	State.placeNameCache[pid] = resolved
	return (#resolved > 0) and resolved or nil
end

local function ensureGameInfoAsync(onReady)
	if State.gameInfo.loaded then
		if onReady then
			onReady()
		end
		return
	end
	State.gameInfo.placeId    = game.PlaceId or 0
	State.gameInfo.universeId = game.GameId or 0

	task.spawn(function()
		local name = resolvePlaceName(game.PlaceId)
		if not State.unloaded and name then
			State.gameInfo.name = name
		end
		State.gameInfo.loaded = true
		if onReady then
			onReady()
		end
	end)
end

-- ============================================================================
-- 9. CHARACTER SKIN SNAPSHOT & WORKING 1-FRAME ERASE / RECOMPOSE
-- ============================================================================
local function captureCharacterSkinSnapshot(char)
	if typeof(char) ~= "Instance" then
		return nil
	end
	local snap = {
		ownerChar        = char,
		appearanceItems  = {},
		basePartStates   = {},
		decalStates      = {},
		humanoidDefaults = {},
	}

	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		snap.humanoidDefaults = {
			WalkSpeed  = hum.WalkSpeed,
			JumpPower  = hum.JumpPower,
			JumpHeight = hum.JumpHeight,
			HipHeight  = hum.HipHeight,
			AutoRotate = hum.AutoRotate,
		}
	end

	for _, child in ipairs(char:GetChildren()) do
		if child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic")
			or child:IsA("BodyColors") or child:IsA("CharacterMesh") then
			table.insert(snap.appearanceItems, child)
		elseif child:IsA("Accessory") then
			for _, sub in ipairs(child:GetDescendants()) do
				if sub:IsA("BasePart") then
					snap.basePartStates[sub] = {
						Transparency = sub.Transparency,
						Color        = sub.Color,
						Material     = sub.Material,
					}
				elseif sub:IsA("Decal") or sub:IsA("Texture") then
					snap.decalStates[sub] = {
						Transparency = sub.Transparency,
						Texture      = sub.Texture,
					}
				end
			end
		elseif child:IsA("BasePart") then
			snap.basePartStates[child] = {
				Transparency = child.Transparency,
				Color        = child.Color,
				Material     = child.Material,
			}
			for _, sub in ipairs(child:GetChildren()) do
				if sub:IsA("Decal") or sub:IsA("Texture") then
					snap.decalStates[sub] = {
						Transparency = sub.Transparency,
						Texture      = sub.Texture,
					}
				end
			end
		end
	end

	return snap
end

local function refreshCharacterSkinOneFrame()
	if State.isRebuildingSkin or State.unloaded then
		return false
	end
	if not Players or not Players.LocalPlayer then
		return false
	end
	local char = Players.LocalPlayer.Character
	if not char or not char.Parent then
		return false
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return false
	end

	State.isRebuildingSkin = true

	local snap = (State.skinSnapshot and State.skinSnapshot.ownerChar == char)
		and State.skinSnapshot
		or captureCharacterSkinSnapshot(char)

	if not snap then
		State.isRebuildingSkin = false
		return false
	end

	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			pcall(function()
				track:Stop(0)
			end)
		end
	end

	for part in pairs(snap.basePartStates) do
		if typeof(part) == "Instance" and part.Parent then
			pcall(function()
				part.Transparency = 1
			end)
		end
	end
	for dec in pairs(snap.decalStates) do
		if typeof(dec) == "Instance" and dec.Parent then
			pcall(function()
				dec.Transparency = 1
			end)
		end
	end
	for _, appInst in ipairs(snap.appearanceItems) do
		if typeof(appInst) == "Instance" and appInst.Parent == char then
			pcall(function()
				appInst.Parent = nil
			end)
		end
	end

	if RunService and RunService.RenderStepped then
		pcall(function()
			RunService.RenderStepped:Wait()
		end)
	else
		task.wait()
	end

	if not char.Parent then
		State.isRebuildingSkin = false
		return false
	end

	for _, appInst in ipairs(snap.appearanceItems) do
		if typeof(appInst) == "Instance" then
			pcall(function()
				appInst.Parent = char
			end)
		end
	end
	for part, saved in pairs(snap.basePartStates) do
		if typeof(part) == "Instance" and part.Parent then
			pcall(function()
				part.Transparency = saved.Transparency
				part.Color        = saved.Color
				part.Material     = saved.Material
			end)
		end
	end
	for dec, saved in pairs(snap.decalStates) do
		if typeof(dec) == "Instance" and dec.Parent then
			pcall(function()
				dec.Transparency = saved.Transparency
				dec.Texture      = saved.Texture
			end)
		end
	end

	if snap.humanoidDefaults then
		pcall(function()
			hum.PlatformStand = false
			hum.AutoRotate    = snap.humanoidDefaults.AutoRotate ~= false
			hum.WalkSpeed     = snap.humanoidDefaults.WalkSpeed or 16
			hum.JumpPower     = snap.humanoidDefaults.JumpPower or 50
			hum.HipHeight     = snap.humanoidDefaults.HipHeight or hum.HipHeight
		end)
	end

	State.isRebuildingSkin = false
	if appendConsoleLine then
		appendConsoleLine("[SKIN] 1-frame skin erase & recompose complete.")
	end
	return true
end

-- ============================================================================
-- 10. UI PARENT & SAFE GUI TRACKING
-- ============================================================================
local function getUiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end
	if typeof(CoreGui) == "Instance" then
		return CoreGui
	end
	if Players and Players.LocalPlayer then
		local lp = Players.LocalPlayer
		local pg = lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 3)
		if pg then
			return pg
		end
	end
	return nil
end

local function getAllGuiContainers()
	local containers, seen = {}, {}
	local function add(obj)
		if typeof(obj) == "Instance" and not seen[obj] then
			seen[obj] = true
			table.insert(containers, obj)
		end
	end
	add(getUiParent())
	add(CoreGui)
	if Players and Players.LocalPlayer then
		add(Players.LocalPlayer:FindFirstChildOfClass("PlayerGui"))
	end
	return containers
end

local function snapshotExternalGuis()
	local snap = {}
	for _, c in ipairs(getAllGuiContainers()) do
		pcall(function()
			for _, child in ipairs(c:GetChildren()) do
				if child:IsA("ScreenGui") and not State.hubGuis[child] then
					snap[child] = true
				end
			end
		end)
	end
	return snap
end

local function registerConnection(conn)
	if typeof(conn) == "RBXScriptConnection" then
		table.insert(State.connections, conn)
	end
	return conn
end

local function registerHubGui(guiInstance, labelHint)
	if typeof(guiInstance) == "Instance" and guiInstance:IsA("ScreenGui") then
		State.trackedGuis[guiInstance] = nil
		if State.hubGuis[guiInstance] then
			return State.hubGuis[guiInstance].internalId
		end
		local internalId = generateInternalId()
		pcall(function()
			guiInstance.Name = internalId
		end)
		State.hubGuis[guiInstance] = { internalId = internalId, labelHint = labelHint or "HubGui" }
		return internalId
	end
	return nil
end

local function trackExternalGui(guiInstance, sourceTag, scriptId)
	if State.unloaded then
		return
	end
	if typeof(guiInstance) == "Instance" and guiInstance:IsA("ScreenGui") then
		if State.hubGuis[guiInstance] then
			return
		end
		State.trackedGuis[guiInstance] = {
			source    = sourceTag or "ExternalScript",
			scriptId  = scriptId,
			trackedAt = os.clock(),
		}
	end
end

-- ============================================================================
-- 11. MODULAR CLEANUP & SANDBOXED EXECUTION
-- ============================================================================
local function cleanupExternalCharacterMovers()
	local removed = 0
	if not Players or not Players.LocalPlayer then
		return 0
	end
	local char = Players.LocalPlayer.Character
	if not char then
		return 0
	end
	local checkTargets = { char }
	for _, partName in ipairs({ "HumanoidRootPart", "Torso", "UpperTorso", "LowerTorso" }) do
		local p = char:FindFirstChild(partName)
		if p then
			table.insert(checkTargets, p)
		end
	end
	for _, container in ipairs(checkTargets) do
		for _, child in ipairs(container:GetChildren()) do
			if child:IsA("BodyAngularVelocity") or child:IsA("BodyVelocity")
				or child:IsA("AngularVelocity") or child:IsA("LinearVelocity")
				or child:IsA("BodyThrust") or child:IsA("BodyGyro") or child:IsA("BodyPosition")
				or string.find(string.lower(child.Name), "dm_ext_", 1, true) then
				pcall(function()
					child:Destroy()
					removed += 1
				end)
			end
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and hum.PlatformStand then
		pcall(function()
			hum.PlatformStand = false
		end)
	end
	return removed
end

local function destroyTrackedGuisForScript(scriptId, scriptTitle)
	local closed = 0
	local sid = tostring(scriptId or "")
	local titleLower = string.lower(trimString(tostring(scriptTitle or "")))

	for gui, info in pairs(State.trackedGuis) do
		local matchId = info and tostring(info.scriptId or "") == sid
		local matchSource = info and #titleLower > 0
			and string.find(string.lower(tostring(info.source or "")), titleLower, 1, true) ~= nil
		if matchId or matchSource then
			pcall(function()
				if typeof(gui) == "Instance" then
					gui.Enabled = false
					gui:Destroy()
					closed += 1
				end
			end)
			State.trackedGuis[gui] = nil
		end
	end
	return closed
end

local function closeAllTrackedExternalGuis()
	local closed = 0
	for gui in pairs(State.trackedGuis) do
		pcall(function()
			if typeof(gui) == "Instance" then
				gui.Enabled = false
				gui:Destroy()
				closed += 1
			end
		end)
		State.trackedGuis[gui] = nil
	end
	return closed
end

local function detectExecutorInfo()
	local name, ver = "Unknown Executor", ""
	pcall(function()
		if type(identifyexecutor) == "function" then
			local n, v = identifyexecutor()
			if type(n) == "string" and #trimString(n) > 0 then
				name = trimString(n)
			end
			if v ~= nil and #trimString(tostring(v)) > 0 then
				ver = " " .. trimString(tostring(v))
			end
			return
		end
		if type(getexecutorname) == "function" then
			local g = getexecutorname()
			if type(g) == "string" and #trimString(g) > 0 then
				name = trimString(g)
			end
		end
	end)
	return name, trimString(name .. ver)
end

local function syncScriptToggleHandles(scriptId, runningState)
	local sid = tostring(scriptId or "")
	local isRunning = (runningState == true)
	local pool = State.ui.searchPool
	if pool and type(pool.slots) == "table" then
		State.isUpdatingSearchUI = true
		for _, slot in ipairs(pool.slots) do
			if slot and slot.entry and tostring(slot.entry.id or slot.entry.title) == sid and slot.toggle then
				safeCall(slot.toggle, "Set", isRunning, true)
			end
		end
		State.isUpdatingSearchUI = false
	end
end

local function updateStatusIndicator()
	if State.unloaded or not State.ui.window or State.ui.window.unloaded then
		return
	end
	local activeCount = 0
	for _ in pairs(State.activeScripts) do
		activeCount += 1
	end
	local shortExec = detectExecutorInfo()
	local modeTag = State.search.stale and "Cache" or "Live"
	safeCall(State.ui.window, "SetProfile",
		string.format("%s • %s • %s", string.sub(shortExec, 1, 14), tostring(State.currentTheme), modeTag))
	if State.ui.tags.activeCount then
		safeCall(State.ui.tags.activeCount, "Set", { text = "Active: " .. tostring(activeCount) })
	end
	if State.ui.tags.pageTag then
		safeCall(State.ui.tags.pageTag, "Set",
			{ text = string.format("Pg %d/%d", State.search.page, State.search.totalPages) })
	end
end

local function cleanupExecutionRecord(record)
	if not record then
		return 0
	end
	local clearedVars = 0
	record.stopped = true

	if type(record.cleanup) == "function" then
		pcall(record.cleanup)
	end
	if type(record.globalSnapshots) == "table" then
		for tblRef, keyMap in pairs(record.globalSnapshots) do
			for keyName, prevVal in pairs(keyMap) do
				pcall(function()
					tblRef[keyName] = (prevVal == "__NIL__") and nil or prevVal
					clearedVars += 1
				end)
			end
		end
	end
	if type(record.localSandbox) == "table" then
		table.clear(record.localSandbox)
	end
	if type(record.connections) == "table" then
		for _, c in ipairs(record.connections) do
			pcall(function()
				if typeof(c) == "RBXScriptConnection" and c.Connected then
					c:Disconnect()
				end
			end)
		end
	end
	if type(record.threads) == "table" then
		for _, th in ipairs(record.threads) do
			pcall(function()
				if type(th) == "thread" and coroutine.status(th) ~= "dead" then
					task.cancel(th)
				end
			end)
		end
	end
	if type(record.instances) == "table" then
		for _, inst in ipairs(record.instances) do
			pcall(function()
				if typeof(inst) == "Instance" then
					if inst:IsA("ScreenGui") then
						inst.Enabled = false
					end
					inst:Destroy()
				end
			end)
		end
	end
	if type(record.drawings) == "table" then
		for _, drw in ipairs(record.drawings) do
			pcall(function()
				if drw and type(drw.Remove) == "function" then
					drw:Remove()
				elseif drw and type(drw.Destroy) == "function" then
					drw:Destroy()
				end
			end)
		end
	end
	return clearedVars
end

forceStopExternalScript = function(scriptId, skipSkinRebuild)
	local sid = tostring(scriptId or "")
	local record = State.activeScripts[sid]
	State.activeScripts[sid] = nil

	local clearedVars = cleanupExecutionRecord(record)
	local title = (record and record.entry and record.entry.title) or sid
	local closed = destroyTrackedGuisForScript(sid, title)
	local moversRemoved = cleanupExternalCharacterMovers()
	syncScriptToggleHandles(sid, false)

	if not skipSkinRebuild and State.skinRebuildOnStop == true then
		task.spawn(refreshCharacterSkinOneFrame)
	end

	if appendConsoleLine then
		appendConsoleLine(string.format(
			"[FORCED-STOP] '%s' cleaned (%d vars, %d GUIs, %d movers%s).",
			title, clearedVars, closed, moversRemoved,
			(not skipSkinRebuild and State.skinRebuildOnStop) and ", 1-frame skin rebuild" or ""
		))
	end
	updateStatusIndicator()
	return true
end

local function trackGlobalWrite(record, targetTbl, key, val)
	if type(targetTbl) ~= "table" then
		return
	end
	record.globalSnapshots[targetTbl] = record.globalSnapshots[targetTbl] or {}
	if record.globalSnapshots[targetTbl][key] == nil then
		local prev = rawget(targetTbl, key)
		record.globalSnapshots[targetTbl][key] = (prev == nil) and "__NIL__" or prev
	end
	rawset(targetTbl, key, val)
end

local function makeTrackedTableProxy(realTbl, record)
	if type(realTbl) ~= "table" then
		return realTbl
	end
	local proxy = {}
	setmetatable(proxy, {
		__index = realTbl,
		__newindex = function(_, k, v)
			trackGlobalWrite(record, realTbl, k, v)
		end,
		__pairs = function()
			return pairs(realTbl)
		end,
	})
	return proxy
end

local function buildSandboxedEnv(execRecord)
	local trackedG = makeTrackedTableProxy(_G, execRecord)
	local trackedShared = (type(shared) == "table") and makeTrackedTableProxy(shared, execRecord) or nil
	local realGenv = (type(getgenv) == "function") and getgenv() or nil
	local trackedGenv = realGenv and makeTrackedTableProxy(realGenv, execRecord) or nil

	local execEnv = {}
	setmetatable(execEnv, {
		__index = function(_, k)
			if execRecord.localSandbox[k] ~= nil then
				return execRecord.localSandbox[k]
			end
			if k == "script" then
				return nil
			elseif k == "_G" then
				return trackedG
			elseif k == "shared" then
				return trackedShared
			elseif k == "getgenv" and trackedGenv then
				return function()
					return trackedGenv
				end
			elseif k == "Instance" then
				return {
					new = function(cls, parent)
						local inst = Instance.new(cls, parent)
						table.insert(execRecord.instances, inst)
						return inst
					end,
					fromExisting = Instance.fromExisting,
				}
			elseif k == "Drawing" and type(Drawing) == "table" and type(Drawing.new) == "function" then
				return {
					Fonts = Drawing.Fonts,
					new = function(drawType)
						local d = Drawing.new(drawType)
						table.insert(execRecord.drawings, d)
						return d
					end,
				}
			elseif k == "task" and task then
				return {
					wait = function(dt)
						if execRecord.stopped then
							coroutine.yield()
						end
						return task.wait(dt)
					end,
					delay = function(dt, cb)
						return task.delay(dt, function(...)
							if not execRecord.stopped and type(cb) == "function" then
								cb(...)
							end
						end)
					end,
					defer = function(cb)
						return task.defer(function(...)
							if not execRecord.stopped and type(cb) == "function" then
								cb(...)
							end
						end)
					end,
					spawn = function(fnOrThread, ...)
						local th = task.spawn(fnOrThread, ...)
						if type(th) == "thread" then
							table.insert(execRecord.threads, th)
						end
						return th
					end,
					cancel = task.cancel,
				}
			elseif k == "wait" then
				return function(dt)
					if execRecord.stopped then
						coroutine.yield()
					end
					return task.wait(dt)
				end
			elseif k == "spawn" then
				return function(cb)
					local th = task.spawn(cb)
					if type(th) == "thread" then
						table.insert(execRecord.threads, th)
					end
					return th
				end
			end
			local okG, v = pcall(function()
				if type(getfenv) == "function" then
					local fenv = getfenv(0)
					if fenv and fenv[k] ~= nil then
						return fenv[k]
					end
				end
				if realGenv and realGenv[k] ~= nil then
					return realGenv[k]
				end
				return _G[k]
			end)
			return okG and v or nil
		end,
		__newindex = function(_, k, v)
			execRecord.localSandbox[k] = v
		end,
	})
	return execEnv
end

local function resolveExecutableCode(entry)
	local id = tostring(entry.id or entry.title)
	if State.resolvedSourceCache[id] and #trimString(State.resolvedSourceCache[id]) > 0 then
		return State.resolvedSourceCache[id]
	end
	if entry.provider == "ScriptRB" and entry.scriptrbId and #trimString(State.providerKeys.scriptrbApiKey) > 0 then
		local postUrl = string.format(
			"https://api.scriptrb.com/v1/post?id=%s&mode=script&raw=true",
			urlEncode(tostring(entry.scriptrbId))
		)
		local okRb, bodyRb = httpGetRaw(postUrl, {
			["Authorization"] = "Bearer " .. trimString(State.providerKeys.scriptrbApiKey),
			["User-Agent"]    = "Mozilla/5.0",
		})
		if okRb and #trimString(bodyRb) > 0 and not isHtmlResponsePage(bodyRb) then
			State.resolvedSourceCache[id] = bodyRb
			return bodyRb
		end
	end
	if type(entry.urls) == "table" then
		for _, candidate in ipairs(entry.urls) do
			local ok, body = httpGetRaw(candidate)
			if ok and #trimString(body) > 0 and not isHtmlResponsePage(body) then
				State.resolvedSourceCache[id] = body
				return body
			end
		end
	end
	return tostring(entry.loadstring or "")
end

performExecute = function(entry, options)
	if State.unloaded or not entry then
		return false
	end
	options = options or {}
	local id = tostring(entry.id or entry.title)

	if State.activeScripts[id] then
		forceStopExternalScript(id, true)
	end

	if Players and Players.LocalPlayer and Players.LocalPlayer.Character and not State.skinSnapshot then
		State.skinSnapshot = captureCharacterSkinSnapshot(Players.LocalPlayer.Character)
	end

	local codeStr = resolveExecutableCode(entry)
	if #trimString(codeStr) == 0 then
		if State.ui.window then
			safeCall(State.ui.window, "Notify",
				{ title = "No Code Available", content = "This script has no executable Lua code.", duration = 4 })
		end
		return false
	end

	local beforeGuis = snapshotExternalGuis()
	local fn, compileErr = loadstring(codeStr)
	if type(fn) ~= "function" then
		if State.ui.window then
			safeCall(State.ui.window, "Notify",
				{ title = "Compile Error", content = tostring(compileErr or "Compile failure"), duration = 4 })
		end
		if appendConsoleLine then
			appendConsoleLine("[COMPILE ERR] " .. entry.title .. ": " .. tostring(compileErr))
		end
		return false
	end

	local execRecord = {
		entry           = entry,
		startedAt       = os.clock(),
		stopped         = false,
		connections     = {},
		threads         = {},
		instances       = {},
		drawings        = {},
		globalSnapshots = {},
		localSandbox    = {},
	}

	State.lastExecWindowEnd = os.clock() + 3.0
	State.lastExecTitle     = entry.title
	State.lastExecId        = id

	pcall(function()
		if type(setfenv) == "function" then
			setfenv(fn, buildSandboxedEnv(execRecord))
		end
	end)

	local runOk, runThread = pcall(function()
		return task.spawn(function()
			local okRun, errRun = pcall(fn)
			if not okRun and not execRecord.stopped and appendConsoleLine then
				appendConsoleLine("[EXEC ERR] " .. entry.title .. ": " .. tostring(errRun))
			end
		end)
	end)
	if not runOk then
		if State.ui.window then
			safeCall(State.ui.window, "Notify",
				{ title = "Runtime Error", content = tostring(runThread or "Runtime failure"), duration = 4 })
		end
		return false
	end
	if type(runThread) == "thread" then
		table.insert(execRecord.threads, runThread)
	end

	local function sweepNewGuis()
		if State.unloaded or execRecord.stopped then
			return
		end
		for _, c in ipairs(getAllGuiContainers()) do
			pcall(function()
				for _, child in ipairs(c:GetChildren()) do
					if child:IsA("ScreenGui") and not State.hubGuis[child]
						and not beforeGuis[child] and not State.trackedGuis[child] then
						trackExternalGui(child, entry.title, id)
						table.insert(execRecord.instances, child)
					end
				end
			end)
		end
	end
	task.delay(0.3, sweepNewGuis)
	task.delay(1.2, sweepNewGuis)

	if options.trackLifecycle ~= false then
		State.activeScripts[id] = execRecord
		syncScriptToggleHandles(id, true)
		updateStatusIndicator()
	end

	if appendConsoleLine then
		appendConsoleLine("[EXEC] Started '" .. entry.title .. "'")
	end
	return true
end

-- ============================================================================
-- 12. FILTERING — Query Parser (Supports Game Name, PlaceId & Operators)
-- ============================================================================
local function tokenizeQuery(s)
	local tokens = {}
	local i = 1
	local n = #s
	while i <= n do
		while i <= n and s:sub(i, i):match("%s") do
			i = i + 1
		end
		if i > n then
			break
		end
		local token = ""
		while i <= n do
			local c = s:sub(i, i)
			if c:match("%s") then
				break
			end
			if c == '"' or c == "'" then
				local q = c
				i = i + 1
				while i <= n and s:sub(i, i) ~= q do
					token = token .. s:sub(i, i)
					i = i + 1
				end
				i = i + 1
			else
				token = token .. c
				i = i + 1
			end
		end
		if #token > 0 then
			table.insert(tokens, token)
		end
	end
	return tokens
end

local function parseAdvancedQuery(rawQuery)
	local raw = trimString(tostring(rawQuery or ""))
	local parsed = {
		raw            = raw,
		terms          = {},
		gameFilter     = nil,
		keyFilter      = nil,
		verifiedFilter = nil,
		targetPlaceId  = nil,
		resolvedGame   = nil,
	}
	if #raw == 0 then
		return parsed
	end

	if string.match(raw, "^%d+$") and #raw >= 5 then
		local pid = tonumber(raw)
		if pid and pid > 0 then
			parsed.targetPlaceId = pid
			parsed.resolvedGame = resolvePlaceName(pid)
			return parsed
		end
	end

	for _, token in ipairs(tokenizeQuery(raw)) do
		local k, v = string.match(token, "^([%w_]+):(.+)$")
		if k and v and #v > 0 then
			local kl = string.lower(k)
			if kl == "game" then
				parsed.gameFilter = string.lower(v)
			elseif kl == "id" or kl == "placeid" then
				local pid = tonumber(v)
				if pid and pid > 0 then
					parsed.targetPlaceId = pid
					parsed.resolvedGame = resolvePlaceName(pid)
				end
			elseif kl == "key" then
				local vl = string.lower(v)
				if vl == "no" or vl == "false" or vl == "0" or vl == "free" then
					parsed.keyFilter = false
				elseif vl == "yes" or vl == "true" or vl == "1" then
					parsed.keyFilter = true
				end
			elseif kl == "ver" or kl == "verified" then
				local vl = string.lower(v)
				if vl == "yes" or vl == "true" or vl == "1" then
					parsed.verifiedFilter = true
				end
			else
				table.insert(parsed.terms, string.lower(token))
			end
		else
			table.insert(parsed.terms, string.lower(token))
		end
	end
	return parsed
end

local function buildEffectiveApiQuery(parsedQuery)
	if parsedQuery.resolvedGame and #parsedQuery.terms == 0 then
		return parsedQuery.resolvedGame
	end
	local parts = {}
	if parsedQuery.gameFilter then
		table.insert(parts, parsedQuery.gameFilter)
	end
	for _, t in ipairs(parsedQuery.terms) do
		table.insert(parts, t)
	end
	return table.concat(parts, " ")
end

local function matchesCurrentGame(item, gameInfo)
	if not gameInfo.placeId or gameInfo.placeId == 0 then
		return true
	end
	if item.isUniversal then
		return true
	end
	if item.placeId and (item.placeId == gameInfo.placeId or item.placeId == gameInfo.universeId) then
		return true
	end
	if item.universeId and gameInfo.universeId ~= 0 and item.universeId == gameInfo.universeId then
		return true
	end
	if gameInfo.name and #gameInfo.name > 0 and item.game then
		local a = string.lower(trimString(item.game))
		local b = string.lower(trimString(gameInfo.name))
		if #a > 0 and #b > 0 then
			if a == b or string.find(a, b, 1, true) or string.find(b, a, 1, true) then
				return true
			end
		end
	end
	return false
end

local function containsWholePhrase(haystack, needle)
	local escaped = string.gsub(needle, "([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
	return string.find(haystack, "%f[%w]" .. escaped .. "%f[^%w]") ~= nil
end

local function matchesUnifiedFilters(item, ss, parsedQuery, serverMatched)
	if not item then
		return false
	end

	if ss.mode == "keyless" and item.keyRequired == true then
		return false
	end
	if ss.mode == "key" and item.keyRequired ~= true then
		return false
	end
	if ss.verifiedOnly and item.verified ~= true then
		return false
	end
	if ss.excludePatched and item.isPatched == true then
		return false
	end
	if ss.universalOnly and item.isUniversal ~= true then
		return false
	end
	if ss.currentGameOnly and not matchesCurrentGame(item, State.gameInfo) then
		return false
	end

	local parsed = parsedQuery or parseAdvancedQuery(ss.query)
	if parsed.keyFilter ~= nil and item.keyRequired ~= parsed.keyFilter then
		return false
	end
	if parsed.verifiedFilter == true and item.verified ~= true then
		return false
	end
	if parsed.gameFilter and not string.find(string.lower(item.game or ""), parsed.gameFilter, 1, true) then
		return false
	end

	if parsed.targetPlaceId then
		local pidMatch = (item.placeId == parsed.targetPlaceId or item.universeId == parsed.targetPlaceId)
		local nameMatch = false
		if parsed.resolvedGame and item.game then
			local a = string.lower(item.game)
			local b = string.lower(parsed.resolvedGame)
			nameMatch = (a == b or string.find(a, b, 1, true) ~= nil or string.find(b, a, 1, true) ~= nil)
		end
		if not serverMatched and not pidMatch and not nameMatch then
			return false
		end
	end

	if #parsed.terms > 0 then
		local hayTitle = string.lower(item.title or "")
		local hayGame  = string.lower(item.game or "")
		local hayAll   = hayTitle .. " " .. hayGame .. " " .. string.lower(item.provider or "")
		if ss.strict then
			local phrase = table.concat(parsed.terms, " ")
			if not containsWholePhrase(hayTitle, phrase) and not containsWholePhrase(hayGame, phrase) then
				return false
			end
		elseif not serverMatched then
			for _, term in ipairs(parsed.terms) do
				if not string.find(hayAll, term, 1, true) then
					return false
				end
			end
		end
	end
	return true
end

-- ============================================================================
-- 13. NORMALIZER (Strict Executable Loadstring Enforcement)
-- ============================================================================
local function formatScriptCardStats(entry)
	local keyBadge = entry.keyRequired and "[Key]" or "[No-Key]"
	local verBadge = entry.verified and "[Verified]" or "[Unverified]"
	local scopeBadge = entry.isUniversal and "[Universal]" or ""
	local likesLabel = (entry.hasSourceLikes == false or entry.likes == nil)
		and "N/A"
		or formatCompactNumber(entry.likes)
	return string.format(
		"Source: [%s] | Game: %s | %s %s %s [%s]\nType: %s • Views: %s • Likes: %s",
		tostring(entry.provider or "Source"),
		truncateLabel(entry.game or "Universal", 24),
		keyBadge, verBadge, scopeBadge, tostring(entry.status or "Working"),
		tostring(entry.scriptType or "free"),
		formatCompactNumber(entry.views or 0),
		likesLabel
	)
end

local ProviderBaseDomains = {
	ScriptBlox    = "https://scriptblox.com",
	RoScripts     = "https://script.roscripts.io",
	HaxHell       = "https://haxhell.com",
	RobloxScripts = "https://robloxscripts.com",
	RScripts      = "https://rscripts.net",
	WeAreDevs     = "https://wearedevs.net",
	ScriptRB      = "https://scriptrb.com",
}

local function normalizeProviderScript(providerName, raw)
	if type(raw) ~= "table" then
		return nil
	end
	local title = trimString(tostring(raw.title or raw.name or "Untitled Script"))
	if #title == 0 then
		return nil
	end

	local gameName = "Universal"
	if type(raw.game) == "table" then
		gameName = trimString(tostring(raw.game.name or raw.game.title or "Universal"))
	elseif type(raw.game) == "string" and #trimString(raw.game) > 0 then
		gameName = trimString(raw.game)
	elseif type(raw.gameName) == "string" and #trimString(raw.gameName) > 0 then
		gameName = trimString(raw.gameName)
	end

	local lowerGame = string.lower(gameName)
	local isUniversal = (raw.isUniversal == true) or (raw.universal == true)
		or (type(raw.type) == "string" and string.lower(raw.type) == "universal")
		or string.find(lowerGame, "universal", 1, true) ~= nil

	local flags = type(raw.flags) == "table" and raw.flags or {}
	local keyRequired = (raw.keyRequired == true) or (raw.isKeySystem == true)
		or (raw.hasKeySystem == true) or (raw.key == true) or (raw.key == 1)
		or (flags.keySystem == true)
	if raw.access == "free" or raw.noKeySystem == true then
		keyRequired = false
	elseif raw.access == "key" then
		keyRequired = true
	end

	local statusStr = tostring(raw.status or "")
	local isPatched = (raw.isPatched == true) or (raw.patched == 1) or (raw.patched == true)
		or (flags.patched == true) or (string.lower(statusStr) == "patched")

	local stats = type(raw.stats) == "table" and raw.stats or {}
	local numLikes = tonumber(raw.likeCount or raw.likes or raw.upvotes
		or raw.thumbsUp or raw.like_count or stats.likes)

	local baseDomain = ProviderBaseDomains[providerName]
	local codeStr = ""
	local rawLink = nil
	if type(raw.script) == "string" and #trimString(raw.script) > 0 then
		codeStr = raw.script
	elseif type(raw.content) == "string" and #trimString(raw.content) > 0 then
		codeStr = raw.content
	elseif type(raw.loadstring) == "string" and #trimString(raw.loadstring) > 0 then
		local lsStr = trimString(raw.loadstring)
		local normalizedLsUrl = normalizeUrlWithDomain(lsStr, baseDomain)
		if normalizedLsUrl then
			rawLink = normalizedLsUrl
			codeStr = string.format('loadstring(game:HttpGet(%q))()', normalizedLsUrl)
		else
			codeStr = lsStr
		end
	else
		local linkCandidates = {
			raw.rawScriptUrl,
			raw.rawScript,
			raw.raw,
			type(raw.links) == "table" and raw.links.raw or nil,
		}
		for _, cand in ipairs(linkCandidates) do
			local normalizedCand = normalizeUrlWithDomain(cand, baseDomain)
			if normalizedCand then
				rawLink = normalizedCand
				codeStr = string.format('loadstring(game:HttpGet(%q))()', normalizedCand)
				break
			end
		end
		if #codeStr == 0 and providerName == "HaxHell" and type(raw.slug) == "string" and #raw.slug > 0 then
			rawLink = "https://haxhell.com/api/raw/" .. raw.slug
			codeStr = string.format('loadstring(game:HttpGet(%q))()', rawLink)
		end
	end

	local isScriptRB = (providerName == "ScriptRB" and raw.id ~= nil)
	if #trimString(codeStr) == 0 and not isScriptRB then
		return nil
	end

	local verifiedFlag = (raw.verified == true) or (raw.isVerified == true)
		or (flags.verified == true) or (providerName == "WeAreDevs")
	if type(raw.creator) == "table" and raw.creator.isVerified == true then
		verifiedFlag = true
	elseif type(raw.author) == "table" and (raw.author.isScripterVerified == true or raw.author.verified == true) then
		verifiedFlag = true
	end

	local placeId, universeId = nil, nil
	if type(raw.game) == "table" then
		placeId    = tonumber(raw.game.placeId) or tonumber(raw.game.id)
		universeId = tonumber(raw.game.universeId)
	end
	placeId    = placeId or tonumber(raw.placeId) or tonumber(raw.gameId)
	universeId = universeId or tonumber(raw.universeId)

	local isPaidFlag = (raw.isPaid == true) or (flags.isPaid == true) or (flags.paid == true)

	return {
		id             = tostring(providerName) .. ":" .. tostring(raw._id or raw.id or raw.slug or title),
		provider       = tostring(providerName),
		title          = title,
		game           = gameName,
		placeId        = placeId,
		universeId     = universeId,
		scriptrbId     = isScriptRB and raw.id or nil,
		isUniversal    = isUniversal,
		keyRequired    = keyRequired,
		isPatched      = isPatched,
		status         = isPatched and "Patched" or "Working",
		verified       = verifiedFlag,
		scriptType     = tostring(raw.scriptType or (isPaidFlag and "paid" or "free")),
		views          = tonumber(raw.views or raw.downloads or raw.viewCount or stats.views) or 0,
		likes          = numLikes,
		hasSourceLikes = numLikes ~= nil,
		createdAt      = tostring(raw.createdAt or ""),
		updatedAt      = tostring(raw.updatedAt or raw.lastUpdatedAt or ""),
		url            = tostring(rawLink or raw.url or ""),
		loadstring     = codeStr,
	}
end

-- ============================================================================
-- 14. AGGREGATORS (Verified Parameters + Clean Retry + Key-Gated Skipping)
-- ============================================================================
local function isProviderConfigured(provName)
	if provName == "RScripts" then
		return #trimString(State.providerKeys.rscriptsApiKey) > 0
	elseif provName == "ScriptRB" then
		return #trimString(State.providerKeys.scriptrbApiKey) > 0
	elseif provName == "RobloxScriptArchive" then
		local u = trimString(State.providerKeys.archiveCustomEndpoint)
		return #u > 0 and isSafeHttpUrl(u)
	end
	return true
end

local function fetchScriptBlox(ss, parsedQuery)
	local q = buildEffectiveApiQuery(parsedQuery)
	local page = math.max(1, tonumber(ss.page) or 1)
	local perPage = 20
	local hasQuery = (#q > 0)
	local endpoint = hasQuery and "https://scriptblox.com/api/script/search" or "https://scriptblox.com/api/script/fetch"
	local params = { "page=" .. tostring(page), "max=" .. tostring(perPage) }
	if hasQuery then
		table.insert(params, 1, "q=" .. urlEncode(q))
		table.insert(params, "strict=" .. (ss.strict and "true" or "false"))
	end
	if ss.mode == "keyless" then
		table.insert(params, "key=0")
	elseif ss.mode == "key" then
		table.insert(params, "key=1")
	end
	if ss.verifiedOnly then
		table.insert(params, "verified=1")
	end
	if ss.excludePatched then
		table.insert(params, "patched=0")
	end
	if ss.universalOnly then
		table.insert(params, "universal=1")
	end
	local pid = parsedQuery.targetPlaceId or (ss.currentGameOnly and game.PlaceId > 0 and game.PlaceId or nil)
	if pid then
		table.insert(params, "placeId=" .. tostring(pid))
	end

	local sortMap = { accuracy = "accuracy", views = "views", likeCount = "likeCount", createdAt = "createdAt", updatedAt = "updatedAt" }
	local sbSort = sortMap[ss.sortBy] or "updatedAt"
	if not hasQuery and sbSort == "accuracy" then
		sbSort = "updatedAt"
	end
	table.insert(params, "sortBy=" .. sbSort)
	table.insert(params, "order=desc")

	local ok, body = httpGetRaw(endpoint .. "?" .. table.concat(params, "&"))
	if not ok then
		local safeParams = { "page=" .. tostring(page), "max=" .. tostring(perPage) }
		if hasQuery then
			table.insert(safeParams, 1, "q=" .. urlEncode(q))
		end
		ok, body = httpGetRaw(endpoint .. "?" .. table.concat(safeParams, "&"))
	end
	if not ok then
		return {}, 1, perPage, 0, "SB:err"
	end
	local dec = decodeJson(body)
	local rawList = (type(dec) == "table" and type(dec.result) == "table" and type(dec.result.scripts) == "table")
		and dec.result.scripts or {}
	local out = {}
	for _, r in ipairs(rawList) do
		local norm = normalizeProviderScript("ScriptBlox", r)
		if norm and matchesUnifiedFilters(norm, ss, parsedQuery, hasQuery or (pid ~= nil)) then
			table.insert(out, norm)
		end
	end
	local totalPages = (type(dec) == "table" and type(dec.result) == "table" and tonumber(dec.result.totalPages)) or 1
	if #rawList == 0 then
		totalPages = 1
	end
	return out, math.max(1, totalPages), perPage, #rawList, "SB:" .. tostring(#out)
end

local function fetchRoScripts(ss, parsedQuery)
	local q = buildEffectiveApiQuery(parsedQuery)
	local page = math.max(1, tonumber(ss.page) or 1)
	local perPage = 20
	local hasQuery = (#q > 0)
	local endpoint = hasQuery and "https://api.roscripts.io/v1/scripts/search" or "https://api.roscripts.io/v1/scripts"
	local params = { "max=" .. tostring(perPage) }
	if hasQuery then
		table.insert(params, 1, "q=" .. urlEncode(q))
	end
	if page > 1 then
		table.insert(params, "page=" .. tostring(page))
	end
	if not hasQuery and (ss.sortBy == "createdAt" or ss.sortBy == "updatedAt") then
		table.insert(params, "sortBy=createdAt")
	end

	local ok, body = httpGetRaw(endpoint .. "?" .. table.concat(params, "&"))
	if not ok then
		return {}, 1, perPage, 0, "RoS:err"
	end
	local dec = decodeJson(body)
	local rawList = (type(dec) == "table" and type(dec.result) == "table" and type(dec.result.scripts) == "table")
		and dec.result.scripts or {}
	local out = {}
	for _, r in ipairs(rawList) do
		local norm = normalizeProviderScript("RoScripts", r)
		if norm and matchesUnifiedFilters(norm, ss, parsedQuery, hasQuery) then
			table.insert(out, norm)
		end
	end
	local totalPages = (type(dec) == "table" and type(dec.result) == "table" and tonumber(dec.result.totalPages)) or 1
	if #rawList == 0 then
		totalPages = 1
	end
	return out, math.max(1, totalPages), perPage, #rawList, "RoS:" .. tostring(#out)
end

local function fetchHaxHell(ss, parsedQuery)
	local q = buildEffectiveApiQuery(parsedQuery)
	local page = math.max(1, tonumber(ss.page) or 1)
	local perPage = 50
	local hasQuery = (#q >= 2)
	local sortMap = { accuracy = "latest", views = "views", likeCount = "views", createdAt = "latest", updatedAt = "updated" }
	local params = {
		"page=" .. tostring(page),
		"limit=50",
		"sort=" .. (sortMap[ss.sortBy] or "latest"),
	}
	if hasQuery then
		table.insert(params, "q=" .. urlEncode(q))
	end
	if ss.mode == "keyless" then
		table.insert(params, "keySystem=false")
	elseif ss.mode == "key" then
		table.insert(params, "keySystem=true")
	end
	if ss.excludePatched then
		table.insert(params, "patched=false")
	end
	if ss.universalOnly then
		table.insert(params, "type=universal")
	end

	local ok, body = httpGetRaw("https://haxhell.com/api/v1/scripts?" .. table.concat(params, "&"))
	if not ok then
		return {}, 1, perPage, 0, "HH:err"
	end
	local dec = decodeJson(body)
	local list = {}
	if type(dec) == "table" then
		if type(dec.data) == "table" then list = dec.data
		elseif type(dec.scripts) == "table" then list = dec.scripts
		elseif #dec > 0 then list = dec end
	end
	local out = {}
	for _, r in ipairs(list) do
		local norm = normalizeProviderScript("HaxHell", r)
		if norm and matchesUnifiedFilters(norm, ss, parsedQuery, hasQuery) then
			table.insert(out, norm)
		end
	end
	local pag = type(dec) == "table" and type(dec.pagination) == "table" and dec.pagination or nil
	local totalPages = (pag and tonumber(pag.totalPages)) or ((pag and pag.hasMore == true) and (page + 1) or page)
	return out, (#list > 0) and math.max(1, totalPages) or 1, perPage, #list, "HH:" .. tostring(#out)
end

local function fetchRobloxScripts(ss, parsedQuery)
	local q = buildEffectiveApiQuery(parsedQuery)
	local page = math.max(1, tonumber(ss.page) or 1)
	local perPage = 25
	local hasQuery = (#q > 0)
	local pid = parsedQuery.targetPlaceId or (ss.currentGameOnly and game.PlaceId > 0 and game.PlaceId or nil)
	local params = { "limit=25", "page=" .. tostring(page) }
	if hasQuery then
		table.insert(params, "q=" .. urlEncode(q))
	end
	if ss.mode == "key" then
		table.insert(params, "access=key")
	elseif ss.mode == "keyless" then
		table.insert(params, "access=free")
	end
	if pid then
		table.insert(params, "placeId=" .. tostring(pid))
	end
	local ok, body = httpGetRaw("https://robloxscripts.com/api/v1/scripts?" .. table.concat(params, "&"))
	if not ok then
		return {}, 1, perPage, 0, "RX:err"
	end
	local dec = decodeJson(body)
	local list = {}
	if type(dec) == "table" then
		list = (type(dec.data) == "table" and dec.data) or (type(dec.scripts) == "table" and dec.scripts) or {}
	end
	local out = {}
	for _, r in ipairs(list) do
		local norm = normalizeProviderScript("RobloxScripts", r)
		if norm and matchesUnifiedFilters(norm, ss, parsedQuery, hasQuery or (pid ~= nil)) then
			table.insert(out, norm)
		end
	end
	local totalPages = (type(dec) == "table" and tonumber(dec.totalPages)) or 1
	return out, (#list > 0) and math.max(1, totalPages) or 1, perPage, #list, "RX:" .. tostring(#out)
end

local function fetchRScripts(ss, parsedQuery)
	local key = trimString(State.providerKeys.rscriptsApiKey)
	if #key == 0 then
		return {}, 1, 48, 0, "RS:needKey"
	end
	local q = buildEffectiveApiQuery(parsedQuery)
	local page = math.max(1, tonumber(ss.page) or 1)
	local perPage = 48
	local hasQuery = (#q > 0)
	local pid = parsedQuery.targetPlaceId or (ss.currentGameOnly and game.PlaceId > 0 and game.PlaceId or nil)
	local sortMap = { accuracy = "recommended", views = "most-views", likeCount = "most-likes", createdAt = "newest", updatedAt = "trending" }
	local params = {
		"page=" .. tostring(page),
		"limit=48",
		"sort=" .. (sortMap[ss.sortBy] or "recommended"),
		"includeScript=true",
	}
	if hasQuery then table.insert(params, "q=" .. urlEncode(q)) end
	if ss.mode == "keyless" then table.insert(params, "noKeySystem=true") end
	if ss.verifiedOnly then table.insert(params, "verifiedOnly=true") end
	if pid then table.insert(params, "placeId=" .. tostring(pid)) end

	local ok, body = httpGetRaw("https://api.rscripts.net/v1/scripts?" .. table.concat(params, "&"), {
		["Authorization"] = "Bearer " .. key,
		["X-Api-Key"]     = key,
		["User-Agent"]    = "Mozilla/5.0",
	})
	if not ok then
		return {}, 1, perPage, 0, "RS:err"
	end
	local dec = decodeJson(body)
	local dataList = {}
	if type(dec) == "table" and type(dec.data) == "table" then
		dataList = type(dec.data.scripts) == "table" and dec.data.scripts or dec.data
	end
	local out = {}
	for _, r in ipairs(dataList) do
		local norm = normalizeProviderScript("RScripts", r)
		if norm and matchesUnifiedFilters(norm, ss, parsedQuery, hasQuery or (pid ~= nil)) then
			table.insert(out, norm)
		end
	end
	local maxP = 1
	if type(dec) == "table" and type(dec.meta) == "table" then
		maxP = tonumber(dec.meta.totalPages)
			or (type(dec.meta.pagination) == "table" and tonumber(dec.meta.pagination.totalPages)) or 1
	end
	return out, (#dataList > 0) and math.max(1, maxP) or 1, perPage, #dataList, "RS:" .. tostring(#out)
end

local function fetchWeAreDevs(ss, parsedQuery)
	local q = buildEffectiveApiQuery(parsedQuery)
	local hasQuery = (#q > 0)
	local url = "https://wearedevs.net/api/scripts/search" .. (hasQuery and ("?s=" .. urlEncode(q)) or "")
	local ok, body = httpGetRaw(url)
	if not ok then
		return {}, 1, 25, 0, "WRD:err"
	end
	local dec = decodeJson(body)
	local list = {}
	if type(dec) == "table" then
		list = (type(dec.scripts) == "table") and dec.scripts or (#dec > 0 and dec or {})
	end
	local out = {}
	for _, r in ipairs(list) do
		local rawTarget = r.raw
		if (type(rawTarget) ~= "string" or #trimString(rawTarget) == 0) and r._id then
			rawTarget = "https://wearedevs.net/api/scripts/raw/" .. tostring(r._id)
		end
		local norm = normalizeProviderScript("WeAreDevs", {
			id          = r._id or r.id or r.name,
			title       = r.name or r.title,
			game        = "Roblox",
			raw         = rawTarget,
			verified    = true,
			keyRequired = false,
		})
		if norm and matchesUnifiedFilters(norm, ss, parsedQuery, hasQuery) then
			table.insert(out, norm)
		end
	end
	return out, 1, math.max(1, #list), #list, "WRD:" .. tostring(#out)
end

local function fetchScriptRB(ss, parsedQuery)
	local key = trimString(State.providerKeys.scriptrbApiKey)
	if #key == 0 then
		return {}, 1, 20, 0, "SRB:needKey"
	end
	local q = buildEffectiveApiQuery(parsedQuery)
	local hasQuery = (#q > 0)
	local page = math.max(1, tonumber(ss.page) or 1)
	local sortVal = (ss.sortBy == "views" or ss.sortBy == "likeCount") and "popular" or "latest"
	local url = string.format(
		"https://api.scriptrb.com/v1/search?sort=%s&category=script&page=%d%s",
		sortVal, page, hasQuery and ("&query=" .. urlEncode(q)) or ""
	)
	local ok, body = httpGetRaw(url, {
		["Authorization"] = "Bearer " .. key,
		["User-Agent"]    = "Mozilla/5.0",
	})
	if not ok then
		return {}, 1, 20, 0, "SRB:err"
	end
	local dec = decodeJson(body)
	local list = (type(dec) == "table" and type(dec.data) == "table") and dec.data or {}
	local out = {}
	for _, r in ipairs(list) do
		local norm = normalizeProviderScript("ScriptRB", r)
		if norm and matchesUnifiedFilters(norm, ss, parsedQuery, hasQuery) then
			table.insert(out, norm)
		end
	end
	local hasMore = (type(dec) == "table" and type(dec.meta) == "table" and dec.meta.has_more == true)
	return out, (#list > 0 and hasMore) and (page + 1) or page, math.max(1, #list), #list, "SRB:" .. tostring(#out)
end

local function fetchRobloxScriptArchive(ss, parsedQuery)
	local customBase = trimString(State.providerKeys.archiveCustomEndpoint)
	if #customBase == 0 or not isSafeHttpUrl(customBase) then
		return {}, 1, 20, 0, "RSA:needURL"
	end
	local q = buildEffectiveApiQuery(parsedQuery)
	local hasQuery = (#q > 0)
	local sep = string.find(customBase, "?", 1, true) and "&" or "?"
	local ok, body = httpGetRaw(customBase .. sep .. "q=" .. urlEncode(q) .. "&page=" .. tostring(ss.page))
	if not ok then
		return {}, 1, 20, 0, "RSA:err"
	end
	local dec = decodeJson(body)
	local list = (type(dec) == "table" and (
		type(dec.data) == "table" and dec.data
		or (type(dec.scripts) == "table" and dec.scripts or dec)
	)) or {}
	local out = {}
	if type(list) == "table" then
		for _, r in ipairs(list) do
			local norm = normalizeProviderScript("RobloxScriptArchive", r)
			if norm and matchesUnifiedFilters(norm, ss, parsedQuery, hasQuery) then
				table.insert(out, norm)
			end
		end
	end
	local totalPages = (type(dec) == "table" and tonumber(dec.totalPages)) or ((#out >= 15) and (ss.page + 1) or ss.page)
	return out, math.max(1, totalPages), math.max(1, #list), #list, "RSA:" .. tostring(#out)
end

local function isHtmlChallengePage(body)
	local lower = string.lower(string.sub(tostring(body or ""), 1, 1500))
	return string.find(lower, "just a moment", 1, true) ~= nil
		or string.find(lower, "cf-browser-verification", 1, true) ~= nil
		or string.find(lower, "access denied", 1, true) ~= nil
end

local function unescapeHtmlEntities(str)
	local s = tostring(str or "")
	s = string.gsub(s, "&quot;", '"')
	s = string.gsub(s, "&#39;", "'")
	s = string.gsub(s, "&apos;", "'")
	s = string.gsub(s, "&amp;", "&")
	return s
end

local function makeHtmlLoadstringFallback(providerName, shortCode, searchUrlBuilder)
	return function(ss, parsedQuery)
		local q = buildEffectiveApiQuery(parsedQuery)
		local hasQuery = (#q > 0)
		local ok, body = httpGetRaw(searchUrlBuilder(q))
		if not ok or isHtmlChallengePage(body) then
			return {}, 1, 20, 0, shortCode .. ":blk"
		end
		body = unescapeHtmlEntities(body)
		local out, seen = {}, {}
		for ls in string.gmatch(body, "loadstring%s*%(%s*game:HttpGet[A-Za-z]*%s*%([^%)]+%)%s*%)%s*%(%s*%)") do
			if not seen[ls] then
				seen[ls] = true
				local rawUrl = string.match(ls, "https?://[^'\"`%)]+") or ""
				if isSafeHttpUrl(rawUrl) then
					local norm = normalizeProviderScript(providerName, {
						id         = providerName .. "_" .. tostring(#out + 1) .. "_" .. string.sub(rawUrl, -10),
						title      = providerName .. " (" .. (hasQuery and q or "Latest") .. ") #" .. tostring(#out + 1),
						game       = "Roblox",
						loadstring = ls,
						url        = rawUrl,
					})
					if norm and matchesUnifiedFilters(norm, ss, parsedQuery, hasQuery) then
						table.insert(out, norm)
					end
					if #out >= 20 then
						break
					end
				end
			end
		end
		return out, 1, math.max(1, #out), #out, shortCode .. ":" .. tostring(#out)
	end
end

local AggregatorFetchers = {
	["ScriptBlox"]          = fetchScriptBlox,
	["RoScripts"]           = fetchRoScripts,
	["HaxHell"]             = fetchHaxHell,
	["RobloxScripts"]       = fetchRobloxScripts,
	["RScripts"]            = fetchRScripts,
	["WeAreDevs"]           = fetchWeAreDevs,
	["ScriptRB"]            = fetchScriptRB,
	["RobloxScriptArchive"] = fetchRobloxScriptArchive,
	["ScriptPastebin"]      = makeHtmlLoadstringFallback("ScriptPastebin", "SP", function(q)
		return (#q > 0) and ("https://scriptpastebin.com/?s=" .. urlEncode(q)) or "https://scriptpastebin.com/script/"
	end),
	["RbxScripts"]          = makeHtmlLoadstringFallback("RbxScripts", "RBX", function(q)
		return (#q > 0) and ("https://rbxscript.com/?s=" .. urlEncode(q)) or "https://rbxscript.com/"
	end),
}

local ServerPaginatedMap = {
	ScriptBlox          = true,
	RoScripts           = true,
	HaxHell             = true,
	RobloxScripts       = true,
	RScripts            = true,
	ScriptRB            = true,
	RobloxScriptArchive = true,
}

local AggregatorOrder = {
	"ScriptBlox", "RoScripts", "HaxHell", "RobloxScripts", "RScripts",
	"WeAreDevs", "ScriptRB", "RobloxScriptArchive", "ScriptPastebin", "RbxScripts",
}

local function sortResults(list, sortField)
	local field = normalizeSortField(sortField, "accuracy")
	if field == "accuracy" then
		return list
	end
	table.sort(list, function(a, b)
		if field == "views" then return (tonumber(a.views) or 0) > (tonumber(b.views) or 0) end
		if field == "likeCount" then return (tonumber(a.likes) or -1) > (tonumber(b.likes) or -1) end
		if field == "createdAt" then return tostring(a.createdAt or "") > tostring(b.createdAt or "") end
		if field == "updatedAt" then return tostring(a.updatedAt or "") > tostring(b.updatedAt or "") end
		return false
	end)
	return list
end

-- ============================================================================
-- 15. BUFFERED PAGINATION ENGINE (Exact Real Page Counts + Key-Gated Skipping)
-- ============================================================================
local function buildSearchCacheKey(ss)
	return table.concat({
		ss.provider or "All 10 Aggregators",
		ss.query or "",
		ss.mode or "all",
		tostring(ss.strict), tostring(ss.verifiedOnly),
		tostring(ss.excludePatched), tostring(ss.universalOnly),
		tostring(ss.currentGameOnly),
		ss.sortBy or "accuracy",
		tostring(State.pageSize),
		tostring(State.gameInfo.placeId or 0),
		trimString(State.providerKeys.rscriptsApiKey),
		trimString(State.providerKeys.scriptrbApiKey),
		trimString(State.providerKeys.archiveCustomEndpoint),
	}, "|")
end

local function resetSearchBuffer(newKey)
	State.search.cacheKey           = newKey
	State.search.buffer             = {}
	State.search.seenKeys           = {}
	State.search.nextApiPage        = 1
	State.search.providerPages      = {}
	State.search.providerBatchSizes = {}
	State.search.rawFetchedCount    = 0
	State.search.filteredCount      = 0
	State.search.hasMoreRemote      = true
	State.search.lastTags           = ""
end

local function appendItemToBuffer(item)
	local codeSig = string.sub(trimString(item.url ~= "" and item.url or item.loadstring), 1, 80)
	local dedupKey = string.lower(trimString(item.title)) .. "|" .. string.lower(trimString(item.game)) .. "|" .. string.lower(codeSig)
	if not State.search.seenKeys[dedupKey] then
		State.search.seenKeys[dedupKey] = true
		table.insert(State.search.buffer, item)
		return true
	end
	return false
end

local function computeExactTotalPages(perPage, knownPages)
	if not State.search.hasMoreRemote then
		return knownPages
	end
	local estRemoteItems = 0
	for provName, maxP in pairs(State.search.providerPages) do
		local batchSz = State.search.providerBatchSizes[provName] or 20
		estRemoteItems += (math.max(1, maxP) * batchSz)
	end
	if estRemoteItems <= 0 then
		return knownPages
	end
	local passRatio = 1
	if State.search.rawFetchedCount > 0 then
		passRatio = math.clamp(State.search.filteredCount / State.search.rawFetchedCount, 0.05, 1)
	end
	local scaledTotal = math.ceil((estRemoteItems * passRatio) / perPage)
	return math.max(knownPages + 1, scaledTotal)
end

local function fetchApiBatch(ss, parsedQuery, apiPage, expectedToken)
	local selected = tostring(ss.provider or "All 10 Aggregators")
	local targets = {}
	local skippedTags = {}

	if selected ~= "All 10 Aggregators" then
		if not isProviderConfigured(selected) then
			State.search.hasMoreRemote = false
			State.search.lastTags = selected .. ": missing API key/URL (see Settings & Credits)"
			return true, 0
		end
		if apiPage == 1 or (ServerPaginatedMap[selected] and apiPage <= (State.search.providerPages[selected] or 1)) then
			table.insert(targets, selected)
		end
	else
		for _, provName in ipairs(AggregatorOrder) do
			if isProviderConfigured(provName) then
				if apiPage == 1 or (ServerPaginatedMap[provName] and apiPage <= (State.search.providerPages[provName] or 1)) then
					table.insert(targets, provName)
				end
			elseif apiPage == 1 then
				local shortSkip = (provName == "RScripts" and "RS:noKey")
					or (provName == "ScriptRB" and "SRB:noKey")
					or "RSA:noURL"
				table.insert(skippedTags, shortSkip)
			end
		end
	end

	if #targets == 0 then
		State.search.hasMoreRemote = false
		if #skippedTags > 0 then
			State.search.lastTags = table.concat(skippedTags, " • ")
		end
		return false, 0
	end

	local bucketResults = {}
	local doneCount = 0

	for idx, provName in ipairs(targets) do
		task.spawn(function()
			local fn = AggregatorFetchers[provName]
			if fn and not State.unloaded then
				local ssPage = setmetatable({ page = apiPage }, { __index = ss })
				local ok, subList, subPages, batchSize, rawCount, subTag = pcall(fn, ssPage, parsedQuery)
				if ok and type(subList) == "table" then
					bucketResults[idx] = {
						name      = provName,
						list      = subList,
						pages     = math.max(1, tonumber(subPages) or 1),
						batchSize = math.max(1, tonumber(batchSize) or 20),
						rawCount  = math.max(0, tonumber(rawCount) or #subList),
						tag       = tostring(subTag or provName),
					}
				else
					bucketResults[idx] = { name = provName, list = {}, pages = 1, batchSize = 20, rawCount = 0, tag = provName .. ":err" }
				end
			else
				bucketResults[idx] = { name = provName, list = {}, pages = 1, batchSize = 20, rawCount = 0, tag = provName }
			end
			doneCount += 1
		end)
	end

	local waitStart = os.clock()
	while doneCount < #targets and (os.clock() - waitStart) < 5.5 and not State.unloaded do
		task.wait(0.05)
	end

	if expectedToken and expectedToken ~= State.search.requestToken then
		return false, 0
	end

	local maxBucketLen = 0
	local tags = {}
	local anyMore = false

	for idx = 1, #targets do
		local b = bucketResults[idx]
		if b then
			State.search.providerPages[b.name]      = b.pages
			State.search.providerBatchSizes[b.name] = b.batchSize
			State.search.rawFetchedCount           += b.rawCount
			State.search.filteredCount             += #b.list
			if #b.list > maxBucketLen then
				maxBucketLen = #b.list
			end
			if ServerPaginatedMap[b.name] and b.pages > apiPage and #b.list > 0 then
				anyMore = true
			end
			table.insert(tags, b.tag)
		end
	end
	for _, sk in ipairs(skippedTags) do
		table.insert(tags, sk)
	end

	local addedCount = 0
	for pos = 1, maxBucketLen do
		for idx = 1, #targets do
			local b = bucketResults[idx]
			if b and b.list[pos] then
				if appendItemToBuffer(b.list[pos]) then
					addedCount += 1
				end
			end
		end
	end

	State.search.hasMoreRemote = anyMore and (addedCount > 0)
	State.search.nextApiPage   = apiPage + 1
	State.search.lastTags      = table.concat(tags, " • ")

	if ss.sortBy ~= "accuracy" then
		sortResults(State.search.buffer, ss.sortBy)
	end

	return true, addedCount
end

local function executeMultiAggregatorSearch(ss, expectedToken)
	if State.unloaded then
		return {}, 1, true, "Unloaded", 1
	end

	local cacheKey = buildSearchCacheKey(ss)
	if State.search.cacheKey ~= cacheKey then
		resetSearchBuffer(cacheKey)
	end

	local parsedQuery = parseAdvancedQuery(ss.query)
	local perPage = math.clamp(tonumber(State.pageSize) or Config.ScriptsPageSize, Config.MinPageSize, Config.MaxPageSize)
	local requestedPage = math.max(1, tonumber(ss.page) or 1)
	local neededEnd = requestedPage * perPage

	local batchesFetched = 0
	while #State.search.buffer < neededEnd and State.search.hasMoreRemote and batchesFetched < 3 do
		batchesFetched += 1
		local okBatch, addedCount = fetchApiBatch(ss, parsedQuery, State.search.nextApiPage, expectedToken)
		if not okBatch or (expectedToken and expectedToken ~= State.search.requestToken) then
			return {}, 1, true, "Cancelled", 1
		end
		if addedCount == 0 then
			State.search.hasMoreRemote = false
			break
		end
	end

	local totalBuffered = #State.search.buffer
	if totalBuffered == 0 then
		return {}, 1, false, (#State.search.lastTags > 0 and State.search.lastTags or "No results"), 1
	end

	local knownPages = math.max(1, math.ceil(totalBuffered / perPage))
	local finalPage = math.clamp(requestedPage, 1, knownPages)
	local startIdx = (finalPage - 1) * perPage + 1
	local endIdx = math.min(totalBuffered, finalPage * perPage)

	local slice = {}
	for i = startIdx, endIdx do
		table.insert(slice, State.search.buffer[i])
	end

	local exactTotalPages = computeExactTotalPages(perPage, knownPages)
	return slice, exactTotalPages, false, State.search.lastTags, finalPage
end

-- ============================================================================
-- 16. NOTIFICATIONS, TOASTS & QUICK LIST ACTIONS
-- ============================================================================
local function safeNotify(title, content, duration, icon)
	if State.unloaded or not State.ui.window or State.ui.window.unloaded then
		return
	end
	safeCall(State.ui.window, "Notify", {
		title    = tostring(title or "Notice"),
		content  = tostring(content or ""),
		duration = tonumber(duration) or 4,
		icon     = icon,
	})
end

local function safeToast(title, subtitle, duration, icon, position)
	if State.unloaded or not State.ui.window or State.ui.window.unloaded then
		return
	end
	safeCall(State.ui.window, "Toast", {
		title    = tostring(title or "Info"),
		subtitle = subtitle and truncateLabel(subtitle, 34) or nil,
		duration = tonumber(duration) or 2,
		icon     = icon,
		position = position or "Top",
	})
end

local function copyToClipboard(text, label)
	local ok, err = pcall(function()
		if type(setclipboard) == "function" then
			setclipboard(tostring(text or ""))
		else
			error("setclipboard unavailable")
		end
	end)
	if ok then
		safeToast("Copied", label or "Clipboard updated", 2, Config.Icons.Check)
		return true
	end
	safeNotify("Copy Notice", tostring(err), 4)
	return false
end

local function addToQuickList(entry)
	if State.unloaded or not entry then
		return false
	end
	local entryId = tostring(entry.id or entry.title)
	for _, item in ipairs(State.quickList) do
		if tostring(item.id or item.title) == entryId then
			safeToast("Already in Quick List", entry.title, 2, Config.Icons.Console)
			return false
		end
	end
	table.insert(State.quickList, {
		id             = entryId,
		provider       = tostring(entry.provider or "Source"),
		title          = tostring(entry.title or "Script"),
		game           = tostring(entry.game or "Universal"),
		isUniversal    = entry.isUniversal == true,
		keyRequired    = entry.keyRequired == true,
		isPatched      = entry.isPatched == true,
		status         = tostring(entry.status or "Working"),
		verified       = entry.verified == true,
		scriptType     = tostring(entry.scriptType or "free"),
		views          = tonumber(entry.views) or 0,
		likes          = entry.likes,
		hasSourceLikes = entry.hasSourceLikes == true,
		loadstring     = tostring(entry.loadstring or ""),
		urls           = entry.urls,
		scriptrbId     = entry.scriptrbId,
	})
	State.selectedQuickIndex = #State.quickList
	saveQuickList()
	if refreshQuickListTab then
		refreshQuickListTab()
	end
	safeToast("Added to Quick List", entry.title, 2, Config.Icons.Check)
	return true
end

local function removeFromQuickListAt(index)
	if State.unloaded then
		return false
	end
	if index >= 1 and index <= #State.quickList then
		table.remove(State.quickList, index)
		State.selectedQuickIndex = math.clamp(State.selectedQuickIndex, 1, math.max(1, #State.quickList))
		saveQuickList()
		if refreshQuickListTab then
			refreshQuickListTab()
		end
		return true
	end
	return false
end

-- ============================================================================
-- 17. TOOLS & SPIES ENTRIES (Cobalt Updated to ScriptBlox 246306)
-- ============================================================================
local ToolsAndSpiesEntries = {
	{
		id = "tool-iy", provider = "Tools & Spies", title = "Infinity Yield",
		game = "Universal", isUniversal = true, keyRequired = false, isPatched = false,
		status = "Working", verified = true, scriptType = "admin", views = 999999,
		urls = { "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source" },
		loadstring = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))()',
	},
	{
		id = "tool-cobalt", provider = "Tools & Spies", title = "Cobalt (Remote Spy)",
		game = "Universal", isUniversal = true, keyRequired = false, isPatched = false,
		status = "Working", verified = true, scriptType = "remote-spy", views = 185000,
		urls = {
			"https://scriptblox.com/raw/Universal-Script-Cobalt-Spy-246306",
		},
		loadstring = 'loadstring(game:HttpGet("https://scriptblox.com/raw/Universal-Script-Cobalt-Spy-246306"))()',
	},
	{
		id = "tool-hydro", provider = "Tools & Spies", title = "Hydro / Hydroxide (Remote Spy)",
		game = "Universal", isUniversal = true, keyRequired = false, isPatched = false,
		status = "Working", verified = true, scriptType = "remote-spy", views = 180000,
		loadstring = [[
local owner = "Upbolt"
local branch = "revision"
local okAsync, asyncGetter = pcall(function() return game.HttpGetAsync end)
local getter = (okAsync and type(asyncGetter) == "function") and asyncGetter or game.HttpGet
local function webImport(file)
	local url = ("https://raw.githubusercontent.com/%s/Hydroxide/%s/%s.lua"):format(owner, branch, file)
	return loadstring(getter(game, url), file .. ".lua")()
end
webImport("init")
webImport("ui/main")
]],
	},
	{
		id = "tool-simplespy", provider = "Tools & Spies", title = "SimpleSpy v3 (Remote Spy)",
		game = "Universal", isUniversal = true, keyRequired = false, isPatched = false,
		status = "Working", verified = true, scriptType = "remote-spy", views = 320000,
		urls = {
			"https://raw.githubusercontent.com/78n/SimpleSpy/main/SimpleSpySource.lua",
			"https://raw.githubusercontent.com/exxtremestuffs/SimpleSpySource/master/SimpleSpy.lua",
		},
		loadstring = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/78n/SimpleSpy/main/SimpleSpySource.lua"))()',
	},
}

-- ============================================================================
-- 18. TAB 1: HOME (Compact Theme-Reactive Banner -> Intro -> Avatar -> Auto Load)
-- ============================================================================
local BannerThemePalettes = {
	cobalt = {
		bg      = Color3.fromRGB(16, 24, 42),
		bgTrans = 0.08,
		stroke  = Color3.fromRGB(70, 145, 255),
		rule    = Color3.fromRGB(80, 160, 255),
		text    = Color3.fromRGB(85, 170, 255),
	},
	frost = {
		bg      = Color3.fromRGB(235, 243, 252),
		bgTrans = 0.06,
		stroke  = Color3.fromRGB(100, 170, 235),
		rule    = Color3.fromRGB(55, 135, 215),
		text    = Color3.fromRGB(25, 95, 175),
	},
	ember = {
		bg      = Color3.fromRGB(32, 20, 18),
		bgTrans = 0.08,
		stroke  = Color3.fromRGB(240, 115, 55),
		rule    = Color3.fromRGB(250, 130, 65),
		text    = Color3.fromRGB(255, 150, 80),
	},
	amethyst = {
		bg      = Color3.fromRGB(26, 18, 40),
		bgTrans = 0.08,
		stroke  = Color3.fromRGB(165, 105, 245),
		rule    = Color3.fromRGB(175, 120, 255),
		text    = Color3.fromRGB(190, 140, 255),
	},
	rose = {
		bg      = Color3.fromRGB(36, 18, 28),
		bgTrans = 0.08,
		stroke  = Color3.fromRGB(240, 95, 145),
		rule    = Color3.fromRGB(250, 115, 165),
		text    = Color3.fromRGB(255, 135, 180),
	},
	default = {
		bg      = Color3.fromRGB(22, 24, 30),
		bgTrans = 0.08,
		stroke  = Color3.fromRGB(130, 145, 175),
		rule    = Color3.fromRGB(170, 185, 215),
		text    = Color3.fromRGB(235, 240, 250),
	},
}

local function applyBannerTheme(themeName)
	local b = State.ui.banner
	if not b then
		return
	end
	local key = string.lower(tostring(themeName or State.currentTheme or "cobalt"))
	local pal = BannerThemePalettes[key] or BannerThemePalettes.cobalt
	pcall(function()
		if b.frame and b.frame.Parent then
			b.frame.BackgroundColor3       = pal.bg
			b.frame.BackgroundTransparency = pal.bgTrans
		end
		if b.stroke and b.stroke.Parent then
			b.stroke.Color = pal.stroke
		end
		if b.title and b.title.Parent then
			b.title.TextColor3 = pal.text
		end
		if type(b.rules) == "table" then
			for _, r in ipairs(b.rules) do
				if r and r.Parent then
					r.BackgroundColor3 = pal.rule
				end
			end
		end
	end)
end

local function findLabelAndCardInHubGuis(tokenStr)
	for hubGui in pairs(State.hubGuis) do
		if typeof(hubGui) == "Instance" and hubGui.Parent then
			local foundLbl
			pcall(function()
				for _, desc in ipairs(hubGui:GetDescendants()) do
					if desc:IsA("TextLabel") and string.find(desc.Text, tokenStr, 1, true) then
						foundLbl = desc
						break
					end
				end
			end)
			if foundLbl then
				local cardFrame = foundLbl
				while cardFrame and cardFrame.Parent and not cardFrame.Parent:IsA("ScrollingFrame") do
					cardFrame = cardFrame.Parent
				end
				if cardFrame and cardFrame.Parent and cardFrame.Parent:IsA("ScrollingFrame") then
					return foundLbl, cardFrame, cardFrame.Parent
				end
				return foundLbl, nil, nil
			end
		end
	end
	return nil, nil, nil
end

local function createLuauRuleLine(parentFrame, orderIdx)
	local rule = Instance.new("Frame")
	rule.Name = "MarkdownRule_" .. tostring(orderIdx)
	rule.Size = UDim2.new(0.76, 0, 0, 2)
	rule.BackgroundColor3 = Color3.fromRGB(80, 160, 255)
	rule.BorderSizePixel = 0
	rule.LayoutOrder = orderIdx
	rule.Parent = parentFrame

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = rule

	local grad = Instance.new("UIGradient")
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0.0, 1.0),
		NumberSequenceKeypoint.new(0.18, 0.0),
		NumberSequenceKeypoint.new(0.82, 0.0),
		NumberSequenceKeypoint.new(1.0, 1.0),
	})
	grad.Parent = rule
	return rule
end

local function injectHomeGraphicBoxes(lp, bannerToken, avatarToken)
	task.spawn(function()
		local userId = (lp and lp.UserId) or 1
		local thumbUrl = ""
		pcall(function()
			local content = Players:GetUserThumbnailAsync(
				userId, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size420x420)
			if type(content) == "string" and #content > 0 then
				thumbUrl = content
			end
		end)
		if #thumbUrl == 0 and not (type(getgenv) == "function" and getgenv().RAYFIELD_SECURE == true) then
			thumbUrl = string.format("rbxthumb://type=Avatar&id=%d&w=420&h=420", userId)
		end

		local bannerLbl, bannerCard, bannerScroll
		local avatarLbl, avatarCard, avatarScroll
		for _ = 1, 25 do
			if State.unloaded then return end
			if not bannerLbl then
				bannerLbl, bannerCard, bannerScroll = findLabelAndCardInHubGuis(bannerToken)
			end
			if not avatarLbl then
				avatarLbl, avatarCard, avatarScroll = findLabelAndCardInHubGuis(avatarToken)
			end
			if bannerCard and avatarCard then
				break
			end
			task.wait(0.1)
		end

		-- 1) Compact Banner Box (96px tall) with unchanged large Serif title & Luau *** rules (theme-reactive)
		if bannerCard and bannerScroll then
			pcall(function()
				local bannerFrame = Instance.new("Frame")
				bannerFrame.Name = "DM_HubBannerCompact"
				bannerFrame.Size = UDim2.new(1, 0, 0, 96)
				bannerFrame.BackgroundColor3 = Color3.fromRGB(16, 24, 42)
				bannerFrame.BackgroundTransparency = 0.08
				bannerFrame.BorderSizePixel = 0
				bannerFrame.ClipsDescendants = true
				bannerFrame.LayoutOrder = bannerCard.LayoutOrder
				bannerFrame.Parent = bannerScroll

				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 10)
				c.Parent = bannerFrame

				local s = Instance.new("UIStroke")
				s.Color = Color3.fromRGB(70, 145, 255)
				s.Transparency = 0.35
				s.Thickness = 1
				s.Parent = bannerFrame

				local pad = Instance.new("UIPadding")
				pad.PaddingLeft   = UDim.new(0, 14)
				pad.PaddingRight  = UDim.new(0, 14)
				pad.PaddingTop    = UDim.new(0, 8)
				pad.PaddingBottom = UDim.new(0, 8)
				pad.Parent = bannerFrame

				local layout = Instance.new("UIListLayout")
				layout.FillDirection       = Enum.FillDirection.Vertical
				layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
				layout.VerticalAlignment   = Enum.VerticalAlignment.Center
				layout.SortOrder           = Enum.SortOrder.LayoutOrder
				layout.Padding             = UDim.new(0, 7)
				layout.Parent = bannerFrame

				local topRule = createLuauRuleLine(bannerFrame, 1)

				local titleLbl = Instance.new("TextLabel")
				titleLbl.Name = "SerifBannerTitle"
				titleLbl.Size = UDim2.new(0.95, 0, 0, 56)
				titleLbl.BackgroundTransparency = 1
				titleLbl.Text = Config.BannerTitleText
				titleLbl.Font = Enum.Font.Garamond -- Classic Roblox Serif
				titleLbl.TextColor3 = Color3.fromRGB(85, 170, 255)
				titleLbl.TextScaled = true
				titleLbl.TextWrapped = true
				titleLbl.LayoutOrder = 2
				titleLbl.Parent = bannerFrame

				local sizeLimit = Instance.new("UITextSizeConstraint")
				sizeLimit.MinTextSize = 18
				sizeLimit.MaxTextSize = 44
				sizeLimit.Parent = titleLbl

				local botRule = createLuauRuleLine(bannerFrame, 3)

				State.ui.banner = {
					frame  = bannerFrame,
					stroke = s,
					title  = titleLbl,
					rules  = { topRule, botRule },
				}
				applyBannerTheme(State.currentTheme)

				bannerCard.Visible = false
			end)
		end

		-- 2) Player Full-Body Avatar Box (below separator text)
		if avatarCard and avatarScroll then
			pcall(function()
				local avatarFrame = Instance.new("Frame")
				avatarFrame.Name = "DM_HomeAvatarBox"
				avatarFrame.Size = UDim2.new(1, 0, 0, 245)
				avatarFrame.BackgroundColor3 = Color3.fromRGB(16, 24, 42)
				avatarFrame.BackgroundTransparency = 0.15
				avatarFrame.BorderSizePixel = 0
				avatarFrame.LayoutOrder = avatarCard.LayoutOrder
				avatarFrame.Parent = avatarScroll

				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0, 10)
				c.Parent = avatarFrame

				local s = Instance.new("UIStroke")
				s.Color = Color3.fromRGB(70, 145, 255)
				s.Transparency = 0.35
				s.Thickness = 1
				s.Parent = avatarFrame

				local avatarImg = Instance.new("ImageLabel")
				avatarImg.Name = "FullBodyAvatar"
				avatarImg.Size = UDim2.fromOffset(224, 224)
				avatarImg.Position = UDim2.new(0.5, -112, 0.5, -112)
				avatarImg.BackgroundTransparency = 1
				avatarImg.ScaleType = Enum.ScaleType.Fit
				avatarImg.Image = thumbUrl
				avatarImg.Parent = avatarFrame

				avatarCard.Visible = false
			end)
		end
	end)
end

local function buildHomeTab(window)
	local tab = window:CreateTab({ name = "Home", icon = Config.Icons.Home })
	State.ui.tabs.home = tab

	local lp = Players and Players.LocalPlayer
	local userId = (lp and lp.UserId) or 0
	local displayName = (lp and lp.DisplayName) or "Player"
	local userName = (lp and lp.Name) or "Unknown"
	local accountDays = (lp and tonumber(lp.AccountAge)) or 0
	local accountYears = math.floor(accountDays / 365)
	local remDays = accountDays % 365
	local okDate, createdDateStr = pcall(os.date, "%Y-%m-%d", os.time() - (accountDays * 86400))
	if not okDate then
		createdDateStr = "N/A"
	end
	local membership = (lp and tostring(lp.MembershipType.Name)) or "None"
	local shortExec, fullExec = detectExecutorInfo()

	local bannerToken = "DM_HOME_BANNER_ANCHOR"
	tab:CreateText({ name = Config.HubName, text = bannerToken })

	tab:CreateText({
		name = "Welcome to Dev-Murder Archive",
		text = "Dev-Murder Explorer unifies 10 script aggregators, live session telemetry, an isolated "
			.. "command & backdoor console, and clean Forced Stop teardown in one streamlined hub. "
			.. "Good luck in your game! Scroll to the bottom of Home and enable Auto Load so "
			.. "Dev-Murder Archive launches automatically across sessions.",
	})

	local avatarToken = "DM_HOME_AVATAR_ANCHOR"
	tab:CreateText({ name = displayName, text = avatarToken })

	injectHomeGraphicBoxes(lp, bannerToken, avatarToken)

	if lp then
		safeCall(window, "Toast", {
			title    = displayName,
			subtitle = "Executor: " .. shortExec .. " • " .. tostring(accountDays) .. "d",
			avatar   = userId, duration = 4, position = "Top",
		})
	end

	tab:CreateDivider({ text = "Player & Executor Telemetry" })

	local statsRow = tab:CreateGroup({ direction = "row" })
	statsRow:CreateStat({ name = "Account Age", value = accountDays, suffix = " days", compact = true })
	statsRow:CreateStat({ name = "Server Players", value = Players and #Players:GetPlayers() or 1, compact = true })

	local gameName = "Loading..."
	local playerInfoText

	local function formatTelemetry()
		local c = lp and lp.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = (h and tostring(h.RigType.Name)) or "Unknown"
		return string.format(
			"Executed By: %s (@%s)\nUserId: %d | Membership: %s | Rig: %s\nExecutor: %s\n"
			.. "Account Age: %d days (%dy %dd) • Est. Created: %s\nExperience: %s (PlaceId: %d)\n"
			.. "Server JobId: %s\nExecuted At: %s",
			displayName, userName, userId, membership, r, fullExec,
			accountDays, accountYears, remDays, tostring(createdDateStr),
			gameName, game.PlaceId,
			tostring(game.JobId ~= "" and game.JobId or "Private/Studio"),
			os.date("%Y-%m-%d %H:%M:%S")
		)
	end

	playerInfoText = tab:CreateText({ name = "Session Profile", text = formatTelemetry() })

	ensureGameInfoAsync(function()
		if State.unloaded or not playerInfoText then
			return
		end
		gameName = (State.gameInfo.name and #State.gameInfo.name > 0)
			and State.gameInfo.name or ("PlaceId " .. tostring(game.PlaceId))
		safeCall(playerInfoText, "Set", formatTelemetry())
	end)

	tab:CreateButton({
		name = "Refresh Telemetry",
		callback = function()
			safeCall(playerInfoText, "Set", formatTelemetry())
			safeToast("Home", "Player telemetry refreshed", 2, Config.Icons.Check)
		end,
	})

	tab:CreateDivider({ text = "Dev-Murder Archive" })

	tab:CreateText({
		name = "Origins & Purpose",
		text = "Dev-Murder Archive (DM-Archive) was created to eliminate the clutter and fragmentation "
			.. "of Roblox script discovery. Instead of hopping across broken websites and unsafe loaders, "
			.. "DM-Archive unifies 10 public aggregators, execution telemetry, and clean script teardown "
			.. "inside a single streamlined workspace.",
	})

	tab:CreateText({
		name = "Why It Is Convenient",
		text = "From one sidebar you can inspect your active session profile, query 10 aggregators "
			.. "simultaneously with unified filters, bookmark favorites to your Quick List, audit "
			.. "client-visible RemoteEvents and ModuleScripts inside dev-murder-console, and launch "
			.. "trusted Remote Spies from Tools & Spies.",
	})

	tab:CreateText({
		name = "Safety & Forced Stop",
		text = "When an external script leaves behind GUIs, background tasks, or global variables, "
			.. "Forced Stop cleans tracked threads, connections, globals, and UI elements without killing "
			.. "your character — and can optionally rebuild your character skin in a single frame.",
	})

	tab:CreateDivider({ text = "Auto Load DM-Archive" })

	local autoLoadStatus = tab:CreateText({
		name = "Auto Load Status",
		text = State.autoLoadEnabled
			and (#State.autoLoadSource > 0 and "Active (autoexec + server teleport armed)" or "Enabled (set Hub Loader URL below)")
			or "Disabled — enable below to auto-launch DM-Archive.",
	})

	local autoLoadSourceInput = tab:CreateInput({
		name = "Hub Loader URL",
		value = State.autoLoadSource,
		placeholder = "https://... or loadstring(...)",
		clearOnFocus = false,
		forgetState = true,
		callback = function(text)
			State.autoLoadSource = trimString(text)
			if State.autoLoadEnabled then
				local wrote, tp = syncHubAutoLoadState(true, State.autoLoadSource)
				safeCall(autoLoadStatus, "Set", string.format("Active (autoexec=%s, teleport=%s)", tostring(wrote), tostring(tp)))
			else
				writeCacheFile(Config.AutoLoadUrlFile, State.autoLoadSource)
			end
		end,
	})

	tab:CreateToggle({
		name = "Auto Load Hub",
		description = "Automatically starts Dev-Murder Archive on launch & server teleports (does not run Quick List).",
		value = State.autoLoadEnabled,
		flag = "DMHomeAutoLoad",
		callback = function(val)
			local src = trimString(readInputSafe(autoLoadSourceInput, State.autoLoadSource))
			local wrote, tp = syncHubAutoLoadState(val == true, src)
			if val == true then
				if #src > 0 then
					safeCall(autoLoadStatus, "Set", string.format("Active (autoexec=%s, teleport=%s)", tostring(wrote), tostring(tp)))
					if not State.initializing then
						safeToast("Auto Load Armed", "DM-Archive will auto-start on launch & teleport", 3, Config.Icons.Check)
					end
				else
					safeCall(autoLoadStatus, "Set", "Enabled — paste Hub Loader URL above to arm autoexec/teleport.")
					if not State.initializing then
						safeToast("Auto Load Enabled", "Paste Hub Loader URL above", 3, Config.Icons.Check)
					end
				end
			else
				safeCall(autoLoadStatus, "Set", "Disabled — enable below to auto-launch DM-Archive.")
				if not State.initializing then
					safeToast("Auto Load Disabled", "Removed autoexec entry", 2, Config.Icons.Close)
				end
			end
		end,
	})
end

-- ============================================================================
-- 19. TAB 2: SEARCH (Zero Empty Slots, Exact Page Totals, Executable Only)
-- ============================================================================
scheduleSearchRefresh = function(opts, immediate)
	opts = opts or {}
	if State.unloaded or not State.ui.window or State.ui.window.unloaded then
		return
	end
	if immediate then
		State.search.debounceToken += 1
		fetchAndRenderUnifiedSearch(opts)
		return
	end
	State.search.debounceToken += 1
	local myDebounce = State.search.debounceToken
	task.delay(Config.SearchDebounce, function()
		if not State.unloaded and myDebounce == State.search.debounceToken then
			fetchAndRenderUnifiedSearch(opts)
		end
	end)
end

local function bindSlotFramesSynchronously(slots)
	local deadline = os.clock() + 1.5
	while os.clock() < deadline and not State.unloaded do
		local allBound = true
		for _, slot in ipairs(slots) do
			if not slot.frame then
				local _, cardFrame = findLabelAndCardInHubGuis(slot.token)
				if cardFrame then
					slot.frame = cardFrame
					pcall(function()
						cardFrame.Visible = false
					end)
				else
					allBound = false
				end
			end
		end
		if allBound then
			break
		end
		task.wait(0.05)
	end
	State.ui.slotsBound = true
end

local function buildSearchTab(window)
	local tab = window:CreateTab({ name = "Search", icon = Config.Icons.Search })
	State.ui.tabs.search = tab

	local statusHeader = tab:CreateText({
		name = "Search — Ready",
		text = "Querying active script aggregators...",
	})

	local queryDraft = State.search.query

	local qInput = tab:CreateInput({
		name = "Search Query",
		value = State.search.query,
		placeholder = "Name, PlaceId, key:no, ver:yes...",
		clearOnFocus = false,
		forgetState = true,
		callback = function(text)
			if State.isUpdatingSearchUI then return end
			queryDraft = trimString(tostring(text or ""))
			scheduleSearchRefresh({ query = queryDraft, page = 1 }, false)
		end,
	})

	tab:CreateDropdown({
		name = "Aggregator",
		options = Config.Aggregators,
		value = State.search.provider,
		forgetState = true,
		callback = function(selected)
			if State.isUpdatingSearchUI then return end
			State.search.provider = extractDropdownChoice(selected, "All 10 Aggregators")
			scheduleSearchRefresh({ query = trimString(readInputSafe(qInput, queryDraft)), page = 1 }, true)
		end,
	})

	local modeDrop = tab:CreateDropdown({
		name = "Key Filter",
		options = { "All Scripts", "No-Key Only", "Key Only" },
		value = filterModeToLabel(State.search.mode),
		forgetState = true,
		callback = function(selected)
			if State.isUpdatingSearchUI then return end
			State.search.mode = normalizeFilterModeChoice(extractDropdownChoice(selected, "All Scripts"))
			scheduleSearchRefresh({ query = trimString(readInputSafe(qInput, queryDraft)), page = 1 }, false)
		end,
	})

	tab:CreateDropdown({
		name = "Sort By",
		options = { "Accuracy", "Views", "Likes", "Newest", "Updated" },
		value = SortLabels[normalizeSortField(State.search.sortBy, "accuracy")] or "Accuracy",
		forgetState = true,
		callback = function(selected)
			if State.isUpdatingSearchUI then return end
			State.search.sortBy = normalizeSortField(extractDropdownChoice(selected, "Accuracy"), "accuracy")
			scheduleSearchRefresh({ query = trimString(readInputSafe(qInput, queryDraft)), page = 1 }, false)
		end,
	})

	local fRow1 = tab:CreateGroup({ direction = "row" })
	local strictTgl = fRow1:CreateToggle({
		name = "Strict Match", value = State.search.strict == true, forgetState = true,
		callback = function(v)
			if State.isUpdatingSearchUI then return end
			State.search.strict = (v == true)
			scheduleSearchRefresh({ page = 1 }, false)
		end,
	})
	local verTgl = fRow1:CreateToggle({
		name = "Verified Only", value = State.search.verifiedOnly == true, forgetState = true,
		callback = function(v)
			if State.isUpdatingSearchUI then return end
			State.search.verifiedOnly = (v == true)
			scheduleSearchRefresh({ page = 1 }, false)
		end,
	})

	local fRow2 = tab:CreateGroup({ direction = "row" })
	local patchTgl = fRow2:CreateToggle({
		name = "Hide Patched", value = State.search.excludePatched == true, forgetState = true,
		callback = function(v)
			if State.isUpdatingSearchUI then return end
			State.search.excludePatched = (v == true)
			scheduleSearchRefresh({ page = 1 }, false)
		end,
	})
	local univTgl = fRow2:CreateToggle({
		name = "Universal", value = State.search.universalOnly == true, forgetState = true,
		callback = function(v)
			if State.isUpdatingSearchUI then return end
			State.search.universalOnly = (v == true)
			scheduleSearchRefresh({ page = 1 }, false)
		end,
	})

	local gameTgl = tab:CreateToggle({
		name = "Current Game Only", value = State.search.currentGameOnly == true, forgetState = true,
		callback = function(v)
			if State.isUpdatingSearchUI then return end
			State.search.currentGameOnly = (v == true)
			ensureGameInfoAsync(function()
				scheduleSearchRefresh({ page = 1 }, false)
			end)
		end,
	})

	local actRow = tab:CreateGroup({ direction = "row" })
	actRow:CreateButton({
		name = "Search",
		callback = function()
			queryDraft = trimString(readInputSafe(qInput, queryDraft))
			State.search.cacheKey = ""
			scheduleSearchRefresh({ query = queryDraft, page = 1 }, true)
		end,
	})
	actRow:CreateButton({
		name = "Clear",
		callback = function()
			State.isUpdatingSearchUI = true
			queryDraft = ""
			State.search.query = ""
			State.search.mode = "all"
			State.search.strict = false
			State.search.verifiedOnly = false
			State.search.excludePatched = false
			State.search.universalOnly = false
			State.search.currentGameOnly = false
			safeCall(qInput, "Set", "", true)
			safeCall(modeDrop, "Set", "All Scripts", true)
			safeCall(strictTgl, "Set", false, true)
			safeCall(verTgl, "Set", false, true)
			safeCall(patchTgl, "Set", false, true)
			safeCall(univTgl, "Set", false, true)
			safeCall(gameTgl, "Set", false, true)
			State.isUpdatingSearchUI = false
			scheduleSearchRefresh({ query = "", page = 1 }, true)
		end,
	})
	actRow:CreateButton({
		name = "Stop All",
		callback = function()
			for sid in pairs(State.activeScripts) do
				forceStopExternalScript(sid, true)
			end
			closeAllTrackedExternalGuis()
			cleanupExternalCharacterMovers()
			if State.skinRebuildOnStop then
				task.spawn(refreshCharacterSkinOneFrame)
			end
			safeToast("Deep Stop All", "All tracked scripts cleaned", 2, Config.Icons.Close)
		end,
	})

	local topPageLabel = tab:CreateText({ name = "Page 1 / 1", text = "Exact total pages across matching scripts." })
	local topNav = tab:CreateGroup({ direction = "row" })
	topNav:CreateButton({
		name = "< Prev",
		callback = function()
			if State.search.page > 1 then
				scheduleSearchRefresh({ page = State.search.page - 1 }, true)
			else
				safeToast("Pagination", "Already on Page 1", 1.5)
			end
		end,
	})
	topNav:CreateButton({
		name = "Refresh",
		callback = function()
			State.search.cacheKey = ""
			scheduleSearchRefresh({ page = State.search.page }, true)
		end,
	})
	topNav:CreateButton({
		name = "Next >",
		callback = function()
			if State.search.page < State.search.totalPages then
				scheduleSearchRefresh({ page = State.search.page + 1 }, true)
			else
				safeToast("Pagination", "No further pages available", 1.5)
			end
		end,
	})

	tab:CreateDivider({ text = "Results" })

	local emptyNotice = tab:CreateText({
		name = "Status",
		text = "Loading scripts...",
	})

	local slots = {}
	for i = 1, Config.MaxPageSize do
		local token = "DM_SLOT_" .. tostring(i) .. "_" .. tostring(math.random(1000, 9999))
		local card = tab:CreateGroup({ direction = "column" })
		local infoText = card:CreateText({
			name = token,
			text = token,
		})
		local slot = { index = i, token = token, frame = nil, group = card, entry = nil, infoText = infoText, toggle = nil }
		slot.toggle = card:CreateToggle({
			name = "Execute / Stop",
			value = false, forgetState = true,
			callback = function(toggled)
				if State.unloaded or State.isUpdatingSearchUI or not slot.entry then
					return
				end
				local sid = tostring(slot.entry.id or slot.entry.title)
				if toggled then
					performExecute(slot.entry, { trackLifecycle = true })
				else
					forceStopExternalScript(sid, false)
				end
			end,
		})
		local row = card:CreateGroup({ direction = "row" })
		row:CreateButton({ name = "Run", callback = function()
			if slot.entry then performExecute(slot.entry, { trackLifecycle = true }) end
		end })
		row:CreateButton({ name = "Stop", callback = function()
			if slot.entry then forceStopExternalScript(tostring(slot.entry.id or slot.entry.title), false) end
		end })
		row:CreateButton({ name = "Quick +", callback = function()
			if slot.entry then addToQuickList(slot.entry) end
		end })
		row:CreateButton({ name = "Copy", callback = function()
			if slot.entry then copyToClipboard(resolveExecutableCode(slot.entry), slot.entry.title) end
		end })
		table.insert(slots, slot)
		if i % 5 == 0 then
			task.wait()
		end
	end

	bindSlotFramesSynchronously(slots)

	tab:CreateDivider({ text = "Page Navigation" })
	local botPageLabel = tab:CreateText({ name = "Page 1 / 1", text = "Navigation controls" })
	local botNav = tab:CreateGroup({ direction = "row" })
	botNav:CreateButton({
		name = "< Prev",
		callback = function()
			if State.search.page > 1 then
				scheduleSearchRefresh({ page = State.search.page - 1 }, true)
			else
				safeToast("Pagination", "Already on Page 1", 1.5)
			end
		end,
	})
	botNav:CreateButton({
		name = "Refresh",
		callback = function()
			State.search.cacheKey = ""
			scheduleSearchRefresh({ page = State.search.page }, true)
		end,
	})
	botNav:CreateButton({
		name = "Next >",
		callback = function()
			if State.search.page < State.search.totalPages then
				scheduleSearchRefresh({ page = State.search.page + 1 }, true)
			else
				safeToast("Pagination", "No further pages available", 1.5)
			end
		end,
	})

	State.ui.searchPool = {
		tab          = tab,
		statusHeader = statusHeader,
		emptyNotice  = emptyNotice,
		topPageLabel = topPageLabel,
		botPageLabel = botPageLabel,
		slots        = slots,
	}
end

local function updateSearchPoolUI(scripts)
	local pool = State.ui.searchPool
	if not pool then
		return
	end
	scripts = scripts or {}
	local page = State.search.page
	local totalPages = State.search.totalPages
	local pageLabel = string.format("Page %d / %d", page, totalPages)
	local modeNote = (State.search.provider == "All 10 Aggregators") and "All" or State.search.provider

	safeCall(pool.statusHeader, "SetTitle",
		string.format("Search (%s) — %s (%d shown)", modeNote, pageLabel, #scripts))
	safeCall(pool.statusHeader, "Set", truncateLabel(State.search.sourceLabel, 160))
	safeCall(pool.topPageLabel, "SetTitle", pageLabel)
	safeCall(pool.botPageLabel, "SetTitle", pageLabel)

	if #scripts == 0 then
		safeCall(pool.emptyNotice, "SetTitle", "No Results Found")
		safeCall(pool.emptyNotice, "Set", "No executable scripts matched your query or filters.")
	else
		safeCall(pool.emptyNotice, "SetTitle", string.format("Showing %d Script(s)", #scripts))
		safeCall(pool.emptyNotice, "Set", string.format("Buffered: %d | Page %d of %d", #State.search.buffer, page, totalPages))
	end

	State.isUpdatingSearchUI = true
	for i, slot in ipairs(pool.slots) do
		if not slot.frame then
			local _, cardFrame = findLabelAndCardInHubGuis(slot.token)
			if cardFrame then
				slot.frame = cardFrame
			end
		end
		local entry = scripts[i]
		if entry then
			slot.entry = entry
			local sid = tostring(entry.id or entry.title)
			safeCall(slot.infoText, "SetTitle",
				string.format("%d. [%s] %s", (page - 1) * State.pageSize + i, tostring(entry.provider or "Source"), truncateLabel(entry.title, 34)))
			safeCall(slot.infoText, "Set", formatScriptCardStats(entry))
			safeCall(slot.toggle, "Set", State.activeScripts[sid] ~= nil, true)
			if slot.frame then
				pcall(function() slot.frame.Visible = true end)
			end
		else
			slot.entry = nil
			safeCall(slot.toggle, "Set", false, true)
			if slot.frame then
				pcall(function() slot.frame.Visible = false end)
			else
				safeCall(slot.infoText, "SetTitle", "")
				safeCall(slot.infoText, "Set", "")
			end
		end
	end
	State.isUpdatingSearchUI = false
end

fetchAndRenderUnifiedSearch = function(opts)
	opts = opts or {}
	if State.unloaded or not State.ui.window or State.ui.window.unloaded then
		return
	end

	State.search.isLoading = true
	State.search.requestToken += 1
	local token = State.search.requestToken

	if opts.query ~= nil then
		State.search.query = trimString(tostring(opts.query))
	end
	if opts.page ~= nil then
		State.search.page = math.max(1, math.floor(tonumber(opts.page) or 1))
	end

	if State.ui.searchPool and State.ui.searchPool.statusHeader then
		safeCall(State.ui.searchPool.statusHeader, "SetTitle",
			string.format("Searching %s...", tostring(State.search.provider)))
	end

	task.spawn(function()
		local okExec, scripts, totalPages, stale, label, actualPage = pcall(executeMultiAggregatorSearch, State.search, token)
		if State.unloaded or token ~= State.search.requestToken then
			return
		end
		State.search.isLoading = false

		if not okExec then
			State.search.sourceLabel = "Search error: " .. tostring(scripts)
			State.search.totalPages  = 1
			State.search.page        = 1
			updateSearchPoolUI({})
			updateStatusIndicator()
			return
		end

		State.search.totalPages  = math.max(1, tonumber(totalPages) or 1)
		State.search.page        = math.clamp(tonumber(actualPage) or State.search.page, 1, State.search.totalPages)
		State.search.stale       = (stale == true)
		State.search.sourceLabel = tostring(label or "Done")
		State.search.lastResults = (type(scripts) == "table") and scripts or {}

		updateSearchPoolUI(State.search.lastResults)
		updateStatusIndicator()
	end)
end

-- ============================================================================
-- 20. TAB 3: QUICK LIST
-- ============================================================================
local function buildQuickListTab(window)
	local tab = window:CreateTab({ name = "Quick List", icon = Config.Icons.Quick })
	State.ui.tabs.quick = tab

	local listHeader = tab:CreateText({
		name = "Quick List (" .. tostring(#State.quickList) .. ")",
		text = "Saved scripts from Search and Tools & Spies.",
	})

	local quickDropdown = tab:CreateDropdown({
		name = "Saved Scripts",
		options = { "None" }, value = "None", forgetState = true,
		callback = function(selected)
			local label = extractDropdownChoice(selected, "")
			local idx = tonumber(string.match(label, "^(%d+)%."))
			if idx and idx >= 1 and idx <= #State.quickList then
				State.selectedQuickIndex = idx
				if refreshQuickListTab then
					refreshQuickListTab(true)
				end
			end
		end,
	})

	local detailText = tab:CreateText({ name = "Selected Script", text = "No script selected." })

	local row1 = tab:CreateGroup({ direction = "row" })
	row1:CreateButton({ name = "Run", callback = function()
		local entry = State.quickList[State.selectedQuickIndex]
		if entry then performExecute(entry, { trackLifecycle = true }) end
	end })
	row1:CreateButton({ name = "Stop", callback = function()
		local entry = State.quickList[State.selectedQuickIndex]
		if entry then forceStopExternalScript(tostring(entry.id or entry.title), false) end
	end })
	row1:CreateButton({ name = "Copy", callback = function()
		local entry = State.quickList[State.selectedQuickIndex]
		if entry then copyToClipboard(resolveExecutableCode(entry), entry.title) end
	end })
	row1:CreateButton({ name = "Del", callback = function()
		removeFromQuickListAt(State.selectedQuickIndex)
	end })

	local row2 = tab:CreateGroup({ direction = "row" })
	row2:CreateButton({ name = "Execute All", callback = function()
		for _, entry in ipairs(State.quickList) do
			performExecute(entry, { trackLifecycle = true })
		end
	end })
	row2:CreateButton({ name = "Clear All", callback = function()
		table.clear(State.quickList)
		State.selectedQuickIndex = 1
		saveQuickList()
		if refreshQuickListTab then refreshQuickListTab() end
		safeToast("Quick List", "Cleared all entries", 2, Config.Icons.Close)
	end })

	local overviewConsole = tab:CreateConsole({
		name = "Quick List Items", text = "-- Empty", height = 140, follow = false,
	})

	refreshQuickListTab = function(skipDropdownRefresh)
		if State.unloaded then
			return
		end
		State.selectedQuickIndex = math.clamp(State.selectedQuickIndex, 1, math.max(1, #State.quickList))
		safeCall(listHeader, "SetTitle", string.format("Quick List (%d)", #State.quickList))

		local opts, lines = {}, {}
		for i, entry in ipairs(State.quickList) do
			table.insert(opts, string.format("%d. %s", i, truncateLabel(entry.title, 28)))
			table.insert(lines, string.format("%d. [%s] %s", i,
				tostring(entry.provider or "Source"), tostring(entry.title or "Script")))
		end
		if #opts == 0 then
			opts = { "None" }
			lines = { "-- No scripts saved yet. Tap 'Quick +' on any script." }
		end

		if not skipDropdownRefresh then
			safeCall(quickDropdown, "Refresh", opts)
			safeCall(quickDropdown, "Set", opts[State.selectedQuickIndex] or opts[1], true)
		end

		local sel = State.quickList[State.selectedQuickIndex]
		if sel then
			safeCall(detailText, "SetTitle", truncateLabel(sel.title, 36))
			safeCall(detailText, "Set", string.format("Source: [%s] | Game: %s\nPreview: %s",
				tostring(sel.provider or "Source"),
				truncateLabel(sel.game or "Universal", 26),
				truncateLabel(sel.loadstring or "--", 70)))
		else
			safeCall(detailText, "SetTitle", "Selected Script")
			safeCall(detailText, "Set", "No script selected.")
		end
		safeCall(overviewConsole, "Set", table.concat(lines, "\n"))
	end

	State.ui.refreshQuickUI = refreshQuickListTab
end

-- ============================================================================
-- 21. TAB 4: dev-murder-console
-- ============================================================================
appendConsoleLine = function(msg)
	if State.unloaded or State.suppressLogEcho then
		return
	end
	local line = string.format("[%s] %s", formatClockTime(), tostring(msg))
	table.insert(State.console.lines, line)
	if #State.console.lines > Config.MaxConsoleLines then
		table.remove(State.console.lines, 1)
	end
	if not State.consolePaused and State.ui.elements.mainConsole then
		safeCall(State.ui.elements.mainConsole, "Append", line)
	end
end

local function formatPrintArgs(...)
	local n = select("#", ...)
	local parts = {}
	for i = 1, n do
		table.insert(parts, tostring(select(i, ...)))
	end
	return table.concat(parts, " ")
end

local function executeDevMurderCommand(rawCmd)
	local code = trimString(tostring(rawCmd or ""))
	if #code == 0 then
		return
	end
	State.suppressLogEcho = true
	appendConsoleLine("[dev-murder-console] > " .. truncateLabel(code, 90))
	State.suppressLogEcho = false

	local fn, err = loadstring(code)
	if type(fn) ~= "function" then
		fn, err = loadstring("return " .. code)
	end
	if type(fn) ~= "function" then
		appendConsoleLine("[COMPILE ERR] " .. tostring(err))
		return
	end

	local realGenv = (type(getgenv) == "function") and getgenv() or nil
	local cmdEnv = {}
	setmetatable(cmdEnv, {
		__index = function(_, k)
			if k == "print" then
				return function(...)
					appendConsoleLine("[PRINT] " .. formatPrintArgs(...))
				end
			elseif k == "warn" then
				return function(...)
					appendConsoleLine("[WARN] " .. formatPrintArgs(...))
				end
			end
			local okG, v = pcall(function()
				if type(getfenv) == "function" then
					local fenv = getfenv(0)
					if fenv and fenv[k] ~= nil then
						return fenv[k]
					end
				end
				if realGenv and realGenv[k] ~= nil then
					return realGenv[k]
				end
				return _G[k]
			end)
			return okG and v or nil
		end,
		__newindex = function(_, k, v)
			pcall(function()
				_G[k] = v
			end)
		end,
	})
	pcall(function()
		if type(setfenv) == "function" then
			setfenv(fn, cmdEnv)
		end
	end)

	local ok, res = pcall(fn)
	if not ok then
		appendConsoleLine("[RUNTIME ERR] " .. tostring(res))
	elseif res ~= nil then
		appendConsoleLine("[RETURN] " .. tostring(res))
	end
end

local function runDedicatedRequire(targetExpr)
	local expr = trimString(tostring(targetExpr or ""))
	if #expr == 0 then
		return
	end
	local inner = string.match(expr, "^require%s*%(%s*(.-)%s*%)%s*$") or expr
	local fn, err = loadstring("return require(" .. inner .. ")")
	if type(fn) ~= "function" then
		appendConsoleLine("[REQUIRE PARSE ERR] " .. tostring(err))
		return
	end
	local ok, res = pcall(fn)
	if ok then
		State.console.lastRequireResult = res
		appendConsoleLine("[REQUIRE OK] -> " .. tostring(res))
	else
		appendConsoleLine("[REQUIRE ERR] " .. tostring(res))
	end
end

local HighRiskRemoteKeywords = { "backdoor", "loadstring", "eval", "exploit", "inject", "server_exec" }
local GenericRemoteKeywords  = { "admin", "exec", "cmd", "server", "run", "ban", "kick" }

local function classifyRemoteSuspicion(inst)
	if not (inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst:IsA("UnreliableRemoteEvent")) then
		return nil
	end
	local n = string.lower(inst.Name)
	for _, kw in ipairs(HighRiskRemoteKeywords) do
		if string.find(n, kw, 1, true) then
			return "HIGH"
		end
	end
	for _, kw in ipairs(GenericRemoteKeywords) do
		if string.find(n, kw, 1, true) then
			return "GENERIC"
		end
	end
	return nil
end

local function scanClientRemotesModulesAndBackdoors()
	if State.unloaded then
		return
	end
	task.spawn(function()
		table.clear(State.console.scannedItems)
		table.clear(State.console.highRiskFound)
		table.clear(State.console.genericFound)

		local allLines, highLines, genLines = {}, {}, {}
		local roots = {}
		if ReplicatedStorage then table.insert(roots, ReplicatedStorage) end
		if StarterGui then table.insert(roots, StarterGui) end
		if StarterPlayer then table.insert(roots, StarterPlayer) end
		if Players and Players.LocalPlayer then
			local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if pg then table.insert(roots, pg) end
		end

		local visited = 0
		for _, root in ipairs(roots) do
			local okDesc, descendants = pcall(function()
				return root:GetDescendants()
			end)
			if okDesc and type(descendants) == "table" then
				for _, desc in ipairs(descendants) do
					visited += 1
					if desc:IsA("RemoteEvent") or desc:IsA("RemoteFunction") or desc:IsA("ModuleScript") then
						local entryText = string.format("[%s] %s", desc.ClassName, desc:GetFullName())
						table.insert(State.console.scannedItems, entryText)
						table.insert(allLines, entryText)
					end
					local risk = classifyRemoteSuspicion(desc)
					if risk == "HIGH" then
						local txt = string.format("[HIGH-RISK %s] %s", desc.ClassName, desc:GetFullName())
						table.insert(State.console.highRiskFound, txt)
						table.insert(highLines, txt)
					elseif risk == "GENERIC" then
						local txt = string.format("[GENERIC %s] %s", desc.ClassName, desc:GetFullName())
						table.insert(State.console.genericFound, txt)
						table.insert(genLines, txt)
					end
					if visited % 250 == 0 then
						task.wait()
						if State.unloaded then return end
					end
				end
			end
		end

		local highCnt = #highLines
		local genCnt  = #genLines
		local verdictText
		if highCnt > 0 then
			verdictText = string.format("BACKDOOR CHECK: HIGH-RISK (%d) | Generic (%d)", highCnt, genCnt)
		elseif genCnt > 0 then
			verdictText = string.format("BACKDOOR CHECK: NO HIGH-RISK | %d generic remote(s)", genCnt)
		else
			verdictText = "BACKDOOR CHECK: CLEAR — No suspicious remotes detected."
		end

		if State.ui.elements.backdoorStatus then
			safeCall(State.ui.elements.backdoorStatus, "Set", verdictText)
		end
		if State.ui.elements.scannerStatus then
			safeCall(State.ui.elements.scannerStatus, "Set",
				string.format("Scanned: %d Remotes/Modules | High-Risk: %d | Generic: %d", #allLines, highCnt, genCnt))
		end
		if State.ui.elements.remoteScannerConsole then
			local combined = { "-- " .. verdictText }
			for _, h in ipairs(highLines) do table.insert(combined, h) end
			for _, g in ipairs(genLines) do table.insert(combined, g) end
			for _, l in ipairs(allLines) do table.insert(combined, l) end
			safeCall(State.ui.elements.remoteScannerConsole, "Set", table.concat(combined, "\n"))
		end
		appendConsoleLine("[SCAN] " .. verdictText)
	end)
end

local function buildDevMurderConsoleTab(window)
	local tab = window:CreateTab({ name = "dev-murder-console", icon = Config.Icons.Console })
	State.ui.tabs.console = tab

	local consolePanel = tab:CreateConsole({
		name = "dev-murder-console Output",
		text = string.format("[%s] [dev-murder-console] Ready.", formatClockTime()),
		height = 165, follow = true, maxLines = Config.MaxConsoleLines,
	})
	State.ui.elements.mainConsole = consolePanel

	local loadStringDraft = ""
	local loadStringInput = tab:CreateInput({
		name = "Run Lua / Code", value = "",
		placeholder = "Paste loadstring(...) or Luau",
		clearOnFocus = false, forgetState = true,
		callback = function(text)
			loadStringDraft = tostring(text or "")
			executeDevMurderCommand(loadStringDraft)
		end,
	})

	local row = tab:CreateGroup({ direction = "row" })
	row:CreateButton({ name = "Run", callback = function()
		loadStringDraft = readInputSafe(loadStringInput, loadStringDraft)
		executeDevMurderCommand(loadStringDraft)
	end })
	row:CreateButton({ name = "Clear", callback = function()
		table.clear(State.console.lines)
		safeCall(consolePanel, "Clear")
	end })
	row:CreateToggle({ name = "Isolate Logs", value = true, forgetState = true,
		callback = function(v) State.isolateConsoleLogs = (v == true) end })

	local requireDraft = ""
	local requireInput = tab:CreateInput({
		name = "require() Path", value = "",
		placeholder = "game.ReplicatedStorage.Mod",
		clearOnFocus = false, forgetState = true,
		callback = function(text)
			requireDraft = tostring(text or "")
			runDedicatedRequire(requireDraft)
		end,
	})
	tab:CreateButton({
		name = "Run require()", callback = function()
			requireDraft = readInputSafe(requireInput, requireDraft)
			runDedicatedRequire(requireDraft)
		end,
	})

	tab:CreateDivider({ text = "Backdoor & Remote Scanner" })
	local backdoorStatus = tab:CreateText({ name = "Backdoor Status", text = "BACKDOOR CHECK: Pending scan..." })
	State.ui.elements.backdoorStatus = backdoorStatus

	local scannerStatus = tab:CreateText({ name = "Scanner Summary", text = "Scanning..." })
	State.ui.elements.scannerStatus = scannerStatus

	local scannerConsole = tab:CreateConsole({
		name = "Backdoor & Remote Output", text = "-- Scanning...", height = 140, follow = false,
	})
	State.ui.elements.remoteScannerConsole = scannerConsole

	local scanRow = tab:CreateGroup({ direction = "row" })
	scanRow:CreateButton({ name = "Scan Remotes", callback = scanClientRemotesModulesAndBackdoors })
	scanRow:CreateButton({
		name = "Copy",
		callback = function()
			local allSusp = {}
			for _, h in ipairs(State.console.highRiskFound) do table.insert(allSusp, h) end
			for _, g in ipairs(State.console.genericFound) do table.insert(allSusp, g) end
			local out = (#allSusp > 0) and table.concat(allSusp, "\n") or "No suspicious remotes detected."
			copyToClipboard(out, "Backdoor Scan Report")
		end,
	})

	task.defer(scanClientRemotesModulesAndBackdoors)

	if LogService then
		local conn = LogService.MessageOut:Connect(function(message, messageType)
			if State.unloaded or State.consolePaused or State.isolateConsoleLogs then
				return
			end
			local tag = (messageType == Enum.MessageType.MessageError) and "ERR"
				or ((messageType == Enum.MessageType.MessageWarning) and "WARN" or "OUT")
			appendConsoleLine(string.format("[%s] %s", tag, tostring(message)))
		end)
		registerConnection(conn)
	end
end

-- ============================================================================
-- 22. TAB 5: TOOLS & SPIES (Admin & Remote Spies Only)
-- ============================================================================
local function buildToolsAndSpiesTab(window)
	local tab = window:CreateTab({ name = "Tools & Spies", icon = Config.Icons.Tools })
	State.ui.tabs.tools = tab

	tab:CreateText({
		name = "Tools & Remote Spies",
		text = "Infinity Yield, Cobalt (Remote Spy), Hydroxide (Remote Spy) & SimpleSpy v3.",
	})

	tab:CreateButton({
		name = "Stop All Tools",
		callback = function()
			for _, item in ipairs(ToolsAndSpiesEntries) do
				if State.activeScripts[item.id] then
					forceStopExternalScript(item.id, true)
				end
			end
			safeToast("Tools & Spies", "Stopped active tools", 2, Config.Icons.Close)
		end,
	})

	tab:CreateDivider({ text = "Available Tools" })
	for _, item in ipairs(ToolsAndSpiesEntries) do
		local grp = tab:CreateGroup({ direction = "column" })
		grp:CreateText({ name = item.title, text = "Category: " .. tostring(item.scriptType) })
		local row = grp:CreateGroup({ direction = "row" })
		row:CreateButton({ name = "Run", callback = function()
			performExecute(item, { trackLifecycle = true })
		end })
		row:CreateButton({ name = "Stop", callback = function()
			forceStopExternalScript(item.id, false)
		end })
		row:CreateButton({ name = "Quick +", callback = function()
			addToQuickList(item)
		end })
		row:CreateButton({ name = "Copy", callback = function()
			copyToClipboard(resolveExecutableCode(item), item.title)
		end })
	end
end

-- ============================================================================
-- 23. TAB 6: SETTINGS & CREDITS (Theme Reactive Banner + API Key Guide)
-- ============================================================================
local function executeKillSwitch()
	if State.unloaded then
		return
	end
	State.unloaded = true
	State.search.requestToken += 1
	State.search.debounceToken += 1

	for scriptId in pairs(State.activeScripts) do
		forceStopExternalScript(scriptId, true)
	end
	table.clear(State.activeScripts)
	closeAllTrackedExternalGuis()
	cleanupExternalCharacterMovers()

	for gui in pairs(State.hubGuis) do
		pcall(function()
			if typeof(gui) == "Instance" then
				gui:Destroy()
			end
		end)
		State.hubGuis[gui] = nil
	end

	for idx, conn in ipairs(State.connections) do
		pcall(function()
			if typeof(conn) == "RBXScriptConnection" and conn.Connected then
				conn:Disconnect()
			end
		end)
		State.connections[idx] = nil
	end

	if State.ui.window and not State.ui.window.unloaded then
		safeCall(State.ui.window, "Unload")
	end
	table.clear(State.resolvedSourceCache)
	table.clear(State.placeNameCache)
	State.ui.searchPool = nil
	State.ui.banner     = nil
	State.ui.window     = nil
	State.ui.rayfield   = nil
end

local function buildSettingsAndCreditsTab(window)
	local tab = window:CreateTab({ name = "Settings & Credits", icon = Config.Icons.Settings })
	State.ui.tabs.settings = tab

	tab:CreateDropdown({
		name = "Theme",
		options = Config.Themes,
		value = Config.DefaultTheme,
		flag = "DMThemeSelection",
		callback = function(selected)
			State.currentTheme = extractDropdownChoice(selected, Config.DefaultTheme)
			safeCall(window, "ChangeTheme", State.currentTheme)
			applyBannerTheme(State.currentTheme)
			updateStatusIndicator()
		end,
	})

	tab:CreateSlider({
		name = "Per Page",
		range = { Config.MinPageSize, Config.MaxPageSize },
		increment = 5,
		value = Config.ScriptsPageSize,
		flag = "DMPageSize",
		callback = function(val, dragging)
			if dragging then
				return
			end
			local nextSize = math.clamp(tonumber(val) or Config.ScriptsPageSize, Config.MinPageSize, Config.MaxPageSize)
			if nextSize ~= State.pageSize then
				State.pageSize = nextSize
				State.search.cacheKey = ""
				scheduleSearchRefresh({ page = 1 }, true)
			end
		end,
	})

	tab:CreateToggle({
		name = "Skin Rebuild",
		description = "Hides and recomposes character skin in 1 frame on Forced Stop.",
		value = State.skinRebuildOnStop,
		flag = "DMSkinRebuildOnStop",
		callback = function(val)
			State.skinRebuildOnStop = (val == true)
		end,
	})

	tab:CreateButton({
		name = "Test Skin Rebuild",
		callback = function()
			refreshCharacterSkinOneFrame()
		end,
	})

	tab:CreateDivider({ text = "API Keys & How To Get Them" })

	tab:CreateText({
		name = "How To Get Aggregator API Keys",
		text = "• RScripts: Sign in on https://rscripts.net, then open https://rscripts.net/dashboard/api to create an API key (rsc_live_...) instantly.\n"
			.. "• ScriptRB: Sign in on https://scriptrb.com first, then visit https://api.scriptrb.com to retrieve your Bearer API key.\n"
			.. "• Archive URL: https://robloxscriptsarchive.xyz offers a free JSON API (no key required); paste its JSON endpoint below if you have one.\n"
			.. "• ScriptBlox, RoScripts, HaxHell, RobloxScripts & WeAreDevs work with no key. Key-gated providers stay skipped until configured.\n"
			.. "• Notice: Saved keys are stored locally in plain JSON (" .. Config.ProviderKeysFile .. ").",
	})

	local rscriptsKeyInput = tab:CreateInput({
		name = "RScripts Key",
		value = State.providerKeys.rscriptsApiKey,
		placeholder = "rsc_live_...",
		clearOnFocus = false, forgetState = true,
		callback = function(v) State.providerKeys.rscriptsApiKey = trimString(v) end,
	})
	local scriptrbKeyInput = tab:CreateInput({
		name = "ScriptRB Key",
		value = State.providerKeys.scriptrbApiKey,
		placeholder = "Bearer token...",
		clearOnFocus = false, forgetState = true,
		callback = function(v) State.providerKeys.scriptrbApiKey = trimString(v) end,
	})
	local archiveUrlInput = tab:CreateInput({
		name = "Archive URL",
		value = State.providerKeys.archiveCustomEndpoint,
		placeholder = "https://...",
		clearOnFocus = false, forgetState = true,
		callback = function(v) State.providerKeys.archiveCustomEndpoint = trimString(v) end,
	})

	local keyBtnRow = tab:CreateGroup({ direction = "row" })
	keyBtnRow:CreateButton({
		name = "Save Keys",
		callback = function()
			State.providerKeys.rscriptsApiKey        = trimString(readInputSafe(rscriptsKeyInput, State.providerKeys.rscriptsApiKey))
			State.providerKeys.scriptrbApiKey        = trimString(readInputSafe(scriptrbKeyInput, State.providerKeys.scriptrbApiKey))
			State.providerKeys.archiveCustomEndpoint = trimString(readInputSafe(archiveUrlInput, State.providerKeys.archiveCustomEndpoint))
			saveProviderKeys()
			State.search.cacheKey = ""
			table.clear(State.resolvedSourceCache)
			safeToast("Saved", "Keys updated & cache cleared", 2.5, Config.Icons.Check)
			scheduleSearchRefresh({ page = 1 }, true)
		end,
	})
	keyBtnRow:CreateButton({
		name = "Clear Cache",
		callback = function()
			State.search.cacheKey = ""
			table.clear(State.resolvedSourceCache)
			safeToast("Cache Cleared", "Refreshing search...", 2, Config.Icons.Check)
			scheduleSearchRefresh({ page = 1 }, true)
		end,
	})

	tab:CreateKeybind({
		name = "Toggle Key",
		value = Enum.KeyCode.RightShift,
		flag = "DMKeybindToggle",
		callback = function()
			if not State.unloaded and State.ui.window and not State.ui.window.unloaded then
				safeCall(window, "ToggleHide")
			end
		end,
	})

	tab:CreateButton({ name = "KILL SWITCH", callback = executeKillSwitch })

	tab:CreateDivider({ text = "Credits" })

	tab:CreateText({
		name = Config.Credits.Name .. " (" .. Config.Version .. ")",
		text = string.format("Author: %s\n10 Aggregators: %s\n%s",
			Config.Credits.Author, Config.Credits.AggregatorsList, Config.Credits.Notes),
	})
end

-- ============================================================================
-- 24. INITIALIZATION
-- ============================================================================
local function initializeHub()
	math.randomseed(os.clock() * 1e6 + tick())
	loadQuickList()
	loadProviderKeys()
	loadAutoLoadConfig()

	if Players and Players.LocalPlayer then
		local lp = Players.LocalPlayer
		if lp.Character then
			State.skinSnapshot = captureCharacterSkinSnapshot(lp.Character)
		end
		local charConn = lp.CharacterAdded:Connect(function(newChar)
			task.delay(0.6, function()
				if not State.unloaded and newChar and newChar.Parent then
					State.skinSnapshot = captureCharacterSkinSnapshot(newChar)
				end
			end)
		end)
		registerConnection(charConn)
	end

	local rfOk, Rayfield = pcall(function()
		return loadstring(game:HttpGet("https://sirius.menu/gen2"))()
	end)
	if not rfOk or type(Rayfield) ~= "table" or type(Rayfield.CreateWindow) ~= "function" then
		warn("[DM-Archive] Failed to load Rayfield Gen2.")
		return
	end
	State.ui.rayfield = Rayfield

	local preWindowGuis = snapshotExternalGuis()

	local winOk, window = pcall(function()
		return Rayfield:CreateWindow({
			name          = Config.HubName,
			subtitle      = Config.HubSubtitle,
			theme         = Config.DefaultTheme,
			locale        = "en",
			icon          = Config.Icons.Home,
			fallbackFont  = Enum.Font.Gotham,
			sidebarLayout = true,
			profile       = detectExecutorInfo() .. " • " .. Config.DefaultTheme,
			showName      = Config.CollapsedPillName,
			showIcon      = Config.Icons.Home,
			configuration = {
				autoSave = true, autoLoad = true, fileName = Config.ConfigFileName,
			},
		})
	end)
	if not winOk or not window then
		warn("[DM-Archive] Failed to create Rayfield window.")
		return
	end
	State.ui.window = window

	pcall(function()
		for _, c in ipairs(getAllGuiContainers()) do
			for _, child in ipairs(c:GetChildren()) do
				if child:IsA("ScreenGui") and (not preWindowGuis[child] or string.find(string.lower(child.Name), "rayfield", 1, true)) then
					registerHubGui(child, "RayfieldWindow")
				end
			end
			local conn = c.ChildAdded:Connect(function(child)
				if State.unloaded or not child:IsA("ScreenGui") then
					return
				end
				task.defer(function()
					if State.unloaded or not child.Parent or preWindowGuis[child] then
						return
					end
					if string.find(string.lower(child.Name), "rayfield", 1, true) then
						registerHubGui(child, "RayfieldChild")
					elseif os.clock() <= State.lastExecWindowEnd and State.lastExecId then
						trackExternalGui(child, State.lastExecTitle or "ExternalScript", State.lastExecId)
						local rec = State.activeScripts[State.lastExecId]
						if rec then
							table.insert(rec.instances, child)
						end
					end
				end)
			end)
			registerConnection(conn)
		end
	end)

	pcall(function()
		State.ui.tags.version = window:CreateTag({
			text = Config.Version, color = Color3.fromRGB(70, 150, 220), order = 1,
		})
		State.ui.tags.activeCount = window:CreateTag({
			text = "Active: 0", color = Color3.fromRGB(55, 180, 120), order = 2,
		})
		State.ui.tags.pageTag = window:CreateTag({
			text = "Pg 1/1", color = Color3.fromRGB(130, 120, 220), order = 3,
		})
	end)

	buildHomeTab(window)
	buildSearchTab(window)
	buildQuickListTab(window)
	buildDevMurderConsoleTab(window)
	buildToolsAndSpiesTab(window)
	buildSettingsAndCreditsTab(window)

	if refreshQuickListTab then
		refreshQuickListTab()
	end
	updateStatusIndicator()

	if State.autoLoadEnabled and #State.autoLoadSource > 0 then
		syncHubAutoLoadState(true, State.autoLoadSource)
	end

	State.initializing = false

	ensureGameInfoAsync(function()
		scheduleSearchRefresh({ page = 1 }, true)
	end)
end

initializeHub()
