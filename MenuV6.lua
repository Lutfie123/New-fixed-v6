--[[╔══════════════════════════════════════════════════╗║   💜  A M E T H Y S T   M E N U  💜            ║║   Sniper Arena  •  Mobile Edition  v6            ║║   Executor : Delta  (Android / iOS)              ║╠══════════════════════════════════════════════════╣║  v6 — Bug-Fixed & Enhanced                       ║║  🐛 Fixed: continue → if/end (Delta compat)     ║║  🐛 Fixed: ESPPool / applyAllHitboxes scoping   ║║  🐛 Fixed: Silent Aim only hooks LocalPlayer    ║║  🐛 Fixed: Speed slider scaling                 ║║  🐛 Fixed: Multi-line or chain parentheses      ║║  🐛 Fixed: Auto-Respawn fallback                ║║  🧹 Script Cleanup — safe re-execution          ║║  ✨ Kill Aura — auto fire nearby enemies        ║║  📊 FPS Counter HUD                             ║║  🎯 Aim Prediction — velocity-based lead        ║║  🌙 Fullbright — removes darkness               ║║  🔒 Anti-Fling protection                       ║╠══════════════════════════════════════════════════╣║  PERFORMANCE (kept from v4.1)                    ║║  ✅ Part Cache — zero FindFirstChild in loop    ║║  ✅ Split throttle — box 60 FPS, bones 30 FPS  ║║  ✅ No alloc in render loop                     ║╚══════════════════════════════════════════════════╝]]

-- ════════════════════════════════════════════════════════════
-- CLEANUP — safe re-execution
-- ════════════════════════════════════════════════════════════
if _G.__AmethystCleanup then
    pcall(_G.__AmethystCleanup)
    task.wait(0.3)
end

local _connections = {}
local _drawings    = {}

