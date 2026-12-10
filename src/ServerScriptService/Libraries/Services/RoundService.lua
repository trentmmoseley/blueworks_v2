-- Services
local Players         = game:GetService("Players")
local RepStorage      = game:GetService("ReplicatedStorage")
local RunService      = game:GetService("RunService")

-- Modules and objects
local Knit            = require(RepStorage.Packages.Knit)
local RoundService    = Knit.CreateService({
    Name = "RoundService",
    Client = {},
    Map = nil,
    Subjects = {770},
})

local GameValues      = RepStorage.GameValues
local NodesLeft       = GameValues.Numbers.NodesLeft
local Status          = GameValues.Strings.Status
local TimeLeft        = GameValues.Numbers.TimeLeft

local Lerp            = require(RepStorage.Modules.Util.Math.Lerp)
local WeightSystem    = require(RepStorage.Modules.Util.Math.WeightSystem)

local PNDRInfoRep     = require(RepStorage.Modules.Data.PNDRSubjects)

local ResultsScreen   = require(RepStorage.Remotes.ResultsScreen):Server()

-- Vars and consts
local VOTE_DURATION   = 15

-- Endgame decay: once every Node is calibrated, all subentities (e.g. the
-- Necromanced) wither away at this much health per second until they die
local SUBENTITY_DECAY = 2

local TIME_LIMITS     = {
    Classic           = 15
}

local RESULT_MSGS     = {
    Squadmates        = {
        Color = Color3.fromRGB(0, 255, 0),
        Messages = {
            "All P.N.D.R. Subjects contained",
            "The area has been declared safe",
            {
                "Good job.",
                "Great work.",
                "A job well done.",
                "Mission accomplished.",
                "Mission complete.",
                "Excellent work.",
                "We have a great team here.",
                "Operation completion.",
                "You are now clear for extraction.",
                "Extraction arrives soon.",
                "Report to perimeter for extraction.",
                "Commence recontainment efforts.",
                "Well done, y'all.",
                "Good work, team.",
                "Good work, everyone.",
                "Great job.",
                "Excellent job.",
                "Begin recontainment.",
                "We did it, y'all.",
                "You did good.",
                "Mission completion.",
                "Mission success."
            }
        }
    },
    Subjects         = {
        Color = Color3.fromRGB(255, 0, 0),
        Messages = {
            "Contact with all Squadmates lost",
            "Presence of P.N.D.R. Subjects reconfirmed",
            {
                "Lockdown for all citizens within twenty-five mile radius initiated.",
				"Shelter-in-place order for state declared.",
                "Area of interest expanded by twenty-five miles.",
                "Mission aborted.",
                "Mission has been declared a failure.",
                "Mission failed.",
                "Mission failure.",
                "Operation failure.",
                "Operation aborted.",
                "Operation has been declared a failure.",
            },
        }
    }
}

-- [[ funcs ]] --

-- Counts subentities present in-match
local function countSubentities(entitycode : number) : {Model}
    local SubentityList = PNDRInfoRep[entitycode].Subentities
    local FoundSubentities = {}

    for _, entity in game.Workspace:WaitForChild("Characters"):GetChildren() do
        if SubentityList[entity.Name] and entity:GetAttribute("isNPC") == true then
            table.insert(FoundSubentities, entity)
        end
    end

    return FoundSubentities
end

-- Calculates Node progress
function RoundService:NodeProgress() : number
    return 1 - GameValues.Numbers.NodesLeft.Value / math.max(GameValues.Numbers.NodesLeft:GetAttribute("Init"), 1)
end

-- Counts ready players
function RoundService:GetReadyPlayers() : {}
    local Plrs = {}

    for _, plr in game.Teams.Spectators:GetPlayers() do
        if plr:GetAttribute("isReady") == true and plr:GetAttribute("justJoined") ~= true then
            table.insert(Plrs, plr)
        end
    end

    return Plrs
end

-- Waits for players
function RoundService:WaitForPlayers() : ()
    local WaitConn = nil
    Status.Value = "Waiting for players..."
    
    WaitConn = RunService.PreSimulation:Connect(function(dt)
        if #self:GetReadyPlayers() > 0 then
            WaitConn:Disconnect()
            WaitConn = nil
        end
    end)

    repeat task.wait() until not WaitConn
end

-- Intermission
function RoundService:Intermission() : boolean
    TimeLeft.Value = 30
    Status.Value = "Intermission"
    
    local WaitConn = nil
    WaitConn = RunService.PreSimulation:Connect(function(dt)
        TimeLeft.Value = math.max(TimeLeft.Value - dt, 0)
        if #self:GetReadyPlayers() > 0 then
            if TimeLeft.Value == 0 then
                WaitConn:Disconnect()
                WaitConn = nil
                return true
            end
        else
            WaitConn:Disconnect()
            WaitConn = nil
            return false
        end
    end)
