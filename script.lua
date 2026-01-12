repeat task.wait() until game:IsLoaded()

-- SERVICES local Players = game:GetService("Players") local TweenService = game:GetService("TweenService") local RunService = game:GetService("RunService") local ReplicatedStorage = game:GetService("ReplicatedStorage") local TeleportService = game:GetService("TeleportService") local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer local Character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()

-- GLOBAL getgenv().AfuaHub = getgenv().AfuaHub or {} local H = getgenv().AfuaHub

-- Default settings H.Enabled = true H.AutoFarm = false H.AutoFarmMode = "Mobs" -- "Mobs", "Boss", "SeaBeast" H.TargetMob = "" -- tên mob (rỗng auto detect) H.MinLevel = 1 H.MaxLevel = 9999 H.AutoHaki = false H.AutoKen = false H.FastAttack = false H.AutoPickupDF = false H.ESPEnabled = false H.ESPMobs = true H.ESPPlayers = false H.ESPObjects = true H.AutoEquip = true H.WeaponPriority = {"Saber","Sword","Fruit","Pistol","Combat"} H.TeleportSpeed = 250 H.AntiAFK = true

-- UTILITIES local function safe_pcall(fn, ...) local ok, res = pcall(fn, ...) return ok, res end

local function getCharacter() return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait() end

local function getHumanoidRootPart(char) return char and char:FindFirstChild("HumanoidRootPart") end

local function EquipBest() if not H.AutoEquip then return end local char = getCharacter() if not char then return end for _, name in ipairs(H.WeaponPriority) do for _, tool in ipairs(LocalPlayer.Backpack:GetChildren()) do if tool:IsA("Tool") and string.find(tool.Name:lower(), name:lower()) then pcall(function() char.Humanoid:EquipTool(tool) end) return end end -- also check character tools for _, tool in ipairs(char:GetChildren()) do if tool:IsA("Tool") and string.find(tool.Name:lower(), name:lower()) then return end end end end

local function tpToPosition(pos) local char = getCharacter() local hrp = getHumanoidRootPart(char) if not hrp then return end local distance = (hrp.Position - pos).Magnitude local time = math.clamp(distance / H.TeleportSpeed, 0.05, 3) local tweenInfo = TweenService:Create(hrp, TweenInfo.new(time, Enum.EasingStyle.Linear), {CFrame = CFrame.new(pos)}) safe_pcall(function() tweenInfo:Play() end) end

-- ATTACK HELPERS local function activateTool() local char = getCharacter() if not char then return end for _, obj in ipairs(char:GetChildren()) do if obj:IsA("Tool") then safe_pcall(function() obj:Activate() end) end end end

local function remoteUse(name, ...) -- general helper for remote calls if known if ReplicatedStorage:FindFirstChild("Remotes") then local r = ReplicatedStorage:FindFirstChild("Remotes") if r:FindFirstChild(name) then local rem = r[name] if rem and rem.FireServer then safe_pcall(function() rem:FireServer(...) end) end if rem and rem.InvokeServer then safe_pcall(function() rem:InvokeServer(...) end) end end end end

