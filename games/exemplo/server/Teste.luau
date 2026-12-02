--!strict
-- Ajudas TEMPORÁRIAS para testar (não deixar ligado ao publicar o jogo).
-- Config.Teste.NascerEm = "NomeDaZona": cada vez que o personagem aparece, é levado para o
-- centro dessa Part (ex.: "ZonaDescanso6", ao lado da zona da abelha).
-- Sem Config.Teste (ou com NascerEm = nil), este módulo não faz nada.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Config"))

local Teste = {}

local function moveToSpawn(character: Model, zoneName: string)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then
		return
	end
	local zone = workspace:FindFirstChild(zoneName, true)
	if not zone or not zone:IsA("BasePart") then
		warn(`[Teste] zona "{zoneName}" não encontrada para o jogador nascer`)
		return
	end
	task.wait(0.1) -- deixa o Roblox acabar de colocar o personagem no spawn normal
	character:PivotTo(zone.CFrame * CFrame.new(0, zone.Size.Y / 2 + 4, 0))
end

function Teste.start()
	local settings = (Config :: any).Teste
	local zoneName = settings and settings.NascerEm
	if type(zoneName) ~= "string" then
		return
	end
	warn(`[Teste] MODO DE TESTE: os jogadores nascem em "{zoneName}" (tirar Config.Teste antes de publicar)`)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			local ok, err = pcall(moveToSpawn, character, zoneName)
			if not ok then
				warn(`[Teste] erro: {err}`)
			end
		end)
		if player.Character then
			task.spawn(moveToSpawn, player.Character, zoneName)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return Teste