end

-- Spawn voting
function RoundService:SpawnVoting() : ()
    self.Map = game.Workspace:FindFirstChild("Playspace")
    if not self.Map then return end

    local SpawnFolder = self.Map.Spawns.Characters

    -- Runs one team's vote and dispatches its members to the winning spawn
    local function runTeamVote(teamName : string) : ()
        local Team = game.Teams:FindFirstChild(teamName)
        local TeamSpawns = SpawnFolder and SpawnFolder:FindFirstChild(teamName)
        if not Team or not TeamSpawns then return end
        if #Team:GetPlayers() == 0 then return end

        local Spawns = TeamSpawns:GetChildren()
        if #Spawns == 0 then return end

        -- Squadmates only get two random spawn choices
        if teamName == "Squadmates" then
            while #Spawns > 2 do
                local ChosenSpawn = Spawns[math.random(1, #Spawns)]
                table.remove(Spawns, table.find(Spawns, ChosenSpawn))
                ChosenSpawn:Destroy()
            end
        end

        -- Choices are keyed by spawn name
        local Choices = {}
        for _, sp in Spawns do
            sp.Transparency = 1
            table.insert(Choices, sp.Name)
        end

        local Winner = self.VoteService:Vote(teamName.."Spawn", Choices, VOTE_DURATION, teamName)
        if not Winner then return end

        local WinnerSpawn = TeamSpawns:FindFirstChild(Winner)
        if not WinnerSpawn then return end

        -- Dispatches the entire team to the winning spawn
        for _, plr in Team:GetPlayers() do
            local Character = plr.Character
            if Character then
                Character:PivotTo(WinnerSpawn:GetPivot() * CFrame.new(math.random(-4, 4), 3, math.random(-4, 4)))
            end
        end
    end

    -- Both teams vote at the same time; the round starts once every vote has ended
    local Threads = {}
    for _, teamName in {"Squadmates", "Subjects"} do
        table.insert(Threads, task.spawn(runTeamVote, teamName))
    end

    for _, thread in Threads do
        while coroutine.status(thread) ~= "dead" do
            task.wait()
        end
    end
end

-- Marks every remaining Squadmate as Lost: they stop counting for the round and
-- each client is told to start the Time Up sequence
function RoundService:MarkSquadmatesLost() : ()
    for _, char in self.TeamService:GetTeamMembers("Squadmates") or {} do
        local Player = Players:GetPlayerFromCharacter(char)
        if Player then
            local EntityCode = self.Subjects[math.random(1, #self.Subjects)]
            self.SequenceService:MarkLost(Player, EntityCode)
        end
    end
end

-- Main round loop
function RoundService:Classic() : (string, string)
    Status.Value = "Mission in progress"
    local Winner, Outcome = "", ""

    local TimeElapsed = 0
    local SubjectsSeen = false -- only counts a purge after Subjects entities were actually present
    TimeLeft.Value = TIME_LIMITS.Classic
    TimeLeft:SetAttribute("Init", TimeLeft.Value)

    local MainConn : RBXScriptConnection = nil
    MainConn = RunService.PreSimulation:Connect(function(dt)
        TimeElapsed += dt
        if NodesLeft.Value > 0 then -- timer does not go down if all nodes captured
            TimeLeft.Value = math.max(TimeLeft.Value - dt, 0)
        end
        TimeLeft:SetAttribute("TimeElapsed", TimeElapsed)

        -- Time up: every remaining Squadmate is Lost, night vision dies for
        -- good, then the Subjects win
        if TimeLeft.Value == 0 then
            self:MarkSquadmatesLost()
            self.NightVisionService:Disable()
            Winner = "Subjects"
            Outcome = "TIME_UP"
        end

        -- Squadmates wiped out; Lost Squadmates are no longer counted
        if Winner == "" then
            local SquadmatesLeft = 0
            for _, char in self.TeamService:GetTeamMembers("Squadmates") or {} do
                if not self.SequenceService:IsLost(char) then
                    SquadmatesLeft += 1
                end
            end

            if SquadmatesLeft == 0 then
                Winner = "Subjects"
                Outcome = "SQUADMATES_WIPED"
            end
        end

        -- Subentities
        local Decaying = self:NodeProgress() == 1
        for _, entity in RoundService.Subjects do
            local EntityInfo = PNDRInfoRep[entity]
            local Subentities = countSubentities(entity)
            local IdealCount = game.Workspace.Characters:FindFirstChild(EntityInfo.Name) and math.round(Lerp(EntityInfo.SECount[1], EntityInfo.SECount[2], self:NodeProgress())) or 0
            if #Subentities < IdealCount then
                local ChosenEntity = WeightSystem(EntityInfo.Subentities)
                local Spawns = game.Workspace:WaitForChild("Playspace").Spawns.Characters.Subjects:GetChildren()
                local ChosenSpawn = Spawns[math.random(1, #Spawns)]
                self.NPCService:CreateNPC(ChosenEntity, ChosenSpawn.CFrame)
            end

            -- Endgame decay: with every Node calibrated, subentities wither away
            if Decaying then
                for _, subentity in Subentities do
                    local Hum = subentity.Parent and subentity:FindFirstChildOfClass("Humanoid")
                    if Hum and Hum.Health > 0 then
                        self.HealthService:Damage(subentity, SUBENTITY_DECAY * dt)
                    end
                end
            end
        end

        -- Subject(s) purged: every Subjects entity (e.g. the Proxy) is dead or gone
        local Subjects = self.TeamService:GetTeamMembers("Subjects")
        local SubjectsAlive = 0

        if Subjects then
            for _, char in Subjects do
                local Hum = char.Parent and char:FindFirstChildOfClass("Humanoid")
                if Hum and Hum.Health > 0 then
                    SubjectsAlive += 1
                end
            end
        end

        if SubjectsAlive > 0 then
            SubjectsSeen = true
        elseif SubjectsSeen then
            Winner = "Squadmates"
            Outcome = "SUBJECTS_PURGED"
        end

        -- End of game
        if Winner ~= "" then
            MainConn:Disconnect()
            MainConn = nil
        end
    end)

    repeat task.wait() until not MainConn

    -- Time up: every AI entity leaves the game; the Time Up sequences act
    -- through client-side rigs instead
    if Outcome == "TIME_UP" then
        self.NPCService:RemoveAllNPCs()
    end

    -- Announces result
	if RESULT_MSGS[Winner] then
		self.StraySoundService:GlobalSound("GlobalAnn")
		for i, msg in ipairs(RESULT_MSGS[Winner]["Messages"]) do
			local UsedMsg = i < 3 and msg or msg[math.random(1, #msg)]
			local UsedColor = i < 3 and Color3.fromHSV(0, 0, 1) or RESULT_MSGS[Winner]["Color"]

			for _, plr in pairs(Players:GetPlayers()) do
				if plr.Team ~= game.Teams.Spectators and (plr.Team == game.Teams.Subjects or TimeLeft.Value > 0) then
					self.CommsService:SendSubtitle(nil, plr, UsedMsg, UsedColor)
				end
			end

			task.wait(1)
		end
	end

    Status.Value = "Mission over"

    -- Prepares players for the results screen: freezes them, disables NV and clears
    -- effects. Lost Squadmates are skipped: they are undergoing their Time Up
    -- sequence instead of viewing the results
    for _, plr in Players:GetPlayers() do
        if plr.Team ~= game.Teams.Spectators and not self.SequenceService:IsLost(plr) then
            plr:SetAttribute("ResultsActive", true)

            local Character = plr.Character
            local CharClass = Character and self.CharService:GetCharacterClass(Character)

            if CharClass then
                local NVClass = CharClass.NVClass
                if NVClass and NVClass.doNightVision then
                    NVClass:Toggle(false)
                end

                if CharClass.EffectClass then
                    for effect, _ in CharClass.EffectClass.Effects do
                        self.EffectService:Remove(Character, effect)
                    end
                end
            end
        end
    end

    -- Lost Squadmates never see the results screen
    ResultsScreen:FireWithFilter(function(plr : Player)
        return not self.SequenceService:IsLost(plr)
    end, Winner, Outcome)
    return Winner, Outcome
end

function RoundService:KnitInit()
    self.TeamService = _G.Knit.GetService("TeamService")
    self.CommsService = _G.Knit.GetService("CommsService")
    self.StraySoundService = _G.Knit.GetService("StraySoundService")
    self.CharService = _G.Knit.GetService("CharService")
    self.EffectService = _G.Knit.GetService("EffectService")
    self.HealthService = _G.Knit.GetService("HealthService")
    self.VoteService = _G.Knit.GetService("VoteService")
    self.NPCService = _G.Knit.GetService("NPCService")
    self.SequenceService = _G.Knit.GetService("SequenceService")
    self.NightVisionService = _G.Knit.GetService("NightVisionService")

    -- Results state ends when the character is reloaded
    local function watchPlayer(plr : Player)
        plr.CharacterAdded:Connect(function()
            plr:SetAttribute("ResultsActive", false)
        end)
    end

    Players.PlayerAdded:Connect(watchPlayer)
    for _, plr in Players:GetPlayers() do
        watchPlayer(plr)
    end
end

return RoundService