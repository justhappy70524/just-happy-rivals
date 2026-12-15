if not game:IsLoaded() then game.Loaded:Wait() end
while not game:GetService("Players").LocalPlayer do task.wait(0.1) end
if _G.JustHappyUnload then pcall(_G.JustHappyUnload) task.wait(0.2) end

_G.JH_Ctx = _G.JH_Ctx or {}
_G.JH_Ctx.Token = math.random(1, 999999)
_G.JustHappyCurrentToken = _G.JH_Ctx.Token

local BaseUrl = "https://raw.githubusercontent.com/justhappy70524/just-happy-rivals/refs/heads/main/"
local Modules = {
	"config.lua",
	"ui.lua",
	"combat_movement.lua",
	"teleport.lua",
	"pickup.lua",
	"core.lua"
}

for _, fileName in ipairs(Modules) do
	local ok, src = pcall(function()
		return game:HttpGet(BaseUrl .. fileName .. "?t=" .. tostring(os.clock()))
	end)
	if ok and type(src) == "string" and #src > 0 then
		local fn, loadErr = loadstring(src)
		if fn then
			local runOk, runErr = pcall(fn)
			if not runOk then
				warn("[JH Loader] 실행 오류 (" .. fileName .. "): " .. tostring(runErr))
			end
		else
			warn("[JH Loader] 문법 오류 (" .. fileName .. "): " .. tostring(loadErr))
		end
	else
		warn("[JH Loader] 다운로드 실패 (" .. fileName .. "): " .. tostring(src))
	end
end