-- AUTO HAKI / BUSO spawn(function() while true do task.wait(1) if H.AutoHaki then safe_pcall(function() if ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_") then ReplicatedStorage.Remotes.CommF_:InvokeServer("Buso") end end) end if H.AutoKen then safe_pcall(function() if ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("CommF_") then ReplicatedStorage.Remotes.CommF_:InvokeServer("Ken") end end) end end end)

-- FAST ATTACK LOOP RunService.RenderStepped:Connect(function() if H.FastAttack then safe_pcall(activateTool) end end)

-- ANTI AFK if H.AntiAFK then local vu = game:GetService("VirtualUser") game:GetService("Players").LocalPlayer.Idled:Connect(function() vu:Button2Down(Vector2.new(0,0), workspace.CurrentCamera.CFrame) wait(1) vu:Button2Up(Vector2.new(0,0), workspace.CurrentCamera.CFrame) end) end

-- SERVER HOP (simple: teleport to same place to get new server) local function serverHop() pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end) end

-- SEA BEAST DETECTION local function findSeaBeast() for _, v in pairs(workspace:GetChildren()) do if string.find(v.Name:lower(), "seabeast") or string.find(v.Name:lower(), "sea_beast") or string.find(v.Name:lower(), "sea-beast") then return v end end -- try searching enemies if workspace:FindFirstChild("Enemies") then for _, mob in pairs(workspace.Enemies:GetChildren()) do if string.find(mob.Name:lower(), "beast") then return mob end end end return nil end

-- AUTO FARM CORE spawn(function() while task.wait(0.6) do if H.AutoFarm and H.Enabled then local mobs = {} -- gather mobs if workspace:FindFirstChild("Enemies") then for _, mob in pairs(workspace.Enemies:GetChildren()) do if mob:FindFirstChild("HumanoidRootPart") and mob:FindFirstChild("Humanoid") then local hum = mob.Humanoid if hum.Health > 0 then local lvl = 0 if mob:FindFirstChild("Level") then lvl = mob.Level.Value or 0 end -- basic filters local nameMatch = (H.TargetMob=="" or string.find(mob.Name:lower(), H.TargetMob:lower())) if nameMatch and lvl >= H.MinLevel and lvl <= H.MaxLevel then table.insert(mobs, mob) end end end end end

-- special: SeaBeast mode
        if H.AutoFarmMode == "SeaBeast" then
            local sb = findSeaBeast()
            if sb and sb:FindFirstChild("HumanoidRootPart") then
                table.insert(mobs, sb)
            end
        end

        -- attack mobs
        for _, mob in ipairs(mobs) do
            if not H.AutoFarm then break end
            local hrp = mob:FindFirstChild("HumanoidRootPart")
            local hum = mob:FindFirstChild("Humanoid")
            if hrp and hum and hum.Health > 0 then
                -- teleport slightly above mob
                tpToPosition(hrp.Position + Vector3.new(0,12,0))
                EquipBest()
                -- attack loop
                repeat
                    if not H.AutoFarm then break end
                    -- try using known remotes
                    remoteUse("Damage", mob, 100)
                    activateTool()
                    -- try to reduce health locally (some executors allow)
                    pcall(function()
                        if hum and hum.Health > 0 then
                            hum:TakeDamage(5)
                        end
                    end)
                    task.wait(0.4)
                until not hum or hum.Health <= 0 or not H.AutoFarm
                task.wait(0.6)
            end
        end
    end
end

end)

-- AUTO PICKUP DEVIL FRUIT / CHEST spawn(function() while task.wait(1.5) do if H.AutoPickupDF then for _, obj in pairs(workspace:GetDescendants()) do if obj:IsA("Part") and obj.Name:lower():find("devil") or obj.Name:lower():find("fruit") then local pos = obj.Position or (obj:FindFirstChild("Handle") and obj.Handle.Position) if pos then tpToPosition(pos + Vector3.new(0,10,0)) end end end end end end)

-- ESP local ESPFolder = Instance.new("Folder", workspace) ESPFolder.Name = "AfuaHub_ESP"

local function createBillboard(parent, txt) local bill = Instance.new("BillboardGui") bill.Name = "AfuaESP" bill.Size = UDim2.new(0,120,0,40) bill.Adornee = parent bill.AlwaysOnTop = true bill.ExtentsOffset = Vector3.new(0,2,0) bill.Parent = parent local label = Instance.new("TextLabel", bill) label.Size = UDim2.new(1,1) label.BackgroundTransparency = 1 label.Text = txt label.TextScaled = true label.Font = Enum.Font.SourceSansBold return bill end

local function runESP() while task.wait(1) do if H.ESPEnabled then -- players if H.ESPPlayers then for _, pl in pairs(Players:GetPlayers()) do if pl ~= LocalPlayer and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") then if not pl.Character:FindFirstChild("AfuaESP") then local bill = createBillboard(pl.Character.HumanoidRootPart, pl.Name) bill.Name = "AfuaESP" end end end else -- remove player ESP for _, pl in pairs(Players:GetPlayers()) do if pl.Character and pl.Character:FindFirstChild("AfuaESP") then pl.Character:FindFirstChild("AfuaESP"):Destroy() end end end

-- mobs / objects
        if H.ESPMobs or H.ESPObjects then
            for _, obj in pairs(workspace:GetDescendants()) do
                if obj:IsA("Model") and obj:FindFirstChild("HumanoidRootPart") and obj ~= LocalPlayer.Character then
                    if H.ESPMobs and obj:FindFirstChild("Humanoid") then
                        if not obj:FindFirstChild("AfuaESP") then
                            createBillboard(obj.HumanoidRootPart, obj.Name).Name = "AfuaESP"
                        end
                    end
                elseif obj:IsA("Part") and (obj.Name:lower():find("fruit") or obj.Name:lower():find("chest") or obj.Name:lower():find("devil")) then
                    if H.ESPObjects then
                        if not obj:FindFirstChild("AfuaESP") then
                            createBillboard(obj, obj.Name).Name = "AfuaESP"
                        end
                    end
                end
            end
        end
    else
        -- clear ESP
        for _, v in pairs(workspace:GetDescendants()) do
            if v.Name == "AfuaESP" then
                v:Destroy()
            end
        end
    end
end

end spawn(runESP)

-- SIMPLE GUI (fallback lightweight) - avoids dependency problems on mobile local function buildSimpleGUI() local CoreGui = game:GetService("StarterGui") local ScreenGui = Instance.new("ScreenGui") ScreenGui.Name = "AfuaHubGUI" ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local Frame = Instance.new("Frame", ScreenGui)
Frame.Size = UDim2.new(0,300,0,380)
Frame.Position = UDim2.new(0, 0, 0.1, 0)
Frame.BackgroundTransparency = 0.15
Frame.BackgroundColor3 = Color3.fromRGB(30,30,30)

local title = Instance.new("TextLabel", Frame)
title.Size = UDim2.new(1,0,0,30)
title.BackgroundTransparency = 1
title.Text = "🔥 Afua Hub"
title.TextScaled = true
title.Font = Enum.Font.SourceSansBold

local y = 40
local function addToggle(text, flag)
    local lbl = Instance.new("TextLabel", Frame)
    lbl.Size = UDim2.new(1,0,0,24)
    lbl.Position = UDim2.new(0,0,0,y)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.SourceSans

    local btn = Instance.new("TextButton", Frame)
    btn.Size = UDim2.new(0,70,0,20)
    btn.Position = UDim2.new(1,-75,0,y+2)
    btn.Text = H[flag] and "ON" or "OFF"
    btn.MouseButton1Click:Connect(function()
        H[flag] = not H[flag]
        btn.Text = H[flag] and "ON" or "OFF"
    end)
    y = y + 28
end

addToggle("Auto Farm", "AutoFarm")
addToggle("Auto Haki", "AutoHaki")
addToggle("Auto Ken", "AutoKen")
addToggle("Fast Attack", "FastAttack")
addToggle("Auto Pickup DF", "AutoPickupDF")
addToggle("Auto Equip", "AutoEquip")
addToggle("ESP", "ESPEnabled")

local btnServerHop = Instance.new("TextButton", Frame)
btnServerHop.Size = UDim2.new(1, -10, 0, 30)
btnServerHop.Position = UDim2.new(0,5,0,y)
btnServerHop.Text = "Server Hop (Rejoin)"
btnServerHop.MouseButton1Click:Connect(function()
    serverHop()
end)
y = y + 36

local btnTeleportSea = Instance.new("TextButton", Frame)
btnTeleportSea.Size = UDim2.new(1, -10, 0, 30)
btnTeleportSea.Position = UDim2.new(0,5,0,y)
btnTeleportSea.Text = "Go Sea Beast"
btnTeleportSea.MouseButton1Click:Connect(function()
    local sb = findSeaBeast()
    if sb and sb:FindFirstChild("HumanoidRootPart") then
        tpToPosition(sb.HumanoidRootPart.Position + Vector3.new(0,15,0))
    else
        warn("Sea Beast not found")
    end
end)
y = y + 36

local closeBtn = Instance.new("TextButton", Frame)
closeBtn.Size = UDim2.new(1, -10, 0, 24)
closeBtn.Position = UDim2.new(0,5,0,y)
closeBtn.Text = "Close GUI"
closeBtn.MouseButton1Click:Connect(function()
    ScreenGui:Destroy()
end)

end

-- Try to load a more advanced UI library, fallback to simple GUI local function tryLoadUI() local ok, lib = pcall(function() return loadstring(game:HttpGet("https://raw.githubusercontent.com/xHeptc/Kavo-UI-Library/main/source.lua"))() end) if ok and lib then -- build a polished UI if library loaded local Window = lib.CreateLib("Afua Hub", "Ocean") local Main = Window:NewTab("Main"):NewSection("Auto") Main:NewToggle("Auto Farm", "Auto farm mobs/boss/sea", function(val) H.AutoFarm = val end) Main:NewToggle("Auto Haki", "Auto Buso", function(val) H.AutoHaki = val end) Main:NewToggle("Auto Ken", "Auto Ken", function(val) H.AutoKen = val end) Main:NewButton("Server Hop", "Teleport to get new server", serverHop) Main:NewButton("Go Sea Beast", "Teleport to detected Sea Beast", function() local sb = findSeaBeast() if sb and sb:FindFirstChild("HumanoidRootPart") then tpToPosition(sb.HumanoidRootPart.Position + Vector3.new(0,15,0)) else warn("Sea Beast not found") end end)

local Combat = Window:NewTab("Combat"):NewSection("Combat")
    Combat:NewToggle("Fast Attack", "Spam tool activate", function(val) H.FastAttack = val end)
    Combat:NewToggle("Auto Equip", "Auto equip best weapon", function(val) H.AutoEquip = val end)

    local Visual = Window:NewTab("Visual"):NewSection("ESP")
    Visual:NewToggle("Enable ESP", "ESP for mobs/items/players", function(val) H.ESPEnabled = val end)
    Visual:NewToggle("ESP Players", "Show player names", function(val) H.ESPPlayers = val end)
else
    buildSimpleGUI()
end

end

-- Run UI tryLoadUI()

print("[AfuaHub] Loaded - Full features available. Use responsibly.") -- END OF SCRIPT