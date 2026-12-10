--!strict
-- Inimigo preso a uma zona: passeia dentro da Part da zona e persegue/ataca
-- qualquer jogador que entrar nela. Funciona com qualquer modelo (não precisa de Humanoid):
-- o modelo é ancorado e movido pelo servidor.
-- Inimigos com "FlyHeight" voam: pairam acima da zona, balançam e descem até o jogador para atacar.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Config"))
local ServerScriptService = game:GetService("ServerScriptService")
local Services = ServerScriptService:WaitForChild("Server"):WaitForChild("Services")
local CurrencyService = require(Services:WaitForChild("CurrencyService")) :: any
local ProgressionService = require(Services:WaitForChild("ProgressionService")) :: any
local AudioService = require(Services:WaitForChild("AudioService")) :: any

local ZoneEnemy = {}

local FIND_TIMEOUT = 15 -- segundos procurando o modelo/zona no Workspace

type EnemyConfig = {
	Model: string,
	Zone: string,
	Build: string?, -- usa um modelo próprio de games/<jogo>/server/Models/<Build>.luau
	Template: string?, -- ou cópias de um modelo-molde com este nome guardado no ServerStorage
	Count: number?, -- quantos iguais criar (só com Build); nomes Model1, Model2, ...
	Damage: number,
	AttackRange: number,
	AttackCooldown: number,
	ChaseSpeed: number,
	WanderSpeed: number,
	EdgeMargin: number,
	FacingOffset: number,
	Scale: number?, -- multiplica o tamanho do modelo (0.5 = metade, 2 = dobro)
	-- Só para voadores:
	FlyHeight: number?, -- altura (studs) acima do topo da zona ao passear
	BobAmplitude: number?, -- quanto sobe/desce enquanto voa
	BobSpeed: number?, -- velocidade do balanço (ciclos por segundo)
	VerticalSpeed: number?, -- velocidade para subir/descer (studs/s)
	Jitter: number?, -- tremor do voo (studs), deixa o voo irregular
	FlyTime: { number }?, -- {mín, máx} segundos a voar antes de pousar
	GroundTime: { number }?, -- {mín, máx} segundos pousado (sem isto, nunca pousa)
	GroundSpeed: number?, -- velocidade a andar no chão quando pousado
	WingFlap: number?, -- graus do bater de asas (modelos com asas separadas)
	WingRate: number?, -- batidas de asa por segundo
	-- Saltos (andantes):
	HopInterval: { number }?, -- {mín, máx} segundos entre saltos (sem isto, não salta)
	HopTime: number?, -- duração de cada salto (s)
	HopHeight: number?, -- altura do salto (studs)
	HopDistance: number?, -- distância de cada salto (studs)
	-- Realismo (todos opcionais):
	TurnSpeed: number?, -- graus por segundo para virar
	Acceleration: number?, -- studs/s² para acelerar e frear
	WanderPause: number?, -- pausa máxima (s) ao chegar num ponto de passeio
	StepBob: number?, -- quanto o corpo sobe a cada passo (andantes)
	StepRate: number?, -- passos por stud andado
	TiltAngle: number?, -- graus: balanço lateral (andantes) ou inclinação no voo
	-- Patas (só modelos com Motor6D):
	LegSwing: number?, -- graus que a pata vai para a frente/trás a cada passo
	LegLift: number?, -- graus que a pata levanta a cada passo
	AttackSound: string?, -- som ao atacar: nome de um Sound do modelo ou ID de áudio
	LoopSound: string?, -- som contínuo: zumbido (voadores, no ar) ou passos (andantes, a andar)
	HopSound: string?, -- som de cada salto (ex.: gafanhoto): ID de áudio
	CarregaOvos: boolean?, -- formigas obreiras: levam ovos de um formigueiro para o outro
	DormirEspalhado: boolean?, -- dorme num sítio seu, sorteado pela zona (não no centro)
	Guarda: boolean?, -- soldado: patrulha e dorme à volta dos formigueiros
	Alarme: boolean?, -- ao morder, chama as companheiras por perto (feromona de alarme)
	Antenar: boolean?, -- ao cruzar outra do mesmo tipo, param e tocam as antenas
	Rancor: boolean?, -- ataca de mais longe quem roubou ovos na zona há pouco
	RancorAggro: number?, -- distância de ataque a quem tem rancor (studs)
	-- Combate:
	Vida: number?, -- pontos de vida (30 por omissão)
	Renasce: number?, -- segundos até voltar depois de derrotado
	Moedas: number?, -- moedas para quem o derrotar
	XP: number?,
	Recuo: number?, -- studs que recua a cada pancada
	-- Chefe:
	Chefe: boolean?, -- barra de vida grande, sem recuo, golpe em área
	NomeChefe: string?,
	Escolta: boolean?, -- anda à volta do chefe da zona para o defender
	EspecialIntervalo: number?, -- segundos entre golpes em área
	EspecialAviso: number?, -- segundos de aviso (círculo vermelho) antes do golpe
	EspecialRaio: number?,
	EspecialDano: number?,
	EspecialAlcance: number?, -- só usa o golpe se o alvo estiver a menos disto
	AvisoAtaque: number?, -- segundos a preparar cada mordida (contorno vermelho); 0,35 por omissão
	RugidoTempo: number?, -- chefe: segundos do rugido de entrada
	Atordoa: number?, -- segundos sem atacar depois de levar uma pancada normal (0,6 por omissão)
	MaxAtacantes: number?, -- quantos insetos podem atacar o mesmo jogador ao mesmo tempo (Config.Perseguicao por omissão)
	Tonto: number?, -- segundos tonto depois de um ataque forte (2 por omissão; chefe 1)
	Tinta: Color3?, -- mistura esta cor em todas as peças (variantes do nível 2)
	Tochas: number?, -- chefe: tochas à volta da arena (acendem à noite)
	InvestidaDano: number?, -- chefe: dano do encontrão (sem isto, não faz investidas)
	InvestidaDistancia: number?,
	InvestidaVelocidade: number?,
	InvestidaAviso: number?, -- segundos de aviso (faixa vermelha e "!")
	InvestidaPausa: number?, -- segundos parado depois da investida
	InvestidaIntervalo: number?,
	InvestidaMin: number?, -- só investe se o alvo estiver entre estas distâncias
	InvestidaMax: number?,
	Lunge: number?, -- studs que o corpo avança ao atacar
	LungePitch: number?, -- graus que a cabeça baixa ao atacar
	LegParts: { string }?, -- nomes das peças do 1º segmento de cada pata (quando não seguem o padrão)
}

-- Desliga scripts que vieram com o modelo (Toolbox pode trazer backdoor), detectores que
-- deixariam o jogador arrastar o modelo, e constraints de ragdoll.
local function neutralize(model: Model)
	for _, item in model:GetDescendants() do
		if item:IsA("BaseScript") then
			item.Enabled = false
			item:Destroy()
		elseif item:IsA("DragDetector") or item:IsA("ClickDetector") then
			item:Destroy()
		elseif item:IsA("Constraint") then
			item.Enabled = false
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
		elseif item:IsA("Humanoid") then
			item.PlatformStand = true
			-- Sem nome nem barra de vida por cima do inimigo.
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			item.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
	end
end

-- ===== Animação procedural das patas (modelos com Motor6D) =====
-- As juntas são reconhecidas pelo nome da peça que mexem (Part1 do Motor6D):
--   <Left|Right><Front|Mid|Back>Leg1 = quadril, ...Leg2 = joelho,
--   ...Antennae1 = antena, ...Mandible = mandíbula.
-- Os eixos de rotação são calculados a partir da pose inicial, por isso funciona
-- mesmo sem saber como o modelo foi montado.

type Joint = {
	motor: Motor6D,
	base: CFrame, -- C0 original
	kind: string, -- "hip" | "knee" | "antenna" | "mandible" | "limb" (R6)
	swingAxis: Vector3, -- eixo vertical do corpo, no espaço da junta
	liftAxis: Vector3, -- eixo que levanta a pata, no espaço da junta
	swingSign: number, -- +1/-1 para "rodar para a frente"
	openSign: number, -- +1/-1 para abrir (mandíbulas)
	phase: number, -- 0 ou pi: os dois grupos do passo em tripé
}

-- Passo em tripé dos insetos: estas três patas mexem juntas, as outras três ao contrário.
local TRIPOD_A = { LeftFront = true, RightMid = true, LeftBack = true }

-- Modelos montados sobre um esqueleto R6 (Torso + braços/pernas): as patas visíveis costumam
-- estar presas aos membros. Pares diagonais mexem juntos, como num passo de inseto.
local R6_LIMBS: { [string]: number } = {
	["Left Shoulder"] = 0,
	["Right Hip"] = 0,
	["Right Shoulder"] = math.pi,
	["Left Hip"] = math.pi,
}

-- Descobre a peça raiz: a que nunca é "Part1" de nenhum Motor6D.
local function findRoot(model: Model, motors: { Motor6D }): BasePart?
	if model.PrimaryPart then
		return model.PrimaryPart
	end
	local driven: { [BasePart]: boolean } = {}
	for _, motor in motors do
		if motor.Part1 then
			driven[motor.Part1] = true
		end
	end
	for _, motor in motors do
		local part0 = motor.Part0
		if part0 and not driven[part0] then
			return part0
		end
	end
	return nil
end

