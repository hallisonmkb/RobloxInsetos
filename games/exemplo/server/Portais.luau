--!strict
-- Portais e nível 2:
-- - Quando a formiga-rainha é derrotada (ZoneEnemy.onBossDefeated), abre-se na arena um
--   portal azul que leva ao início (ZonaPrincipal) e fica aberto Config.Portais.DuracaoPortalChefe
--   segundos. Quem estava na arena fica com RainhaDerrotada = true nos dados guardados.
-- - No início há um portal vermelho fixo para o nível 2. Só passa quem já derrotou a
--   rainha; os outros veem um aviso.
-- - O nível 2 é construído aqui em código, longe do mapa: uma ilha de rocha escura
--   rodeada de lava, com poças de lava, pedras, vulcões e um portal de regresso. Pisar a
--   lava queima (dano decidido no servidor).
-- Valores em Config.Portais.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Config"))
local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService")) :: any
local AudioService = require(Services:WaitForChild("AudioService")) :: any
local ZoneEnemy = require(script.Parent:WaitForChild("ZoneEnemy")) :: any

local Portais = {}

type Portal = {
	position: Vector3, -- centro do portal (à altura do tronco)
	destination: () -> CFrame?, -- para onde leva
	allowed: ((Player) -> (boolean, string?))?, -- quem pode passar (e o aviso para quem não pode)
	arrival: string, -- aviso ao chegar
	model: Model,
}

local portals: { Portal } = {}
local nextUse: { [Player]: number } = {}
local lavaPools: { BasePart } = {}
local lastBurnNotice: { [Player]: number } = {}

local function notice(player: Player, text: string)
	player:SetAttribute("Aviso", text)
	player:SetAttribute("AvisoId", ((player:GetAttribute("AvisoId") :: number?) or 0) + 1)
end

local function findZone(name: string): BasePart?
	local zone = workspace:FindFirstChild(name, true)
	return if zone and zone:IsA("BasePart") then zone else nil
end

local function topOf(zone: BasePart, x: number, z: number): Vector3
	return (zone.CFrame * CFrame.new(x, zone.Size.Y / 2, z)).Position
end

