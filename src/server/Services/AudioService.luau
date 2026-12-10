--!strict
-- AudioService: sons do jogo pelo nome, com os IDs em Config.Sons (ex.: Config.Sons.Entregar
-- = "rbxassetid://123"). Nomes sem ID (ou com "") são ignorados, por isso o jogo funciona
-- sem sons e cada um passa a tocar assim que se põe o ID na Config.
--   AudioService.play(player, "Nome")   -> só esse jogador ouve (tocado no cliente)
--   AudioService.playAt(posição, "Nome") -> som 3D naquele sítio (todos ouvem por perto)
-- O cliente do kit ouve o remote "Som" e toca o som correspondente.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Config"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local AudioService = {}

local function idOf(name: string): string?
	local sounds = (Config :: any).Sons
	local value = sounds and sounds[name]
	if type(value) ~= "string" or value == "" then
		return nil
	end
	if string.match(value, "^rbxasset://sounds/[%w_%.%-]+$") then
		return value -- som que vem com o próprio Roblox
	end
	local digits = string.match(value, "^rbxassetid://(%d+)$") or string.match(value, "^(%d+)$")
	return if digits then `rbxassetid://{digits}` else nil
end

function AudioService.has(name: string): boolean
	return idOf(name) ~= nil
end

function AudioService.play(player: Player, name: string)
	if idOf(name) then
		Remotes.get("Som"):FireClient(player, name)
	end
end

function AudioService.playAt(position: Vector3, name: string, volume: number?)
	local id = idOf(name)
	if not id then
		return
	end
	local holder = Instance.new("Attachment")
	holder.Name = `Som_{name}`
	holder.WorldPosition = position
	holder.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume or 0.8
	sound.RollOffMaxDistance = 80
	sound.Parent = holder
	sound:Play()
	Debris:AddItem(holder, 10)
end

function AudioService.start()
	Remotes.get("Som") -- cria o remote para o cliente o encontrar
end

return AudioService