-- Prepara o rig: só a raiz fica ancorada, o resto fica preso a ela pelos Motor6D,
-- para podermos rodar as juntas. Devolve nil se o modelo não tiver juntas.
local function setupRig(model: Model, facing: CFrame, legParts: { string }?): { Joint }?
	local motors: { Motor6D } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") and item.Part0 and item.Part1 then
			table.insert(motors, item)
		end
	end
	if #motors == 0 then
		return nil
	end
	local root = findRoot(model, motors)
	if not root then
		warn(`[ZoneEnemy] "{model.Name}": não achei a peça raiz das juntas; patas ficam paradas`)
		return nil
	end

	-- Partes ligadas por Motor6D deixam de ser ancoradas (a raiz ancorada segura tudo).
	local jointed: { [BasePart]: boolean } = {}
	for _, motor in motors do
		motor.Enabled = true
		jointed[motor.Part1 :: BasePart] = true
	end
	for part in jointed do
		if part ~= root then
			part.Anchored = false
			part.Massless = true
		end
	end
	root.Anchored = true

	-- Direções do corpo na pose inicial.
	local body = model:GetPivot() * facing:Inverse()
	local up = body.UpVector
	local forward = body.LookVector
	local right = body.RightVector

	-- Patas indicadas na Config (LegParts): descobre o lado e a ordem (frente -> trás) pela
	-- posição, e monta o passo em tripé a partir disso.
	local customPhase: { [string]: number } = {}
	if legParts then
		local isHip: { [string]: boolean } = {}
		for _, legName in legParts do
			isHip[legName] = true
		end
		local leftLegs, rightLegs = {}, {}
		for _, motor in motors do
			local p1 = motor.Part1 :: BasePart
			if isHip[p1.Name] then
				local offset = ((motor.Part0 :: BasePart).CFrame * motor.C0).Position - root.Position
				local list = if offset:Dot(right) > 0 then rightLegs else leftLegs
				table.insert(list, { name = p1.Name, ahead = offset:Dot(forward) })
			end
		end
		for _, list in { leftLegs, rightLegs } do
			table.sort(list, function(a, b)
				return a.ahead > b.ahead
			end)
			for i, leg in list do
				local groupA = if list == leftLegs then i % 2 == 1 else i % 2 == 0
				customPhase[leg.name] = if groupA then 0 else math.pi
			end
		end
	end

	local joints: { Joint } = {}
	for _, motor in motors do
		local name = (motor.Part1 :: BasePart).Name
		local side, pos, segment = string.match(name, "^(%a-)(Front)Leg(%d)$")
		if not side then
			side, pos, segment = string.match(name, "^(%a-)(Mid)Leg(%d)$")
		end
		if not side then
			side, pos, segment = string.match(name, "^(%a-)(Back)Leg(%d)$")
		end
		local kind: string? = nil
		local limbPhase = if legParts then nil else R6_LIMBS[motor.Name]
		local parentName = (motor.Part0 :: BasePart).Name
		if legParts then
			-- Só as patas da Config: o quadril e o segmento logo a seguir (joelho).
			if customPhase[name] then
				kind = "hip"
				limbPhase = customPhase[name]
			elseif customPhase[parentName] then
				kind = "knee"
				limbPhase = customPhase[parentName]
			end
		elseif limbPhase then
			kind = "limb"
		elseif segment == "1" then
			kind = "hip"
		elseif segment == "2" then
			kind = "knee"
		elseif string.match(name, "Antennae?1$") then
			kind = "antenna"
		elseif string.match(name, "Antennae?2$") then
			kind = "antenna2"
		elseif string.match(name, "HindLeg1$") then
			kind = "hind1" -- patas de saltar (gafanhoto): coxa
		elseif string.match(name, "HindLeg2$") then
			kind = "hind2" -- patas de saltar: tíbia
		elseif string.match(name, "Mandible$") then
			kind = "mandible"
		elseif string.match(string.lower(name), "wing") or string.match(string.lower(name), "^asa") then
			kind = "wing"
		end
		if kind then
			local jointCF = (motor.Part0 :: BasePart).CFrame * motor.C0
			local isRight = (jointCF.Position - root.Position):Dot(right) > 0
			local outward: Vector3
			if kind == "hip" or kind == "knee" or kind == "wing" then
				-- Patas e asas saem para o lado do corpo: usa a direção lateral pura, para
				-- as patas da frente/de trás balançarem igual às do meio.
				outward = if isRight then right else -right
			else
				outward = jointCF.Position - root.Position
				outward -= up * outward:Dot(up)
				if outward.Magnitude < 1e-3 then
					outward = right
				end
				outward = outward.Unit
			end
			local liftWorld = outward:Cross(up)
			if liftWorld.Magnitude < 1e-3 then
				liftWorld = right
			end
			table.insert(joints, {
				motor = motor,
				base = motor.C0,
				kind = kind,
				-- Membros R6 balançam para a frente/trás (eixo lateral); patas de inseto, no eixo vertical.
				-- Asas batem à volta do eixo frente-trás.
				swingAxis = jointCF:VectorToObjectSpace(
					if kind == "limb"
							or kind == "hind1"
							or kind == "hind2"
						then right
						elseif kind == "wing" then forward
						else up
				).Unit,
				liftAxis = jointCF:VectorToObjectSpace(liftWorld.Unit).Unit,
				swingSign = if up:Cross(outward):Dot(forward) >= 0 then 1 else -1,
				openSign = if isRight then -1 else 1,
				phase = if limbPhase
					then limbPhase
					elseif side and pos and TRIPOD_A[`{side}{pos}`] then 0
					else math.pi,
			})
		end
	end
	return joints
end

-- Aplica a pose da frame atual a todas as juntas.
-- gait: 0 (parado) a 1 (andando); bite: 0 a 1 (mandíbulas fechando).
local function animateRig(
	joints: { Joint },
	stepPhase: number,
	gait: number,
	bite: number,
	now: number,
	legSwing: number,
	legLift: number,
	flap: number, -- 0 (asas paradas) a 1 (a voar)
	wingFlap: number, -- amplitude do bater de asas (radianos)
	wingRate: number, -- batidas por segundo
	kick: number, -- 0 a 1: patas de saltar esticadas (início do salto)
	alert: number -- 0 (calmo) a 1 (a perseguir): antenas mais agitadas
)
	for i, joint in joints do
		local rotation: CFrame
		if joint.kind == "limb" then
			local swing = math.sin(stepPhase + joint.phase) * legSwing * gait
			rotation = CFrame.fromAxisAngle(joint.swingAxis, swing)
		elseif joint.kind == "hip" or joint.kind == "knee" then
			local p = stepPhase + joint.phase
			-- A pata vai para a frente no ar (cos > 0) e volta para trás apoiada no chão.
			local lift = math.max(0, math.cos(p)) * legLift * gait
			if joint.kind == "hip" then
				local swing = math.sin(p) * legSwing * gait * joint.swingSign
				rotation = CFrame.fromAxisAngle(joint.swingAxis, swing)
					* CFrame.fromAxisAngle(joint.liftAxis, lift)
			else
				rotation = CFrame.fromAxisAngle(joint.liftAxis, lift * 0.6)
			end
		elseif joint.kind == "antenna" then
			-- Antenas sempre a mexer, mesmo parada; mais rápidas quando persegue.
			local speed = 1 + alert * 1.5
			local sway = math.sin(now * 2.3 * speed + i) * 0.35 + math.sin(now * 6.1 * speed + i * 2) * 0.1
			rotation = CFrame.fromAxisAngle(joint.swingAxis, sway)
				* CFrame.fromAxisAngle(joint.liftAxis, math.sin(now * 1.9 * speed + i) * 0.2)
		elseif joint.kind == "antenna2" then
			-- Ponta da antena: mexe desfasada, como se estivesse a "tatear".
			local speed = 1 + alert * 1.5
			rotation = CFrame.fromAxisAngle(joint.swingAxis, math.sin(now * 3.7 * speed + i * 1.3) * 0.3)
				* CFrame.fromAxisAngle(joint.liftAxis, math.sin(now * 2.9 * speed + i) * 0.25)
		elseif joint.kind == "hind1" then
			-- Coxa da pata de saltar: empurra para baixo/trás no salto.
			rotation = CFrame.fromAxisAngle(joint.swingAxis, 0.6 * kick)
		elseif joint.kind == "hind2" then
			-- Tíbia: estica (abre o "joelho") no salto.
			rotation = CFrame.fromAxisAngle(joint.swingAxis, -1.5 * kick)
		elseif joint.kind == "wing" then
			-- As duas asas sobem e descem juntas (espelhadas pelo lado).
			local beat = math.sin(now * wingRate * math.pi * 2) * wingFlap * flap
			rotation = CFrame.fromAxisAngle(joint.swingAxis, beat * joint.openSign)
		else -- mandíbula
			local open = (0.08 + math.sin(now * 3 + i) * 0.04) * (1 - bite) - 0.15 * bite
			rotation = CFrame.fromAxisAngle(joint.swingAxis, open * joint.openSign)
		end
		joint.motor.C0 = joint.base * rotation
	end
end

-- Som do inimigo: o nome de um Sound que já está no modelo (ex.: "Bite") ou um ID de
-- áudio ("rbxassetid://123" ou só "123"), que cria um Sound novo preso ao modelo.
local function findSound(model: Model, nameOrId: string?, looped: boolean): Sound?
	if not nameOrId or nameOrId == "" then
		return nil
	end
	local id = string.match(nameOrId, "^rbxassetid://(%d+)$") or string.match(nameOrId, "^(%d+)$")
	if not id then
		local found = model:FindFirstChild(nameOrId, true)
		return if found and found:IsA("Sound") then found else nil
	end
	local holder = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not holder then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = if looped then "SomContinuo" else "SomAtaque"
	sound.SoundId = `rbxassetid://{id}`
	sound.Looped = looped
	sound.Volume = if looped then 0.4 else 0.8
	sound.RollOffMaxDistance = 60
	sound.Parent = holder
	return sound
end

-- Procura pelo nome em todo o Workspace (inclusive dentro de pastas), esperando até aparecer.
local function findInWorkspace(name: string): Instance?
	local deadline = os.clock() + FIND_TIMEOUT
	repeat
		local found = workspace:FindFirstChild(name, true)
		if found then
			return found
		end
		task.wait(0.5)
	until os.clock() > deadline
	return nil
end

-- Posição dentro da zona, nos eixos locais da Part.
local function toLocal(zone: BasePart, worldPos: Vector3): Vector3
	return zone.CFrame:PointToObjectSpace(worldPos)
end

local function isInside(zone: BasePart, worldPos: Vector3, ceiling: number): boolean
	local p = toLocal(zone, worldPos)
	local half = zone.Size / 2
	return math.abs(p.X) <= half.X
		and math.abs(p.Z) <= half.Z
		and p.Y > -half.Y - 2
		and p.Y < half.Y + ceiling
end

-- Converte (x, z locais + altura acima do topo) em posição no mundo. Com margem, fica dentro
-- da zona; sem margem (nil), pode estar fora (inseto a perseguir noutra zona).
local function zonePoint(zone: BasePart, x: number, z: number, margin: number?, height: number): Vector3
	local half = zone.Size / 2
	local cx, cz = x, z
	if margin then
		cx = math.clamp(x, -half.X + margin, half.X - margin)
		cz = math.clamp(z, -half.Z + margin, half.Z - margin)
	end
	return zone.CFrame:PointToWorldSpace(Vector3.new(cx, half.Y + height, cz))
end

-- Zonas seguras (spawn, fazenda e descanso): os insetos não perseguem ninguém lá dentro.
local SAFE_PREFIXES: { string } = (Config :: any).ZonasSeguras
	or { "ZonaPrincipal", "ZonaFazenda", "ZonaDescanso" }
local safeParts: { BasePart } = {}
local safeScannedAt = -math.huge

