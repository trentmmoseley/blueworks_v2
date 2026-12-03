local Tethered   = {}

-- Services
local Lighting     = game:GetService("Lighting")
local Players      = game:GetService("Players")
local Rand         = Random.new()
local RepStorage   = game:GetService("ReplicatedStorage")
local RunService   = game:GetService("RunService")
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

local FINAL_STAGE_ANIM = {103058682245257, 111147146334574}

-- Seconds one line takes to write: each character takes 1/45s (1/4s for
-- punctuation), markup tags are written instantly, and the line pauses for
-- two seconds afterward
local function getLineDuration(line : string) : number
    local Time = 0
    local j = 1
    while j <= #line do
        local char = string.sub(line, j, j)
        if char == "<" then
            local TagEnd = string.find(line, ">", j, true)
            if TagEnd then
                j = TagEnd + 1
                continue
            end
        end
        Time += string.find(PUNCTUATION, char, 1, true) and 1/4 or 1/45
        j += 1
    end
    return Time + 2
end

-- The line that flashes the static and swaps FSCharacter out for FSTethered
local FLASH_INDEX       = 16
local FLASH_TRIGGER_MSG = MSGS[FLASH_INDEX]

-- The peak FieldOfView at the flash line: the maximum the staged widening
-- would have reached by the final message
local MAX_FOV = 10 + math.round(#MSGS / 3) * 3.75

-- Modules and objects
local TheGui       = PlayerGui:WaitForChild(script.Parent.Name):FindFirstChild(script.Name)
local Sounds       = PlayerGui.Sounds.OutOfTime.Tethered
local Camera       = game.Workspace.CurrentCamera

local _static      = TheGui._static
local FlashStatic  = TheGui.FlashStatic
local Subtitles    = TheGui.Subtitles
local FinalStage   = TheGui.FinalStage

local BG           : ViewportFrame = FinalStage.BG
local Eyes         : ViewportFrame = FinalStage.Eyes
local Figure       : ViewportFrame = FinalStage.Figure
local ShakingEye   : ViewportFrame = FinalStage.ShakingEye
local SigPNG       : ImageLabel = FinalStage.SigPNG
local SMYW         : TextLabel = FinalStage.SMYW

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
    local FSTethered = FS:WaitForChild("TetheredRig")

    local NewAnim = Instance.new("Animation")
    NewAnim.AnimationId = "rbxassetid://16802655621"
    local LoadedAnim = FSCharacter.Humanoid.Animator:LoadAnimation(NewAnim)
    LoadedAnim:Play()

    Sounds.Tone:Play()

    -- The tone marks the switch into the false scene
    Camera.CameraType = Enum.CameraType.Scriptable
    Camera.CFrame = CFrame.lookAt(FS.Cams.Cam1.CFrame.Position, FSCharacter.Head.CFrame.Position)
    Camera.FieldOfView = 10

    Lighting.Ambient = Color3.fromRGB(0, 0, 255)
    Lighting.Brightness = 0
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
    Lighting.Atmosphere.Offset = 0
    Lighting.Atmosphere.Haze = 0

    game.Workspace.Terrain.Clouds.Cover = 0
    game.Workspace.Terrain.Clouds.Density = 0

    -- Every atmospheric particle emitter dies, not just dust, snow, and rain
    local TheseParticles = game.Workspace:FindFirstChild(AtmosParts.Name)
    if TheseParticles then
        for _, desc in TheseParticles:GetDescendants() do
            if desc:IsA("ParticleEmitter") then
                desc.Enabled = false
            end
        end
    end

    _static.ImageTransparency = 0
    TweenService:Create(_static, TweenInfo.new(1/2), {ImageTransparency = 0.925}):Play()

    task.wait(4)

    -- Seconds the message run takes to write, matching the writing loop below
    local MSG_DURATION = 0
    for _, msg in MSGS do
        MSG_DURATION += getLineDuration(msg)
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

                    local Rig = NewScreen.Frame.WorldModel.TetheredRig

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

    local Peaked = false
    for i, msg in MSGS do
        Subtitles.Text = ""

        -- Every third message marks a new stage; the camera widens with each
        -- until the flash line peaks it, after which it steps back down to 10
        -- message by message
        if not Peaked then
            local Stage = math.round(i / 3)
            Camera.FieldOfView = 10 + Stage * 3.75
        else
            Camera.FieldOfView = 10 + (MAX_FOV - 10) * (#MSGS - i) / (#MSGS - FLASH_INDEX)
        end

        -- The flash line: the FieldOfView peaks, FlashStatic blinks for a
        -- twentieth of a second, and FSTethered takes FSCharacter's place
        -- while the Tone sounds again
        if msg == FLASH_TRIGGER_MSG then
            Peaked = true
            Camera.FieldOfView = MAX_FOV

            task.spawn(function()
                FlashStatic.Visible = true
                Sounds.Tone:Play()
                task.wait(1/20)
                FlashStatic.Visible = false
            end)

            -- FSTethered takes FSCharacter's place, facing the camera head-on
            FSTethered:PivotTo(CFrame.lookAt(FSCharacter:GetPivot().Position, Camera.CFrame.Position))
            FSCharacter:Destroy()

            local FSHumanoid = FSTethered:FindFirstChildOfClass("Humanoid")
            if FSHumanoid then
                local Animator = FSHumanoid:FindFirstChildOfClass("Animator")
                if not Animator then
                    Animator = Instance.new("Animator")
                    Animator.Parent = FSHumanoid
                end

                local Idle = Instance.new("Animation")
                Idle.AnimationId = "rbxassetid://86871235948728"
                local IdleTrack = Animator:LoadAnimation(Idle)
                IdleTrack.Looped = true
                IdleTrack:Play()
                Idle:Destroy()
            end
        end

        -- Rich text-friendly: markup tags are written atomically so a tag is
        -- never displayed half-formed
        local j = 1
        while j <= #msg do
            local CurrentCharacter = string.sub(msg, j, j)

            if CurrentCharacter == "<" then
                local TagEnd = string.find(msg, ">", j, true)
                if TagEnd then
                    Subtitles.Text ..= string.sub(msg, j, TagEnd)
                    j = TagEnd + 1
                    continue
                end
            end

            Subtitles.Text ..= CurrentCharacter
            Sounds.Click:Play()
            task.wait(string.find(PUNCTUATION, CurrentCharacter, 1, true) and 1/4 or 1/45)
            j += 1
        end

        task.wait(2)
    end

    -- The monologue is over: every screen still on goes dark
    MonoDone = true

    -- Both ambient beds cut out, the static blinks once more with the Tone,
    -- and the FinalStage takes over
    Sounds.Ambience:Stop()
    Sounds.MadnessStatic:Stop()

    Sounds.Tone:Play()
    FlashStatic.Visible = true
    task.wait(1/20)
    FlashStatic.Visible = false

    FinalStage.Visible = true

    -- The FinalStage rig plays both final-stage animations on loop, each
    -- track's speed wandering between 1/4 and 3 and re-rolled every half to
    -- two seconds
    local FinalAnimator = Figure.WorldModel.TetheredRig.Humanoid.Animator
    for _, animId in FINAL_STAGE_ANIM do
        local Anim = Instance.new("Animation")
        Anim.AnimationId = "rbxassetid://"..animId

        local Track = FinalAnimator:LoadAnimation(Anim)
        Track.Priority = Enum.AnimationPriority.Action4
        Track.Looped = true
        Anim:Destroy()

        Track:Play()

        task.spawn(function()
            while true do
                Track:AdjustSpeed(Rand:NextNumber(1/10, 2))
                task.wait(Rand:NextNumber(1/10, 2))
            end
        end)
    end

    -- SMYW cascades like error windows: every half-second to one second a
    -- copy pops up over the top right of the previous one
    task.spawn(function()
        local PrevLabel = SMYW
        while true do
            task.wait(Rand:NextNumber(1/30, 1.5))

            local NewLabel = SMYW:Clone()
            NewLabel.Position = PrevLabel.Position + UDim2.fromScale(1/20, -1/20)
            NewLabel.Visible = true
            NewLabel.Parent = SMYW.Parent

            PrevLabel = NewLabel
        end
    end)

    -- Every half-second to one second the Eyes viewmodel is cloned and the
    -- head it contains is pasted over the FinalStage rig's head, each copy
    -- shifted further down than the previous and remaining visible
    task.spawn(function()
        local MainHead = Figure.WorldModel.TetheredRig:FindFirstChild("Head")
        local EyesVM = Eyes.WorldModel:FindFirstChildOfClass("Model")
        local HeadOffset = 0

        while true do
            task.wait(Rand:NextNumber(1/30, 1.5))

            if EyesVM and MainHead then
                local VMCopy = Eyes:Clone()
                VMCopy.Parent = Eyes.Parent
                VMCopy.Visible = true

                VMCopy.Position += UDim2.fromScale(0, HeadOffset / 20)

                HeadOffset += 1
            end
        end
    end)

    -- Four seconds in, ShakingEye clones start popping in at random offsets
    -- from one another, each jittering like the DetectionGui's eye at
    -- detection level 3
    local ShakingEyes = {}
    RunService.PreRender:Connect(function()
        for _, entry in ShakingEyes do
            entry.Clone.Position = entry.OrigPos + UDim2.fromOffset(Rand:NextNumber(-1, 1) * 2.5, Rand:NextNumber(-1, 1) * 2.5)
        end
    end)

    task.spawn(function()
        task.wait(4)

        local PrevPos = ShakingEye.Position
        while true do
            task.wait(Rand:NextNumber(1/10, 1.5))

            PrevPos += UDim2.fromScale(Rand:NextNumber(-1/20, 1/20), Rand:NextNumber(-1/20, 1/20))

            local NewEye = ShakingEye:Clone()
            NewEye.Position = PrevPos
            NewEye.Visible = true
            NewEye.Parent = ShakingEye.Parent

            -- Detection level 3's enlarged pupil
            local EyeModel = NewEye.WorldModel:FindFirstChild("Eye")
            local Pupil = EyeModel and EyeModel:FindFirstChild("Pupil")
            if Pupil then
                Pupil.Size = Vector3.one * 2.125
            end

            table.insert(ShakingEyes, {Clone = NewEye, OrigPos = PrevPos})
        end
    end)
end

return Tethered