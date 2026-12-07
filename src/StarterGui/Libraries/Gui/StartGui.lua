local StartScreen    = {}

-- Services
local Players        = game:GetService("Players")
local Rand 			 = Random.new()
local RunService 	 = game:GetService("RunService")
local TweenService   = game:GetService("TweenService")

-- Players
local Player         = Players.LocalPlayer
local PlayerGui      = Player.PlayerGui

-- Modules and objects
local TheGui         = PlayerGui:WaitForChild(script.Name)
local Frame 		 = TheGui:WaitForChild("Frame")

local SoundsFolder 	 = PlayerGui:WaitForChild("Sounds")

local BootScreen	 = Frame.BootScreen
local BootBG		 = BootScreen.Background
local BGElements	 = BootBG.WorldModel:WaitForChild("BGElements")
local BGGrid		 = BGElements:WaitForChild("BGGrid").Texture

local Title 		 = BootScreen.TitleScreen
local Logo 		 	 : ImageLabel = Title.Logo
local Blueworks 	 : TextLabel = Title.Blueworks
local ButtonPrompt 	 : TextLabel = Title.ButtonPrompt
local ByKrabb 		 : TextLabel = Title.ByKrabb

local Signature 	 = BootScreen.Signature.Signature

local SettingsService = _G.Knit.GetService("SettingsService")
local _effects 	 	 = require(PlayerGui.Libraries.Gui._EFFECTS)

-- Vars and consts
local MAX_LTR_OFFSET = 20
local MIN_LTR_OFFSET = 5

-- [[ funcs ]] --

-- Generates abs. val modifier
local function getAbsMod() : number
	return (math.random(0, 1) == 1) and 1 or -1
end

-- Runs the start sequence for a freshly loaded character; justJoined is
-- cleared only after the sequence has fully stopped, so the sequence does
-- not replay on later respawns
local function runSequence(character : Model) : ()
	local Sounds = SoundsFolder:FindFirstChild("StartScreen") or SoundsFolder:WaitForChild("StartScreen", 5)
	if not Sounds then
		warn("StartGui: 'StartScreen' folder not found in PlayerGui.Sounds; running start sequence without audio.")
	end

	TheGui.Enabled = true

	-- General stuff
	local GridScroll = RunService.PreRender:Connect(function(dt)
		BGGrid.OffsetStudsU += dt * 8
		BGGrid.OffsetStudsV += (dt * 8 / 3)
	end)

	-- [[ boot screen ]] --

	task.wait(1.5)
	BootScreen.Visible = true
	_effects:CreateBuffer(BootScreen, 3)
	Frame._static.Visible = true
	TweenService:Create(Frame._static, TweenInfo.new(1/2), {ImageTransparency = 1}):Play()

	if Sounds then
		Sounds.Stage1.Button:Play()
		task.wait(.125)
		Sounds.Stage1.Beep:Play()
		task.wait(Sounds.Stage1.Button.TimeLength)
		Sounds.Stage1.Whirr:Play()
		Sounds.Stage1.Hum:Play()
	end

	-- Signature
	task.delay(6, function()
		Signature.Parent.ImageTransparency = 1
		if Sounds then
			Sounds.Stage2.Startup:Play()
		end

		for _, ltr : BasePart in Signature.Letters:GetChildren() do
			local OrigCF : CFrame = ltr.CFrame
			ltr:PivotTo(OrigCF
				* CFrame.new(Rand:NextNumber(MIN_LTR_OFFSET, MAX_LTR_OFFSET) * getAbsMod(), Rand:NextNumber(MIN_LTR_OFFSET, MAX_LTR_OFFSET) * getAbsMod(), Rand:NextNumber(MIN_LTR_OFFSET, MAX_LTR_OFFSET) * getAbsMod())
				* CFrame.Angles(math.rad(Rand:NextNumber(0, 360)), math.rad(Rand:NextNumber(0, 360)), math.rad(Rand:NextNumber(0, 360)))
			)
			TweenService:Create(ltr, TweenInfo.new(3, Enum.EasingStyle.Linear), {CFrame = OrigCF}):Play()
		end
		TweenService:Create(Signature.Parent, TweenInfo.new(3), {ImageTransparency = 0}):Play()
		task.wait(6)
		TweenService:Create(Signature.Parent, TweenInfo.new(3), {ImageTransparency = 1}):Play()
	end)

	TweenService:Create(BootScreen.Epilepsy, TweenInfo.new(1), {TextTransparency = 0, TextStrokeTransparency = 1/2}):Play()
	task.wait(6)
	TweenService:Create(BootScreen.Epilepsy, TweenInfo.new(1), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()

	-- End first stage
	task.wait(10)
	Frame.Monster.Visible = true
	BootScreen.Visible = false
	task.wait(1/40)
	Frame._static.Visible = true
	Frame._static.ImageTransparency = 0
	Frame.Monster.Visible = false
	if Sounds then
		Sounds.Stage1.Button:Play()
		Sounds.Stage1.Hum:Stop()
	end
	task.wait(1/40)
	TweenService:Create(Frame._static, TweenInfo.new(1/16), {ImageTransparency = 1}):Play()

	task.wait(3)

	-- The sequence has fully stopped; only now is the join acknowledged
	GridScroll:Disconnect()
	TheGui.Enabled = false
	SettingsService.UpdateSetting:Fire("justJoined", false)
end

-- Main function
function StartScreen.Function()
	-- The sequence initiates when a character loads with justJoined set
	local function onCharacter(character : Model) : ()
		if Player:GetAttribute("justJoined") == true then
			runSequence(character)
		end
	end

	if Player.Character then
		onCharacter(Player.Character)
	end
	Player.CharacterAdded:Connect(onCharacter)
end

return StartScreen
