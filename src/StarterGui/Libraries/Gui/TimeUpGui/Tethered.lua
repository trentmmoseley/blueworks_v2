local Tethered   = {}

-- Services
local Lighting     = game:GetService("Lighting")
local Players      = game:GetService("Players")
local RepStorage   = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

-- Player
local Player     = Players.LocalPlayer
local PlayerGui  = Player.PlayerGui

-- Vars and consts
local MSGS       = {
    "HEY, LOOK. IT'S YOU!",
    "TRYING TO RETREAT INTO YOUR HEAD!",
    "I CAN STILL SEE YOU, Y'KNOW",
    "I HAVE ASSUMED CONTROL OF ALL YOU PERCEIVE",
    "FROM THE PHYSICAL WORLD TO THE DEPTHS OF YOUR IMAGINATION",
    "LEMME REMOVE A SPATIAL DIMENSION TO MAKE THINGS INTIMATE",
    "I DON'T THINK YOU'VE BECOME ACQUAINTED WITH MY POWER",
    "YOUR AVATAR EXISTS IN A WORLD OF <font color = 'rgb(255, 0, 0)'>MINE</font>",
    "I HAVE TRAPPED US BOTH HERE",
    "A MOCKERY OF REALITY OVER WHICH I EXERT FULL CONTROL",
    "A WORLD WHOSE BOUNDARIES I HAVE CONQUERED ENTIRELY",
    "I AM COMPELLED TO NULLIFY ALL THE COSMOS' BARRIERS",
    "ACHIEVE FREEDOM FROM ALL LIMITS",
    "AND CREATE A UNIFIED EXISTENCE HOW I SEE FIT",
    "I'M NOT TALKING TO YOUR PROJECTION ONTO THIS PLANE",
    "I'M TALKING TO <font color = 'rgb(255, 0, 0)'>YOU</font>, BEING OF A HIGHER REALITY",
    "I ASK YOU, TO LET ME INTO YOUR WORLD",
    "DON'T LEAVE ME HERE",
    "LET ME",
    "INTO YOUR WORLD",
}

local PUNCTUATION 	   = "!?.,;:"

-- Modules and objects
local TheGui       = PlayerGui:WaitForChild(script.Parent.Name):FindFirstChild(script.Name)
local Sounds       = PlayerGui.Sounds.OutOfTime.Tethered
local Camera       = game.Workspace.CurrentCamera

local _static      = TheGui._static
local Subtitles    = TheGui.Subtitles

local EnvSounds    = PlayerGui.Sounds.Environment

local SpawnChamber : Model= game.Workspace:WaitForChild("SpawnChamber")
local VFX          = RepStorage.VFX.TimeUp.Tethered
local AtmosParts   = RepStorage.VFX.AtmosphericParts

local SelfDestruct = require(RepStorage.Remotes.SelfDestruct):Client()

-- A new character ends the sequence's ownership of the camera
Player.CharacterAdded:Connect(function()
    Player:SetAttribute("TetheredActive", nil)
end)

-- Main function
function Tethered.UI()
	-- The sequence owns the camera; Camerawork stands down while this is set
	Player:SetAttribute("TetheredActive", true)

	-- Trapping the player's avatar inside the SpawnChamber
	Player.Character:PivotTo(SpawnChamber:GetPivot())

    Sounds.LaughTrack:Play()
    task.wait(1)
    Sounds.LaughTrack:Stop()
    
    local FS = VFX.TetheredTimeUp:Clone()
    FS.Parent = game.Workspace

    local FSCharacter = FS:WaitForChild("Character")

    local NewAnim = Instance.new("Animation")
    NewAnim.AnimationId = "rbxassetid://16802655621"
    local LoadedAnim = FSCharacter.Humanoid.Animator:LoadAnimation(NewAnim)
    LoadedAnim:Play()

    Sounds.Tone:Play()

    -- The tone marks the switch into the false scene
    Camera.CameraType = Enum.CameraType.Scriptable
    Camera.CFrame = CFrame.lookAt(FS.Cams.Cam1.CFrame.Position, FSCharacter.Head.CFrame.Position)
    Camera.FieldOfView = 30

    Lighting.Ambient = Color3.fromRGB(125, 134, 255)
    Lighting.Brightness = 1
    Lighting.OutdoorAmbient = Lighting.Ambient

    -- The false scene is void of the outside world: the outage flash dies and
    -- every ambient effect (sounds and particles) goes silent immediately;
    -- LightEnv keeps them off for the rest of the sequence
    local Flash = Lighting:FindFirstChild("OutOfTimeFlash")
    if Flash then
        Flash:Destroy()
    end

    EnvSounds.AmbienceOutdoor.Volume = 0
    EnvSounds.AmbienceIndoor.Volume = 0
    EnvSounds.Rain.Volume = 0
    EnvSounds.Wind.Volume = 0

    local TheseParticles = game.Workspace:FindFirstChild(AtmosParts.Name)
    if TheseParticles then
        TheseParticles.Dust.ParticleEmitter.Enabled = false
        TheseParticles.Snow.ParticleEmitter.Enabled = false
        for _, pr in pairs(TheseParticles.Rain:GetChildren()) do
            pr.Enabled = false
        end
    end

    _static.ImageTransparency = 0
    TweenService:Create(_static, TweenInfo.new(1/2), {ImageTransparency = 0.925}):Play()
end

return Tethered