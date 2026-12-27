-- Small one-shot sound pool on the Audio API. Every clip ships with the Roblox client.
local SoundService = game:GetService("SoundService")
local Sfx = { Enabled = true, MusicVolume = 1, EffectsVolume = 1 }
local baseLevels = setmetatable({}, {__mode = "k"})
local tracks = setmetatable({}, {__mode = "k"})

-- Keep each track's own mix level. Put background tracks under SoundService.Music,
-- name the player Music/BGM/BackgroundMusic, or give it the BackgroundMusic attribute.
local function registerMusic(track)
    if not (track:IsA("Sound") or track:IsA("AudioPlayer")) then return end
    local parent = track.Parent
    local name = string.lower(track.Name):gsub("[%s_-]","")
    if not (name=="music" or name=="bgm" or name=="backgroundmusic"
        or track:GetAttribute("BackgroundMusic")==true
        or (parent and parent.Name=="Music")) then return end
    if tracks[track] == nil then tracks[track] = track.Volume end
    track.Volume = tracks[track] * Sfx.MusicVolume
end
function Sfx.setMusicVolume(value)
    Sfx.MusicVolume = math.clamp(value,0,1)
    for track, base in tracks do
        if track.Parent then track.Volume = base * Sfx.MusicVolume end
    end
end
function Sfx.setEffectsVolume(value)
    Sfx.EffectsVolume = math.clamp(value,0,1)
    for player, base in baseLevels do
        player.Volume = base * Sfx.EffectsVolume
    end
end
for _,track in SoundService:GetDescendants() do registerMusic(track) end
SoundService.DescendantAdded:Connect(registerMusic)
local clips = {
    crack = "snap.mp3", slash = "swordslash.wav", lunge = "swordlunge.wav", hit = "hit.wav",
    win = "victory.wav", ping = "electronicpingshort.wav",
    tick = "clickfast.wav", thud = "Kerplunk.wav", bass = "bass.wav", pop = "action_jump.mp3",
    gate = "collide.wav", coin = "button.wav",
    -- Boss voices, free Roblox library (ProSoundEffects). To change a cry, swap the asset id here.
    golemVoice = "rbxassetid://9114629892", golemGrowl = "rbxassetid://9125470318",
    wolfHowl = "rbxassetid://9120790529",
}
local VOICES = 4
local output = Instance.new("AudioDeviceOutput")
output.Name = "EggRidersOutput"
output.Parent = SoundService
local pools = {}

local function pool(name)
    local p = pools[name]
    if p then return p end
    p = { next = 1 }
    for i = 1, VOICES do
        local player = Instance.new("AudioPlayer")
        player.Name = "Sfx_" .. name
        local file = clips[name]
        player.Asset = file:find("^rbx") and file or "rbxasset://sounds/" .. file
        local wire = Instance.new("Wire")
        wire.SourceInstance, wire.TargetInstance = player, output
        wire.Parent = player
        player.Parent = output
        p[i] = player
    end
    pools[name] = p
    return p
end
for name in clips do pool(name) end

function Sfx.play(name, speed, volume)
    if not Sfx.Enabled then return end
    local p = pool(name)
    local player = p[p.next]
    p.next = p.next % VOICES + 1
    player:Stop()
    player.TimePosition = 0
    player.PlaybackSpeed = speed or 1
    baseLevels[player] = volume or .5
    player.Volume = baseLevels[player] * Sfx.EffectsVolume
    player:Play()
end

-- Fades with distance from the camera, silent beyond `range`.
function Sfx.at(position, name, speed, volume, range)
    local camera = workspace.CurrentCamera
    local d = camera and (camera.CFrame.Position - position).Magnitude or 0
    local gain = 1 - d / (range or 110)
    if gain > .03 then Sfx.play(name, speed, (volume or .5) * gain) end
end

-- layers: { { clip =, speed =, volume = }, ... } played together as one voice.
function Sfx.cry(position, layers)
    for _, layer in layers do Sfx.at(position, layer.clip, layer.speed, layer.volume, 280) end
end

-- Soft rising bells, used where an explosion used to be.
function Sfx.chime(position, volume, pitch)
    volume, pitch = volume or .3, pitch or 1
    for i, step in { 1, 1.26, 1.5, 2 } do
        task.delay((i - 1) * .085, function()
            if position then Sfx.at(position, "ping", pitch * step, volume, 170) else Sfx.play("ping", pitch * step, volume) end
        end)
    end
end

return Sfx