local function isSafe(position: Vector3): boolean
	if os.clock() - safeScannedAt > 10 then
		safeScannedAt = os.clock()
		table.clear(safeParts)
		for _, item in workspace:GetDescendants() do
			if item:IsA("BasePart") then
				for _, prefix in SAFE_PREFIXES do
					if string.sub(item.Name, 1, #prefix) == prefix then
						table.insert(safeParts, item)
						break
					end
				end
			end
		end
	end
	for _, part in safeParts do
		local p = part.CFrame:PointToObjectSpace(position)
		local half = part.Size / 2
		if
			math.abs(p.X) <= half.X
			and math.abs(p.Z) <= half.Z
			and p.Y > -half.Y - 2
			and p.Y < half.Y + 30
		then
			return true
		end
	end
	return false
end

-- Quem leva ovos (atributo "CarregandoOvo", posto pelo módulo Ovos), vivo, fora das zonas
-- seguras e a menos de "leash" studs do centro da zona do inseto. Devolve o mais próximo.
local function findCarrier(from: Vector3, center: Vector3, leash: number): (Humanoid?, BasePart?)
	local best: Humanoid?, bestRoot: BasePart?, bestDist = nil, nil, math.huge
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("CarregandoOvo") ~= nil then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if
				humanoid
				and root
				and humanoid.Health > 0
				and (root.Position - center).Magnitude <= leash
				and not isSafe(root.Position)
			then
				local dist = (root.Position - from).Magnitude
				if dist < bestDist then
					best, bestRoot, bestDist = humanoid, root, dist
				end
			end
		end
	end
	return best, bestRoot
end

-- Quem está a perseguir cada jogador: só os MAX_HUNTERS insetos mais perto dele atacam; os
-- outros esperam (e entram se um dos mais perto ficar para trás).
local MAX_HUNTERS: number = ((Config :: any).Perseguicao and (Config :: any).Perseguicao.MaxPorJogador) or 3
local hunters: { [Humanoid]: { [any]: { dist: number, at: number } } } = {}

-- Regista a distância deste inseto ao alvo e diz se está entre os mais perto.
local function mayHunt(target: Humanoid, me: any, dist: number, limit: number?): boolean
	local list = hunters[target]
	if not list then
		list = {}
		hunters[target] = list
	end
	local now = os.clock()
	list[me] = { dist = dist, at = now }
	local closer = 0
	for other, info in list do
		if now - info.at > 0.5 then
			list[other] = nil -- deixou de perseguir
		elseif other ~= me and info.dist < dist then
			closer += 1
		end
	end
	return closer < (limit or MAX_HUNTERS)
end

-- Formigas (e outros com Alarme/Antenar): posições de cada inseto por zona, para se
-- "tocarem" com as antenas ao cruzar, e o último alarme (feromona) de cada zona.
local zoneMembers: { [BasePart]: { [Model]: Vector3 } } = {}
local zoneAlarms: { [BasePart]: { pos: Vector3, untilT: number } } = {}

-- Dano a um jogador, respeitando a esquiva: enquanto o atributo "InvulAte" (posto pelo
-- módulo Combate ao esquivar) for maior que o relógio do servidor, o golpe falha.
-- Defesa (atributos postos pelo módulo Combate): "Defendendo" = está a defender;
-- "DefesaDesde" = instante em que levantou a guarda. Se o golpe chegar logo a seguir a
-- levantar a guarda (Config.Defesa.JanelaPerfeita), é uma defesa perfeita: sem dano, e
-- onParry deixa o atacante tonto. Fora dessa janela, a defesa só reduz o dano.
local function hurt(victim: Humanoid, damage: number, onParry: (() -> ())?): boolean
	local player = Players:GetPlayerFromCharacter(victim.Parent)
	local invulnerableUntil = player and player:GetAttribute("InvulAte")
	if type(invulnerableUntil) == "number" and invulnerableUntil > os.clock() then
		return false
	end
	local defense: any = (Config :: any).Defesa
	if player and defense and player:GetAttribute("Defendendo") == true then
		local since = player:GetAttribute("DefesaDesde")
		if type(since) == "number" and os.clock() - since <= defense.JanelaPerfeita then
			player:SetAttribute("Aviso", "Defesa perfeita!")
			player:SetAttribute("AvisoId", ((player:GetAttribute("AvisoId") :: number?) or 0) + 1)
			AudioService.play(player, "DefesaPerfeita")
			if onParry then
				onParry()
			end
			return false
		end
		damage *= 1 - defense.Reducao
		AudioService.play(player, "Defesa")
	end
	victim:TakeDamage(damage)
	return true
end

-- Combate: todos os insetos vivos que podem levar pancada, com a posição atual e o raio do
-- corpo. O módulo Combate chama ZoneEnemy.attack quando um jogador ataca.
type Combatant = {
	name: string,
	position: Vector3,
	radius: number,
	alive: boolean,
	hit: (Player, number, Vector3) -> boolean, -- devolve true se morreu
}
local combatants: { [Model]: Combatant } = {}

-- O jogador ataca o que estiver à frente dele, até "range" studs do corpo do inseto.
-- Devolve (acertou, nome do inseto, morreu).
-- Outros módulos (ex.: Portais) pedem para ser avisados quando um chefe é derrotado.
local bossCallbacks: { (killer: Player, zone: BasePart, position: Vector3) -> () } = {}
function ZoneEnemy.onBossDefeated(callback: (killer: Player, zone: BasePart, position: Vector3) -> ())
	table.insert(bossCallbacks, callback)
end

function ZoneEnemy.attack(
	player: Player,
	damage: number,
	range: number,
	strong: boolean?
): (boolean, string?, boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false, nil, false
	end
	local origin, look = root.Position, root.CFrame.LookVector
	local best: Combatant? = nil
	local bestDist = math.huge
	for _, target in combatants do
		if target.alive then
			local offset = target.position - origin
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local dist = flat.Magnitude - target.radius
			-- À frente do jogador (ou mesmo encostado) e dentro do alcance; a altura conta
			-- pouco, para se conseguir acertar nos voadores quando descem para atacar.
			local facing = flat.Magnitude < 0.5 or flat.Unit:Dot(look) > 0.15 or dist < 1.5
			if
				dist <= range
				and math.abs(offset.Y) <= range + target.radius + 3
				and facing
				and dist < bestDist
			then
				best, bestDist = target, dist
			end
		end
	end
	if not best then
		return false, nil, false
	end
	local killed = best.hit(player, damage, origin, strong == true)
	return true, best.name, killed
end

local function stopHunting(target: Humanoid?, me: any)
	local list = target and hunters[target]
	if list then
		list[me] = nil
	end
end

-- Altura do chão (sólido) por baixo de uma posição: deixa os andantes subir formigueiros,
-- folhas, etc. Ignora os personagens e tudo sem colisão (insetos, ovos).
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true
local groundFilterAt = -math.huge
local function groundY(position: Vector3): number?
	if os.clock() - groundFilterAt > 1 then
		groundFilterAt = os.clock()
		local characters = {}
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(characters, player.Character)
			end
		end
		groundParams.FilterDescendantsInstances = characters
	end
	local hit = workspace:Raycast(position + Vector3.new(0, 25, 0), Vector3.new(0, -60, 0), groundParams)
	return if hit then hit.Position.Y else nil
end

-- Modelo-molde (Template): procurado no ServerStorage, depois no ReplicatedStorage e por fim
-- no Workspace. No Workspace o molde fica visível e parado, por isso o lugar certo é o
-- ServerStorage. Os scripts que vierem com ele são apagados nas cópias (neutralize).
local function findTemplate(templateName: string): Model?
	local ServerStorage = game:GetService("ServerStorage")
	for _, place in { ServerStorage :: Instance, ReplicatedStorage, workspace } do
		local found = place:FindFirstChild(templateName, true)
		if found and found:IsA("Model") then
			if place == workspace then
				warn(`[ZoneEnemy] o molde "{templateName}" está no Workspace; mova-o para o ServerStorage`)
			end
			return found
		end
	end
	return nil
end
ZoneEnemy.findTemplate = findTemplate

local function randomXZ(zone: BasePart, margin: number): (number, number)
	local half = zone.Size / 2
	local x = (math.random() * 2 - 1) * math.max(half.X - margin, 0)
	local z = (math.random() * 2 - 1) * math.max(half.Z - margin, 0)
	return x, z
end

local function findTarget(zone: BasePart, from: Vector3, ceiling: number): (Humanoid?, BasePart?)
	local best: Humanoid?, bestRoot: BasePart?, bestDist = nil, nil, math.huge
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 and isInside(zone, root.Position, ceiling) then
			local dist = (root.Position - from).Magnitude
			if dist < bestDist then
				best, bestRoot, bestDist = humanoid, root, dist
			end
		end
	end
	return best, bestRoot
end

local function run(cfg: EnemyConfig, name: string)
	local zone = findInWorkspace(cfg.Zone)
	if not zone or not zone:IsA("BasePart") then
		warn(`[ZoneEnemy] zona "{cfg.Zone}" não encontrada (crie uma Part com o nome "{cfg.Zone}")`)
		return
	end

	local model: Instance?
	if cfg.Build then
		-- Modelo próprio, construído em código (games/<jogo>/server/Models/<Build>.luau).
		local models = script.Parent and script.Parent:FindFirstChild("Models")
		local builder = models and models:FindFirstChild(cfg.Build)
		if not builder or not builder:IsA("ModuleScript") then
			warn(`[ZoneEnemy] construtor de modelo "{cfg.Build}" não encontrado na pasta Models`)
			return
		end
		-- Um modelo antigo com o mesmo nome no Workspace sai só durante o jogo (o place não muda).
		local old = workspace:FindFirstChild(name, true)
		if old then
			old:Destroy()
			print(`[ZoneEnemy] modelo antigo "{name}" substituído pelo modelo próprio "{cfg.Build}"`)
		end
		-- Nasce num ponto aleatório da zona, virado para um lado qualquer.
		local sx, sz = randomXZ(zone, cfg.EdgeMargin)
		local spawnAt = zone.CFrame
			* CFrame.new(sx, zone.Size.Y / 2, sz)
			* CFrame.Angles(0, math.random() * math.pi * 2, 0)
		local built = (require(builder) :: any).build(name, spawnAt) :: Model
		built.Parent = workspace
		model = built
	elseif cfg.Template then
		-- Cópia de um modelo-molde (ex.: da Toolbox) guardado no ServerStorage.
		local template = findTemplate(cfg.Template)
		if not template then
			warn(
				`[ZoneEnemy] molde "{cfg.Template}" não encontrado: ponha o modelo no ServerStorage com esse nome`
			)
			return
		end
		local copy = template:Clone()
		copy.Name = name
		local sx, sz = randomXZ(zone, cfg.EdgeMargin)
		local spawnAt = zone.CFrame
			* CFrame.new(sx, zone.Size.Y / 2, sz)
			* CFrame.Angles(0, math.random() * math.pi * 2, 0)
		copy:PivotTo(spawnAt)
		-- Pousa a parte de baixo do modelo no chão da zona.
		local box, size = copy:GetBoundingBox()
		copy:PivotTo(copy:GetPivot() + Vector3.new(0, spawnAt.Position.Y - (box.Position.Y - size.Y / 2), 0))
		copy.Parent = workspace
		model = copy
	else
		model = findInWorkspace(name)
	end
	if not model or not model:IsA("Model") then
		warn(`[ZoneEnemy] modelo "{name}" não encontrado no Workspace (confira o nome exato)`)
		return
	end

	neutralize(model)
	-- Tamanho: Scale multiplica o tamanho original do modelo (0.5 = metade).
	if cfg.Scale and cfg.Scale > 0 and cfg.Scale ~= 1 then
		model:ScaleTo(model:GetScale() * cfg.Scale)
	end
	local facing = CFrame.Angles(0, math.rad(cfg.FacingOffset), 0)
	local joints = setupRig(model, facing, cfg.LegParts)
	local legSwing = math.rad(cfg.LegSwing or 25)
	local legLift = math.rad(cfg.LegLift or 20)
	local attackSound = findSound(model, cfg.AttackSound, false)
	local loopSound = findSound(model, cfg.LoopSound, true)
	if loopSound then
		loopSound:Play()
	end
	local hopSound = findSound(model, cfg.HopSound, false)
	local lunge = cfg.Lunge or 1
	local lungePitch = math.rad(cfg.LungePitch or 12)
	local biteUntil = 0
	local ATTACK_TIME = 0.3 -- duração da investida/mordida

	local flying = cfg.FlyHeight ~= nil
	local bobAmplitude = cfg.BobAmplitude or 0
	local bobSpeed = cfg.BobSpeed or 1
	local verticalSpeed = cfg.VerticalSpeed or 6
	local turnSpeed = math.rad(cfg.TurnSpeed or 270)
	local acceleration = cfg.Acceleration or 30
	local wanderPause = cfg.WanderPause or 0
	local stepBob = cfg.StepBob or 0
	local stepRate = cfg.StepRate or 1
	local tilt = math.rad(cfg.TiltAngle or 0)
	local jitter = cfg.Jitter or 0
	local seed = math.random() * 1000
	local wingFlap = math.rad(cfg.WingFlap or 50)
	local wingRate = cfg.WingRate or 12

	-- Voadores que também pousam: alternam entre voar (FlyTime) e andar no chão (GroundTime).
	local function randomRange(range: { number }?, default: number): number
		if not range then
			return default
		end
		local lo, hi = range[1], range[2] or range[1]
		return lo + math.random() * (hi - lo)
	end
	local canLand = flying and cfg.GroundTime ~= nil
	local groundSpeed = cfg.GroundSpeed or cfg.WanderSpeed * 0.3
	local airborne = true
	local stateUntil = os.clock() + randomRange(cfg.FlyTime, 8)

	-- Saltos (andantes com HopInterval, ex.: gafanhoto): de vez em quando dá um pulo para a frente.
	local canHop = not flying and cfg.HopInterval ~= nil
	local hopTime = cfg.HopTime or 0.5
	local hopHeight = cfg.HopHeight or 2
	local hopDistance = cfg.HopDistance or 4
	local hopStart = -math.huge
	local nextHop = os.clock() + randomRange(cfg.HopInterval, 3)

	-- Altura do modelo acima do topo da zona.
	local startLocal = toLocal(zone, model:GetPivot().Position)
	-- Andantes: apoia a parte de baixo do modelo no topo da zona (vale para qualquer tamanho).
	local boxCF, boxSize = model:GetBoundingBox()
	local pivotAboveBottom = model:GetPivot().Position.Y - (boxCF.Position.Y - boxSize.Y / 2)
	local groundHeight = math.max(pivotAboveBottom, 0)
	local cruiseHeight = if flying then cfg.FlyHeight :: number else groundHeight
	-- Voadores detectam jogadores até um pouco acima da altura de voo.
	local ceiling = math.max(20, cruiseHeight + 10)

	local x, z = startLocal.X, startLocal.Z
	local height = if flying then cruiseHeight else groundHeight
	local wanderX, wanderZ = randomXZ(zone, cfg.EdgeMargin)
	local nextWander = 0
	local pausedUntil = 0
	local pausedHere = false -- já pausou no ponto de passeio atual
	local lastAttack = 0
	-- Direção atual (ângulo nos eixos X/Z da zona) e velocidade atual: o inimigo vira e
	-- acelera aos poucos em vez de mudar de direção instantaneamente.
	local yaw = math.random() * math.pi * 2
	local currentSpeed = 0
	local stepPhase = 0

	-- Dormir junto ao ninho: enquanto a zona tiver o atributo Acordado = false (posto pelo
	-- módulo Ovos), o inseto ignora os jogadores, vai para o seu lugar à volta do ninho (no
	-- centro da zona) e fica quieto, virado para o ovo. Sem o atributo, está sempre acordado.
	local homeAngle = math.random() * math.pi * 2
	local homeExtra = 2 + math.random() * 3
	-- DormirEspalhado: cada um dorme num sítio seu, sorteado pela zona inteira (em vez de
	-- todos à volta do centro). Fica espalhado de forma mais ou menos uniforme.
	local spreadX, spreadZ = randomXZ(zone, cfg.EdgeMargin + 4)
	do
		-- Grelha: o inseto N de Count fica no quadrado N, num ponto ao calhas dentro dele.
		local index = tonumber(string.match(name, "(%d+)$"))
		local count = math.max(1, math.floor((cfg :: any).Count or 1))
		if index and count > 1 then
			local cols = math.ceil(math.sqrt(count))
			local rows = math.ceil(count / cols)
			local col = (index - 1) % cols
			local row = (index - 1) // cols
			local half = zone.Size / 2
			local usableX = math.max(half.X - cfg.EdgeMargin - 4, 1) * 2
			local usableZ = math.max(half.Z - cfg.EdgeMargin - 4, 1) * 2
			local cellX, cellZ = usableX / cols, usableZ / rows
			spreadX = -usableX / 2 + cellX * (col + 0.2 + math.random() * 0.6)
			spreadZ = -usableZ / 2 + cellZ * (row + 0.2 + math.random() * 0.6)
		end
	end
	local guardMoundIndex = math.random(1, 2)
	local function homeXZ(): (number, number)
		if cfg.DormirEspalhado then
			return spreadX, spreadZ
		end
		if cfg.Guarda then
			-- Soldado: dorme de guarda à volta de um dos formigueiros.
			local mound = zone:GetAttribute(`Formigueiro{guardMoundIndex}`)
			if typeof(mound) == "Vector3" then
				return mound.X + math.cos(homeAngle) * 10, mound.Z + math.sin(homeAngle) * 10
			end
		end
		local radius = (zone:GetAttribute("NinhoRaio") :: number? or 6) + homeExtra
		return math.cos(homeAngle) * radius, math.sin(homeAngle) * radius
	end

	-- Vida própria (zonas com ovos): cada inseto alterna sozinho entre "dormir" (no lugar à
	-- volta do ninho) e "passear" (pela zona). Quem passeia ataca quem se aproximar demasiado.
	-- Quando alguém com ovos está na zona, todos acordam e perseguem-no, mesmo para fora da
	-- zona (até "Alcance" studs do centro), mas nunca dentro das zonas seguras.
	local sleepChance = cfg.SonoChance or 0.5
	local aggroRange = cfg.AggroRange or 12
	local leash = cfg.Alcance or 250
	local mode = if math.random() < sleepChance then "dormir" else "passear"
	local modeUntil = os.clock() + math.random(10, 40)
	local hunting = false
	local lastTarget: Humanoid? = nil

	-- Formigas obreiras (CarregaOvos): a passear, vão de um formigueiro ao outro (atributos
	-- Formigueiro1/2 da zona, postos pelo módulo Ovos) com um ovo nas mandíbulas.
	local carriesEggs = cfg.CarregaOvos == true
	local TRAIL = { "Formigueiro1", "Formigueiro2", "Comida" }
	local trailIndex = math.random(1, #TRAIL)
	local meetUntil, meetCooldown = 0, os.clock() + math.random() * 5
	local meetX, meetZ = 0, 0
	local eggVisual: BasePart? = nil
	if carriesEggs and model.PrimaryPart then
		local head = model:FindFirstChild("Head", true)
		local holder = if head and head:IsA("BasePart") then head else model.PrimaryPart
		local egg = Instance.new("Part")
		egg.Name = "OvoNaBoca"
		egg.Shape = Enum.PartType.Ball
		egg.Size = Vector3.new(0.5, 0.5, 0.5)
		egg.Color = Color3.fromRGB(240, 230, 200)
		egg.Material = Enum.Material.SmoothPlastic
		egg.CanCollide = false
		egg.CanQuery = false
		egg.Massless = true
		egg.Transparency = 1
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(1, 1, 2.2) -- alongado, como um grão de arroz
		mesh.Parent = egg
		local _, headSize = model:GetBoundingBox()
		egg.CFrame = holder.CFrame * CFrame.new(0, -0.1, -headSize.Z * 0.12 - 0.4)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = holder
		weld.Part1 = egg
		weld.Parent = egg
		egg.Parent = model
		eggVisual = egg
	end

	local hasInsectLegs = false
	for _, joint in joints or {} do
		if joint.kind == "hip" then
			hasInsectLegs = true
		end
	end
	if not flying and not hasInsectLegs then
		-- Ajuda a configurar: lista as juntas (peça presa -> peça que mexe), para saber
		-- a que peça as patas estão presas.
		local links = {}
		for _, item in model:GetDescendants() do
			if item:IsA("JointInstance") then
				local p0 = if item.Part0 then item.Part0.Name else "?"
				local p1 = if item.Part1 then item.Part1.Name else "?"
				table.insert(links, `{item.Name}: {p0} -> {p1}`)
			end
		end
		print(`[ZoneEnemy] "{name}" juntas: {table.concat(links, "; ")}`)
	end
	local _, finalSize = model:GetBoundingBox()
	local rigInfo = if joints then `, {#joints} juntas animadas` else ""
	print(
		`[ZoneEnemy] "{name}" ativo na zona "{cfg.Zone}"{if flying then " (voando)" else ""}{rigInfo}`
			.. `, tamanho {math.floor(math.max(finalSize.X, finalSize.Z) * 10 + 0.5) / 10} studs`
	)

	if cfg.Tinta then
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") then
				item.Color = item.Color:Lerp(cfg.Tinta, 0.7)
			elseif item:IsA("SpecialMesh") and item.TextureId ~= "" then
				item.VertexColor = Vector3.new(cfg.Tinta.R, cfg.Tinta.G, cfg.Tinta.B) * 1.6
			end
		end
	end

	-- ===== Combate: vida, pancada, morte e renascer =====
	local isBoss = cfg.Chefe == true
	if isBoss then
		-- Iluminação: uma luz quente na própria rainha (sempre acesa, para se ver bem mesmo
		-- de noite ou com chuva) e tochas à volta da arena, que acendem ao anoitecer.
		local glow = Instance.new("PointLight")
		glow.Name = "LuzChefe"
		glow.Color = Color3.fromRGB(255, 190, 120)
		glow.Brightness = 2.5
		glow.Range = 45
		glow.Shadows = false
		glow.Parent = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
		local torches = cfg.Tochas or 10
		local folder = Instance.new("Folder")
		folder.Name = "TochasChefe"
		folder.Parent = zone
		local rx, rz = zone.Size.X / 2 - 8, zone.Size.Z / 2 - 8
		for i = 1, torches do
			local angle = (i - 0.5) / torches * math.pi * 2
			-- Na borda do retângulo da arena.
			local cx, cz = math.cos(angle), math.sin(angle)
			local k = math.min(rx / math.max(math.abs(cx), 1e-3), rz / math.max(math.abs(cz), 1e-3))
			local base = zonePoint(zone, cx * k, cz * k, nil, 0)
			local pole = Instance.new("Part")
			pole.Name = "Tocha"
			pole.Anchored = true
			pole.Size = Vector3.new(1, 11, 1)
			pole.Material = Enum.Material.Wood
			pole.Color = Color3.fromRGB(90, 60, 40)
			pole.CFrame = CFrame.new(base + Vector3.new(0, 5.5, 0))
			pole.Parent = folder
			local flame = Instance.new("Part")
			flame.Name = "Chama"
			flame.Anchored = true
			flame.CanCollide = false
			flame.Shape = Enum.PartType.Ball
			flame.Size = Vector3.new(2.4, 2.4, 2.4)
			flame.Material = Enum.Material.Neon
			flame.Color = Color3.fromRGB(255, 170, 70)
			flame.CFrame = CFrame.new(base + Vector3.new(0, 12, 0))
			flame.Parent = folder
			local light = Instance.new("PointLight")
			light.Color = Color3.fromRGB(255, 170, 90)
			light.Brightness = 3
			light.Range = 55
			light.Parent = flame
			CollectionService:AddTag(flame, "LuzNoturna")
			CollectionService:AddTag(light, "LuzNoturna")
		end
	end
	local maxHp = cfg.Vida or 30
	local hp = maxHp
	local dead = false
	local respawnAt = 0
	local provoked: Humanoid? = nil -- quem lhe bateu: persegue-o mesmo que estivesse a dormir
	local provokedUntil = 0
	local _, bodySize = model:GetBoundingBox()
	local adornee = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)

	-- Barra de vida por cima do inseto (o chefe tem uma maior, com o nome, sempre visível).
	local barFill: Frame? = nil
	local barGui: BillboardGui? = nil
	local function updateBar()
		if not barGui and adornee then
			local gui = Instance.new("BillboardGui")
			gui.Name = "BarraVida"
			gui.Size = if isBoss then UDim2.fromOffset(320, 46) else UDim2.fromOffset(110, 12)
			gui.StudsOffsetWorldSpace = Vector3.new(0, bodySize.Y / 2 + (if isBoss then 5 else 1.5), 0)
			gui.MaxDistance = if isBoss then 400 else 90
			gui.AlwaysOnTop = isBoss
			gui.Parent = adornee
			local back = Instance.new("Frame")
			back.Size = if isBoss then UDim2.new(1, 0, 0, 18) else UDim2.fromScale(1, 1)
			back.Position = if isBoss then UDim2.new(0, 0, 1, -18) else UDim2.fromScale(0, 0)
			back.BackgroundColor3 = Color3.fromRGB(40, 20, 20)
			back.BorderSizePixel = 0
			back.Parent = gui
			local fill = Instance.new("Frame")
			fill.Size = UDim2.fromScale(1, 1)
			fill.BackgroundColor3 = if isBoss
				then Color3.fromRGB(210, 40, 60)
				else Color3.fromRGB(90, 200, 80)
			fill.BorderSizePixel = 0
			fill.Parent = back
			if isBoss then
				local title = Instance.new("TextLabel")
				title.Size = UDim2.new(1, 0, 0, 26)
				title.BackgroundTransparency = 1
				title.Text = cfg.NomeChefe or cfg.Model
				title.TextColor3 = Color3.fromRGB(255, 220, 120)
				title.TextStrokeTransparency = 0.3
				title.TextScaled = true
				title.Font = Enum.Font.GothamBlack
				title.Parent = gui
			end
			barGui, barFill = gui, fill
		end
		if barFill and barGui then
			barFill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)
			barGui.Enabled = isBoss or hp < maxHp
		end
	end
	if isBoss then
		updateBar()
	end

	local flash = Instance.new("Highlight")
	flash.Name = "Pancada"
	flash.FillColor = Color3.new(1, 1, 1)
	flash.FillTransparency = 0.3
	flash.OutlineTransparency = 1
	flash.Enabled = false
	flash.Parent = model

	-- Aviso de ataque: contorno vermelho enquanto se prepara para morder.
	local warning = Instance.new("Highlight")
	warning.Name = "AvisoAtaque"
	warning.FillColor = Color3.fromRGB(255, 40, 40)
	warning.FillTransparency = 0.7
	warning.OutlineColor = Color3.fromRGB(255, 40, 40)
	warning.Enabled = false
	warning.Parent = model
	local windupTime = cfg.AvisoAtaque or 0.35
	local windupUntil = 0
	local stunnedUntil = 0 -- tonto (ataque forte do jogador) até este instante

	-- Entrada do chefe: quando vê alguém pela primeira vez, pára, vira-se para essa pessoa,
	-- empina-se e ruge; a música de combate começa aí (atributo ChefeEmCombate no Workspace).
	local engaged = false
	local introUntil = 0
	local lastSeen = 0
	local roarTime = cfg.RugidoTempo or 2.4

	-- Investida (chefe): aviso com faixa vermelha no chão e "!", corrida em linha reta e
	-- uma pausa cansada no fim, que é a melhor altura para lhe bater.
	local chargeState: string? = nil -- nil | "aviso" | "corre" | "pausa"
	local chargeUntil = 0
	local chargeDirX, chargeDirZ = 0, 0
	local chargeMove = 0
	local chargeStrip: BasePart? = nil
	local chargeHit: { [Humanoid]: boolean } = {}
	local nextCharge = os.clock() + (cfg.InvestidaIntervalo or 10)
	local exclaim: BillboardGui? = nil
	local function setExclaim(on: boolean)
		if not exclaim and on and adornee then
			local gui = Instance.new("BillboardGui")
			gui.Name = "Exclamacao"
			gui.Size = UDim2.fromOffset(90, 110)
			gui.StudsOffsetWorldSpace = Vector3.new(0, bodySize.Y / 2 + 10, 0)
			gui.AlwaysOnTop = true
			gui.MaxDistance = 400
			gui.Parent = adornee
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = "!"
			label.TextColor3 = Color3.fromRGB(255, 50, 50)
			label.TextStrokeTransparency = 0
			label.TextScaled = true
			label.Font = Enum.Font.GothamBlack
			label.Parent = gui
			exclaim = gui
		end
		if exclaim then
			exclaim.Enabled = on
		end
	end

	local combatant: Combatant = {
		name = cfg.NomeChefe or cfg.Model,
		position = model:GetPivot().Position,
		radius = math.max(bodySize.X, bodySize.Z) / 2,
		alive = true,
		hit = function()
			return false
		end,
	}
	combatants[model] = combatant

	local function tell(player: Player, text: string)
		player:SetAttribute("Aviso", text)
		player:SetAttribute("AvisoId", ((player:GetAttribute("AvisoId") :: number?) or 0) + 1)
	end

	local function die(killer: Player)
		dead = true
		combatant.alive = false
		respawnAt = os.clock() + (cfg.Renasce or 30)
		stopHunting(lastTarget, model)
		lastTarget = nil
		provoked = nil
		windupUntil = 0
		warning.Enabled = false
		chargeState = nil
		setExclaim(false)
		if isBoss then
			engaged = false
			workspace:SetAttribute("ChefeEmCombate", false)
		end
		if chargeStrip then
			chargeStrip:Destroy()
			chargeStrip = nil
		end
		local members = zoneMembers[zone]
		if members then
			members[model] = nil
		end
		if isBoss then
			zone:SetAttribute("ChefePos", nil)
		end
		if loopSound then
			loopSound:Pause()
		end
		AudioService.playAt(combatant.position, if isBoss then "ChefeMorre" else "InsetoMorre")
		if isBoss then
			for _, callback in bossCallbacks do
				task.spawn(function()
					local ok, err = pcall(callback, killer, zone, combatant.position)
					if not ok then
						warn("[ZoneEnemy] erro num aviso de chefe derrotado:", err)
					end
				end)
			end
		end
		model.Parent = nil -- sai do mapa até renascer
		-- Recompensa para quem deu a última pancada.
		local coins, xp = cfg.Moedas or 5, cfg.XP or 5
		CurrencyService.add(killer, coins, true)
		local levels = ProgressionService.addXP(killer, xp)
		local message = if isBoss
			then `Derrotaste a {combatant.name}! +{coins} moedas, +{xp} XP`
			else `+{coins} moedas, +{xp} XP`
		if levels > 0 then
			message ..= ` - nível {ProgressionService.getLevel(killer)}!`
		end
		tell(killer, message)
	end

	local function revive()
		hp = maxHp
		dead = false
		combatant.alive = true
		x, z = homeXZ()
		currentSpeed = 0
		model.Parent = workspace
		updateBar()
	end

	-- Tonto: depois de um ataque forte fica parado, sem atacar, com estrelas a rodar por cima.
	local stars: BillboardGui? = nil
	local function setStars(on: boolean)
		if not stars and on and adornee then
			local gui = Instance.new("BillboardGui")
			gui.Name = "Tonto"
			gui.Size = UDim2.fromOffset(110, 36)
			gui.StudsOffsetWorldSpace = Vector3.new(0, bodySize.Y / 2 + 2.5, 0)
			gui.AlwaysOnTop = true
			gui.MaxDistance = 150
			gui.Parent = adornee
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = "★ ✦ ★"
			label.TextColor3 = Color3.fromRGB(255, 230, 90)
			label.TextStrokeTransparency = 0.2
			label.TextScaled = true
			label.Font = Enum.Font.GothamBlack
			label.Parent = gui
			stars = gui
		end
		if stars then
			stars.Enabled = on
		end
	end

	local function stunFor(seconds: number)
		stunnedUntil = os.clock() + seconds
		windupUntil = 0
		warning.Enabled = false
		setStars(true)
		task.delay(seconds, function()
			if os.clock() >= stunnedUntil - 0.05 then
				setStars(false)
			end
		end)
	end

	combatant.hit = function(attacker: Player, damage: number, from: Vector3, strong: boolean?): boolean
		if dead then
			return false
		end
		if strong then
			-- Ataque forte: interrompe o que estava a fazer e deixa-o tonto.
			stunFor(cfg.Tonto or (if isBoss then 1 else 2))
		elseif not isBoss then
			-- Qualquer pancada interrompe a mordida que estava a preparar e deixa-o um
			-- instante sem atacar (o chefe só se interrompe com o ataque forte).
			windupUntil = 0
			warning.Enabled = false
			stunnedUntil = math.max(stunnedUntil, os.clock() + (cfg.Atordoa or 0.6))
		end
		hp -= damage
		updateBar()
		flash.Enabled = true
		task.delay(0.12, function()
			flash.Enabled = false
		end)
		AudioService.playAt(combatant.position, if strong then "GolpeForte" else "Golpe", 1)
		-- Fica furioso com quem lhe bateu.
		local attackerCharacter = attacker.Character
		provoked = attackerCharacter and attackerCharacter:FindFirstChildOfClass("Humanoid")
		provokedUntil = os.clock() + 12
		-- Recuo: empurrado para longe de quem bateu (muito mais no ataque forte). O chefe é
		-- pesado: só o ataque forte o faz recuar um pouco.
		if not isBoss or strong then
			local away = combatant.position - from
			local flat = Vector3.new(away.X, 0, away.Z)
			if flat.Magnitude > 0.1 then
				local distance = (cfg.Recuo or 3) * (if strong then 3 else 1) * (if isBoss then 0.3 else 1)
				local push = zone.CFrame:VectorToObjectSpace(flat.Unit) * distance
				x += push.X
				z += push.Z
			end
		end
		if hp <= 0 then
			die(attacker)
			return true
		end
		return false
	end

	-- Chefe: ataque especial em área (aviso vermelho no chão e depois o golpe).
	local nextSpecial = os.clock() + (cfg.EspecialIntervalo or 9)
	local specialUntil = 0
	local specialDisc: BasePart? = nil
	local specialCenter = Vector3.zero
	local bossPosAt = 0

	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		if dead then
			if specialDisc then
				specialDisc:Destroy()
				specialDisc = nil
			end
			if now >= respawnAt and zone.Parent then
				nextSpecial = now + (cfg.EspecialIntervalo or 9)
				nextCharge = now + (cfg.InvestidaIntervalo or 10)
				revive()
			end
			return
		end
		if not model.Parent or not zone.Parent then
			return
		end
		local position = zonePoint(zone, x, z, nil, height)
		local humanoid: Humanoid?, root: BasePart? = nil, nil
		local asleep = false -- a ir para o lugar de dormir (ou já lá)
		local alarm = zone:GetAttribute("Acordado")
		if alarm == nil then
			-- Zona sem ovos: comportamento antigo (ataca quem entrar na zona).
			humanoid, root = findTarget(zone, position, ceiling)
			-- Também aqui só os mais perto atacam (o chefe ataca sempre).
			if
				humanoid
				and root
				and not isBoss
				and not mayHunt(humanoid, model, (root.Position - position).Magnitude, cfg.MaxAtacantes)
			then
				humanoid, root = nil, nil
			end
			if lastTarget and lastTarget ~= humanoid then
				stopHunting(lastTarget, model)
			end
			lastTarget = humanoid
		else
			-- Alguém com ovos na zona (ou já a ser perseguido): persegue quem leva ovos.
			if alarm == true or hunting then
				humanoid, root = findCarrier(position, zone.Position, leash)
				-- Só os insetos mais perto do alvo atacam; os outros continuam a vida deles.
				if
					humanoid
					and root
					and not mayHunt(humanoid, model, (root.Position - position).Magnitude, cfg.MaxAtacantes)
				then
					humanoid, root = nil, nil
				end
			end
			if lastTarget and lastTarget ~= humanoid then
				stopHunting(lastTarget, model)
			end
			lastTarget = humanoid
			hunting = humanoid ~= nil
			if not hunting then
				-- Vida própria: muda de vez em quando entre dormir e passear.
				if now >= modeUntil then
					mode = if math.random() < sleepChance then "dormir" else "passear"
					modeUntil = now + (if mode == "dormir" then math.random(20, 60) else math.random(15, 40))
				end
				if mode == "passear" then
					-- A passear: ataca quem se aproximar demasiado (dentro da zona dele). Quem roubou
					-- ovos aqui há pouco (rancor) é atacado de mais longe, mesmo já sem ovos.
					local h, r = findTarget(zone, position, ceiling)
					if h and r and not isSafe(r.Position) then
						local range = aggroRange
						if cfg.Rancor then
							local thief = Players:GetPlayerFromCharacter(h.Parent)
							local untilT = thief and thief:GetAttribute(`Rancor{zone.Name}`)
							if type(untilT) == "number" and untilT > os.time() then
								range = cfg.RancorAggro or 30
							end
						end
						local dist = (r.Position - position).Magnitude
						if dist <= range and mayHunt(h, model, dist, cfg.MaxAtacantes) then
							humanoid, root = h, r
							lastTarget = h
						end
					end
				else
					asleep = true
				end
			end
		end
		-- Quem lhe bateu há pouco passa a ser o alvo, mesmo que estivesse a dormir ou a passear.
		if provoked then
			local attackerRoot = provoked.Parent and provoked.Parent:FindFirstChild("HumanoidRootPart")
			if
				now < provokedUntil
				and provoked.Health > 0
				and attackerRoot
				and attackerRoot:IsA("BasePart")
				and not isSafe(attackerRoot.Position)
				and (attackerRoot.Position - zone.Position).Magnitude <= leash
			then
				humanoid, root = provoked, attackerRoot
				hunting = true
				asleep = false
			else
				provoked = nil
			end
		end

		-- Chefe: de tempos a tempos pára, mostra um círculo vermelho no chão e, passado um
		-- instante, quem ainda lá estiver dentro leva o golpe.
		if isBoss then
			-- Entrada: rugido ao ver alguém; sai de combate se ficar 6 s sem ver ninguém.
			if humanoid then
				lastSeen = now
				if not engaged then
					engaged = true
					introUntil = now + roarTime
					nextSpecial = math.max(nextSpecial, introUntil + 8)
					nextCharge = introUntil + 0.5 -- abre o combate com uma investida
					AudioService.playAt(position, "ChefeRugido", 1)
					workspace:SetAttribute("ChefeEmCombate", true)
				end
			elseif engaged and now - lastSeen > 6 then
				engaged = false
				workspace:SetAttribute("ChefeEmCombate", false)
			end
			if specialDisc and now >= specialUntil then
				local radius = cfg.EspecialRaio or 16
				for _, player in Players:GetPlayers() do
					local character = player.Character
					local victim = character and character:FindFirstChildOfClass("Humanoid")
					local victimRoot = character and character:FindFirstChild("HumanoidRootPart")
					if victim and victimRoot and victimRoot:IsA("BasePart") and victim.Health > 0 then
						local offset = victimRoot.Position - specialCenter
						if
							Vector3.new(offset.X, 0, offset.Z).Magnitude <= radius
							and not isSafe(victimRoot.Position)
						then
							hurt(victim, cfg.EspecialDano or 25)
						end
					end
				end
				AudioService.playAt(specialCenter, "ChefeEspecial")
				specialDisc:Destroy()
				specialDisc = nil
			elseif not specialDisc and not chargeState and humanoid and root and now >= nextSpecial then
				if (root.Position - position).Magnitude <= (cfg.EspecialAlcance or 28) then
					nextSpecial = now + (cfg.EspecialIntervalo or 9)
					specialUntil = now + (cfg.EspecialAviso or 1.3)
					local radius = cfg.EspecialRaio or 16
					specialCenter = zonePoint(zone, x, z, nil, 0.15)
					local disc = Instance.new("Part")
					disc.Name = "AvisoChefe"
					disc.Shape = Enum.PartType.Cylinder
					disc.Anchored = true
					disc.CanCollide = false
					disc.CanQuery = false
					disc.CanTouch = false
					disc.Material = Enum.Material.Neon
					disc.Color = Color3.fromRGB(255, 40, 40)
					disc.Transparency = 0.55
					disc.Size = Vector3.new(0.2, radius * 2, radius * 2)
					disc.CFrame = CFrame.new(specialCenter) * CFrame.Angles(0, 0, math.pi / 2)
					disc.Parent = workspace
					specialDisc = disc
					AudioService.playAt(specialCenter, "ChefeAviso")
				end
			end
			-- Investida: aviso -> corrida em linha reta -> pausa cansada.
			chargeMove = 0
			local chargeDistance = cfg.InvestidaDistancia or 55
			local chargeSpeed = cfg.InvestidaVelocidade or 55
			if chargeState == "aviso" then
				if now >= chargeUntil then
					chargeState = "corre"
					chargeUntil = now + chargeDistance / chargeSpeed
					yaw = math.atan2(chargeDirZ, chargeDirX)
					table.clear(chargeHit)
					setExclaim(false)
					if chargeStrip then
						chargeStrip:Destroy()
						chargeStrip = nil
					end
					AudioService.playAt(position, "ChefeInvestida")
				end
			elseif chargeState == "corre" then
				chargeMove = chargeSpeed * dt
				-- Quem estiver no caminho leva o encontrão (uma vez por investida).
				for _, player in Players:GetPlayers() do
					local character = player.Character
					local victim = character and character:FindFirstChildOfClass("Humanoid")
					local victimRoot = character and character:FindFirstChild("HumanoidRootPart")
					if
						victim
						and victimRoot
						and victimRoot:IsA("BasePart")
						and victim.Health > 0
						and not chargeHit[victim]
					then
						local offset = victimRoot.Position - position
						if Vector3.new(offset.X, 0, offset.Z).Magnitude <= combatant.radius * 0.6 + 3 then
							chargeHit[victim] = true
							hurt(victim, cfg.InvestidaDano or 22)
						end
					end
				end
				if now >= chargeUntil then
					chargeState = "pausa"
					chargeUntil = now + (cfg.InvestidaPausa or 1.8)
				end
			elseif chargeState == "pausa" then
				if now >= chargeUntil then
					chargeState = nil
					nextCharge = now + (cfg.InvestidaIntervalo or 10)
				end
			elseif
				cfg.InvestidaDano
				and not specialDisc
				and windupUntil == 0
				and humanoid
				and root
				and now >= nextCharge
			then
				local targetLocal = toLocal(zone, root.Position)
				local dx, dz = targetLocal.X - x, targetLocal.Z - z
				local dist = math.sqrt(dx * dx + dz * dz)
				if dist >= (cfg.InvestidaMin or 18) and dist <= (cfg.InvestidaMax or 90) then
					chargeState = "aviso"
					chargeUntil = now + (cfg.InvestidaAviso or 1.2)
					chargeDirX, chargeDirZ = dx / dist, dz / dist
					-- Faixa vermelha no chão a mostrar por onde ela vai passar.
					local worldDir = zone.CFrame:VectorToWorldSpace(Vector3.new(chargeDirX, 0, chargeDirZ))
					local from = zonePoint(zone, x, z, nil, 0.15)
					local strip = Instance.new("Part")
					strip.Name = "AvisoInvestida"
					strip.Anchored = true
					strip.CanCollide = false
					strip.CanQuery = false
					strip.CanTouch = false
					strip.Material = Enum.Material.Neon
					strip.Color = Color3.fromRGB(255, 60, 40)
					strip.Transparency = 0.6
					strip.Size = Vector3.new(combatant.radius * 1.2 + 6, 0.2, chargeDistance)
					strip.CFrame =
						CFrame.lookAt(from + worldDir * chargeDistance / 2, from + worldDir * chargeDistance)
					strip.Parent = workspace
					chargeStrip = strip
					setExclaim(true)
					AudioService.playAt(position, "ChefeAviso")
				end
			end

			-- Posição do chefe para a escolta o acompanhar.
			if now - bossPosAt > 0.5 then
				bossPosAt = now
				zone:SetAttribute("ChefePos", Vector3.new(x, 0, z))
			end
		end

		local sleeping = false -- já está no lugar, a dormir
		local excited = false -- antenas agitadas (alarme ou a "conversar" com outra formiga)

		-- Pousar / levantar voo. Se vir um jogador, levanta voo logo para atacar.
		if canLand then
			if asleep then
				airborne = false -- voadores pousam para dormir
			elseif humanoid then
				if not airborne then
					airborne = true
					stateUntil = now + randomRange(cfg.FlyTime, 8)
				end
			elseif now >= stateUntil then
				airborne = not airborne
				stateUntil = now
					+ (if airborne then randomRange(cfg.FlyTime, 8) else randomRange(cfg.GroundTime, 5))
				nextWander = 0 -- escolhe um ponto novo para o próximo voo/passeio
			end
		end
		-- No chão = pousado e já desceu até ao chão.
		local onGround = not flying or (not airborne and height <= groundHeight + 0.05)

		-- Sem alvo, desiste do ataque que estava a preparar.
		if not humanoid and windupUntil > 0 then
			windupUntil = 0
			warning.Enabled = false
		end

		local goalX, goalZ, goalHeight, speed
		if humanoid and root then
			local targetLocal = toLocal(zone, root.Position)
			goalX, goalZ = targetLocal.X, targetLocal.Z
			speed = cfg.ChaseSpeed
			-- Voador desce até a altura do tronco do jogador para picar.
			goalHeight = if flying then math.max(targetLocal.Y - zone.Size.Y / 2, 1) else groundHeight

			local toTarget = root.Position - position
			local flat = Vector3.new(toTarget.X, 0, toTarget.Z)
			local inReach = flat.Magnitude <= cfg.AttackRange
				and (not flying or math.abs(toTarget.Y) <= cfg.AttackRange)
			-- Ataque em dois tempos: primeiro prepara-se (empina-se e fica com contorno vermelho
			-- durante AvisoAtaque segundos) e só depois morde. Quem se afastar ou esquivar a
			-- tempo não leva dano.
			if
				windupUntil == 0
				and inReach
				and now - lastAttack >= cfg.AttackCooldown
				and not chargeState
				and now >= introUntil
				and now >= stunnedUntil
			then
				windupUntil = now + windupTime
				warning.Enabled = true
			end
			if windupUntil > 0 and now >= windupUntil then
				windupUntil = 0
				warning.Enabled = false
				lastAttack = now
				biteUntil = now + ATTACK_TIME
				local stillClose = flat.Magnitude <= cfg.AttackRange * 1.2
					and (not flying or math.abs(toTarget.Y) <= cfg.AttackRange * 1.5)
				local function parried()
					-- Defesa perfeita do jogador: o inseto fica tonto.
					stunFor(if isBoss then 1.2 else 2)
				end
				if stillClose and hurt(humanoid, cfg.Damage, parried) and cfg.Alarme then
					-- Feromona de alarme: chama as companheiras que andam por perto.
					zoneAlarms[zone] = { pos = root.Position, untilT = now + 8 }
				end
				if attackSound then
					attackSound:Play()
				end
			end
		elseif asleep then
			-- Vai para o lugar à volta do ninho; quando chega, fica quieto.
			goalX, goalZ = homeXZ()
			goalHeight = groundHeight
			if Vector2.new(goalX - x, goalZ - z).Magnitude < 0.8 then
				speed = 0
				sleeping = true
			elseif flying and not onGround then
				speed = 0 -- primeiro desce
			else
				speed = if flying then groundSpeed else cfg.WanderSpeed
			end
		else
			local arrived = Vector2.new(wanderX - x, wanderZ - z).Magnitude < 1
			if arrived and not pausedHere then
				-- Chegou ao ponto: para um pouco, como um inseto "farejando".
				pausedHere = true
				pausedUntil = now + math.random() * wanderPause
			end
			if now >= nextWander or (arrived and now >= pausedUntil) then
				local stop = if carriesEggs then zone:GetAttribute(TRAIL[trailIndex]) else nil
				local guardMound = if cfg.Guarda
					then zone:GetAttribute(`Formigueiro{math.random(1, 2)}`)
					else nil
				if typeof(stop) == "Vector3" then
					-- Obreira no trilho de feromonas: Formigueiro1 -> Formigueiro2 -> Comida -> ...
					-- Pega num ovo no formigueiro 1, larga-o no 2; pega comida e leva-a para o 1.
					if arrived and eggVisual then
						local here = TRAIL[trailIndex]
						if here == "Formigueiro1" then
							eggVisual.Color = Color3.fromRGB(240, 230, 200) -- ovo
							eggVisual.Transparency = 0
						elseif here == "Comida" then
							eggVisual.Color = Color3.fromRGB(205, 160, 95) -- migalha
							eggVisual.Transparency = 0
						else
							eggVisual.Transparency = 1
						end
					end
					if arrived then
						trailIndex = trailIndex % #TRAIL + 1
					end
					local nextStop = zone:GetAttribute(TRAIL[trailIndex])
					local target = if typeof(nextStop) == "Vector3" then nextStop else stop
					-- Pouco desvio: andam quase em fila pelo trilho.
					wanderX = target.X + (math.random() * 2 - 1) * 0.6
					wanderZ = target.Z + (math.random() * 2 - 1) * 0.6
					nextWander = now + 60
				elseif cfg.Escolta and typeof(zone:GetAttribute("ChefePos")) == "Vector3" then
					-- Escolta: anda à volta do chefe para o defender.
					local boss = zone:GetAttribute("ChefePos") :: Vector3
					local a = math.random() * math.pi * 2
					local r = 9 + math.random() * 9
					wanderX = boss.X + math.cos(a) * r
					wanderZ = boss.Z + math.sin(a) * r
					nextWander = now + math.random(2, 4)
				elseif typeof(guardMound) == "Vector3" then
					-- Soldado: patrulha à volta dos formigueiros.
					local a = math.random() * math.pi * 2
					local r = 7 + math.random() * 7
					wanderX = guardMound.X + math.cos(a) * r
					wanderZ = guardMound.Z + math.sin(a) * r
					nextWander = now + math.random(4, 8)
				else
					wanderX, wanderZ = randomXZ(zone, cfg.EdgeMargin)
					nextWander = now + math.random(3, 6)
				end
				pausedHere = false
			end
			goalX, goalZ = wanderX, wanderZ
			goalHeight = if airborne then cruiseHeight else groundHeight
			if now < pausedUntil then
				speed = 0
			elseif flying and not airborne then
				-- A pousar: desce no sítio; depois de pousado, anda devagar.
				speed = if onGround then groundSpeed else 0
			else
				speed = cfg.WanderSpeed
			end

			-- Feromona de alarme: corre para onde uma companheira mordeu alguém.
			local alarmInfo = if cfg.Alarme then zoneAlarms[zone] else nil
			if alarmInfo and now < alarmInfo.untilT and (alarmInfo.pos - position).Magnitude < 40 then
				local alarmLocal = toLocal(zone, alarmInfo.pos)
				goalX, goalZ =
					alarmLocal.X + (math.random() - 0.5) * 6, alarmLocal.Z + (math.random() - 0.5) * 6
				speed = cfg.ChaseSpeed * 0.8
				excited = true
			elseif cfg.Antenar then
				-- Ao cruzar outra formiga: param, viram-se uma para a outra e tocam as antenas.
				if now < meetUntil then
					goalX, goalZ = meetX, meetZ
					speed = 0
					excited = true
				elseif now >= meetCooldown then
					for other, otherPos in zoneMembers[zone] or {} do
						if other ~= model and other.Parent and (otherPos - position).Magnitude < 2.6 then
							local otherLocal = toLocal(zone, otherPos)
							meetX, meetZ = otherLocal.X, otherLocal.Z
							meetUntil = now + 1.2
							meetCooldown = now + 5 + math.random() * 4
							break
						end
					end
				end
			end
		end
		if cfg.Antenar then
			local members = zoneMembers[zone]
			if not members then
				members = {}
				zoneMembers[zone] = members
			end
			members[model] = position
		end

		-- Durante a investida (aviso, corrida e pausa) fica virado para a direção escolhida e
		-- não anda pelos meios normais.
		if chargeState then
			goalX, goalZ = x + chargeDirX * 30, z + chargeDirZ * 30
			speed = 0
		end
		-- A rugir: parado, a virar-se depressa para o jogador.
		local roaring = now < introUntil
		if roaring or now < stunnedUntil then
			speed = 0
		end
		local flatDelta = Vector2.new(goalX - x, goalZ - z)
		local distance = flatDelta.Magnitude
		-- Não encosta no jogador: para quando já está no alcance do ataque.
		if humanoid and distance <= cfg.AttackRange * 0.6 then
			speed = 0
		end
		if specialDisc then
			speed = 0 -- o chefe fica parado enquanto prepara o golpe em área
		end

		-- Vira aos poucos na direção do objetivo.
		local turnAmount = 0
		if sleeping then
			-- A dormir: vira-se devagar para o ninho (centro da zona).
			local wanted = math.atan2(-z, -x)
			local diff = (wanted - yaw + math.pi) % (math.pi * 2) - math.pi
			turnAmount = math.clamp(diff, -turnSpeed * 0.3 * dt, turnSpeed * 0.3 * dt)
			yaw += turnAmount
			speed = 0
		elseif distance > 0.05 then
			local wanted = math.atan2(flatDelta.Y, flatDelta.X)
			local diff = (wanted - yaw + math.pi) % (math.pi * 2) - math.pi
			-- A rugir (ou a avisar a investida) vira-se muito mais depressa, para olhar
			-- diretamente para o jogador.
			local turnNow = turnSpeed * (if roaring or chargeState == "aviso" then 5 else 1)
			turnAmount = math.clamp(diff, -turnNow * dt, turnNow * dt)
			yaw += turnAmount
			-- Curva fechada: anda mais devagar enquanto vira.
			speed *= math.clamp(1 - math.abs(diff) / math.pi, 0.2, 1)
		else
			speed = 0
		end

		-- Acelera/freia aos poucos e anda na direção em que está virado.
		currentSpeed += math.clamp(speed - currentSpeed, -acceleration * dt, acceleration * dt)
		local stepLen = math.min(currentSpeed * dt, distance)
		local half = zone.Size / 2
		-- Dentro da zona fica preso a ela; a perseguir (ou ainda a voltar de uma perseguição
		-- lá fora) anda livre, até voltar a entrar na zona.
		local limX, limZ = half.X - cfg.EdgeMargin, half.Z - cfg.EdgeMargin
		local function move(dist: number)
			local nx, nz = x + math.cos(yaw) * dist, z + math.sin(yaw) * dist
			local outside = math.abs(x) > limX or math.abs(z) > limZ
			if hunting or outside then
				x, z = nx, nz
			else
				x, z = math.clamp(nx, -limX, limX), math.clamp(nz, -limZ, limZ)
			end
		end
		move(stepLen)
		if chargeMove > 0 then
			-- Corrida da investida: em linha reta, sem sair da arena.
			x = math.clamp(x + chargeDirX * chargeMove, -limX, limX)
			z = math.clamp(z + chargeDirZ * chargeMove, -limZ, limZ)
		end

		-- Salto: começa quando chega a hora (mais vezes a perseguir) e há espaço à frente.
		local hopT = (now - hopStart) / hopTime
		local inHop = hopT < 1
		if canHop and not asleep and not inHop and now >= nextHop and distance > cfg.AttackRange then
			hopStart, hopT, inHop = now, 0, true
			if hopSound then
				hopSound:Play()
			end
			local wait = randomRange(cfg.HopInterval, 3) * (if humanoid then 0.5 else 1)
			nextHop = now + hopTime + wait
		end
		if inHop then
			move(hopDistance / hopTime * dt)
		end
		-- Coice das patas de trás: estica no arranque e volta a dobrar no ar.
		local kick = 0
		if inHop then
			kick = if hopT < 0.2 then hopT / 0.2 else math.max(0, 1 - (hopT - 0.2) / 0.3)
		end

		local speedRatio = math.clamp(currentSpeed / math.max(cfg.ChaseSpeed, 0.01), 0, 1)
		local offsetY, pitch, roll = 0, 0, 0
		local wobbleX, wobbleZ = 0, 0
		if flying then
			height += math.clamp(goalHeight - height, -verticalSpeed * dt, verticalSpeed * dt)
		else
			-- Andantes seguem o relevo: sobem formigueiros, folhas, etc.
			local floor = groundY(zonePoint(zone, x, z, nil, 0))
			local zoneTop = zone.Position.Y + zone.Size.Y / 2
			local surface = if floor then math.max(floor - zoneTop, 0) else 0
			height += (groundHeight + surface - height) * math.min(1, dt * 15)
		end
		-- Com um alvo (a atacar), a obreira larga o ovo que levava.
		if humanoid and eggVisual then
			eggVisual.Transparency = 1
		end
		if not onGround then
			-- No ar: balança e treme como um mosquito. Perto do chão, treme menos.
			local airFactor = math.clamp((height - groundHeight) / 2, 0.2, 1)
			offsetY = math.sin(now * bobSpeed * math.pi * 2 + seed) * bobAmplitude * airFactor
			wobbleX = (math.sin(now * 3.1 + seed) + math.sin(now * 7.3 + seed * 2)) * 0.5 * jitter * airFactor
			wobbleZ = (math.sin(now * 4.7 + seed * 3) + math.sin(now * 6.1 + seed)) * 0.5 * jitter * airFactor
			offsetY += math.sin(now * 5.3 + seed * 4) * jitter * 0.5 * airFactor
			pitch = -tilt * speedRatio -- inclina para a frente quando voa rápido
			roll = -turnAmount / math.max(turnSpeed * dt, 1e-3) * tilt * 0.5 -- inclina nas curvas
		else
			-- Passada: o corpo sobe e desce e balança um pouco de lado a lado.
			stepPhase += currentSpeed * stepRate * dt * math.pi * 2
			offsetY = math.abs(math.sin(stepPhase)) * stepBob * speedRatio
			roll = math.sin(stepPhase) * tilt * speedRatio
			if inHop then
				-- Arco do salto; levanta o nariz ao sair e baixa ao aterrar.
				offsetY = 4 * hopHeight * hopT * (1 - hopT)
				pitch = 0.35 * (1 - 2 * hopT)
				roll = 0
			end
		end

		-- Ataque: avança o corpo e baixa a cabeça por um instante (0 -> 1 -> 0).
		local bite = if now < biteUntil then math.sin((biteUntil - now) / ATTACK_TIME * math.pi) else 0
		local forward = zone.CFrame:VectorToWorldSpace(Vector3.new(math.cos(yaw), 0, math.sin(yaw)))
		local basePos = zonePoint(zone, x + wobbleX, z + wobbleZ, nil, height + offsetY)
			+ forward * lunge * bite
		pitch -= lungePitch * bite
		if now < stunnedUntil then
			-- Tonto: cabeceia para a frente e para trás.
			pitch += 0.18 * math.sin(now * 9)
		end
		if roaring then
			-- Rugido: empina-se e volta a baixar.
			pitch += 0.45 * math.sin(math.clamp(1 - (introUntil - now) / roarTime, 0, 1) * math.pi)
		end
		if windupUntil > 0 then
			-- A preparar o ataque: empina-se cada vez mais até morder.
			pitch += 0.35 * math.clamp(1 - (windupUntil - now) / windupTime, 0, 1)
		end
		model:PivotTo(CFrame.lookAt(basePos, basePos + forward) * CFrame.Angles(pitch, 0, roll) * facing)
		combatant.position = basePos

		-- Som contínuo: nos voadores (zumbido) só no ar; nos andantes (passos) só a andar.
		if loopSound then
			local on = if flying then not onGround else currentSpeed > 0.5
			if not on and loopSound.IsPlaying then
				loopSound:Pause()
			elseif on and not loopSound.IsPlaying then
				loopSound:Resume()
			end
		end

		if joints then
			local walkRef = if flying then groundSpeed else cfg.WanderSpeed
			local gait = if onGround and not inHop
				then math.clamp(currentSpeed / math.max(walkRef, 0.01), 0, 1)
				else 0
			local flap = if onGround then 0 else 1
			animateRig(
				joints,
				stepPhase,
				math.max(gait, bite),
				bite,
				now,
				legSwing,
				legLift,
				flap,
				wingFlap,
				wingRate,
				kick,
				if humanoid or excited then 1 elseif sleeping then -0.6 else 0 -- a dormir: antenas lentas
			)
		end
	end)
