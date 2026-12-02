--!strict
-- Modelo próprio do besouro (tipo besouro-japonês), montado em código a partir de peças.
-- Baseado nas fotos: cabeça e pronoto (o "escudo" atrás da cabeça) verde metálico e
-- brilhante, élitros (as asas duras) cor de cobre com estrias ao comprido e uma linha
-- escura no meio, tufos brancos de pelos nos lados do abdómen, patas escuras esverdeadas
-- com espinhos e antenas curtas com uma clava (leque) na ponta.
--
-- Nomes que o ZoneEnemy anima:
--   <Left|Right><Front|Mid|Back>Leg1/2/3 = patas, <Left|Right>Antennae1/2 = antenas.
-- Raiz: "Thorax" (o pronoto). Medidas em studs, virado para -Z, chão em Y = 0.
-- Comprimento da cabeça à ponta dos élitros: cerca de 4,2 studs (Scale = 1).

local Parts = require(script.Parent:WaitForChild("Parts"))
local ellipsoid = Parts.ellipsoid
local longEllipsoid = Parts.longEllipsoid
local segment = Parts.segment
local joint = Parts.joint
local mirror = Parts.mirror

local Besouro = {}

local GREEN = Color3.fromRGB(40, 150, 85)
local GREEN_DARK = Color3.fromRGB(25, 90, 55)
local COPPER = Color3.fromRGB(185, 95, 45)
local COPPER_DARK = Color3.fromRGB(130, 60, 30)
local UNDER = Color3.fromRGB(25, 35, 30)
local LEG = Color3.fromRGB(30, 50, 40)
local WHITE = Color3.fromRGB(240, 240, 235)
local EYE = Color3.fromRGB(15, 15, 15)

local LEGS = {
	Front = {
		hip = Vector3.new(0.45, 0.8, -0.7),
		knee = Vector3.new(1.05, 1.05, -1.05),
		ankle = Vector3.new(1.35, 0.07, -1.6),
		toe = Vector3.new(1.45, 0.03, -1.85),
	},
	Mid = {
		hip = Vector3.new(0.55, 0.8, 0.0),
		knee = Vector3.new(1.3, 1.05, 0.05),
		ankle = Vector3.new(1.75, 0.07, 0.25),
		toe = Vector3.new(1.9, 0.03, 0.45),
	},
	Back = {
		hip = Vector3.new(0.55, 0.8, 0.6),
		knee = Vector3.new(1.25, 1.05, 1.05),
		ankle = Vector3.new(1.7, 0.07, 1.85),
		toe = Vector3.new(1.8, 0.03, 2.1),
	},
}

local function shiny(part: BasePart, amount: number)
	part.Material = Enum.Material.SmoothPlastic
	part.Reflectance = amount
end

