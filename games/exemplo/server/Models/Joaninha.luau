--!strict
-- Modelo próprio da joaninha (joaninha-de-sete-pintas), montado em código a partir de peças.
-- Corpo em cúpula: élitros vermelhos brilhantes com pintas pretas (três em cada lado e uma
-- ao meio, à frente), pronoto preto com duas manchas brancas, cabeça preta pequena, antenas
-- curtas e patas pretas curtas que mal saem debaixo do corpo.
-- (Os modelos de joaninha da Creator Store que foram experimentados eram montes de blocos
-- minúsculos, por isso este é feito como os outros insetos do jogo.)
--
-- Nomes que o ZoneEnemy anima:
--   <Left|Right><Front|Mid|Back>Leg1/2/3 = patas, <Left|Right>Antennae1/2 = antenas.
-- Raiz: "Thorax" (o pronoto). Medidas em studs, virado para -Z, chão em Y = 0.
-- Comprimento: cerca de 3,6 studs (Scale = 1).

local Parts = require(script.Parent:WaitForChild("Parts"))
local ellipsoid = Parts.ellipsoid
local segment = Parts.segment
local joint = Parts.joint
local mirror = Parts.mirror

local Joaninha = {}

local RED = Color3.fromRGB(215, 35, 30)
local BLACK = Color3.fromRGB(20, 20, 22)
local UNDER = Color3.fromRGB(35, 30, 30)
local WHITE = Color3.fromRGB(245, 245, 235)
local LEG = Color3.fromRGB(25, 25, 28)

local LEGS = {
	Front = {
		hip = Vector3.new(0.45, 0.55, -0.75),
		knee = Vector3.new(0.95, 0.75, -1.05),
		ankle = Vector3.new(1.3, 0.07, -1.35),
		toe = Vector3.new(1.4, 0.03, -1.55),
	},
	Mid = {
		hip = Vector3.new(0.55, 0.55, 0.0),
		knee = Vector3.new(1.2, 0.75, 0.05),
		ankle = Vector3.new(1.6, 0.07, 0.15),
		toe = Vector3.new(1.75, 0.03, 0.3),
	},
	Back = {
		hip = Vector3.new(0.55, 0.55, 0.7),
		knee = Vector3.new(1.15, 0.75, 1.05),
		ankle = Vector3.new(1.5, 0.07, 1.5),
		toe = Vector3.new(1.6, 0.03, 1.7),
	},
}

-- Centro e meios-eixos da cúpula de cada élitro (lado direito; o esquerdo é o espelho).
local DOME_CENTER = Vector3.new(0.5, 0.95, 0.55)
local DOME_HALF = Vector3.new(0.95, 0.95, 1.6)
-- Pintas: direção (a partir do centro da cúpula) do ponto da superfície onde ficam.
local SPOTS = {
	Vector3.new(0.55, 0.75, -0.55),
	Vector3.new(0.85, 0.5, 0.1),
	Vector3.new(0.5, 0.7, 0.65),
}

local function shiny(part: BasePart, amount: number)
	part.Material = Enum.Material.SmoothPlastic
	part.Reflectance = amount
end

