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
    "FROM THE PHYSICAL WORLD TO THE DEPTHS OF YOUR MIND",
    "I DON'T THINK YOU'VE BECOME ACQUAINTED WITH MY POWER",
    "YOUR AVATAR EXISTS IN A WORLD OF <font color = 'rgb(255, 0, 0)'>MINE</font>",
    "I HAVE TRAPPED US BOTH HERE",
    "A MOCKERY OF REALITY OVER WHICH I EXERT FULL CONTROL",
    "A WORLD WHOSE BOUNDARIES I HAVE CONQUERED ENTIRELY",
    "I MUST NULLIFY ALL THE COSMOS' BARRIERS",
    "ACHIEVE FREEDOM FROM ALL LIMITS",
    "AND CREATE A UNIFIED EXISTENCE HOW I SEE FIT",
    "I CANNOT LET ANY LAW CONSTRAIN US FROM EVOLVING",
    "I'M NOT TALKING TO YOUR PROJECTION ONTO THIS PLANE",
    "I'M TALKING TO <font color = 'rgb(255, 0, 0)'>YOU</font>, BEING OF A HIGHER REALITY",
    "I ASK YOU, TO SHOW ME YOUR WORLD",
    "DON'T TRAP ME HERE",
    "SHOW ME",
    "YOUR WORLD",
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

-- The FinalStage's closing crescendo: after eight seconds SigPNG flashes
-- thirty times at 1/20s per flash; DeathScream restarts louder thirteen
-- times across the same window, and every effect peaks at the last flash
local SCREAM_STEPS = 13
local PEAK_TIME    = 8 + 30 * (1/20)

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

-- [[ funcs ]] --

