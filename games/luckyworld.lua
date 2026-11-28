--[[ LUCKY WORLD standalone toolkit (separate from NEWTJ main.lua / Ant Evolution)
  Game: LuckyWorld CHRISTMAS LUCKY BLOCKS (voxel world, chunks 16x16)

  v0.1 = RECON ONLY. It does NOT mine, attack or move.
  It reads world data and logs the game's OWN outgoing remotes, so the real
  BreakBlock / AcceptBreakBlock / Attack / AttackMob arguments can be copied exactly.
  Mining is added in v0.2 once this log exists.

  Run:
    loadstring(game:HttpGet("https://raw.githubusercontent.com/dailizer33-cloud/NEWTJ/main/games/luckyworld.lua"))()
  Then within 60 seconds: mine 1 block, hit 1 mob, pick up 1 item.
  The log is printed and copied to the clipboard automatically after 60 s.

  Commands (global LW): LW.Help() LW.Recon() LW.Chunks() LW.SpyOn() LW.SpyOff() LW.Listen()
                        LW.Status() LW.Dump() LW.Shutdown()

  Known from the BlockInfo / ItemInfo console dump (2026-11-28):
    BlockInfo[Name] = { id, Name, drop, betterTool, toolRequire, toolLevelRequire, hardness, closeValue, ... }
    Air id = -1 (BlockChanged newId = -1 means the block was broken)
    DiamondLuckyBlock id 7, GoldLuckyBlock id 8 (drop = themselves, betterTool = pickaxe)
    Ore needs pickaxe level, e.g. GoldOre/SteelOre: stone, SapphireOre: ruby, RainbowiteOre: diamond, EmeraldOre: steel
    ItemInfo[Name] = { id, name, durability, level, tooltype, maxstack }   (e.g. RubyPickaxe id 42, level ruby)
    Workspace.Blocks holds one Folder per chunk, named "<chunkX>x<chunkZ>" (e.g. "-2x-2")
]]
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.LW and env.LW.Shutdown then pcall(env.LW.Shutdown) end

local LW = {
    Version = "0.1-recon",
    Conns = {},
    Log = {},
    LogMax = 400,
    Counters = {},
    World = {},      -- "x,y,z" -> block id (from BlockChanged)
    Breaks = {},     -- last OnBreakBlock events
    Changes = 0,
    spying = false,
    hooked = false,
    t0 = os.clock(),
    -- outgoing remotes in these folders are logged; noisy ones are ignored
    Watch = { GameRemotes = true, VisualRemotes = true },
    Ignore = { PlayersPosition = true, StartRecordingPos = true, ChangeNeckWeld = true },
}
env.LW = LW

