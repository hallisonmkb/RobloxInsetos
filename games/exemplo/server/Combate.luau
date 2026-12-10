--!strict
-- Combate e corrida do jogador (tudo validado no servidor):
-- - Remote "Atacar": bate no inseto que estiver à frente (ZoneEnemy.attack). O dano cresce
--   com o nível. Não se pode atacar com os ovos nas mãos (é preciso soltá-los primeiro).
-- - Remote "Correr" (true/false): corre enquanto houver energia; a energia gasta-se a
--   correr e recupera parado ou a andar. O cliente vê o atributo "Energia" (0 a 100).
-- Valores em Config.Combate e Config.Corrida.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Config"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local ProgressionService = require(Services:WaitForChild("ProgressionService")) :: any
local AudioService = require(Services:WaitForChild("AudioService")) :: any
local ZoneEnemy = require(script.Parent:WaitForChild("ZoneEnemy")) :: any

local Combate = {}

local lastAttack: { [Player]: number } = {} -- instante a partir do qual pode voltar a atacar
local lastStrong: { [Player]: number } = {} -- instante em que o ataque forte fica recarregado
local nextDodge: { [Player]: number } = {} -- instante em que pode esquivar outra vez
local lastGuardDown: { [Player]: number } = {} -- instante em que baixou a guarda
local wantsRun: { [Player]: boolean } = {}
local energy: { [Player]: number } = {}
local running: { [Player]: boolean } = {}

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 then humanoid else nil
end

local function notice(player: Player, text: string)
	player:SetAttribute("Aviso", text)
	player:SetAttribute("AvisoId", ((player:GetAttribute("AvisoId") :: number?) or 0) + 1)
end

function Combate.start()
	local combat: any = (Config :: any).Combate
	local sprint: any = (Config :: any).Corrida

	if combat then
		-- Dois ataques: o rápido (pouco dano, quase sem espera) e o forte (muito dano, mas com
		-- uma espera grande e sem poder atacar logo a seguir). O cliente diz qual quer
		-- ("forte" ou nada); o servidor confere as esperas e calcula o dano.
		Remotes.onServer("Atacar", 6, function(player: Player, kind: any)
			if not humanoidOf(player) then
				return
			end
			local strong = kind == "forte" and combat.Forte ~= nil
			local now = os.clock()
			if player:GetAttribute("Defendendo") == true then
				return -- com a guarda levantada não se ataca
			end
			if now < (lastAttack[player] or 0) then
				return -- ainda a recuperar do último ataque
			end
			if strong and now < (lastStrong[player] or 0) then
				return -- o ataque forte ainda não recarregou
			end
			if player:GetAttribute("Segurando") == true then
				notice(player, "Solta os ovos (G) para poderes atacar!")
				lastAttack[player] = now + combat.Intervalo
				return
			end
			local level = ProgressionService.getLevel(player)
			local damage = combat.Dano * (1 + combat.DanoPorNivel * (level - 1))
			local range = combat.Alcance
			if strong then
				damage *= combat.Forte.Multiplicador
				range = combat.Forte.Alcance or range
				lastStrong[player] = now + combat.Forte.Recarga
				lastAttack[player] = now + combat.Forte.Pausa -- fica um instante sem poder atacar
			else
				lastAttack[player] = now + combat.Intervalo
			end
			local hit = ZoneEnemy.attack(player, damage, range, strong)
			if not hit then
				AudioService.play(player, "GolpeFalha")
			end
		end)
	end

	-- Defesa (manter C, o botão ou L1): reduz o dano; se a guarda for levantada mesmo antes
	-- do golpe, é defesa perfeita (ver hurt() no ZoneEnemy). Para não dar para "martelar" o
	-- botão, a janela perfeita só conta se a guarda esteve em baixo algum tempo.
	local defense: any = (Config :: any).Defesa
	if defense then
		Remotes.onServer("Defender", 10, function(player: Player, on: any)
			local now = os.clock()
			if on == true and humanoidOf(player) and player:GetAttribute("Segurando") ~= true then
				if player:GetAttribute("Defendendo") ~= true then
					local rested = now - (lastGuardDown[player] or 0) >= defense.Descanso
					player:SetAttribute("DefesaDesde", if rested then now else now - 60)
					player:SetAttribute("Defendendo", true)
				end
			elseif player:GetAttribute("Defendendo") == true then
				player:SetAttribute("Defendendo", false)
				lastGuardDown[player] = now
			end
		end)
	end

	-- Esquiva: o cliente dá o impulso (é ele que move o personagem); o servidor confere a
	-- recarga e a energia e dá um instante de invulnerabilidade (atributo "InvulAte", que o
	-- ZoneEnemy respeita em todas as mordidas, golpes em área e investidas).
	local dodge: any = (Config :: any).Esquiva
	if dodge then
		Remotes.onServer("Esquivar", 4, function(player: Player)
			if not humanoidOf(player) then
				return
			end
			local now = os.clock()
			if now < (nextDodge[player] or 0) then
				return
			end
			if sprint then
				local value = energy[player] or sprint.Energia
				if value < dodge.Custo then
					notice(player, "Sem energia para esquivar!")
					return
				end
				energy[player] = value - dodge.Custo
			end
			nextDodge[player] = now + dodge.Recarga
			player:SetAttribute("InvulAte", now + dodge.Invulneravel)
			AudioService.play(player, "Esquiva")
		end)
	end

	if sprint then
		Remotes.onServer("Correr", 10, function(player: Player, on: any)
			wantsRun[player] = on == true
		end)
		local publishAt = 0
		RunService.Heartbeat:Connect(function(dt)
			local now = os.clock()
			local publish = now - publishAt > 0.2
			if publish then
				publishAt = now
			end
			for _, player in Players:GetPlayers() do
				local humanoid = humanoidOf(player)
				local value = energy[player] or sprint.Energia
				if humanoid then
					local moving = humanoid.MoveDirection.Magnitude > 0.1
					local canRun = wantsRun[player] == true and moving and value > 0
					-- Depois de esgotar, só volta a correr com um mínimo de energia.
					if canRun and not running[player] and value < sprint.MinimoParaCorrer then
						canRun = false
					end
					running[player] = canRun
					if canRun then
						value = math.max(0, value - sprint.GastoPorSegundo * dt)
					else
						value = math.min(sprint.Energia, value + sprint.RecuperaPorSegundo * dt)
					end
					local target = if canRun then sprint.Velocidade else sprint.VelocidadeNormal
					if humanoid.WalkSpeed ~= target then
						humanoid.WalkSpeed = target
					end
				end
				energy[player] = value
				if publish then
					player:SetAttribute("Energia", math.floor(value / sprint.Energia * 100 + 0.5))
					player:SetAttribute("Correndo", running[player] == true)
				end
			end
		end)
	end

	Players.PlayerRemoving:Connect(function(player)
		lastAttack[player] = nil
		lastStrong[player] = nil
		nextDodge[player] = nil
		lastGuardDown[player] = nil
		wantsRun[player] = nil
		energy[player] = nil
		running[player] = nil
	end)
end

return Combate