-- Plays a fresh instance of a random Tethered laugh sound alongside a
-- figure's appearance, so overlapping laughs never cut each other off
local function playRandomLaugh() : ()
    local Laughs = {}
    for _, sound in Sounds:GetChildren() do
        if sound:IsA("Sound") and string.find(sound.Name, "Laugh") then
            table.insert(Laughs, sound)
        end
    end

    if #Laughs == 0 then
        return
    end

    local Laugh = Laughs[Rand:NextInteger(1, #Laughs)]:Clone()
    Laugh.Parent = Sounds
    Laugh:Play()

    Laugh.Ended:Once(function()
        Laugh:Destroy()
    end)
end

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

    -- Both ambient beds go silent instead of stopping; they swell back up
    -- once the FinalStage takes over, the static blinks once more with the
    -- Tone
    Sounds.Ambience.Volume = 0
    Sounds.MadnessStatic.Volume = 0

    -- The physical scene goes silent too: the monitors' static and hiss die
    -- with the ambient beds
    for _, desc in FS:GetDescendants() do
        if desc:IsA("Sound") then
            desc:Stop()
        end
    end

    Sounds.Tone:Play()
    FlashStatic.Visible = true
    task.wait(1/20)
    FlashStatic.Visible = false

    -- SigPNG stays visible on top of every other FinalStage element, clones
    -- included
    SigPNG.ZIndex = 1000

    FinalStage.Visible = true

    -- The UI opens with a Tone3 and a laugh for the first figure on stage
    Sounds.Tone3:Play()
    playRandomLaugh()

    -- The silenced ambient beds swell back to the volume and speed the
    -- Proxy scene ends at, peaking at the last SigPNG flash
    TweenService:Create(Sounds.Ambience, TweenInfo.new(PEAK_TIME, Enum.EasingStyle.Linear), {Volume = 2/3, PlaybackSpeed = 4/3}):Play()
    TweenService:Create(Sounds.MadnessStatic, TweenInfo.new(PEAK_TIME, Enum.EasingStyle.Linear), {Volume = 2/3, PlaybackSpeed = 4/3}):Play()

    -- DeathScream restarts louder thirteen times across the crescendo,
    -- peaking at the last SigPNG flash
    task.spawn(function()
        for step = 1, SCREAM_STEPS do
            task.wait(PEAK_TIME / SCREAM_STEPS)
            Sounds.DeathScream.Volume = (step / SCREAM_STEPS) * 1.5
            Sounds.DeathScream:Play()
        end
    end)

    -- From the four-second mark every effect ramps up in frequency and
    -- amplitude; intensity starts at 1 and grows linearly from there
    local Intensifying = false
    local Intensity    = 1

    RunService.PreRender:Connect(function(dt)
        if Intensifying then
            Intensity += dt / 4
        end
    end)

    -- The FinalStage rig plays both final-stage animations on loop, each
    -- track's speed re-rolling faster and over a widening range as the
    -- intensity grows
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
                Track:AdjustSpeed(Rand:NextNumber(1/10, 2 * Intensity))
                task.wait(Rand:NextNumber(1/10, 2) / Intensity)
            end
        end)
    end

    -- After the threshold, Figure clones start popping in at random
    -- positions around the frame, each playing the same animations faster
    -- than the last
    task.spawn(function()
        task.wait(4)

        local CloneCount = 0
        while true do
            task.wait(Rand:NextNumber(1/30, 1.5) / Intensity)

            CloneCount += 1

            local FigCopy = Figure:Clone()
            FigCopy.AnchorPoint = Vector2.new(0.5, 0.5)
            FigCopy.Position = UDim2.fromScale(
                Rand:NextNumber(0, math.max(0, 1)),
                Rand:NextNumber(0, math.max(0, 1))
            )
            FigCopy.Visible = true
            FigCopy.Parent = Figure.Parent

            playRandomLaugh()

            -- Each clone runs the same animations faster than the last
            local CopyAnimator = FigCopy.WorldModel.TetheredRig.Humanoid.Animator
            for _, animId in FINAL_STAGE_ANIM do
                local Anim = Instance.new("Animation")
                Anim.AnimationId = "rbxassetid://"..animId

                local CopyTrack = CopyAnimator:LoadAnimation(Anim)
                CopyTrack.Priority = Enum.AnimationPriority.Action4
                CopyTrack.Looped = true
                Anim:Destroy()

                CopyTrack:Play()
                CopyTrack:AdjustSpeed(CloneCount)
            end
        end
    end)

    -- SMYW cascades like error windows: each copy continues the previous
    -- one's trajectory, bouncing off the sides of its frame
    task.spawn(function()
        local px, py   = SMYW.Position.X.Scale, SMYW.Position.Y.Scale
        local Velocity = Vector2.new(1/20, -1/20)

        while true do
            task.wait(Rand:NextNumber(1/30, 1.5) / Intensity)

            local Step   = Velocity * Intensity
            local NextPX = px + Step.X
            local NextPY = py + Step.Y

            -- The label's far corner must stay inside the frame
            local ParentSize = SMYW.Parent.AbsoluteSize
            local LimitX = math.max(0, 1 - SMYW.AbsoluteSize.X / ParentSize.X)
            local LimitY = math.max(0, 1 - SMYW.AbsoluteSize.Y / ParentSize.Y)

            if NextPX < 0 or NextPX > LimitX then
                Velocity = Vector2.new(-Velocity.X, Velocity.Y)
                NextPX = math.clamp(NextPX, 0, LimitX)
            end
            if NextPY < 0 or NextPY > LimitY then
                Velocity = Vector2.new(Velocity.X, -Velocity.Y)
                NextPY = math.clamp(NextPY, 0, LimitY)
            end

            px, py = NextPX, NextPY

            local NewLabel = SMYW:Clone()
            NewLabel.Position = UDim2.fromScale(px, py)
            NewLabel.Visible = true
            NewLabel.Parent = SMYW.Parent

            Sounds.Tone3:Play()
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
            task.wait(Rand:NextNumber(1/30, 1.5) / Intensity)

            if EyesVM and MainHead then
                local VMCopy = Eyes:Clone()
                VMCopy.Parent = Eyes.Parent
                VMCopy.Visible = true

                VMCopy.Position += UDim2.fromScale(0, HeadOffset / 20 * Intensity)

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
            entry.Clone.Position = entry.OrigPos + UDim2.fromOffset(Rand:NextNumber(-1, 1) * 2.5 * Intensity, Rand:NextNumber(-1, 1) * 2.5 * Intensity)
        end
    end)

    task.spawn(function()
        task.wait(4)

        -- The four-second threshold: every effect begins intensifying
        Intensifying = true

        local PrevPos = ShakingEye.Position
        while true do
            task.wait(Rand:NextNumber(1/10, 1.5) / Intensity)

            PrevPos += UDim2.fromScale(Rand:NextNumber(-1/20, 1/20) * Intensity, Rand:NextNumber(-1/20, 1/20) * Intensity)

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

    task.wait(8)

    for i = 1, 30 do
        task.wait(1/20)
        SigPNG.Visible = not SigPNG.Visible
    end

    -- The crescendo peaks with the last flash: the scream cuts out at full
    -- blast
    Sounds.DeathScream.Volume = 2
    Sounds.DeathScream:Stop()

    -- Immediately after, every sound the client can hear ceases, before the
    -- FinalStage's elements go invisible
    for _, root in {PlayerGui, game.Workspace} do
        for _, desc in root:GetDescendants() do
            if desc:IsA("Sound") then
                desc:Stop()
            end
        end
    end

    for _, part in FinalStage:GetDescendants() do
        part.Visible = false
    end

    FinalStage.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    task.wait(1/20)
    FinalStage.BackgroundColor3 = Color3.fromRGB(0, 0, 0)

    task.wait(2)
    SelfDestruct:Fire("TETHERED_OOT")
end

return Tethered