local function fmt(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t == "string" then
        return string.format("%q", v)
    elseif t == "Vector3" then
        return string.format("Vector3(%.2f,%.2f,%.2f)", v.X, v.Y, v.Z)
    elseif t == "Instance" then
        return v:GetFullName()
    elseif t == "table" then
        if depth >= 2 then return "{...}" end
        local parts, n = {}, 0
        for k, x in pairs(v) do
            n = n + 1
            if n > 8 then parts[#parts + 1] = "..." break end
            parts[#parts + 1] = tostring(k) .. "=" .. fmt(x, depth + 1)
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return tostring(v)
end

local function log(line)
    local n = #LW.Log
    if n < LW.LogMax then
        LW.Log[n + 1] = line
        print(line)
    end
end

-- ---------------------------------------------------------------- spy
local oldNamecall
local function installHook()
    if LW.hooked then return true end
    if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then
        print("[LW] hookmetamethod not available in this executor: spy disabled")
        return false
    end
    local function handler(self, ...)
        local method = getnamecallmethod()
        if LW.spying and (method == "FireServer" or method == "InvokeServer") then
            local args = table.pack(...)
            pcall(function()
                local parent = self.Parent
                if parent and LW.Watch[parent.Name] and not LW.Ignore[self.Name] then
                    local parts = {}
                    for i = 1, args.n do parts[i] = fmt(args[i], 0) end
                    LW.Counters[self.Name] = (LW.Counters[self.Name] or 0) + 1
                    log(string.format("[LW SPY] t=%.2f %s:%s(%s)",
                        os.clock() - LW.t0, self.Name, method, table.concat(parts, ", ")))
                end
            end)
        end
        return oldNamecall(self, ...)
    end
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure and newcclosure(handler) or handler)
    LW.hooked = true
    return true
end

function LW.SpyOn()
    if installHook() then
        LW.spying = true
        log("[LW] spy ON (logging the game's own outgoing remotes)")
    end
end

function LW.SpyOff()
    LW.spying = false
    print("[LW] spy OFF")
end

-- ---------------------------------------------------------------- listen
function LW.Listen()
    local gr = RS:WaitForChild("GameRemotes", 10)
    local vr = RS:WaitForChild("VisualRemotes", 10)
    local function on(folder, name, cb)
        local r = folder and folder:FindFirstChild(name)
        if r and r:IsA("RemoteEvent") then
            LW.Conns[#LW.Conns + 1] = r.OnClientEvent:Connect(cb)
        else
            print("[LW] event not found: " .. name)
        end
    end
    -- BlockChanged = (chunkX, chunkZ, localX, y, localZ, newId, ...)  (verified against OnBreakBlock coords)
    on(vr, "BlockChanged", function(cx, cz, lx, y, lz, id, ...)
        LW.Changes = LW.Changes + 1
        if type(cx) == "number" and type(lx) == "number" and type(cz) == "number" and type(lz) == "number" then
            local wx, wz = cx * 16 + lx, cz * 16 + lz
            LW.World[wx .. "," .. tostring(y) .. "," .. wz] = id
            if LW.Changes <= 5 then
                log(string.format("[LW BLOCK] BlockChanged world=(%d,%s,%d) id=%s extraArgs=%d",
                    wx, tostring(y), wz, tostring(id), select("#", ...)))
            end
        end
    end)
    on(gr, "OnBreakBlock", function(who, x, y, z)
        LW.Breaks[#LW.Breaks + 1] = { who = who, x = x, y = y, z = z }
        if #LW.Breaks > 20 then table.remove(LW.Breaks, 1) end
        LW.Counters.OnBreakBlock = (LW.Counters.OnBreakBlock or 0) + 1
        if LW.Counters.OnBreakBlock <= 5 then
            log(string.format("[LW BLOCK] OnBreakBlock %s (%s,%s,%s)", tostring(who), tostring(x), tostring(y), tostring(z)))
        end
    end)
    on(gr, "MobKilled", function(...)
        LW.Counters.MobKilled = (LW.Counters.MobKilled or 0) + 1
        if LW.Counters.MobKilled <= 5 then
            local args = table.pack(...)
            local parts = {}
            for i = 1, args.n do parts[i] = fmt(args[i], 0) end
            log("[LW MOB] MobKilled(" .. table.concat(parts, ", ") .. ")")
        end
    end)
end

-- ---------------------------------------------------------------- recon
function LW.Recon()
    log("[LW] === RECON === PlaceId " .. tostring(game.PlaceId))
    for _, fname in ipairs({ "GameRemotes", "VisualRemotes" }) do
        local f = RS:FindFirstChild(fname)
        if f then
            local names = {}
            for _, r in ipairs(f:GetChildren()) do
                names[#names + 1] = r.Name .. ":" .. (r:IsA("RemoteFunction") and "F" or "E")
            end
            table.sort(names)
            log("[LW] " .. fname .. " = " .. table.concat(names, " "))
        end
    end
    local am = RS:FindFirstChild("AssetsMod")
    for _, mname in ipairs({ "BlockInfo", "ItemInfo" }) do
        local m = am and am:FindFirstChild(mname)
        if m then
            local ok, data = pcall(require, m)
            if ok and type(data) == "table" then
                local count, lucky = 0, {}
                for k, v in pairs(data) do
                    count = count + 1
                    local hay = tostring(k)
                    if type(v) == "table" then
                        for _, v2 in pairs(v) do
                            if type(v2) == "string" then hay = hay .. " " .. v2 end
                        end
                    end
                    if string.find(string.lower(hay), "lucky", 1, true) then lucky[#lucky + 1] = tostring(k) end
                end
                log(string.format("[LW] %s: %d entries, lucky keys: %s", mname, count,
                    table.concat(lucky, ",", 1, math.min(#lucky, 25))))
                local shown = 0
                for k, v in pairs(data) do
                    if shown >= 3 then break end
                    shown = shown + 1
                    log("[LW]   sample " .. tostring(k) .. " = " .. fmt(v, 0))
                end
            else
                log("[LW] cannot require " .. mname)
            end
        end
    end
    local blocks = workspace:FindFirstChild("Blocks")
    if blocks then
        local kids = blocks:GetChildren()
        local names = {}
        for i = 1, math.min(#kids, 5) do names[i] = kids[i].ClassName .. ":" .. kids[i].Name end
        log(string.format("[LW] Workspace.Blocks has %d children, e.g. %s", #kids, table.concat(names, " ")))
    end
    local char = LocalPlayer and LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root then
        local p = root.Position
        log(string.format("[LW] player at (%.1f, %.1f, %.1f)", p.X, p.Y, p.Z))
    end
end

-- Workspace.Blocks/<chunkX>x<chunkZ> folders: count block instances, find lucky blocks by name
function LW.Chunks()
    local blocks = workspace:FindFirstChild("Blocks")
    if not blocks then
        log("[LW] Workspace.Blocks not found")
        return
    end
    local folders = blocks:GetChildren()
    local total, byName, lucky = 0, {}, {}
    for _, chunk in ipairs(folders) do
        local kids = chunk:GetChildren()
        total = total + #kids
        for i = 1, #kids do
            local k = kids[i]
            byName[k.Name] = (byName[k.Name] or 0) + 1
            if #lucky < 12 and string.find(string.lower(k.Name), "lucky", 1, true) then
                local ok, p = pcall(function() return k:GetPivot().Position end)
                lucky[#lucky + 1] = string.format("%s/%s %s %s", chunk.Name, k.Name, k.ClassName,
                    ok and string.format("(%.1f,%.1f,%.1f)", p.X, p.Y, p.Z) or "")
            end
        end
    end
    log(string.format("[LW] chunks=%d block instances=%d", #folders, total))
    local arr = {}
    for name, n in pairs(byName) do arr[#arr + 1] = { name = name, n = n } end
    table.sort(arr, function(a, b) return a.n > b.n end)
    local top = {}
    for i = 1, math.min(#arr, 12) do top[i] = arr[i].name .. "=" .. arr[i].n end
    log("[LW] top block names: " .. table.concat(top, " "))
    log("[LW] lucky blocks listed: " .. #lucky)
    for _, l in ipairs(lucky) do log("[LW]   " .. l) end
    for _, chunk in ipairs(folders) do
        local k = chunk:GetChildren()[1]
        if k then
            local ok, p = pcall(function() return k:GetPivot().Position end)
            log(string.format("[LW] sample %s/%s %s %s", chunk.Name, k.Name, k.ClassName,
                ok and string.format("(%.1f,%.1f,%.1f)", p.X, p.Y, p.Z) or ""))
            break
        end
    end
end

-- ---------------------------------------------------------------- misc commands
function LW.Status()
    local parts = {}
    for k, v in pairs(LW.Counters) do parts[#parts + 1] = k .. "=" .. v end
    table.sort(parts)
    print(string.format("[LW] v%s spying=%s blockChanges=%d  %s",
        LW.Version, tostring(LW.spying), LW.Changes, table.concat(parts, " ")))
end

function LW.Dump()
    local text = table.concat(LW.Log, "\n")
    local copied = false
    if type(setclipboard) == "function" then copied = pcall(setclipboard, text) end
    print(string.format("[LW] dump: %d lines%s", #LW.Log, copied and " (copied to clipboard)" or ""))
    return text
end

function LW.Shutdown()
    LW.spying = false -- the __namecall hook stays installed but passes every call straight through
    for _, c in ipairs(LW.Conns) do pcall(function() c:Disconnect() end) end
    LW.Conns = {}
end

function LW.Help()
    print("[LW] LW.Recon() LW.Chunks() LW.SpyOn() LW.SpyOff() LW.Listen() LW.Status() LW.Dump() LW.Shutdown()")
end

-- ---------------------------------------------------------------- auto start
task.spawn(LW.Listen)
LW.Recon()
LW.Chunks()
LW.SpyOn()
task.delay(60, function()
    if env.LW == LW then LW.Dump() end
end)
print("[LW] ready: mine 1 block, hit 1 mob, pick up 1 item within 60 s (log is copied automatically)")