-- Um portal: anel de peças Neon, disco translúcido, luz, faíscas e um letreiro.
local function buildPortal(
	base: Vector3,
	facing: Vector3,
	color: Color3,
	text: string,
	parent: Instance
): Model
	local model = Instance.new("Model")
	model.Name = "Portal"
	local center = base + Vector3.new(0, 6.5, 0)
	local frame = CFrame.lookAt(center, center + facing)
	local SEGMENTS = 20
	local RADIUS = 5.5
	for i = 1, SEGMENTS do
		local angle = i / SEGMENTS * math.pi * 2
		local part = Instance.new("Part")
		part.Name = "Anel"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.Material = Enum.Material.Neon
		part.Color = color
		part.Size = Vector3.new(RADIUS * 2 * math.pi / SEGMENTS + 0.3, 1.1, 1.1)
		part.CFrame = frame * CFrame.Angles(0, 0, angle) * CFrame.new(0, RADIUS, 0)
		part.Parent = model
	end
	local disc = Instance.new("Part")
	disc.Name = "Disco"
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.ForceField
	disc.Color = color
	disc.Transparency = 0.35
	disc.Size = Vector3.new(0.4, RADIUS * 2, RADIUS * 2)
	disc.CFrame = frame * CFrame.Angles(0, math.rad(90), 0)
	disc.Parent = model
	model.PrimaryPart = disc

	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 4
	light.Range = 40
	light.Parent = disc

	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(color)
	sparks.LightEmission = 1
	sparks.Rate = 30
	sparks.Lifetime = NumberRange.new(1, 2)
	sparks.Speed = NumberRange.new(2, 5)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Size = NumberSequence.new(0.8, 0)
	sparks.Parent = disc

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(280, 60)
	gui.StudsOffsetWorldSpace = Vector3.new(0, RADIUS + 3, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 250
	gui.Parent = disc
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui

	model.Parent = parent
	return model
end

local function addPortal(
	base: Vector3,
	facing: Vector3,
	color: Color3,
	text: string,
	parent: Instance,
	destination: () -> CFrame?,
	arrival: string,
	allowed: ((Player) -> (boolean, string?))?
): Portal
	local portal: Portal = {
		position = base + Vector3.new(0, 4, 0),
		destination = destination,
		allowed = allowed,
		arrival = arrival,
		model = buildPortal(base, facing, color, text, parent),
	}
	table.insert(portals, portal)
	return portal
end

local function removePortal(portal: Portal)
	local index = table.find(portals, portal)
	if index then
		table.remove(portals, index)
	end
	portal.model:Destroy()
end

function Portais.start()
	local settings: any = (Config :: any).Portais
	if not settings then
		return
	end
	local startZone = findZone(settings.ZonaInicio)
	local bossZone = findZone(settings.ZonaChefe)
	if not startZone then
		warn(`[Portais] zona "{settings.ZonaInicio}" não encontrada: sem portais`)
		return
	end

	-- Nível 2: zonas criadas pelo tools/Nivel2.luau (pasta Workspace.ZonasNivel2).
	local level2Zone = findZone(settings.ZonaNivel2)
	for _, item in workspace:GetDescendants() do
		if item:IsA("BasePart") and item.Name == (settings.NomeLava or "LavaN2") then
			table.insert(lavaPools, item)
		end
	end
	local function startArrive(): CFrame?
		return CFrame.new(topOf(startZone, 0, 0) + Vector3.new(0, 4, 0))
	end
	local function hasBeatenBoss(player: Player): (boolean, string?)
		local data = DataService.get(player)
		if data and data.RainhaDerrotada then
			return true
		end
		return false, "Derrote a Formiga-rainha para abrir este portal."
	end

	-- Portal fixo do início para o nível 2 (encostado a um lado da zona) e o de regresso.
	if level2Zone then
		addPortal(
			topOf(startZone, 0, -startZone.Size.Z / 2 + 10),
			startZone.CFrame.RightVector,
			Color3.fromRGB(255, 90, 30),
			"Nível 2",
			workspace,
			function()
				return CFrame.new(topOf(level2Zone, 0, 8) + Vector3.new(0, 4, 0))
			end,
			"Bem-vindo ao nível 2: o mesmo lugar, com insetos novos e mais fortes!",
			hasBeatenBoss
		)
		addPortal(
			topOf(level2Zone, 0, -level2Zone.Size.Z / 2 + 10),
			level2Zone.CFrame.RightVector,
			Color3.fromRGB(80, 170, 255),
			"Voltar ao nível 1",
			workspace,
			startArrive,
			"De volta ao início."
		)
	else
		warn(
			`[Portais] zona "{settings.ZonaNivel2}" não encontrada: corra o tools/Nivel2.luau na Command Bar`
		)
	end
	-- Portal da arena: aparece quando a rainha é derrotada.
	local bossPortal: Portal? = nil
	ZoneEnemy.onBossDefeated(function(killer: Player, zone: BasePart, position: Vector3)
		-- Todos os que estavam na arena ficam com o nível 2 desbloqueado.
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local inArena = false
			if root and root:IsA("BasePart") then
				local p = zone.CFrame:PointToObjectSpace(root.Position)
				inArena = math.abs(p.X) <= zone.Size.X / 2 + 10 and math.abs(p.Z) <= zone.Size.Z / 2 + 10
			end
			if player == killer or inArena then
				local data = DataService.get(player)
				if data then
					data.RainhaDerrotada = true
				end
				notice(player, "Abriu-se um portal! O nível 2 está desbloqueado.")
			end
		end
		if bossPortal then
			removePortal(bossPortal)
		end
		local local3 = zone.CFrame:PointToObjectSpace(position)
		local base = topOf(zone, local3.X, local3.Z)
		local created = addPortal(
			base,
			zone.CFrame.RightVector,
			Color3.fromRGB(80, 170, 255),
			"Portal para o início",
			workspace,
			startArrive,
			"De volta ao início. O portal vermelho leva ao nível 2."
		)
		bossPortal = created
		AudioService.playAt(base, "PortalAbre", 1)
		task.delay(settings.DuracaoPortalChefe or 180, function()
			if bossPortal == created then
				bossPortal = nil
			end
			removePortal(created)
		end)
	end)
	if not bossZone then
		warn(`[Portais] zona "{settings.ZonaChefe}" não encontrada`)
	end

	Players.PlayerRemoving:Connect(function(player)
		nextUse[player] = nil
		lastBurnNotice[player] = nil
	end)

	-- Verifica quem está junto de um portal e quem está a pisar lava.
	local radius: number = settings.Raio or 5
	local wait: number = settings.Espera or 4
	local interval: number = settings.LavaIntervalo or 0.5
	task.spawn(function()
		local sinceBurn = 0
		while true do
			local dt = task.wait(0.15)
			sinceBurn += dt
			local burn = sinceBurn >= interval
			if burn then
				sinceBurn = 0
			end
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if not (root and root:IsA("BasePart") and humanoid and humanoid.Health > 0) then
					continue
				end
				if now >= (nextUse[player] or 0) then
					for _, portal in portals do
						if (root.Position - portal.position).Magnitude <= radius then
							nextUse[player] = now + 1.5
							local ok, reason = true, nil :: string?
							if portal.allowed then
								ok, reason = portal.allowed(player)
							end
							local target = if ok then portal.destination() else nil
							if target then
								nextUse[player] = now + wait
								pcall(function()
									player:RequestStreamAroundAsync(target.Position, 5)
								end)
								if character then
									character:PivotTo(target)
								end
								AudioService.play(player, "Portal")
								notice(player, portal.arrival)
							elseif reason then
								notice(player, reason)
							end
							break
						end
					end
				end
				if burn then
					local feet = root.Position
						- Vector3.new(0, (humanoid.HipHeight or 2) + root.Size.Y / 2, 0)
					for _, pool in lavaPools do
						-- Só conta o plano da poça (o cilindro está deitado: mede-se à distância do centro).
						local offset = feet - pool.Position
						local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
						local reach = if pool.Shape == Enum.PartType.Cylinder
							then math.min(pool.Size.Y, pool.Size.Z) / 2
							else math.huge
						local inside = if pool.Shape == Enum.PartType.Cylinder
							then flat <= reach
							else math.abs(offset.X) <= pool.Size.X / 2
								and math.abs(offset.Z) <= pool.Size.Z / 2
						if inside and offset.Y <= pool.Size.Y / 2 + 1.5 and offset.Y >= -12 then
							humanoid:TakeDamage(settings.LavaDano or 12)
							AudioService.play(player, "Lava")
							if now - (lastBurnNotice[player] or 0) > 4 then
								lastBurnNotice[player] = now
								notice(player, "A lava queima! Saia daí.")
							end
							break
						end
					end
				end
			end
		end
	end)

	print(`[Portais] portais prontos em "{startZone.Name}"{if level2Zone then " e no nível 2" else ""}`)
end

return Portais
