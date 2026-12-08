local StartScreen    = {}

-- [[ funcs ]] --

-- Main function
function StartScreen.Function()
	for _, mod in script:GetDescendants() do
        if mod:IsA("ModuleScript") then
            task.spawn(require(mod).Function)
        end
    end
end

return StartScreen
