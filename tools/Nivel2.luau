--!strict
-- Cria (ou recria) o NÍVEL 2: um lugar IGUAL ao nível 1 (as mesmas zonas, com o mesmo
-- tamanho, cor e material, e as áreas de descanso entre elas), mas noutro sítio do mapa e
-- com outros insetos (bloco "NÍVEL 2" no fim de Config.Enemies).
-- Chega-se lá pelo portal vermelho da ZonaPrincipal (módulo Portais.luau), depois de
-- derrotar a formiga-rainha.
-- NÃO é sincronizado pelo Rojo: copiar tudo, colar na Command Bar do Studio (em modo de
-- edição, sem Play) e carregar em Enter. Depois: File -> Save to Roblox. Ctrl+Z desfaz.
-- Correr DEPOIS do tools/Mapa.luau (copia as zonas que existirem em Workspace.Zonas).
-- Não mexe no nível 1: só apaga e recria a pasta Workspace.ZonasNivel2.

local DISTANCIA = 2600 -- studs para o lado (eixo Z) a partir do nível 1
local MARGEM = 120 -- relva à volta das zonas
-- Zonas do nível 1 que não se copiam (a fazenda é só uma). A ZonaRainha copia-se: é a arena da vespa-rainha.
local SALTAR = { ZonaFazenda = true }

local CHS = game:GetService("ChangeHistoryService")
local source = workspace:FindFirstChild("Zonas")
if not source then
	error("[Nivel2] não encontrei Workspace.Zonas: corra primeiro o tools/Mapa.luau")
end

local okRec, rec = pcall(function()
	return CHS:TryBeginRecording("Nivel 2")
end)

local old = workspace:FindFirstChild("ZonasNivel2")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "ZonasNivel2"

-- Quantas áreas de descanso já existem no nível 1 (as do nível 2 continuam a numeração).
local restCount = 0
for _, item in source:GetChildren() do
	local n = tonumber(string.match(item.Name, "^ZonaDescanso(%d+)$"))
	if n then
		restCount = math.max(restCount, n)
	end
end

local offset = Vector3.new(0, 0, DISTANCIA)
local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
local topY = 0
local count = 0
for _, item in source:GetChildren() do
	if item:IsA("BasePart") and not item:IsA("SpawnLocation") and not SALTAR[item.Name] then
		local copy = item:Clone()
		copy:ClearAllChildren()
		local rest = tonumber(string.match(item.Name, "^ZonaDescanso(%d+)$"))
		copy.Name = if rest then `ZonaDescanso{rest + restCount}` else item.Name .. "N2"
		copy.CFrame = item.CFrame + offset
		copy.Parent = folder
		count += 1
		local p, s = copy.Position, copy.Size
		minX, maxX = math.min(minX, p.X - s.X / 2), math.max(maxX, p.X + s.X / 2)
		minZ, maxZ = math.min(minZ, p.Z - s.Z / 2), math.max(maxZ, p.Z + s.Z / 2)
		topY = p.Y + s.Y / 2
	end
end

-- Chão de relva por baixo (como a Baseplate do nível 1) e paredes invisíveis à volta.
local sizeX, sizeZ = maxX - minX + MARGEM * 2, maxZ - minZ + MARGEM * 2
local centerX, centerZ = (minX + maxX) / 2, (minZ + maxZ) / 2
local ground = Instance.new("Part")
ground.Name = "ChaoN2"
ground.Anchored = true
ground.Size = Vector3.new(sizeX, 16, sizeZ)
ground.CFrame = CFrame.new(centerX, topY - 1 - 8, centerZ)
ground.Material = Enum.Material.Grass
ground.Color = Color3.fromRGB(95, 150, 70)
ground.TopSurface = Enum.SurfaceType.Smooth
ground.Parent = folder
for _, wall in
	{
		{ Vector3.new(sizeX, 80, 2), Vector3.new(centerX, topY + 39, centerZ - sizeZ / 2) },
		{ Vector3.new(sizeX, 80, 2), Vector3.new(centerX, topY + 39, centerZ + sizeZ / 2) },
		{ Vector3.new(2, 80, sizeZ), Vector3.new(centerX - sizeX / 2, topY + 39, centerZ) },
		{ Vector3.new(2, 80, sizeZ), Vector3.new(centerX + sizeX / 2, topY + 39, centerZ) },
	}
do
	local part = Instance.new("Part")
	part.Name = "ParedeN2"
	part.Anchored = true
	part.Transparency = 1
	part.CanQuery = false
	part.Size = wall[1]
	part.CFrame = CFrame.new(wall[2])
	part.Parent = folder
end

folder.Parent = workspace
if okRec and rec then
	CHS:FinishRecording(rec, Enum.FinishRecordingOperation.Commit)
end
print(
	`[Nivel2] pronto: {count} zonas copiadas do nível 1 para {DISTANCIA} studs ao lado. Guarde com File -> Save to Roblox.`
)