-- Cria o besouro com o chão em origin.Y e virado para a frente de "origin".
function Besouro.build(name: string, origin: CFrame): Model
	local b = Parts.newBuilder(name, origin)
	local model = b.model

	-- Pronoto (raiz): verde metálico.
	local thorax = ellipsoid(b, "Thorax", Vector3.new(0, 1.15, -0.85), Vector3.new(1.5, 0.85, 0.95), GREEN)
	shiny(thorax, 0.35)
	model.PrimaryPart = thorax

	-- Cabeça, olhos e antenas curtas com clava.
	local head = ellipsoid(b, "Head", Vector3.new(0, 1.0, -1.45), Vector3.new(0.85, 0.6, 0.6), GREEN)
	shiny(head, 0.35)
	joint(b, thorax, head, Vector3.new(0, 1.0, -1.25))
	for _, side in { -1, 1 } do
		local prefix = if side > 0 then "Right" else "Left"
		local eye = ellipsoid(
			b,
			`{prefix}Eye`,
			Vector3.new(0.33 * side, 1.03, -1.55),
			Vector3.new(0.18, 0.22, 0.2),
			EYE
		)
		eye.Reflectance = 0.3
		joint(b, head, eye, Vector3.new(0.33 * side, 1.03, -1.55))
		local base = Vector3.new(0.25 * side, 1.05, -1.7)
		local mid = Vector3.new(0.45 * side, 1.25, -2.0)
		local tip = Vector3.new(0.55 * side, 1.35, -2.25)
		local a1 = segment(b, `{prefix}Antennae1`, base, mid, 0.06, LEG)
		local a2 = segment(b, `{prefix}Antennae2`, mid, tip, 0.05, LEG)
		joint(b, head, a1, base)
		joint(b, a1, a2, mid)
		local club = ellipsoid(b, `{prefix}Clava`, tip, Vector3.new(0.22, 0.14, 0.32), LEG)
		joint(b, a2, club, tip)
	end

	-- Abdómen por baixo (escuro) e tufos brancos de pelos nos lados.
	local belly = ellipsoid(b, "Abdomen", Vector3.new(0, 0.85, 0.6), Vector3.new(1.75, 0.6, 2.6), UNDER)
	joint(b, thorax, belly, Vector3.new(0, 0.9, -0.4))
	for _, side in { -1, 1 } do
		for i = 1, 5 do
			local z = 0.35 + (i - 1) * 0.32
			local tuft = ellipsoid(
				b,
				`Tufo{side > 0 and "D" or "E"}{i}`,
				Vector3.new(1.0 * side, 0.8, z),
				Vector3.new(0.22, 0.2, 0.22),
				WHITE
			)
			joint(b, belly, tuft, Vector3.new(1.0 * side, 0.8, z))
		end
	end

	-- Élitros cor de cobre (duas metades), com estrias e a linha escura do meio.
	for _, side in { -1, 1 } do
		local prefix = if side > 0 then "Direito" else "Esquerdo"
		local a = Vector3.new(0.48 * side, 1.22, -0.5)
		local c = Vector3.new(0.48 * side, 1.02, 1.95)
		local elytron = longEllipsoid(b, `Elitro{prefix}`, a, c, 1.05, 1.0, COPPER)
		shiny(elytron, 0.32)
		joint(b, thorax, elytron, a)
		for k, dx in { 0.2, 0.5, 0.78 } do
			local ridge = segment(
				b,
				`Estria{prefix}{k}`,
				Vector3.new(dx * side, 1.7 - dx * 0.35, -0.25),
				Vector3.new(dx * side, 1.48 - dx * 0.35, 1.55),
				0.05,
				COPPER_DARK
			)
			joint(b, elytron, ridge, a)
		end
	end
	local seam =
		segment(b, "Sutura", Vector3.new(0, 1.73, -0.45), Vector3.new(0, 1.5, 1.85), 0.06, COPPER_DARK)
	joint(b, thorax, seam, Vector3.new(0, 1.73, -0.45))

	-- Seis patas: coxa (Leg1), tíbia com espinhos (Leg2) e tarso (Leg3).
	for _, side in { -1, 1 } do
		local prefix = if side > 0 then "Right" else "Left"
		for position, p in LEGS do
			local hip, knee = mirror(p.hip, side), mirror(p.knee, side)
			local ankle, toe = mirror(p.ankle, side), mirror(p.toe, side)
			local femur = segment(b, `{prefix}{position}Leg1`, hip, knee, 0.17, LEG)
			local tibia = segment(b, `{prefix}{position}Leg2`, knee, ankle, 0.12, LEG)
			local tarsus = segment(b, `{prefix}{position}Leg3`, ankle, toe, 0.08, GREEN_DARK)
			shiny(femur, 0.2)
			shiny(tibia, 0.2)
			joint(b, thorax, femur, hip)
			joint(b, femur, tibia, knee)
			joint(b, tibia, tarsus, ankle)
			for s = 1, 2 do
				local at = knee:Lerp(ankle, 0.35 + s * 0.2)
				local spine = segment(
					b,
					`{prefix}{position}Espinho{s}`,
					at,
					at + Vector3.new(0.12 * side, 0, 0.05),
					0.04,
					LEG
				)
				joint(b, tibia, spine, at)
			end
		end
	end

	Parts.setPivot(b, Vector3.new(0, 1.0, -0.2))
	return model
end

return Besouro