-- Cria a joaninha com o chão em origin.Y e virada para a frente de "origin".
function Joaninha.build(name: string, origin: CFrame): Model
	local b = Parts.newBuilder(name, origin)
	local model = b.model

	-- Pronoto (raiz): preto, com duas manchas brancas nos cantos da frente.
	local thorax = ellipsoid(b, "Thorax", Vector3.new(0, 0.95, -0.95), Vector3.new(1.55, 0.95, 0.9), BLACK)
	shiny(thorax, 0.25)
	model.PrimaryPart = thorax
	for _, side in { -1, 1 } do
		local at = Vector3.new(0.52 * side, 1.15, -1.22)
		local mark = ellipsoid(b, `Mancha{side > 0 and "D" or "E"}`, at, Vector3.new(0.42, 0.3, 0.3), WHITE)
		joint(b, thorax, mark, at)
	end

	-- Cabeça pequena, olhos e antenas curtas.
	local head = ellipsoid(b, "Head", Vector3.new(0, 0.8, -1.5), Vector3.new(0.8, 0.55, 0.5), BLACK)
	shiny(head, 0.2)
	joint(b, thorax, head, Vector3.new(0, 0.85, -1.3))
	for _, side in { -1, 1 } do
		local prefix = if side > 0 then "Right" else "Left"
		local eye = ellipsoid(
			b,
			`{prefix}Eye`,
			Vector3.new(0.3 * side, 0.9, -1.6),
			Vector3.new(0.2, 0.2, 0.18),
			WHITE
		)
		joint(b, head, eye, Vector3.new(0.3 * side, 0.9, -1.6))
		local base = Vector3.new(0.2 * side, 0.9, -1.7)
		local mid = Vector3.new(0.38 * side, 1.05, -1.95)
		local tip = Vector3.new(0.5 * side, 1.08, -2.15)
		local a1 = segment(b, `{prefix}Antennae1`, base, mid, 0.06, LEG)
		local a2 = segment(b, `{prefix}Antennae2`, mid, tip, 0.07, LEG)
		joint(b, head, a1, base)
		joint(b, a1, a2, mid)
	end

	-- Barriga escura por baixo.
	local belly = ellipsoid(b, "Abdomen", Vector3.new(0, 0.6, 0.45), Vector3.new(1.9, 0.6, 3.0), UNDER)
	joint(b, thorax, belly, Vector3.new(0, 0.7, -0.5))

	-- Élitros: duas meias-cúpulas vermelhas brilhantes, com as pintas pretas e a linha do meio.
	for _, side in { -1, 1 } do
		local prefix = if side > 0 then "Direito" else "Esquerdo"
		local center = mirror(DOME_CENTER, side)
		local elytron = ellipsoid(b, `Elitro{prefix}`, center, DOME_HALF * 2, RED)
		shiny(elytron, 0.3)
		joint(b, thorax, elytron, Vector3.new(0.4 * side, 1.1, -0.6))
		for i, direction in SPOTS do
			local d = mirror(direction, side).Unit
			local at = center + Vector3.new(d.X * DOME_HALF.X, d.Y * DOME_HALF.Y, d.Z * DOME_HALF.Z)
			local spot = ellipsoid(b, `Pinta{prefix}{i}`, at, Vector3.new(0.5, 0.34, 0.5), BLACK)
			joint(b, elytron, spot, at)
		end
	end
	-- Pinta do meio (à frente, em cima da linha entre os élitros) e a própria linha.
	local frontSpot =
		ellipsoid(b, "PintaMeio", Vector3.new(0, 1.72, -0.35), Vector3.new(0.6, 0.3, 0.55), BLACK)
	joint(b, thorax, frontSpot, Vector3.new(0, 1.72, -0.35))
	local seam = segment(b, "Sutura", Vector3.new(0, 1.82, -0.1), Vector3.new(0, 1.2, 1.95), 0.05, BLACK)
	joint(b, thorax, seam, Vector3.new(0, 1.82, -0.1))

	-- Seis patas pretas e curtas.
	for _, side in { -1, 1 } do
		local prefix = if side > 0 then "Right" else "Left"
		for position, p in LEGS do
			local hip, knee = mirror(p.hip, side), mirror(p.knee, side)
			local ankle, toe = mirror(p.ankle, side), mirror(p.toe, side)
			local femur = segment(b, `{prefix}{position}Leg1`, hip, knee, 0.15, LEG)
			local tibia = segment(b, `{prefix}{position}Leg2`, knee, ankle, 0.11, LEG)
			local tarsus = segment(b, `{prefix}{position}Leg3`, ankle, toe, 0.08, LEG)
			joint(b, thorax, femur, hip)
			joint(b, femur, tibia, knee)
			joint(b, tibia, tarsus, ankle)
		end
	end

	Parts.setPivot(b, Vector3.new(0, 0.9, -0.1))
	return model
end

return Joaninha
