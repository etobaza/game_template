--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Component = require(ReplicatedStorage.Packages.Component)

type ScreenPrompt = {
	Instance: Instance,
	_connection: RBXScriptConnection?,
}

return function(controllers: { [string]: any })
	local ScreenPrompt = Component.new({ Tag = "ScreenPrompt" }) :: any

	function ScreenPrompt.Start(self: ScreenPrompt)
		local prompt = self.Instance
		if not prompt:IsA("ProximityPrompt") then
			return
		end
		self._connection = prompt.Triggered:Connect(function()
			local screen = prompt:GetAttribute("Screen")
			if type(screen) == "string" then
				local ok, problem = pcall(controllers.UIController.Open, controllers.UIController, screen)
				if not ok then
					warn(`[ScreenPrompt] {problem}`)
				end
			end
		end)
	end

	function ScreenPrompt.Stop(self: ScreenPrompt)
		if self._connection then
			self._connection:Disconnect()
			self._connection = nil
		end
	end

	return ScreenPrompt
end
