local Tethered   = {}

-- Services
local Lighting     = game:GetService("Lighting")
local Players      = game:GetService("Players")
local Rand         = Random.new()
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

-- The screen template cloned onto each monitor that gets a broadcast
local ScreensFolder = PlayerGui.Objects.TimeUp.Tethered
local CharDisplay   = ScreensFolder.CharDisplay

local PlaySound    = require(RepStorage.Modules.Util.PlaySound)
local Progress     = require(RepStorage.Modules.Util.Math.Progress)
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
    Camera.FieldOfView = 10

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

    Lighting.Atmosphere.Density = 0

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

    task.wait(4)

    -- Seconds the message run takes to write: each character takes 1/45s
    -- (1/4s for punctuation) and each message pauses for two seconds,
    -- matching the writing loop below
    local MSG_DURATION = 0
    for _, msg in MSGS do
        MSG_DURATION += 2
        for j = 1, #msg do
            MSG_DURATION += string.find(PUNCTUATION, string.sub(msg, j, j), 1, true) and 1/4 or 1/45
        end
    end

    -- Spoopy screens: a random few of the ComputerSetup's monitors flicker on
    -- at random intervals with a head bust of the Tethered on-screen
    local MonoDone  = false
    local MonoStart = os.clock()
    task.spawn(function()
        local ComputerSetup = FS:FindFirstChild("ComputerSetup")
        if not ComputerSetup then
            return
        end

        for _, monitor in ComputerSetup:GetChildren() do
            if monitor.Name == "MONITOR" and Rand:NextNumber(0, 1) < 0.15 then
                task.spawn(function()
                    task.wait(Rand:NextNumber(MSG_DURATION * 0.25, MSG_DURATION))

                    local NewScreen = CharDisplay:Clone()
                    NewScreen.Parent = ScreensFolder
                    NewScreen.Adornee = monitor._screen

                    local Rig = NewScreen.Frame.WorldModel.Tethered.Rig

                    -- The viewport camera floats a short distance in front of
                    -- the Tethered's face for the headshot
                    local Head = Rig:FindFirstChild("Head")
                    local ScreenCam = Instance.new("Camera")
                    ScreenCam.Parent = NewScreen.Frame
                    NewScreen.Frame.CurrentCamera = ScreenCam
                    if Head then
                        ScreenCam.CFrame = CFrame.lookAt(Head.CFrame.Position + Head.CFrame.LookVector * 1.5, Head.CFrame.Position)
                    end

                    local Humanoid = Rig:FindFirstChildOfClass("Humanoid")
                    if Humanoid then
                        local Animator = Humanoid:FindFirstChildOfClass("Animator")
                        if not Animator then
                            Animator = Instance.new("Animator")
                            Animator.Parent = Humanoid
                        end

                        local Idle = Instance.new("Animation")
                        Idle.AnimationId = "rbxassetid://12521189409"
                        local IdleTrack = Animator:LoadAnimation(Idle)
                        IdleTrack:Play()
                        Idle:Destroy()
                    end

                    -- The screen jitters vertically as it settles, through the
                    -- same BufferV effect used elsewhere in the GUI
                    local BufferV = Instance.new("StringValue")
                    BufferV.Name = "_effect"
                    BufferV.Value = "BufferV"
                    BufferV:SetAttribute("Val", 1)
                    BufferV.Parent = NewScreen.Frame

                    NewScreen.Enabled = true
                    monitor._screen.SurfaceLight.Enabled = true

                    PlaySound(9119968752, "TurnOn", monitor._screen, nil, 1, Rand:NextNumber(0.9, 1.1))
                    PlaySound(9112823813, "Hiss", monitor._screen, nil, 1, Rand:NextNumber(0.9, 1.1))

                    -- Late in the monologue the screen bursts into static
                    if Progress(os.clock(), MonoStart, MonoStart + MSG_DURATION) >= 0.75 then
                        PlaySound(4860560167, "Static", monitor._screen, nil, 2, Rand:NextNumber(0.9, 1.1))
                    end

                    repeat task.wait() until MonoDone
                    NewScreen.Enabled = false
                end)
            end
        end
    end)

    -- The same Ambience as the Proxy sequence fades in, then drags to half
    -- speed as the messages unfold, mirroring the second batch there
    Sounds.Ambience.Volume = 0
    Sounds.Ambience.PlaybackSpeed = 1
    Sounds.Ambience:Play()
    TweenService:Create(Sounds.Ambience, TweenInfo.new(4), {Volume = 1/4}):Play()
    TweenService:Create(Sounds.Ambience, TweenInfo.new(MSG_DURATION, Enum.EasingStyle.Linear), {PlaybackSpeed = 1/2}):Play()

    -- The ambient drawing noise swells in from silence across the whole run,
    -- reaching the level the Proxy sequence's second batch of messages ends at
    Sounds.MadnessStatic.Volume = 0
    Sounds.MadnessStatic.PlaybackSpeed = 0
    Sounds.MadnessStatic:Play()
    TweenService:Create(Sounds.MadnessStatic, TweenInfo.new(MSG_DURATION, Enum.EasingStyle.Linear), {Volume = 1/8, PlaybackSpeed = 4/5}):Play()

    for i, msg in MSGS do
        Subtitles.Text = ""

        -- Every third message marks a new stage; the camera widens with each
        local Stage = math.round(i / 3)
        Camera.FieldOfView = 10 + Stage * 3.75

        for j = 1, #msg do
            local CurrentCharacter = string.sub(msg, j, j)
            Subtitles.Text ..= CurrentCharacter
            Sounds.Click:Play()
            task.wait(string.find(PUNCTUATION, CurrentCharacter, 1, true) and 1/4 or 1/45)
        end

        task.wait(2)
    end

    -- The monologue is over: every screen still on goes dark
    MonoDone = true
end

return Tethered