local function trackConnection(conn)
    _connections[#_connections + 1] = conn
    return conn
end

local function trackDrawing(d)
    _drawings[#_drawings + 1] = d
    return d
end

-- ════════════════════════════════════════════════════════════
-- SERVICES
-- ════════════════════════════════════════════════════════════
local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local Lighting    = game:GetService("Lighting")
local Camera      = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

-- ════════════════════════════════════════════════════════════
-- RAYFIELD
-- ════════════════════════════════════════════════════════════
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

-- ════════════════════════════════════════════════════════════
-- WINDOW
-- ════════════════════════════════════════════════════════════
local Window = Rayfield:CreateWindow({
    Name            = "💜  Amethyst  •  Sniper Arena",
    LoadingTitle    = "✦  A M E T H Y S T  ✦",
    LoadingSubtitle = "Mobile Edition  v6  |  Delta Executor",
    ConfigurationSaving = {
        Enabled    = true,
        FolderName = "AmethystSniperArena",
        FileName   = "Config_v6"
    },
    KeySystem = false,
})

-- ════════════════════════════════════════════════════════════
-- SETTINGS
-- ════════════════════════════════════════════════════════════
local S = {
    Aimbot       = false,
    AimbotSmooth = 3,
    AimPart      = "Head",
    AimPredict   = false,
    PredictScale = 0.12,
    FOV_Show     = false,
    FOV_Lock     = false,
    FOV_Radius   = 120,
    SilentAim    = false,
    TriggerBot   = false,
    KillAura     = false,
    KillAuraRange = 30,
    Hitbox       = false,
    HitboxScale  = 2,

    Wallhack     = false,
    ESP_Box      = false,
    ESP_Name     = false,
    ESP_Health   = false,
    ESP_Skeleton = false,
    ESP_Line     = false,
    ESP_Distance = false,
    VisCheck     = false,
    ESPColor     = Color3.fromRGB(180, 60, 255),
    Crosshair    = false,
    XH_Size      = 8,
    XH_Gap       = 4,
    Fullbright   = false,

    Radar        = false,
    RadarRange   = 120,
    RadarSize    = 130,

    NoRecoil   = false,
    NoSpread   = false,
    FastReload = false,

    Speed      = false,
    SpeedVal   = 5,
    Jump       = false,
    JumpVal    = 50,
    AutoStrafe = false,
    AntiAFK    = false,
    AutoRespawn = false,
    AntiFling  = false,

    FPSBoost       = false,
    DisableShadows = false,

    PlayerBotHUD = false,
    FPSCounter   = false,
}

-- ════════════════════════════════════════════════════════════
-- FORWARD DECLARATIONS
-- ════════════════════════════════════════════════════════════
local ESPPool   = {}
local PartCache = {}

-- ════════════════════════════════════════════════════════════
-- BONE TABLES
-- ════════════════════════════════════════════════════════════
local BONES_R6 = {
    {"Head","Torso"},
    {"Torso","Left Arm"},  {"Torso","Right Arm"},
    {"Torso","Left Leg"},  {"Torso","Right Leg"},
}
local BONES_R15 = {
    {"Head","UpperTorso"},
    {"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},  {"LeftUpperArm","LeftLowerArm"},
    {"UpperTorso","RightUpperArm"}, {"RightUpperArm","RightLowerArm"},
    {"LowerTorso","LeftUpperLeg"},  {"LeftUpperLeg","LeftLowerLeg"},
    {"LowerTorso","RightUpperLeg"}, {"RightUpperLeg","RightLowerLeg"},
}
local MAX_BONES = #BONES_R15

-- ════════════════════════════════════════════════════════════
-- PART CACHE
-- ════════════════════════════════════════════════════════════
local function buildPartCache(player)
    local char = player.Character
    if not char then PartCache[player] = nil return end

    local hum   = char:FindFirstChildOfClass("Humanoid")
    local head  = char:FindFirstChild("Head")
    local root  = char:FindFirstChild("HumanoidRootPart")
    local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")

    if not hum or not head or not root then
        PartCache[player] = nil
        return
    end

    local isR15     = char:FindFirstChild("UpperTorso") ~= nil
    local BONES     = isR15 and BONES_R15 or BONES_R6
    local boneParts = {}

    for _, pair in ipairs(BONES) do
        boneParts[#boneParts + 1] = {
            char:FindFirstChild(pair[1]),
            char:FindFirstChild(pair[2]),
        }
    end

    PartCache[player] = {
        hum       = hum,
        head      = head,
        root      = root,
        torso     = torso or root,
        boneParts = boneParts,
        numBones  = #boneParts,
    }
end

-- ════════════════════════════════════════════════════════════
-- HITBOX
-- ════════════════════════════════════════════════════════════
local headOriginalSizes = {}

local function applyHitbox(player)
    local pc = PartCache[player]
    if not pc or not pc.head then return end
    local head = pc.head
    if S.Hitbox then
        if not headOriginalSizes[player] then
            headOriginalSizes[player] = head.Size
        end
        local orig = headOriginalSizes[player]
        if orig then
            pcall(function()
                head.Size         = orig * S.HitboxScale
                head.Transparency = 0.85
                head.CanCollide   = false
            end)
        end
    else
        if headOriginalSizes[player] then
            pcall(function()
                head.Size         = headOriginalSizes[player]
                head.Transparency = 0
                head.CanCollide   = true
            end)
            headOriginalSizes[player] = nil
        end
    end
end

local function applyAllHitboxes()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            applyHitbox(p)
        end
    end
end

-- ════════════════════════════════════════════════════════════
-- TABS
-- ════════════════════════════════════════════════════════════
local CombatTab   = Window:CreateTab("🎯  Combat",     4483362458)
local VisualsTab  = Window:CreateTab("👁  Visuals",     4483362458)
local RadarTab    = Window:CreateTab("🗺  Radar",       4483362458)
local WeaponTab   = Window:CreateTab("🔫  Weapon",     4483362458)
local MovementTab = Window:CreateTab("🏃  Movement",   4483362458)
local PerfTab     = Window:CreateTab("⚡  Boost",      4483362458)

-- ════════════════════════════════════════════════════════════
-- COMBAT TAB
-- ════════════════════════════════════════════════════════════
CombatTab:CreateSection("◈  Aimbot")
CombatTab:CreateLabel("Auto-rotates camera to nearest visible enemy.")

CombatTab:CreateToggle({
    Name = "Aimbot  —  Auto Aim", CurrentValue = false,
    Callback = function(v)
        S.Aimbot = v
        Rayfield:Notify({
            Title   = v and "Aimbot ON" or "Aimbot OFF",
            Content = v and "Locking onto nearest enemy." or "Aimbot disabled.",
            Duration = 3,
        })
    end,
})

CombatTab:CreateSlider({
    Name = "Smoothness ( 1=snap  10=slow )",
    Range = {1, 10}, Increment = 1, CurrentValue = 3,
    Callback = function(v) S.AimbotSmooth = v end,
})

CombatTab:CreateDropdown({
    Name = "Aim Part",
    Options = {"Head", "Torso"},
    CurrentOption = {"Head"},
    MultipleOptions = false,
    Callback = function(v)
        S.AimPart = type(v) == "table" and v[1] or tostring(v)
    end,
})

CombatTab:CreateSection("◈  Aim Prediction")
CombatTab:CreateLabel("Leads targets based on movement velocity.")

CombatTab:CreateToggle({
    Name = "Aim Prediction", CurrentValue = false,
    Callback = function(v)
        S.AimPredict = v
        Rayfield:Notify({
            Title   = v and "Prediction ON" or "Prediction OFF",
            Content = v and "Leading targets by velocity." or "Disabled.",
            Duration = 3,
        })
    end,
})
CombatTab:CreateSlider({
    Name = "Prediction Scale",
    Range = {1, 30}, Increment = 1, CurrentValue = 12,
    Callback = function(v) S.PredictScale = v / 100 end,
})

CombatTab:CreateSection("◈  FOV")
CombatTab:CreateLabel("Visual ring + optional aimbot radius gate.")

CombatTab:CreateToggle({
    Name = "Show FOV Circle", CurrentValue = false,
    Callback = function(v) S.FOV_Show = v end,
})
CombatTab:CreateToggle({
    Name = "FOV Lock — Only Aim Inside Ring", CurrentValue = false,
    Callback = function(v) S.FOV_Lock = v end,
})
CombatTab:CreateSlider({
    Name = "FOV Radius (pixels)",
    Range = {40, 400}, Increment = 10, CurrentValue = 120,
    Callback = function(v) S.FOV_Radius = v end,
})

CombatTab:CreateSection("◈  Silent Aim")
CombatTab:CreateLabel("Snaps camera to target for 1 frame on fire.")

CombatTab:CreateToggle({
    Name = "Silent Aim", CurrentValue = false,
    Callback = function(v)
        S.SilentAim = v
        Rayfield:Notify({
            Title   = v and "Silent Aim ON" or "Silent Aim OFF",
            Content = v and "Camera snaps on fire then restores." or "Disabled.",
            Duration = 3,
        })
    end,
})

CombatTab:CreateSection("◈  Trigger & Kill Aura & Hitbox")

CombatTab:CreateToggle({
    Name = "Trigger Assist — Auto Fire", CurrentValue = false,
    Callback = function(v)
        S.TriggerBot = v
        Rayfield:Notify({
            Title   = v and "TriggerBot ON" or "TriggerBot OFF",
            Content = v and "Auto-fires on enemy hit." or "Disabled.",
            Duration = 3,
        })
    end,
})
CombatTab:CreateToggle({
    Name = "Kill Aura — Auto Fire Nearby", CurrentValue = false,
    Callback = function(v)
        S.KillAura = v
        Rayfield:Notify({
            Title   = v and "Kill Aura ON" or "Kill Aura OFF",
            Content = v and ("Auto-fires within " .. S.KillAuraRange .. " studs.") or "Disabled.",
            Duration = 3,
        })
    end,
})
CombatTab:CreateSlider({
    Name = "Kill Aura Range (studs)",
    Range = {10, 80}, Increment = 5, CurrentValue = 30,
    Callback = function(v) S.KillAuraRange = v end,
})
CombatTab:CreateToggle({
    Name = "Hitbox Expand — Big Head", CurrentValue = false,
    Callback = function(v)
        S.Hitbox = v
        applyAllHitboxes()
        Rayfield:Notify({
            Title   = v and "Hitbox ON" or "Hitbox OFF",
            Content = v and ("Head x" .. S.HitboxScale) or "Size restored.",
            Duration = 3,
        })
    end,
})
CombatTab:CreateSlider({
    Name = "Hitbox Scale",
    Range = {1, 8}, Increment = 1, CurrentValue = 2,
    Callback = function(v)
        S.HitboxScale = v
        if S.Hitbox then applyAllHitboxes() end
    end,
})

-- ════════════════════════════════════════════════════════════
-- VISUALS TAB
-- ════════════════════════════════════════════════════════════
VisualsTab:CreateSection("◈  Wallhack")
VisualsTab:CreateLabel("Highlight renders enemies through walls.")

VisualsTab:CreateToggle({
    Name = "Wallhack — See Through Walls", CurrentValue = false,
    Callback = function(v)
        S.Wallhack = v
        for _, esp in pairs(ESPPool) do
            if esp.highlight then esp.highlight.Enabled = v end
        end
        Rayfield:Notify({
            Title   = v and "Wallhack ON" or "Wallhack OFF",
            Content = v and "Enemies highlighted through walls." or "Disabled.",
            Duration = 3,
        })
    end,
})

VisualsTab:CreateSection("◈  ESP")
VisualsTab:CreateLabel("Box/Name/Health 60FPS • Skeleton 30FPS.")

VisualsTab:CreateToggle({
    Name = "Enemy Box", CurrentValue = false,
    Callback = function(v)
        S.ESP_Box = v
        if not v then for _, e in pairs(ESPPool) do e.box.Visible = false end end
    end,
})
VisualsTab:CreateToggle({
    Name = "Name Tag", CurrentValue = false,
    Callback = function(v)
        S.ESP_Name = v
        if not v then for _, e in pairs(ESPPool) do e.nameLabel.Visible = false end end
    end,
})
VisualsTab:CreateToggle({
    Name = "Health Bar", CurrentValue = false,
    Callback = function(v)
        S.ESP_Health = v
        if not v then
            for _, e in pairs(ESPPool) do
                e.healthBg.Visible  = false
                e.healthBar.Visible = false
            end
        end
    end,
})
VisualsTab:CreateToggle({
    Name = "Skeleton", CurrentValue = false,
    Callback = function(v)
        S.ESP_Skeleton = v
        if not v then
            for _, e in pairs(ESPPool) do
                for _, b in ipairs(e.bones) do b.Visible = false end
            end
        end
    end,
})
VisualsTab:CreateToggle({
    Name = "Tracer Line", CurrentValue = false,
    Callback = function(v)
        S.ESP_Line = v
        if not v then for _, e in pairs(ESPPool) do e.tracer.Visible = false end end
    end,
})
VisualsTab:CreateToggle({
    Name = "Distance Tag", CurrentValue = false,
    Callback = function(v)
        S.ESP_Distance = v
        if not v then for _, e in pairs(ESPPool) do e.distLabel.Visible = false end end
    end,
})
VisualsTab:CreateToggle({
    Name = "Visible Check — Hide ESP Through Walls", CurrentValue = false,
    Callback = function(v) S.VisCheck = v end,
})

VisualsTab:CreateSection("◈  Colour")

VisualsTab:CreateColorPicker({
    Name  = "ESP Colour",
    Color = Color3.fromRGB(180, 60, 255),
    Callback = function(color)
        S.ESPColor = color
        for _, esp in pairs(ESPPool) do
            esp.box.Color     = color
            esp.tracer.Color  = Color3.new(color.R * 0.85, color.G * 0.85, color.B * 0.85)
            esp.nameLabel.Color = Color3.new(
                math.min(color.R + 0.15, 1),
                math.min(color.G + 0.15, 1),
                math.min(color.B + 0.15, 1)
            )
            for _, bone in ipairs(esp.bones) do bone.Color = color end
            esp.radarDot.Color = color
        end
    end,
})

VisualsTab:CreateSection("◈  Crosshair")

VisualsTab:CreateToggle({
    Name = "Crosshair", CurrentValue = false,
    Callback = function(v) S.Crosshair = v end,
})
VisualsTab:CreateSlider({
    Name = "Crosshair Line Length",
    Range = {4, 20}, Increment = 1, CurrentValue = 8,
    Callback = function(v) S.XH_Size = v end,
})
VisualsTab:CreateSlider({
    Name = "Crosshair Gap",
    Range = {0, 10}, Increment = 1, CurrentValue = 4,
    Callback = function(v) S.XH_Gap = v end,
})

VisualsTab:CreateSection("◈  Fullbright")

VisualsTab:CreateToggle({
    Name = "Fullbright — Remove Darkness", CurrentValue = false,
    Callback = function(v)
        S.Fullbright = v
        pcall(function()
            if v then
                Lighting.Brightness    = 2
                Lighting.ClockTime     = 14
                Lighting.FogEnd        = 100000
                Lighting.GlobalShadows = false
                for _, eff in ipairs(Lighting:GetChildren()) do
                    if eff:IsA("BloomEffect") or eff:IsA("BlurEffect")
                        or eff:IsA("ColorCorrectionEffect") or eff:IsA("DepthOfFieldEffect")
                        or eff:IsA("SunRaysEffect") then
                        eff.Enabled = false
                    end
                end
                for _, eff in ipairs(Camera:GetChildren()) do
                    if eff:IsA("BloomEffect") or eff:IsA("BlurEffect")
                        or eff:IsA("ColorCorrectionEffect") or eff:IsA("DepthOfFieldEffect")
                        or eff:IsA("SunRaysEffect") then
                        eff.Enabled = false
                    end
                end
            else
                Lighting.Brightness    = 1
                Lighting.ClockTime     = 14
                Lighting.FogEnd        = 10000
                Lighting.GlobalShadows = true
                for _, eff in ipairs(Lighting:GetChildren()) do
                    if eff:IsA("BloomEffect") or eff:IsA("BlurEffect")
                        or eff:IsA("ColorCorrectionEffect") or eff:IsA("DepthOfFieldEffect")
                        or eff:IsA("SunRaysEffect") then
                        eff.Enabled = true
                    end
                end
                for _, eff in ipairs(Camera:GetChildren()) do
                    if eff:IsA("BloomEffect") or eff:IsA("BlurEffect")
                        or eff:IsA("ColorCorrectionEffect") or eff:IsA("DepthOfFieldEffect")
                        or eff:IsA("SunRaysEffect") then
                        eff.Enabled = true
                    end
                end
            end
        end)
        Rayfield:Notify({
            Title   = v and "Fullbright ON" or "Fullbright OFF",
            Content = v and "All darkness removed." or "Lighting restored.",
            Duration = 3,
        })
    end,
})

VisualsTab:CreateSection("◈  HUD")

VisualsTab:CreateToggle({
    Name = "Player / Bot Counter HUD", CurrentValue = false,
    Callback = function(v)
        S.PlayerBotHUD = v
    end,
})

VisualsTab:CreateToggle({
    Name = "FPS Counter HUD", CurrentValue = false,
    Callback = function(v)
        S.FPSCounter = v
    end,
})

-- ════════════════════════════════════════════════════════════
-- RADAR TAB
-- ════════════════════════════════════════════════════════════
RadarTab:CreateSection("◈  2D Radar")
RadarTab:CreateLabel("Mini-map rotated to match camera direction.")

RadarTab:CreateToggle({
    Name = "Enable Radar", CurrentValue = false,
    Callback = function(v)
        S.Radar = v
        Rayfield:Notify({
            Title   = v and "Radar ON" or "Radar OFF",
            Content = v and "Mini-map active." or "Radar hidden.",
            Duration = 3,
        })
    end,
})
RadarTab:CreateSlider({
    Name = "Detection Range (studs)",
    Range = {40, 300}, Increment = 10, CurrentValue = 120,
    Callback = function(v) S.RadarRange = v end,
})
RadarTab:CreateSlider({
    Name = "Radar Size (pixels)",
    Range = {80, 200}, Increment = 10, CurrentValue = 130,
    Callback = function(v) S.RadarSize = v end,
})

-- ════════════════════════════════════════════════════════════
-- WEAPON TAB
-- ════════════════════════════════════════════════════════════
WeaponTab:CreateSection("◈  Weapon Modifiers")

WeaponTab:CreateToggle({ Name = "No Recoil",   CurrentValue = false, Callback = function(v) S.NoRecoil   = v end })
WeaponTab:CreateToggle({ Name = "No Spread",   CurrentValue = false, Callback = function(v) S.NoSpread   = v end })
WeaponTab:CreateToggle({ Name = "Fast Reload", CurrentValue = false, Callback = function(v) S.FastReload = v end })

-- ════════════════════════════════════════════════════════════
-- MOVEMENT TAB
-- ════════════════════════════════════════════════════════════
MovementTab:CreateSection("◈  Movement")

MovementTab:CreateToggle({ Name = "Speed Boost", CurrentValue = false, Callback = function(v) S.Speed = v end })
MovementTab:CreateSlider({
  Name = "Speed Value",
  Range = {1, 10}, Increment = 1, CurrentValue = 5,
  Callback = function(v) S.SpeedVal = v end,
})
MovementTab:CreateToggle({ Name = "Jump Boost", CurrentValue = false, Callback = function(v) S.Jump = v end })
MovementTab:CreateSlider({
  Name = "Jump Power",
  Range = {50, 80}, Increment = 1, CurrentValue = 50,
  Callback = function(v) S.JumpVal = v end,
})
MovementTab:CreateToggle({ Name = "Auto Strafe", CurrentValue = false, Callback = function(v) S.AutoStrafe = v end })

MovementTab:CreateSection("◈  Utility")

MovementTab:CreateToggle({
  Name = "Anti-AFK — Prevent Kick", CurrentValue = false,
  Callback = function(v)
      S.AntiAFK = v
      Rayfield:Notify({
          Title   = v and "Anti-AFK ON" or "Anti-AFK OFF",
          Content = v and "Tiny jump every 55 seconds." or "Disabled.",
          Duration = 3,
      })
  end,
})
MovementTab:CreateToggle({
  Name = "Auto-Respawn", CurrentValue = false,
  Callback = function(v)
      S.AutoRespawn = v
      Rayfield:Notify({
          Title   = v and "Auto-Respawn ON" or "Auto-Respawn OFF",
          Content = v and "Will respawn after death." or "Disabled.",
          Duration = 3,
      })
  end,
})
MovementTab:CreateToggle({
  Name = "Anti-Fling", CurrentValue = false,
  Callback = function(v)
      S.AntiFling = v
      Rayfield:Notify({
          Title   = v and "Anti-Fling ON" or "Anti-Fling OFF",
          Content = v and "Velocity clamped." or "Disabled.",
          Duration = 3,
      })
  end,
})

-- ════════════════════════════════════════════════════════════
-- BOOST TAB
-- ════════════════════════════════════════════════════════════
PerfTab:CreateSection("◈  Performance")

PerfTab:CreateToggle({
  Name = "FPS Boost — Minimum Graphics", CurrentValue = false,
  Callback = function(v)
      S.FPSBoost = v
      pcall(function()
          settings().Rendering.QualityLevel =
              v and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic
      end)
      Rayfield:Notify({
          Title   = v and "FPS Boost ON" or "Quality Restored",
          Content = v and "Graphics at minimum." or "Graphics set to Auto.",
          Duration = 3,
      })
  end,
})
PerfTab:CreateToggle({
  Name = "Disable Shadows", CurrentValue = false,
  Callback = function(v)
      S.DisableShadows = v
      pcall(function()
          workspace.GlobalShadows = not v
          Lighting.GlobalShadows  = not v
      end)
  end,
})
PerfTab:CreateToggle({
  Name = "Remove Surface Decorations", CurrentValue = false,
  Callback = function(v)
      if v then
          for _, obj in ipairs(workspace:GetDescendants()) do
              if obj:IsA("SurfaceAppearance") or obj:IsA("SpecialMesh") then
                  pcall(function() obj.Parent = nil end)
              end
          end
          Rayfield:Notify({ Title = "Done", Content = "Decorations cleared.", Duration = 3 })
      end
  end,
})
PerfTab:CreateButton({
  Name = "Clear Decals & Textures",
  Callback = function()
      local n = 0
      for _, obj in ipairs(workspace:GetDescendants()) do
          if obj:IsA("Decal") or obj:IsA("Texture") then
              pcall(function() obj:Destroy() n = n + 1 end)
          end
      end
      Rayfield:Notify({ Title = "Done", Content = n .. " decal(s) removed.", Duration = 3 })
  end,
})

-- ════════════════════════════════════════════════════════════
-- ESP — HIGHLIGHT FACTORY
-- ════════════════════════════════════════════════════════════
local function makeHighlight(char)
  local hl = Instance.new("Highlight")
  hl.Name                = "AmethystWallhack"
  hl.FillColor           = S.ESPColor
  hl.OutlineColor        = Color3.fromRGB(255, 255, 255)
  hl.FillTransparency    = 0.4
  hl.OutlineTransparency = 0
  hl.DepthMode           = Enum.HighlightDepthMode.AlwaysOnTop
  hl.Enabled             = S.Wallhack
  hl.Parent              = char
  return hl
end

-- ════════════════════════════════════════════════════════════
-- ESP — CREATE / REMOVE
-- ════════════════════════════════════════════════════════════
local function createESPForPlayer(player)
  if ESPPool[player] then return end
  local c = S.ESPColor

  local box = trackDrawing(Drawing.new("Square"))
  box.Visible = false; box.Color = c; box.Thickness = 1.5; box.Filled = false

  local tracer = trackDrawing(Drawing.new("Line"))
  tracer.Visible = false
  tracer.Color   = Color3.new(c.R * 0.85, c.G * 0.85, c.B * 0.85)
  tracer.Thickness = 1

  local distLabel = trackDrawing(Drawing.new("Text"))
  distLabel.Visible = false; distLabel.Color = Color3.fromRGB(255, 230, 80)
  distLabel.Size = 13; distLabel.Outline = true; distLabel.Center = true

  local nameLabel = trackDrawing(Drawing.new("Text"))
  nameLabel.Visible = false
  nameLabel.Color   = Color3.new(math.min(c.R+0.15,1), math.min(c.G+0.15,1), math.min(c.B+0.15,1))
  nameLabel.Size = 13; nameLabel.Outline = true; nameLabel.Center = true
  nameLabel.Text = player.Name

  local healthBg = trackDrawing(Drawing.new("Square"))
  healthBg.Visible = false; healthBg.Color = Color3.fromRGB(15, 15, 15)
  healthBg.Filled = true; healthBg.Thickness = 1

  local healthBar = trackDrawing(Drawing.new("Square"))
  healthBar.Visible = false; healthBar.Color = Color3.fromRGB(50, 255, 80)
  healthBar.Filled = true; healthBar.Thickness = 1

  local bones = {}
  for i = 1, MAX_BONES do
      local b = trackDrawing(Drawing.new("Line"))
      b.Visible = false; b.Color = c; b.Thickness = 1.2
      bones[i] = b
  end

  local radarDot = trackDrawing(Drawing.new("Circle"))
  radarDot.Radius = 4; radarDot.Filled = true
  radarDot.Color  = c; radarDot.Visible = false

  local highlight = nil
  if player.Character then
      pcall(function() highlight = makeHighlight(player.Character) end)
  end

  ESPPool[player] = {
      box       = box,       tracer    = tracer,
      distLabel = distLabel, nameLabel = nameLabel,
      healthBg  = healthBg,  healthBar = healthBar,
      bones     = bones,     highlight = highlight,
      radarDot  = radarDot,
  }
end

local function removeESPForPlayer(player)
  local esp = ESPPool[player]
  if not esp then return end
  local function rm(o) pcall(function() o:Remove() end) end
  rm(esp.box); rm(esp.tracer); rm(esp.distLabel); rm(esp.nameLabel)
  rm(esp.healthBg); rm(esp.healthBar); rm(esp.radarDot)
  for _, b in ipairs(esp.bones) do rm(b) end
  if esp.highlight then pcall(function() esp.highlight:Destroy() end) end
  ESPPool[player]  = nil
  PartCache[player] = nil
end

-- ════════════════════════════════════════════════════════════
-- CLEANUP FUNCTION (for re-execution)
-- ════════════════════════════════════════════════════════════
_G.__AmethystCleanup = function()
  for _, conn in ipairs(_connections) do
      pcall(function() conn:Disconnect() end)
  end
  for _, d in ipairs(_drawings) do
      pcall(function() d:Remove() end)
  end
  for player, esp in pairs(ESPPool) do
      pcall(function()
          if esp.highlight then esp.highlight:Destroy() end
      end)
  end
  ESPPool   = {}
  PartCache = {}
  _G.__AmethystTarget = nil
end

-- ════════════════════════════════════════════════════════════
-- SILENT AIM HOOK — LOCAL PLAYER TOOLS ONLY
-- ════════════════════════════════════════════════════════════
local function setupSilentAimForTool(tool)
  trackConnection(tool.Activated:Connect(function()
      if not S.SilentAim then return end
      local tgt = _G.__AmethystTarget
      if not tgt then return end
      local pc = PartCache[tgt]
      if not pc then return end
      local aimPart = (S.AimPart == "Torso") and pc.torso or pc.head
      if not aimPart then return end
      local saved = Camera.CFrame
      Camera.CFrame = CFrame.new(Camera.CFrame.Position, aimPart.Position)
      task.defer(function()
          Camera.CFrame = saved
      end)
  end))
end

-- ════════════════════════════════════════════════════════════
-- CHARACTER HOOK
-- ════════════════════════════════════════════════════════════
local function onCharacterAdded(player, char)
  headOriginalSizes[player] = nil
  task.wait(0.5)
  buildPartCache(player)

  local esp = ESPPool[player]
  if esp then
      if esp.highlight then pcall(function() esp.highlight:Destroy() end) end
      pcall(function() esp.highlight = makeHighlight(char) end)
  end

  -- Only hook tools on LocalPlayer for silent aim
  if player == LocalPlayer then
      for _, obj in ipairs(char:GetChildren()) do
          if obj:IsA("Tool") then setupSilentAimForTool(obj) end
      end
      trackConnection(char.ChildAdded:Connect(function(obj)
          if obj:IsA("Tool") then setupSilentAimForTool(obj) end
      end))
  end

  task.wait(0.5)
  if S.Hitbox and player ~= LocalPlayer then
      applyHitbox(player)
  end
end

local function hookPlayer(player)
  if player.Character then
      task.spawn(function()
          task.wait(0.5)
          buildPartCache(player)
      end)
  end
  trackConnection(player.CharacterAdded:Connect(function(char)
      onCharacterAdded(player, char)
  end))
end

-- Auto-Respawn
trackConnection(LocalPlayer.CharacterRemoving:Connect(function()
  if not S.AutoRespawn then return end
  task.wait(2)
  pcall(function()
      -- Try remotes first
      for _, remote in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
          if remote:IsA("RemoteEvent") then
              local n = remote.Name:lower()
              if n:find("respawn") or n:find("spawn") then
                  pcall(function() remote:FireServer() end)
              end
          end
      end
      -- Fallback
      pcall(function() LocalPlayer:LoadCharacter() end)
  end)
end))

-- Init existing players
for _, player in ipairs(Players:GetPlayers()) do
  if player ~= LocalPlayer then
      createESPForPlayer(player)
      hookPlayer(player)
  end
end
hookPlayer(LocalPlayer)

trackConnection(Players.PlayerAdded:Connect(function(player)
  if player == LocalPlayer then return end
  task.wait(0.5)
  createESPForPlayer(player)
  hookPlayer(player)
end))
trackConnection(Players.PlayerRemoving:Connect(function(player)
  removeESPForPlayer(player)
  headOriginalSizes[player] = nil
  PartCache[player] = nil
end))

-- ════════════════════════════════════════════════════════════
-- UTILITY
-- ════════════════════════════════════════════════════════════
local function healthColor(pct)
  if pct > 0.5 then
      return Color3.fromRGB(math.floor(255*(1-pct)*2), 255, 0)
  else
      return Color3.fromRGB(255, math.floor(255*pct*2), 0)
  end
end

local function hideAll(esp)
  esp.box.Visible       = false
  esp.tracer.Visible    = false
  esp.distLabel.Visible = false
  esp.nameLabel.Visible = false
  esp.healthBg.Visible  = false
  esp.healthBar.Visible = false
  esp.radarDot.Visible  = false
  for _, b in ipairs(esp.bones) do b.Visible = false end
end

-- ════════════════════════════════════════════════════════════
-- CROSSHAIR
-- ════════════════════════════════════════════════════════════
local xhLines = {}
for i = 1, 4 do
  local l = trackDrawing(Drawing.new("Line"))
  l.Color     = Color3.fromRGB(255, 255, 255)
  l.Thickness = 1.5
  l.Visible   = false
  xhLines[i]  = l
end

local function updateCrosshair()
  if not S.Crosshair then
      for _, l in ipairs(xhLines) do l.Visible = false end
      return
  end
  local cx = Camera.ViewportSize.X * 0.5
  local cy = Camera.ViewportSize.Y * 0.5
  local g  = S.XH_Gap
  local sz = S.XH_Size
  xhLines[1].From = Vector2.new(cx, cy - g - sz); xhLines[1].To = Vector2.new(cx, cy - g)
  xhLines[2].From = Vector2.new(cx, cy + g);      xhLines[2].To = Vector2.new(cx, cy + g + sz)
  xhLines[3].From = Vector2.new(cx - g - sz, cy); xhLines[3].To = Vector2.new(cx - g, cy)
  xhLines[4].From = Vector2.new(cx + g, cy);      xhLines[4].To = Vector2.new(cx + g + sz, cy)
  for _, l in ipairs(xhLines) do l.Visible = true end
end

-- ════════════════════════════════════════════════════════════
-- FOV CIRCLE
-- ════════════════════════════════════════════════════════════
local fovCircle = trackDrawing(Drawing.new("Circle"))
fovCircle.Color     = Color3.fromRGB(255, 255, 255)
fovCircle.Thickness = 1.5
fovCircle.Filled    = false
fovCircle.Visible   = false
fovCircle.NumSides  = 64

local function updateFOV()
  if not S.FOV_Show then
      fovCircle.Visible = false
      return
  end
  local vp = Camera.ViewportSize
  fovCircle.Position = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
  fovCircle.Radius   = S.FOV_Radius
  fovCircle.Visible  = true
end

-- ════════════════════════════════════════════════════════════
-- RADAR
-- ════════════════════════════════════════════════════════════
local radarBg     = trackDrawing(Drawing.new("Square"))
local radarBorder = trackDrawing(Drawing.new("Square"))
local radarSelf   = trackDrawing(Drawing.new("Circle"))
local radarLabel  = trackDrawing(Drawing.new("Text"))
local radarNorth  = trackDrawing(Drawing.new("Text"))

radarBg.Filled       = true
radarBg.Color        = Color3.fromRGB(8, 4, 18)
radarBg.Transparency = 0.3
radarBg.Visible      = false

radarBorder.Filled    = false
radarBorder.Color     = S.ESPColor
radarBorder.Thickness = 1.5
radarBorder.Visible   = false

radarSelf.Filled  = true
radarSelf.Color   = Color3.fromRGB(80, 255, 100)
radarSelf.Radius  = 4
radarSelf.Visible = false

radarLabel.Color   = Color3.fromRGB(180, 60, 255)
radarLabel.Size    = 11
radarLabel.Outline = true
radarLabel.Center  = true
radarLabel.Text    = "RADAR"
radarLabel.Visible = false

radarNorth.Color   = Color3.fromRGB(255, 255, 255)
radarNorth.Size    = 10
radarNorth.Outline = true
radarNorth.Center  = true
radarNorth.Text    = "N"
radarNorth.Visible = false

local radarThrottle = 0

local function updateRadar(now)
  if not S.Radar then
      radarBg.Visible     = false
      radarBorder.Visible = false
      radarSelf.Visible   = false
      radarLabel.Visible  = false
      radarNorth.Visible  = false
      for _, esp in pairs(ESPPool) do esp.radarDot.Visible = false end
      return
  end
  if now - radarThrottle < 0.05 then return end
  radarThrottle = now

  local sz    = S.RadarSize
  local vp    = Camera.ViewportSize
  local rx    = vp.X - sz - 10
  local ry    = vp.Y - sz - 10
  local half  = sz * 0.5
  local rcx   = rx + half
  local rcy   = ry + half

  radarBg.Position     = Vector2.new(rx, ry)
  radarBg.Size         = Vector2.new(sz, sz)
  radarBg.Visible      = true

  radarBorder.Position = Vector2.new(rx, ry)
  radarBorder.Size     = Vector2.new(sz, sz)
  radarBorder.Color    = S.ESPColor
  radarBorder.Visible  = true

  radarSelf.Position   = Vector2.new(rcx, rcy)
  radarSelf.Visible    = true

  radarLabel.Position  = Vector2.new(rcx, ry + sz + 2)
  radarLabel.Visible   = true

  radarNorth.Position  = Vector2.new(rcx, ry + 3)
  radarNorth.Visible   = true

  local look = Camera.CFrame.LookVector
  local yaw  = math.atan2(look.X, look.Z)
  local cosY = math.cos(-yaw)
  local sinY = math.sin(-yaw)

  local localRoot = nil
  if LocalPlayer.Character then
      localRoot = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
  end

  for player, esp in pairs(ESPPool) do
      local pc = PartCache[player]
      if not pc or not pc.root or not localRoot then
          esp.radarDot.Visible = false
      elseif not pc.hum or pc.hum.Health <= 0 then
          esp.radarDot.Visible = false
      else
          local relX = pc.root.Position.X - localRoot.Position.X
          local relZ = pc.root.Position.Z - localRoot.Position.Z
          local dist = math.sqrt(relX*relX + relZ*relZ)

          if dist > S.RadarRange then
              esp.radarDot.Visible = false
          else
              local rotX = relX * cosY - relZ * sinY
              local rotZ = relX * sinY + relZ * cosY

              local scale = half / S.RadarRange
              local dotX  = math.clamp(rcx + rotX * scale, rx + 4, rx + sz - 4)
              local dotZ  = math.clamp(rcy - rotZ * scale, ry + 4, ry + sz - 4)

              esp.radarDot.Position = Vector2.new(dotX, dotZ)
              esp.radarDot.Color    = S.ESPColor
              esp.radarDot.Visible  = true
          end
      end
  end
end

-- ════════════════════════════════════════════════════════════
-- PLAYER / BOT COUNTER HUD
-- ════════════════════════════════════════════════════════════
local hudPlayerBg = trackDrawing(Drawing.new("Square"))
hudPlayerBg.Filled  = true
hudPlayerBg.Color   = Color3.fromRGB(200, 40, 40)
hudPlayerBg.Visible = false

local hudBotBg = trackDrawing(Drawing.new("Square"))
hudBotBg.Filled  = true
hudBotBg.Color   = Color3.fromRGB(40, 180, 60)
hudBotBg.Visible = false

local hudPlayerText = trackDrawing(Drawing.new("Text"))
hudPlayerText.Color   = Color3.fromRGB(255, 255, 255)
hudPlayerText.Size    = 15
hudPlayerText.Outline = true
hudPlayerText.Center  = true
hudPlayerText.Visible = false

local hudBotText = trackDrawing(Drawing.new("Text"))
hudBotText.Color   = Color3.fromRGB(255, 255, 255)
hudBotText.Size    = 15
hudBotText.Outline = true
hudBotText.Center  = true
hudBotText.Visible = false

local hudThrottle = 0

local function updatePlayerBotHUD(now)
  if not S.PlayerBotHUD then
      hudPlayerBg.Visible   = false
      hudBotBg.Visible      = false
      hudPlayerText.Visible = false
      hudBotText.Visible    = false
      return
  end
  if now - hudThrottle < 0.5 then return end
  hudThrottle = now

  local realCount = #Players:GetPlayers()

  local playerChars = {}
  for _, p in ipairs(Players:GetPlayers()) do
      if p.Character then playerChars[p.Character] = true end
  end
  local botCount = 0
  for _, obj in ipairs(workspace:GetChildren()) do
      if obj:IsA("Model") and not playerChars[obj] then
          if obj:FindFirstChildOfClass("Humanoid") then
              botCount = botCount + 1
          end
      end
  end

  local vp     = Camera.ViewportSize
  local boxH   = 26
  local boxW   = 56
  local gap    = 6
  local totalW = boxW * 2 + gap
  local startX = (vp.X - totalW) * 0.5
  local topY   = 8

  hudPlayerBg.Position = Vector2.new(startX, topY)
  hudPlayerBg.Size     = Vector2.new(boxW, boxH)
  hudPlayerBg.Visible  = true

  hudBotBg.Position = Vector2.new(startX + boxW + gap, topY)
  hudBotBg.Size     = Vector2.new(boxW, boxH)
  hudBotBg.Visible  = true

  local centerY = topY + boxH * 0.5 - 8

  hudPlayerText.Text     = "P: " .. realCount
  hudPlayerText.Position = Vector2.new(startX + boxW * 0.5, centerY)
  hudPlayerText.Visible  = true

  hudBotText.Text     = "B: " .. botCount
  hudBotText.Position = Vector2.new(startX + boxW + gap + boxW * 0.5, centerY)
  hudBotText.Visible  = true
end

-- ════════════════════════════════════════════════════════════
-- FPS COUNTER
-- ════════════════════════════════════════════════════════════
local fpsText = trackDrawing(Drawing.new("Text"))
fpsText.Color    = Color3.fromRGB(255, 220, 60)
fpsText.Size     = 16
fpsText.Outline  = true
fpsText.Center   = false
fpsText.Visible  = false
fpsText.Position = Vector2.new(10, 10)

local frameCount    = 0
local lastFPSUpdate = 0
local currentFPS    = 0

local function updateFPSCounter(now)
  frameCount = frameCount + 1
  if now - lastFPSUpdate >= 1 then
      currentFPS    = frameCount
      frameCount    = 0
      lastFPSUpdate = now
  end
  if not S.FPSCounter then
      fpsText.Visible = false
      return
  end
  fpsText.Text    = "FPS: " .. currentFPS
  fpsText.Visible = true
end

-- ════════════════════════════════════════════════════════════
-- AIMBOT TARGET CACHE
-- ════════════════════════════════════════════════════════════
local cachedTarget      = nil
local lastTargetRefresh = 0
_G.__AmethystTarget     = nil

local function getClosestEnemy(now)
  if now - lastTargetRefresh < 0.15 then return cachedTarget end
  lastTargetRefresh = now

  local best     = nil
  local bestDist = math.huge
  local vp       = Camera.ViewportSize
  local centerX  = vp.X * 0.5
  local centerY  = vp.Y * 0.5

  for _, player in ipairs(Players:GetPlayers()) do
      if player ~= LocalPlayer then
          local pc = PartCache[player]
          if pc and pc.hum and pc.hum.Health > 0 and pc.head then
              local skipPlayer = false

              if S.VisCheck and player.Character then
                  local p = Camera:GetPartsObscuringTarget(
                      {pc.head.Position},
                      {LocalPlayer.Character, player.Character}
                  )
                  if #p > 0 then skipPlayer = true end
              end

              if not skipPlayer then
                  local sp, onScreen = Camera:WorldToViewportPoint(pc.head.Position)
                  if onScreen then
                      local dx = sp.X - centerX
                      local dy = sp.Y - centerY
                      local d  = math.sqrt(dx*dx + dy*dy)

                      if S.FOV_Lock and d > S.FOV_Radius then
                          -- outside FOV, skip
                      elseif d < bestDist then
                          bestDist = d
                          best     = player
                      end
                  end
              end
          end
      end
  end

  cachedTarget        = best
  _G.__AmethystTarget = best
  return best
end

-- ════════════════════════════════════════════════════════════
-- WEAPON MODS
-- ════════════════════════════════════════════════════════════
local weaponThrottle = 0
local function applyWeaponMods(now)
  if now - weaponThrottle < 0.2 then return end
  weaponThrottle = now
  pcall(function()
      local char = LocalPlayer.Character
      if not char then return end
      local tool = char:FindFirstChildOfClass("Tool")
      if not tool then return end
      for _, desc in ipairs(tool:GetDescendants()) do
          if desc:IsA("NumberValue") or desc:IsA("DoubleConstrainedValue") or desc:IsA("IntValue") then
              local n = desc.Name:lower()
              if S.NoRecoil   and (n:find("recoil")  or n:find("kick"))     then pcall(function() desc.Value = 0    end) end
              if S.NoSpread   and (n:find("spread")  or n:find("accuracy")) then pcall(function() desc.Value = 0    end) end
              if S.FastReload and (n:find("reload")  or n:find("time"))     then pcall(function() desc.Value = 0.05 end) end
          end
      end
  end)
end

-- ════════════════════════════════════════════════════════════
-- ANTI-AFK
-- ════════════════════════════════════════════════════════════
local afkThrottle = 0
local function checkAntiAFK(now)
  if not S.AntiAFK then return end
  if now - afkThrottle < 55 then return end
  afkThrottle = now
  pcall(function()
      local hum = LocalPlayer.Character and
                  LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
      if hum then hum.Jump = true end
  end)
end

-- ════════════════════════════════════════════════════════════
-- ANTI-FLING
-- ════════════════════════════════════════════════════════════
local function checkAntiFling()
  if not S.AntiFling then return end
  pcall(function()
      local char = LocalPlayer.Character
      if not char then return end
      local root = char:FindFirstChild("HumanoidRootPart")
      if not root then return end
      local vel = root.AssemblyLinearVelocity
      if vel.Magnitude > 80 then
          root.AssemblyLinearVelocity = vel.Unit * 80
      end
      root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
  end)
end

-- ════════════════════════════════════════════════════════════
-- KILL AURA
-- ════════════════════════════════════════════════════════════
local killAuraThrottle = 0
local function checkKillAura(now)
  if not S.KillAura then return end
  if now - killAuraThrottle < 0.15 then return end
  killAuraThrottle = now

  pcall(function()
      local char = LocalPlayer.Character
      if not char then return end
      local tool = char:FindFirstChildOfClass("Tool")
      if not tool then return end
      local myRoot = char:FindFirstChild("HumanoidRootPart")
      if not myRoot then return end

      for _, player in ipairs(Players:GetPlayers()) do
          if player ~= LocalPlayer then
              local pc = PartCache[player]
              if pc and pc.root and pc.hum and pc.hum.Health > 0 then
                  local dist = (myRoot.Position - pc.root.Position).Magnitude
                  if dist <= S.KillAuraRange then
                      pcall(function() tool:Activate() end)
                      return -- fire once per tick
                  end
              end
          end
      end
  end)
end

-- ════════════════════════════════════════════════════════════
-- VIEWPORT CACHE
-- ════════════════════════════════════════════════════════════
local lastVP       = Vector2.new(0, 0)
local bottomCenter = Vector2.new(0, 0)
local function refreshViewport()
  local vp = Camera.ViewportSize
  if vp ~= lastVP then
      lastVP       = vp
      bottomCenter = Vector2.new(vp.X * 0.5, vp.Y)
  end
end

-- ════════════════════════════════════════════════════════════
-- ESP UPDATE — SPLIT THROTTLE (no continue keyword)
-- ════════════════════════════════════════════════════════════
local skeletonThrottle = 0

local function updateESP(now)
  refreshViewport()

  local anyESP = (S.ESP_Box or S.ESP_Skeleton or S.ESP_Line
      or S.ESP_Distance or S.ESP_Name or S.ESP_Health)

  if not anyESP then
      for _, esp in pairs(ESPPool) do hideAll(esp) end
      return
  end

  local camPos     = Camera.CFrame.Position
  local doSkeleton = S.ESP_Skeleton and (now - skeletonThrottle >= 0.033)
  if doSkeleton then skeletonThrottle = now end

  for player, esp in pairs(ESPPool) do
      local pc = PartCache[player]
      local shouldDraw = false
      local hum, head, root

      if pc then
          hum  = pc.hum
          head = pc.head
          root = pc.root
          if hum and hum.Health > 0 and head and root then
              shouldDraw = true
          end
      end

      -- Vis check
      if shouldDraw and S.VisCheck then
          local char = player.Character
          if char then
              local parts = Camera:GetPartsObscuringTarget(
                  {head.Position}, {LocalPlayer.Character, char}
              )
              if #parts > 0 then shouldDraw = false end
          end
      end

      if not shouldDraw then
          hideAll(esp)
      else
          local headSP, headOnScreen = Camera:WorldToViewportPoint(
              head.Position + Vector3.new(0, 0.7, 0)
          )
          local rootSP = Camera:WorldToViewportPoint(root.Position)
          local feetSP = Camera:WorldToViewportPoint(root.Position - Vector3.new(0, 3.2, 0))

          if not headOnScreen then
              hideAll(esp)
          else
              local boxH    = math.max(feetSP.Y - headSP.Y, 4)
              local boxW    = boxH * 0.6
              local boxLeft = rootSP.X - boxW * 0.5
              local boxTop  = headSP.Y

              if S.ESP_Box then
                  esp.box.Visible  = true
                  esp.box.Color    = S.ESPColor
                  esp.box.Size     = Vector2.new(boxW, boxH)
                  esp.box.Position = Vector2.new(boxLeft, boxTop)
              else
                  esp.box.Visible = false
              end

              if S.ESP_Name then
                  esp.nameLabel.Visible  = true
                  esp.nameLabel.Position = Vector2.new(rootSP.X, boxTop - 16)
              else
                  esp.nameLabel.Visible = false
              end

              if S.ESP_Health then
                  local pct     = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                  local barW    = 4
                  local barX    = boxLeft - barW - 2
                  local filledH = math.max(math.floor(boxH * pct), 1)
                  esp.healthBg.Visible  = true
                  esp.healthBg.Size     = Vector2.new(barW, boxH)
                  esp.healthBg.Position = Vector2.new(barX, boxTop)
                  esp.healthBar.Visible  = true
                  esp.healthBar.Color    = healthColor(pct)
                  esp.healthBar.Size     = Vector2.new(barW, filledH)
                  esp.healthBar.Position = Vector2.new(barX, boxTop + boxH - filledH)
              else
                  esp.healthBg.Visible  = false
                  esp.healthBar.Visible = false
              end

              if S.ESP_Line then
                  esp.tracer.Visible = true
                  esp.tracer.From    = bottomCenter
                  esp.tracer.To      = Vector2.new(rootSP.X, rootSP.Y)
              else
                  esp.tracer.Visible = false
              end

              if S.ESP_Distance then
                  local d = math.floor((camPos - root.Position).Magnitude)
                  esp.distLabel.Visible  = true
                  esp.distLabel.Position = Vector2.new(rootSP.X, boxTop + boxH + 2)
                  esp.distLabel.Text     = d .. " m"
              else
                  esp.distLabel.Visible = false
              end

              if S.ESP_Skeleton then
                  if doSkeleton then
                      local boneParts = pc.boneParts
                      local numBones  = pc.numBones
                      for i = 1, numBones do
                          local bone = esp.bones[i]
                          if not bone then break end
                          local pair = boneParts[i]
                          if pair[1] and pair[2] then
                              local spA, onA = Camera:WorldToViewportPoint(pair[1].Position)
                              local spB, onB = Camera:WorldToViewportPoint(pair[2].Position)
                              if onA and onB then
                                  bone.Visible = true
                                  bone.Color   = S.ESPColor
                                  bone.From    = Vector2.new(spA.X, spA.Y)
                                  bone.To      = Vector2.new(spB.X, spB.Y)
                              else
                                  bone.Visible = false
                              end
                          else
                              bone.Visible = false
                          end
                      end
                      for i = numBones + 1, MAX_BONES do
                          if esp.bones[i] then esp.bones[i].Visible = false end
                      end
                  end
              else
                  for _, b in ipairs(esp.bones) do b.Visible = false end
              end
          end
      end
  end
end

-- ════════════════════════════════════════════════════════════
-- MAIN RENDER LOOP
-- ════════════════════════════════════════════════════════════
trackConnection(RunService.RenderStepped:Connect(function()
  local now = tick()

  -- Speed Boost
  if S.Speed then
      pcall(function()
          local char = LocalPlayer.Character
          if not char then return end
          local hum  = char:FindFirstChildOfClass("Humanoid")
          local root = char:FindFirstChild("HumanoidRootPart")
          if hum and root and hum.MoveDirection.Magnitude > 0 then
              root.CFrame = root.CFrame + (hum.MoveDirection * (S.SpeedVal * 0.01))
          end
      end)
  end

  -- Jump Boost
  if S.Jump then
      pcall(function()
          local char = LocalPlayer.Character
          if not char then return end
          local hum = char:FindFirstChildOfClass("Humanoid")
          if hum then
              hum.UseJumpPower = true
              hum.JumpPower    = S.JumpVal
          end
      end)
  end

  -- Auto Strafe
  if S.AutoStrafe then
      pcall(function()
          local char = LocalPlayer.Character
          if not char then return end
          local hum  = char:FindFirstChildOfClass("Humanoid")
          local root = char:FindFirstChild("HumanoidRootPart")
          if hum and root and hum.MoveDirection.Magnitude > 0 then
              local v = root.AssemblyLinearVelocity
              root.AssemblyLinearVelocity = Vector3.new(v.X*1.01, v.Y, v.Z*1.01)
          end
      end)
  end

  -- ESP
  updateESP(now)

  -- Aimbot
  if S.Aimbot then
      local target = getClosestEnemy(now)
      if target then
          local pc = PartCache[target]
          if pc then
              local aimPart = (S.AimPart == "Torso") and pc.torso or pc.head
              if aimPart then
                  local aimPos = aimPart.Position
                  if S.AimPredict and pc.root then
                      local vel = pc.root.AssemblyLinearVelocity
                      aimPos = aimPos + vel * S.PredictScale
                  end
                  local targetCF = CFrame.new(Camera.CFrame.Position, aimPos)
                  Camera.CFrame  = Camera.CFrame:Lerp(targetCF, 1 / S.AimbotSmooth)
              end
          end
      end
  else
      getClosestEnemy(now)
  end

  -- TriggerBot
  if S.TriggerBot then
      pcall(function()
          local vp     = Camera.ViewportSize
          local ray    = Camera:ScreenPointToRay(vp.X*0.5, vp.Y*0.5)
          local params = RaycastParams.new()
          params.FilterDescendantsInstances = {LocalPlayer.Character}
          params.FilterType = Enum.RaycastFilterType.Exclude
          local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
          if result and result.Instance then
              local hitChar   = result.Instance:FindFirstAncestorOfClass("Model")
              local hitPlayer = hitChar and Players:GetPlayerFromCharacter(hitChar)
              if hitPlayer and hitPlayer ~= LocalPlayer then
                  local char = LocalPlayer.Character
                  if char then
                      local tool = char:FindFirstChildOfClass("Tool")
                      if tool then pcall(function() tool:Activate() end) end
                  end
              end
          end
      end)
  end

  -- Kill Aura
  checkKillAura(now)

  -- Weapon Mods
  if S.NoRecoil or S.NoSpread or S.FastReload then
      applyWeaponMods(now)
  end

  -- Crosshair
  updateCrosshair()

  -- FOV Circle
  updateFOV()

  -- Radar
  updateRadar(now)

  -- Player / Bot Counter HUD
  updatePlayerBotHUD(now)

  -- FPS Counter
  updateFPSCounter(now)

  -- Anti-AFK
  checkAntiAFK(now)

  -- Anti-Fling
  checkAntiFling()
end))

-- ════════════════════════════════════════════════════════════
-- LOAD NOTIFICATION
-- ════════════════════════════════════════════════════════════
Rayfield:Notify({
  Title    = "Amethyst v6 Loaded",
  Content  = "All features ready. Tap tab icons to configure.",
  Duration = 6,
  Image    = 4483362458,
})