end

-- Inseto "de estimação" (ex.: na fazenda): passeia devagar dentro de um retângulo, faz
-- pausas, mexe as patas ao andar e as antenas sempre. Não ataca ninguém.
-- area = centro do retângulo (no chão); halfX/halfZ = metade do tamanho; speed em studs/s.
-- Para sozinho quando o modelo é destruído.
function ZoneEnemy.pet(model: Model, area: CFrame, halfX: number, halfZ: number, speed: number)
	local joints = setupRig(model, CFrame.identity, nil)
	local start = area:ToObjectSpace(model:GetPivot())
	local x, z, y = start.X, start.Z, start.Y
	local yaw = math.random() * math.pi * 2
	local currentSpeed = 0
	local stepPhase = 0
	local goalX, goalZ = x, z
	local pauseUntil = os.clock() + math.random() * 3
	local turnSpeed = math.rad(160)
	local legSwing, legLift = math.rad(20), math.rad(15)
	local elapsed = 0
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		if not model.Parent then
			connection:Disconnect()
			return
		end
		-- 30 atualizações por segundo chegam e poupam o servidor (há muitos na fazenda).
		elapsed += dt
		if elapsed < 1 / 30 then
			return
		end
		dt, elapsed = elapsed, 0
		local now = os.clock()

		local delta = Vector2.new(goalX - x, goalZ - z)
		local target = 0
		if now >= pauseUntil then
			if delta.Magnitude < 0.5 then
				-- Chegou: pausa e escolhe outro ponto.
				pauseUntil = now + 1 + math.random() * 4
				goalX = (math.random() * 2 - 1) * halfX
				goalZ = (math.random() * 2 - 1) * halfZ
			else
				target = speed
				local wanted = math.atan2(delta.Y, delta.X)
				local diff = (wanted - yaw + math.pi) % (math.pi * 2) - math.pi
				yaw += math.clamp(diff, -turnSpeed * dt, turnSpeed * dt)
				target *= math.clamp(1 - math.abs(diff) / math.pi, 0.2, 1)
			end
		end
		currentSpeed += math.clamp(target - currentSpeed, -8 * dt, 8 * dt)
		local step = math.min(currentSpeed * dt, delta.Magnitude)
		x = math.clamp(x + math.cos(yaw) * step, -halfX, halfX)
		z = math.clamp(z + math.sin(yaw) * step, -halfZ, halfZ)
		stepPhase += currentSpeed * 0.6 * dt * math.pi * 2

		local gait = math.clamp(currentSpeed / math.max(speed, 0.01), 0, 1)
		local bob = math.abs(math.sin(stepPhase)) * 0.05 * gait
		local pos = area:PointToWorldSpace(Vector3.new(x, y + bob, z))
		local forward = area:VectorToWorldSpace(Vector3.new(math.cos(yaw), 0, math.sin(yaw)))
		model:PivotTo(CFrame.lookAt(pos, pos + forward))
		if joints then
			animateRig(joints, stepPhase, gait, 0, now, legSwing, legLift, 0, 0, 0, 0, -0.3)
		end
	end)
end

function ZoneEnemy.start()
	for _, cfg in Config.Enemies do
		-- Count > 1: vários inimigos iguais (só com modelos próprios), chamados Nome1, Nome2, ...
		local count = math.max(1, math.floor((cfg :: any).Count or 1))
		if count > 1 and not (cfg :: any).Build and not (cfg :: any).Template then
			warn(`[ZoneEnemy] "{cfg.Model}": Count só funciona com Build ou Template; a criar 1`)
			count = 1
		end
		for i = 1, count do
			local name = if count > 1 then `{cfg.Model}{i}` else cfg.Model
			task.spawn(run, cfg :: any, name)
		end
	end
end

return ZoneEnemy
