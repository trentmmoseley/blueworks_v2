local StartScreen    = {}

-- Services
local Lighting       = game:GetService("Lighting")
local Players        = game:GetService("Players")
local RepStorage	 = game:GetService("ReplicatedStorage")
local RunService     = game:GetService("RunService")
local TweenService	 = game:GetService("TweenService")

-- Players
local Player         = Players.LocalPlayer
local PlayerGui      = Player.PlayerGui

-- Modules and objects
local SettingsService = _G.Knit.GetService("SettingsService")
local TheGui         = PlayerGui:WaitForChild(script.Parent.Name):FindFirstChild(script.Name)

local GameStatus     : Frame = TheGui.GameStatus
local Options        : Frame = TheGui.Options
local ByKrabb        : TextLabel = TheGui.ByKrabb
local NowPlaying     : TextLabel = TheGui.NowPlaying
local Title          : TextLabel = TheGui.Title

local GameStats		 = RepStorage.GameValues
local TimeLeft       : NumberValue = GameStats.Numbers:WaitForChild("TimeLeft")
local Status         : StringValue = GameStats.Strings:WaitForChild("Status")

local ReadyButton    : Frame = Options.ReadyButton
local ReadyTextBtn   : TextButton = ReadyButton:FindFirstChildOfClass("TextButton") or ReadyButton:WaitForChild("TextButton")
local ReadyStroke    : UIStroke? = ReadyButton:FindFirstChildOfClass("UIStroke") or ReadyTextBtn:FindFirstChildOfClass("UIStroke")

local LobbySongs	 = PlayerGui.Sounds.LobbyMusic

-- Vars and consts
local READY_COLOR    = Color3.fromRGB(0, 255, 0)
local UNREADY_COLOR  = Color3.fromRGB(255, 0, 100)
local GRAYSCALE_INFO = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local STROKE_INFO    = TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

local ChosenSong	 = nil
local LastSong		 = nil
local ReadyCC        : ColorCorrectionEffect? = nil
local GrayscaleTween : Tween? = nil
local StrokeTween    : Tween? = nil

-- [[ funcs ]] --

-- Gets or creates the dedicated ColorCorrectionEffect for the ready grayscale effect
local function getReadyCC() : ColorCorrectionEffect
	local cc = Lighting:FindFirstChild("ReadyCC")
	if cc and cc:IsA("ColorCorrectionEffect") then
		return cc
	end

	local newCC = Instance.new("ColorCorrectionEffect")
	newCC.Name = "ReadyCC"
	newCC.Saturation = 0
	newCC.Parent = Lighting
	return newCC
end

-- Updates ready button visuals and environment grayscale based on isReady state
local function updateReadyState(isReady : boolean, instant : boolean?) : ()
	local targetColor = isReady and READY_COLOR or UNREADY_COLOR
	local targetSaturation = isReady and 0 or -1

	ReadyTextBtn.Text = isReady and "UNREADY UP" or "READY UP"

	if ReadyStroke then
		if StrokeTween then
			StrokeTween:Cancel()
		end
		if instant then
			ReadyStroke.Color = targetColor
		else
			StrokeTween = TweenService:Create(ReadyStroke, STROKE_INFO, {Color = targetColor})
			StrokeTween:Play()
		end
	end

	if ReadyCC then
		if GrayscaleTween then
			GrayscaleTween:Cancel()
		end
		if instant then
			ReadyCC.Saturation = targetSaturation
		else
			GrayscaleTween = TweenService:Create(ReadyCC, GRAYSCALE_INFO, {Saturation = targetSaturation})
			GrayscaleTween:Play()
		end
	end
end

-- Toggles music
local function toggleMusic()
	for _, song in pairs(LobbySongs:GetChildren()) do
		TweenService:Create(song, TweenInfo.new(1), {Volume = 0.1}):Play()
	end
end

-- Main function
function StartScreen.Function()
	if Player.Team == game.Teams.Spectators then
        repeat task.wait() until Player:GetAttribute("justJoined") == false

        -- Fade-in
        for _, obj in pairs(TheGui:GetDescendants()) do
            if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                TweenService:Create(obj, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
                TweenService:Create(obj, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {TextStrokeTransparency = 0.5}):Play()
            elseif obj:IsA("UIStroke") and (obj:FindFirstAncestor("Options") or obj:FindFirstAncestor("Stats")) then
                TweenService:Create(obj, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Transparency = 0}):Play()
            elseif obj:IsA("Frame") and obj.Parent.Name == "ExpBar" then
                TweenService:Create(obj, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {BackgroundTransparency = 0}):Play()
            elseif obj:IsA("ImageLabel") then
                TweenService:Create(obj, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {ImageTransparency = 0}):Play()
            end
        end
        
        -- Ready toggle
        ReadyCC = getReadyCC()
        local initialReady = Player:GetAttribute("isReady")
        updateReadyState(initialReady ~= false, true)

        ReadyTextBtn.MouseButton1Click:Connect(function()
            local isReady = Player:GetAttribute("isReady") == true
            SettingsService.UpdateSetting:Fire("isReady", not isReady)
        end)

        Player:GetAttributeChangedSignal("isReady"):Connect(function()
            updateReadyState(Player:GetAttribute("isReady") == true, false)
        end)

        -- Status
        GameStatus.Status.Text = Status.Value
        Status.Changed:Connect(function(status)
            GameStatus.Status.Text = status
        end)
        
        GameStatus.Timer.Text = ""
        TimeLeft.Changed:Connect(function(new)
            if new > 0 then
                GameStatus.Timer.Text = string.format("%.2i:%.2i<font size = '10'>.%.2i</font>", math.floor(new / 60), math.floor(new % 60), (new % 1) * 100)
            else
                GameStatus.Timer.Text = ""
            end
        end)

        -- Lobby music
        task.spawn(function()
            ChosenSong = nil
            repeat
                ChosenSong = LobbySongs:GetChildren()[math.random(1, #LobbySongs:GetChildren())]
            until ChosenSong ~= nil and (LastSong == nil or ChosenSong.Name ~= LastSong.Name)

            NowPlaying.Text = string.format("\"%s\"", ChosenSong.Name)
            ChosenSong:Play()
            task.wait(ChosenSong.TimeLength + 5)
        end)
        
        toggleMusic()
    else
        local existingCC = Lighting:FindFirstChild("ReadyCC")
        if existingCC and existingCC:IsA("ColorCorrectionEffect") then
            existingCC.Saturation = 0
        end
    end
end

return StartScreen