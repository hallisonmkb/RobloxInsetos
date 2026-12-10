--!strict
-- Cliente: só mostra a interface e pede coisas ao servidor.
-- Interface provisória do jogo de exemplo; o UI Kit vem depois.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Config = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Config"))

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false

local coins = Instance.new("TextLabel")
-- Moedas no canto de baixo, à esquerda, com o símbolo de dinheiro.
coins.Size = UDim2.fromOffset(210, 46)
coins.Position = UDim2.new(0, 16, 1, -62)
coins.TextXAlignment = Enum.TextXAlignment.Right
coins.BackgroundTransparency = 0.3
coins.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
coins.TextColor3 = Color3.fromRGB(255, 220, 80)
coins.TextScaled = true
coins.Font = Enum.Font.GothamBold
coins.Parent = gui

local coinsCorner = Instance.new("UICorner")
coinsCorner.CornerRadius = UDim.new(0, 12)
coinsCorner.Parent = coins
local coinsPadding = Instance.new("UIPadding")
coinsPadding.PaddingRight = UDim.new(0, 14)
coinsPadding.PaddingLeft = UDim.new(0, 54)
coinsPadding.PaddingTop = UDim.new(0, 6)
coinsPadding.PaddingBottom = UDim.new(0, 6)
coinsPadding.Parent = coins
-- Moeda dourada com um cifrão.
local coinIcon = Instance.new("TextLabel")
coinIcon.Size = UDim2.fromOffset(36, 36)
coinIcon.Position = UDim2.new(0, -48, 0.5, -18)
coinIcon.BackgroundColor3 = Color3.fromRGB(240, 185, 40)
coinIcon.TextColor3 = Color3.fromRGB(110, 70, 0)
coinIcon.Text = "$"
coinIcon.TextScaled = true
coinIcon.Font = Enum.Font.GothamBlack
coinIcon.Parent = coins
local coinIconCorner = Instance.new("UICorner")
coinIconCorner.CornerRadius = UDim.new(1, 0)
coinIconCorner.Parent = coinIcon
local coinIconStroke = Instance.new("UIStroke")
coinIconStroke.Color = Color3.fromRGB(150, 100, 10)
coinIconStroke.Thickness = 2
coinIconStroke.Parent = coinIcon

-- Botão "Clique!" da mecânica de exemplo do kit: só aparece se o jogo tiver Config.Click.
if (Config :: any).Click then
	local clickRemote = Remotes.get("Click")
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(220, 90)
	button.Position = UDim2.new(0.5, -110, 1, -130)
	button.BackgroundColor3 = Color3.fromRGB(60, 170, 90)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextScaled = true
	button.Font = Enum.Font.GothamBold
	button.Text = "Clique!"
	button.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = button
	button.Activated:Connect(function()
		clickRemote:FireServer()
	end)
end

local function refresh()
	local value = player:GetAttribute("Coins")
	coins.Text = tostring(value or "...")
end

player:GetAttributeChangedSignal("Coins"):Connect(refresh)
refresh()

-- Nível e barra de XP (atributos "Level", "XP" e "XPNext" do ProgressionService).
local levelFrame = Instance.new("Frame")
-- Experiência em cima, ao centro.
levelFrame.Size = UDim2.fromOffset(320, 50)
levelFrame.Position = UDim2.new(0.5, -160, 0, 14)
levelFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
levelFrame.BackgroundTransparency = 0.3
levelFrame.Parent = gui
local levelCorner = Instance.new("UICorner")
levelCorner.CornerRadius = UDim.new(0, 10)
levelCorner.Parent = levelFrame

local levelLabel = Instance.new("TextLabel")
levelLabel.Size = UDim2.new(1, -16, 0, 24)
levelLabel.Position = UDim2.fromOffset(8, 3)
levelLabel.BackgroundTransparency = 1
levelLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
levelLabel.TextScaled = true
levelLabel.Font = Enum.Font.GothamBold
levelLabel.TextXAlignment = Enum.TextXAlignment.Left
levelLabel.Parent = levelFrame

local barBack = Instance.new("Frame")
barBack.Size = UDim2.new(1, -16, 0, 12)
barBack.Position = UDim2.fromOffset(8, 31)
barBack.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
barBack.Parent = levelFrame
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = Color3.fromRGB(110, 200, 90)
barFill.Parent = barBack
for _, bar in { barBack, barFill } do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = bar
end

local function refreshLevel()
	local level = player:GetAttribute("Level")
	local xp = player:GetAttribute("XP")
	local nextXP = player:GetAttribute("XPNext")
	levelFrame.Visible = type(level) == "number"
	if type(level) ~= "number" then
		return
	end
	if type(xp) == "number" and type(nextXP) == "number" and nextXP > 0 then
		levelLabel.Text = `Nível {level}   {xp}/{nextXP} XP`
		barFill.Size = UDim2.fromScale(math.clamp(xp / nextXP, 0, 1), 1)
	else
		levelLabel.Text = `Nível {level} (máximo)`
		barFill.Size = UDim2.fromScale(1, 1)
	end
end
for _, attribute in { "Level", "XP", "XPNext" } do
	player:GetAttributeChangedSignal(attribute):Connect(refreshLevel)
end
refreshLevel()

-- Ecrã pisca a vermelho sempre que o jogador perde vida (qualquer dano, mesmo pequeno).
local TweenService = game:GetService("TweenService")

local hurtGui = Instance.new("ScreenGui")
hurtGui.Name = "DamageFlash"
hurtGui.ResetOnSpawn = false
hurtGui.IgnoreGuiInset = true -- cobre o ecrã todo, incluindo a barra de cima
hurtGui.DisplayOrder = -1 -- fica por baixo do HUD

local hurt = Instance.new("Frame")
hurt.Size = UDim2.fromScale(1, 1)
hurt.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
hurt.BackgroundTransparency = 1
hurt.BorderSizePixel = 0
hurt.Active = false
hurt.Parent = hurtGui
hurtGui.Parent = player:WaitForChild("PlayerGui")

local fade = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	local last = humanoid.Health
	humanoid.HealthChanged:Connect(function(health)
		if health < last then
			hurt.BackgroundTransparency = 0.55
			TweenService:Create(hurt, fade, { BackgroundTransparency = 1 }):Play()
		end
		last = health
	end)
end

player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	task.spawn(watchCharacter, player.Character)
end

-- Mensagens do servidor (genérico do kit):
-- - atributo "Estado" no jogador: faixa fixa enquanto existir (ex.: "A levar um ovo...");
-- - atributos "Aviso" + "AvisoId": mensagem que aparece uns segundos e desaparece.
local function banner(y: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromOffset(520, 40)
	label.Position = UDim2.new(0.5, -260, 0, y)
	label.BackgroundColor3 = color
	label.BackgroundTransparency = 0.2
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Visible = false
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = label
	return label
end

local stateLabel = banner(80, Color3.fromRGB(150, 60, 20))
local noticeLabel = banner(128, Color3.fromRGB(30, 30, 45))

local function refreshState()
	local text = player:GetAttribute("Estado")
	stateLabel.Text = if type(text) == "string" then text else ""
	stateLabel.Visible = type(text) == "string" and text ~= ""
end
player:GetAttributeChangedSignal("Estado"):Connect(refreshState)
refreshState()

-- Botão de ação (genérico do kit): aparece enquanto o atributo "Acao" do jogador tiver um
-- texto (ex.: "Soltar ovos"). Clicar ou carregar em G envia o remote "Acao"; o servidor
-- decide o que fazer.
local UserInputService = game:GetService("UserInputService")
local ACTION_KEY = Enum.KeyCode.G

local actionButton = Instance.new("TextButton")
actionButton.Size = UDim2.fromOffset(220, 56)
actionButton.Position = UDim2.new(0.5, -110, 1, -200)
actionButton.BackgroundColor3 = Color3.fromRGB(200, 110, 40)
actionButton.TextColor3 = Color3.new(1, 1, 1)
actionButton.TextScaled = true
actionButton.Font = Enum.Font.GothamBold
actionButton.Visible = false
actionButton.Parent = gui
local actionCorner = Instance.new("UICorner")
actionCorner.CornerRadius = UDim.new(0, 12)
actionCorner.Parent = actionButton

local function fireAction()
	if not actionButton.Visible then
		return
	end
	task.spawn(function()
		Remotes.get("Acao"):FireServer()
	end)
end

local function refreshAction()
	local text = player:GetAttribute("Acao")
	actionButton.Visible = type(text) == "string" and text ~= ""
	actionButton.Text = if type(text) == "string" then `{text} (G)` else ""
end
player:GetAttributeChangedSignal("Acao"):Connect(refreshAction)
refreshAction()
actionButton.Activated:Connect(fireAction)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == ACTION_KEY then
		fireAction()
	end
end)

local noticeToken = 0
player:GetAttributeChangedSignal("AvisoId"):Connect(function()
	local text = player:GetAttribute("Aviso")
	if type(text) ~= "string" then
		return
	end
	noticeToken += 1
	local token = noticeToken
	noticeLabel.Text = text
	noticeLabel.Visible = true
	task.delay(4, function()
		if token == noticeToken then
			noticeLabel.Visible = false
		end
	end)
end)

-- Sons (genérico do kit). Os IDs estão em Config.Sons; nomes sem ID são ignorados.
-- - remote "Som" (AudioService.play no servidor): som só para este jogador;
-- - Config.Sons.Ambiente: som de fundo em repetição;
-- - Config.MusicaZonas = { { Prefixo = "ZonaDescanso", Som = "MusicaDescanso" } }: música que
--   entra suavemente enquanto o jogador está numa Part cujo nome começa pelo prefixo.
local SoundService = game:GetService("SoundService")
local soundsConfig: any = (Config :: any).Sons or {}

local function soundId(name: string): string?
	local value = soundsConfig[name]
	if type(value) ~= "string" or value == "" then
		return nil
	end
	if string.match(value, "^rbxasset://sounds/[%w_%.%-]+$") then
		return value -- som que vem com o próprio Roblox
	end
	local digits = string.match(value, "^rbxassetid://(%d+)$") or string.match(value, "^(%d+)$")
	return if digits then `rbxassetid://{digits}` else nil
end

local function makeSound(name: string, looped: boolean, volume: number): Sound?
	local id = soundId(name)
	if not id then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Looped = looped
	sound.Volume = volume
	sound.Parent = SoundService
	return sound
end

local oneShots: { [string]: Sound } = {}
task.spawn(function()
	Remotes.get("Som").OnClientEvent:Connect(function(name: string)
		if type(name) ~= "string" then
			return
		end
		local sound = oneShots[name] or makeSound(name, false, soundsConfig.Volume or 0.7)
		if sound then
			oneShots[name] = sound
			sound.TimePosition = 0
			sound:Play()
		end
	end)
end)

local ambient = makeSound("Ambiente", true, soundsConfig.VolumeAmbiente or 0.3)
if ambient then
	ambient:Play()
end

local zoneMusic: { { prefix: string, sound: Sound, volume: number, attribute: string? } } = {}
for _, entry in (Config :: any).MusicaZonas or {} do
	local volume = entry.Volume or 0.4
	local sound = makeSound(entry.Som, true, 0)
	if sound then
		sound:Play()
		table.insert(
			zoneMusic,
			{ prefix = entry.Prefixo, sound = sound, volume = volume, attribute = entry.Atributo }
		)
	end
end
if #zoneMusic > 0 then
	local TweenServiceMusic = game:GetService("TweenService")
	local fadeMusic = TweenInfo.new(1.5)
	local function insidePrefix(position: Vector3, prefix: string): boolean
		for _, item in workspace:GetDescendants() do
			if item:IsA("BasePart") and string.sub(item.Name, 1, #prefix) == prefix then
				local p = item.CFrame:PointToObjectSpace(position)
				local half = item.Size / 2
				if math.abs(p.X) <= half.X and math.abs(p.Z) <= half.Z and math.abs(p.Y) <= half.Y + 30 then
					return true
				end
			end
		end
		return false
	end
	task.spawn(function()
		local playing: { [Sound]: boolean } = {}
		while true do
			task.wait(0.5)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local anyOn = false
			for _, music in zoneMusic do
				local on = root ~= nil
					and (not music.attribute or workspace:GetAttribute(music.attribute) == true)
					and insidePrefix(root.Position, music.prefix)
				if on and not (playing[music.sound] == true) and music.attribute then
					music.sound.TimePosition = 0 -- música de combate: começa do início
				end
				anyOn = anyOn or on
				if on ~= (playing[music.sound] == true) then
					playing[music.sound] = on
					TweenServiceMusic
						:Create(music.sound, fadeMusic, { Volume = if on then music.volume else 0 })
						:Play()
				end
			end
			if ambient then
				-- Com música a tocar, o ambiente baixa um pouco.
				local target = (soundsConfig.VolumeAmbiente or 0.3) * (if anyOn then 0.4 else 1)
				TweenServiceMusic:Create(ambient, fadeMusic, { Volume = target }):Play()
			end
		end
	end)
end

-- Chuva (genérico do kit): enquanto o atributo "Chuva" do Workspace for verdadeiro (posto
-- pelo servidor), caem gotas à volta da câmara e toca Config.Sons.Chuva em repetição.
do
	local camera = workspace.CurrentCamera
	local rainPart = Instance.new("Part")
	rainPart.Name = "ChuvaLocal"
	rainPart.Anchored = true
	rainPart.CanCollide = false
	rainPart.CanQuery = false
	rainPart.CanTouch = false
	rainPart.Transparency = 1
	rainPart.Size = Vector3.new(140, 1, 140)
	local drops = Instance.new("ParticleEmitter")
	drops.Texture = "rbxasset://textures/particles/smoke_main.dds"
	drops.EmissionDirection = Enum.NormalId.Bottom
	drops.Orientation = Enum.ParticleOrientation.VelocityParallel
	drops.Speed = NumberRange.new(85, 105)
	drops.Lifetime = NumberRange.new(0.7, 0.9)
	drops.Size = NumberSequence.new(0.22)
	drops.Squash = NumberSequence.new(4) -- estica as partículas em riscos, como gotas a cair
	drops.Transparency = NumberSequence.new(0.45)
	drops.Color = ColorSequence.new(Color3.fromRGB(190, 205, 225))
	drops.LightInfluence = 0.6
	drops.SpreadAngle = Vector2.new(4, 4)
	drops.Rate = 0
	drops.Parent = rainPart
	rainPart.Parent = workspace

	local rainSound = makeSound("Chuva", true, 0)
	if rainSound then
		rainSound:Play()
	end
	local TweenServiceRain = game:GetService("TweenService")
	local function refreshRain()
		local raining = workspace:GetAttribute("Chuva") == true
		drops.Rate = if raining then 1400 else 0
		if rainSound then
			local volume = if raining then (soundsConfig.VolumeChuva or 0.5) else 0
			TweenServiceRain:Create(rainSound, TweenInfo.new(4), { Volume = volume }):Play()
		end
	end
	workspace:GetAttributeChangedSignal("Chuva"):Connect(refreshRain)
	refreshRain()
	game:GetService("RunService").RenderStepped:Connect(function()
		if drops.Rate > 0 and camera then
			rainPart.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 55, 0))
		end
	end)
end

-- Segurar com as duas mãos (genérico do kit): enquanto o atributo "Segurando" do jogador
-- for verdadeiro, os braços ficam esticados para a frente, por cima da animação normal.
-- Funciona com personagens R15 (RightShoulder/LeftShoulder) e R6 ("Right/Left Shoulder").
-- Atenção: os avatares R15 novos (Avatar Joint Upgrade) ligam os braços com
-- AnimationConstraint em vez de Motor6D; os dois têm a propriedade Transform, por isso as
-- juntas são procuradas pelo nome e aceitam-se as duas classes. Segundo o Roblox, a pose
-- escreve-se no PreSimulation do cliente. 60 graus foi medido no Studio: a mão fica à
-- frente do peito (0,04 de altura e 1,6 studs à frente do centro do personagem).
local RunServiceHold = game:GetService("RunService")
local HOLD_R15 = CFrame.Angles(math.rad(60), 0, 0)
local HOLD_ELBOW = CFrame.identity -- cotovelo esticado

local function isJoint(instance: Instance?): boolean
	return instance ~= nil and (instance:IsA("AnimationConstraint") or instance:IsA("Motor6D"))
end

RunServiceHold.PreSimulation:Connect(function()
	if player:GetAttribute("Segurando") ~= true then
		return
	end
	local character = player.Character
	if not character then
		return
	end
	for _, side in { "Right", "Left" } do
		local upper = character:FindFirstChild(`{side}UpperArm`)
		local shoulder = upper and upper:FindFirstChild(`{side}Shoulder`)
		if isJoint(shoulder) then
			(shoulder :: any).Transform = HOLD_R15
			local lower = character:FindFirstChild(`{side}LowerArm`)
			local elbow = lower and lower:FindFirstChild(`{side}Elbow`)
			if isJoint(elbow) then
				(elbow :: any).Transform = HOLD_ELBOW
			end
		else
			local torso = character:FindFirstChild("Torso")
			local r6 = torso and torso:FindFirstChild(`{side} Shoulder`)
			if r6 and r6:IsA("Motor6D") then
				r6.Transform = CFrame.Angles(0, 0, math.rad(if side == "Right" then 90 else -90))
			end
		end
	end
end)

-- Atacar (genérico do kit; só existe se o jogo tiver Config.Combate): clique do rato, tecla
-- F, gatilho direito do comando ou o botão no ecrã. O servidor decide se acertou; aqui só
-- se pede o ataque e se mostra o balanço do braço direito.
if (Config :: any).Combate then
	local combatConfig: any = (Config :: any).Combate
	local strongConfig: any = combatConfig.Forte
	local UIS = game:GetService("UserInputService")
	local nextAttack = 0 -- instante a partir do qual se pode atacar outra vez
	local strongReady = 0 -- instante em que o ataque forte fica recarregado
	local rightDownAt = 0 -- botão direito do rato: instante em que foi premido (0 = solto)
	local rightMoved = 0 -- quanto o rato andou com o botão direito premido

	local function makeButton(text: string, y: number, color: Color3): TextButton
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(170, 56)
		button.Position = UDim2.new(1, -190, 1, y)
		button.BackgroundColor3 = color
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextScaled = true
		button.Font = Enum.Font.GothamBold
		button.Text = text
		button.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = button
		return button
	end
	local FAST_COLOR = Color3.fromRGB(190, 50, 50)
	local STRONG_COLOR = Color3.fromRGB(150, 40, 170)
	local fastButton = makeButton("Ataque rápido (F / clique)", -140, FAST_COLOR)
	local STRONG_TEXT = "Ataque forte (R / clique dir.)"
	local strongButton = if strongConfig then makeButton(STRONG_TEXT, -204, STRONG_COLOR) else nil

	-- Movimentos de combate do personagem, feitos em código (sem animações enviadas para o
	-- Roblox): cada movimento é uma lista de poses-chave {fração do tempo, ângulos em graus
	-- por junta}. Juntas: RS/LS = ombros, RE/LE = cotovelos, W = cintura, R = raiz (corpo todo).
	-- Sinais: X positivo leva o braço para a frente e inclina o tronco para trás; Y positivo
	-- roda o tronco para a esquerda; Z positivo inclina para a esquerda.
	type Pose = { [string]: { number } }
	type Move = { { any } }
	local GUARD: Pose = { RS = { 45, 0, 0 }, RE = { 85, 0, 0 }, LS = { 50, 0, 0 }, LE = { 90, 0, 0 } }
	local MOVES: { [string]: Move } = {
		-- Soco direto: recolhe o braço e roda o tronco para trás, depois estica e roda para a frente.
		direto = {
			{ 0, GUARD },
			{
				0.28,
				{
					RS = { -30, 0, 0 },
					RE = { 110, 0, 0 },
					LS = { 60, 0, 0 },
					LE = { 95, 0, 0 },
					W = { 4, -28, 0 },
				},
			},
			{
				0.55,
				{
					RS = { 92, 0, 0 },
					RE = { 4, 0, 0 },
					LS = { 20, 0, 0 },
					LE = { 110, 0, 0 },
					W = { -10, 32, 0 },
					R = { -6, 8, 0 },
				},
			},
			{
				0.72,
				{
					RS = { 85, 0, 0 },
					RE = { 15, 0, 0 },
					LS = { 25, 0, 0 },
					LE = { 105, 0, 0 },
					W = { -8, 24, 0 },
					R = { -4, 5, 0 },
				},
			},
			{ 1, GUARD },
		},
		-- Gancho de baixo para cima (3.º golpe da sequência).
		gancho = {
			{ 0, GUARD },
			{
				0.3,
				{
					RS = { -15, 0, 0 },
					RE = { 60, 0, 0 },
					LS = { 55, 0, 0 },
					LE = { 100, 0, 0 },
					W = { -14, -22, 0 },
					R = { -8, 0, 0 },
				},
			},
			{
				0.58,
				{
					RS = { 135, 0, 0 },
					RE = { 75, 0, 0 },
					LS = { 15, 0, 0 },
					LE = { 100, 0, 0 },
					W = { 10, 30, 0 },
					R = { 4, 8, 0 },
				},
			},
			{
				0.75,
				{
					RS = { 120, 0, 0 },
					RE = { 70, 0, 0 },
					LS = { 20, 0, 0 },
					LE = { 100, 0, 0 },
					W = { 6, 20, 0 },
				},
			},
			{ 1, GUARD },
		},
		-- Ataque forte: as duas mãos por cima da cabeça, corpo para trás, e desce com tudo.
		forte = {
			{ 0, GUARD },
			{
				0.42,
				{
					RS = { 150, 0, 0 },
					RE = { 35, 0, 0 },
					LS = { 150, 0, 0 },
					LE = { 35, 0, 0 },
					W = { 10, 0, 0 },
					R = { 4, 0, 0 },
				},
			},
			{
				0.6,
				{
					RS = { 40, 0, 0 },
					RE = { 8, 0, 0 },
					LS = { 40, 0, 0 },
					LE = { 8, 0, 0 },
					W = { -22, 0, 0 },
					R = { -8, 0, 0 },
				},
			},
			{
				0.82,
				{
					RS = { 32, 0, 0 },
					RE = { 12, 0, 0 },
					LS = { 32, 0, 0 },
					LE = { 12, 0, 0 },
					W = { -18, 0, 0 },
					R = { -6, 0, 0 },
				},
			},
			{ 1, {} },
		},
		-- Esquiva: encolhe-se e inclina o corpo (a inclinação para o lado é somada à parte).
		esquiva = {
			{ 0, {} },
			{
				0.25,
				{
					RS = { 35, 0, 0 },
					RE = { 95, 0, 0 },
					LS = { 35, 0, 0 },
					LE = { 95, 0, 0 },
					W = { -18, 0, 0 },
				},
			},
			{
				0.7,
				{
					RS = { 35, 0, 0 },
					RE = { 95, 0, 0 },
					LS = { 35, 0, 0 },
					LE = { 95, 0, 0 },
					W = { -18, 0, 0 },
				},
			},
			{ 1, {} },
		},
		-- Defesa: os dois antebraços levantados à frente da cara, corpo um pouco encolhido.
		defesa = {
			{
				0,
				{
					RS = { 80, 28, 0 },
					RE = { 115, 0, 0 },
					LS = { 80, -28, 0 },
					LE = { 115, 0, 0 },
					W = { -8, 0, 0 },
				},
			},
			{
				1,
				{
					RS = { 80, 28, 0 },
					RE = { 115, 0, 0 },
					LS = { 80, -28, 0 },
					LE = { 115, 0, 0 },
					W = { -8, 0, 0 },
				},
			},
		},
		-- Levar pancada: o tronco vai para trás e os braços abrem um pouco.
		dano = {
			{ 0, {} },
			{ 0.3, { RS = { -20, 0, 0 }, LS = { -20, 0, 0 }, W = { 16, 0, 0 }, R = { 7, 0, 0 } } },
			{ 1, {} },
		},
	}
	local JOINTS: { [string]: { string } } = {
		RS = { "RightUpperArm", "RightShoulder" },
		RE = { "RightLowerArm", "RightElbow" },
		LS = { "LeftUpperArm", "LeftShoulder" },
		LE = { "LeftLowerArm", "LeftElbow" },
		W = { "UpperTorso", "Waist" },
		R = { "LowerTorso", "Root" },
	}
	local MIRROR: { [string]: string } = { RS = "LS", LS = "RS", RE = "LE", LE = "RE", W = "W", R = "R" }
	local ZERO = { 0, 0, 0 }
	local defending = false -- guarda levantada (C, botão ou L1)
	local moveName: string? = nil
	local moveStart = 0
	local moveTime = 0.3
	local moveMirror = false -- golpe com a mão esquerda
	local moveLeanX, moveLeanZ = 0, 0 -- inclinação extra do corpo (esquiva)
	local combo = 0
	local lastComboAt = 0
	local function playMove(name: string, duration: number, mirror: boolean?)
		moveName, moveStart, moveTime = name, os.clock(), duration
		moveMirror = mirror == true
		moveLeanX, moveLeanZ = 0, 0
	end
	-- Passo em frente no momento do golpe (dá peso ao movimento).
	local function stepForward(speed: number, duration: number)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not (root and root:IsA("BasePart")) then
			return
		end
		local look = root.CFrame.LookVector
		local attachment = Instance.new("Attachment")
		attachment.Parent = root
		local push = Instance.new("LinearVelocity")
		push.Attachment0 = attachment
		push.RelativeTo = Enum.ActuatorRelativeTo.World
		push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		push.PrimaryTangentAxis = Vector3.xAxis
		push.SecondaryTangentAxis = Vector3.zAxis
		push.PlaneVelocity = Vector2.new(look.X, look.Z) * speed
		push.MaxForce = 1e6
		push.Parent = root
		task.delay(duration, function()
			push:Destroy()
			attachment:Destroy()
		end)
	end

	local function attack(strong: boolean)
		local now = os.clock()
		if now < nextAttack or (strong and (not strongConfig or now < strongReady)) then
			return
		end
		if player:GetAttribute("Segurando") or defending then
			return -- com ovos nas mãos ou a defender não se ataca
		end
		if strong then
			playMove("forte", 0.62)
			combo = 0
			nextAttack = now + strongConfig.Pausa
			strongReady = now + strongConfig.Recarga
			task.delay(0.26, function()
				stepForward(22, 0.12)
			end)
		else
			-- Sequência: direita, esquerda, gancho. Recomeça se parar de atacar.
			if now - lastComboAt > 1.1 then
				combo = 0
			end
			combo = combo % 3 + 1
			lastComboAt = now
			if combo == 3 then
				playMove("gancho", 0.38)
			else
				playMove("direto", 0.34, combo == 2)
			end
			stepForward(9, 0.08)
			nextAttack = now + combatConfig.Intervalo
		end
		task.spawn(function()
			Remotes.get("Atacar"):FireServer(if strong then "forte" else "rapido")
		end)
	end
	fastButton.Activated:Connect(function()
		attack(false)
	end)
	if strongButton then
		strongButton.Activated:Connect(function()
			attack(true)
		end)
	end
	UIS.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.F
			or input.KeyCode == Enum.KeyCode.ButtonR2
		then
			attack(false)
		elseif input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonL2 then
			attack(true)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			-- O botão direito também roda a câmara (arrastando): só conta como ataque forte
			-- se for um clique curto, sem arrastar.
			rightDownAt = os.clock()
			rightMoved = 0
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement and rightDownAt > 0 then
			rightMoved += math.abs(input.Delta.X) + math.abs(input.Delta.Y)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 and rightDownAt > 0 then
			local quick = os.clock() - rightDownAt < 0.3 and rightMoved < 12
			rightDownAt = 0
			if quick then
				attack(true)
			end
		end
	end)

	-- Defender (só existe se o jogo tiver Config.Defesa): manter C, o botão ou L1. O servidor
	-- decide o dano; levantar a guarda mesmo antes do golpe é defesa perfeita.
	if (Config :: any).Defesa then
		local GUARD_COLOR = Color3.fromRGB(200, 150, 40)
		local guardButton = makeButton("Defender (C)", -396, GUARD_COLOR)
		local function setGuard(on: boolean)
			if on and player:GetAttribute("Segurando") then
				return
			end
			if on == defending then
				return
			end
			defending = on
			guardButton.BackgroundColor3 = if on then Color3.fromRGB(255, 215, 90) else GUARD_COLOR
			task.spawn(function()
				Remotes.get("Defender"):FireServer(on)
			end)
		end
		guardButton.MouseButton1Down:Connect(function()
			setGuard(true)
		end)
		guardButton.MouseButton1Up:Connect(function()
			setGuard(false)
		end)
		guardButton.MouseLeave:Connect(function()
			setGuard(false)
		end)
		UIS.InputBegan:Connect(function(input, processed)
			if
				not processed and (input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.ButtonL1)
			then
				setGuard(true)
			end
		end)
		UIS.InputEnded:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.ButtonL1 then
				setGuard(false)
			end
		end)
		player.CharacterAdded:Connect(function()
			setGuard(false)
		end)
	end

	-- Esquivar (só existe se o jogo tiver Config.Esquiva): Q, botão do ecrã ou B no comando.
	-- O impulso é dado aqui (o cliente é quem move o personagem); o servidor confere a
	-- recarga e a energia e dá o instante de invulnerabilidade.
	local dodgeConfig: any = (Config :: any).Esquiva
	if dodgeConfig then
		local DODGE_COLOR = Color3.fromRGB(40, 150, 130)
		local dodgeButton = makeButton("Esquivar (Q)", -332, DODGE_COLOR)
		local dodgeReady = 0
		local function dodge()
			local now = os.clock()
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				now < dodgeReady
				or not humanoid
				or humanoid.Health <= 0
				or not (root and root:IsA("BasePart"))
			then
				return
			end
			local energyNow = player:GetAttribute("Energia")
			if type(energyNow) == "number" and energyNow < dodgeConfig.Custo then
				return
			end
			dodgeReady = now + dodgeConfig.Recarga
			-- Para onde se está a andar; parado, salta para trás.
			local direction = humanoid.MoveDirection
			if direction.Magnitude < 0.1 then
				direction = -root.CFrame.LookVector
			end
			direction = Vector3.new(direction.X, 0, direction.Z).Unit
			-- O corpo inclina-se para o lado da esquiva.
			local localDir = root.CFrame:VectorToObjectSpace(direction)
			playMove("esquiva", dodgeConfig.Duracao + 0.2)
			moveLeanX, moveLeanZ = localDir.Z * 26, -localDir.X * 26
			local attachment = Instance.new("Attachment")
			attachment.Parent = root
			local push = Instance.new("LinearVelocity")
			push.Attachment0 = attachment
			push.RelativeTo = Enum.ActuatorRelativeTo.World
			push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
			push.PrimaryTangentAxis = Vector3.xAxis
			push.SecondaryTangentAxis = Vector3.zAxis
			push.PlaneVelocity = Vector2.new(direction.X, direction.Z) * dodgeConfig.Velocidade
			push.MaxForce = 1e6
			push.Parent = root
			task.delay(dodgeConfig.Duracao, function()
				push:Destroy()
				attachment:Destroy()
			end)
			task.spawn(function()
				Remotes.get("Esquivar"):FireServer()
			end)
			task.spawn(function()
				while os.clock() < dodgeReady do
					dodgeButton.Text = string.format("Esquivar (%.1f s)", dodgeReady - os.clock())
					dodgeButton.BackgroundColor3 = Color3.fromRGB(50, 80, 75)
					task.wait(0.1)
				end
				dodgeButton.Text = "Esquivar (Q)"
				dodgeButton.BackgroundColor3 = DODGE_COLOR
			end)
		end
		dodgeButton.Activated:Connect(dodge)
		UIS.InputBegan:Connect(function(input, processed)
			if
				not processed and (input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonB)
			then
				dodge()
			end
		end)
	end

	-- Levar pancada: o corpo reage e o ecrã pisca a vermelho.
	local hurtFlash = Instance.new("Frame")
	hurtFlash.Size = UDim2.fromScale(1, 1)
	hurtFlash.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
	hurtFlash.BackgroundTransparency = 1
	hurtFlash.BorderSizePixel = 0
	hurtFlash.Active = false
	hurtFlash.ZIndex = 0
	hurtFlash.Parent = gui
	local function watchHealth(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not (humanoid and humanoid:IsA("Humanoid")) then
			return
		end
		local last = humanoid.Health
		humanoid.HealthChanged:Connect(function(health)
			if health < last - 0.5 then
				if not moveName then
					playMove("dano", 0.32)
				end
				hurtFlash.BackgroundTransparency = 0.72
				game:GetService("TweenService")
					:Create(hurtFlash, TweenInfo.new(0.35), { BackgroundTransparency = 1 })
					:Play()
			end
			last = health
		end)
	end
	player.CharacterAdded:Connect(watchHealth)
	if player.Character then
		task.spawn(watchHealth, player.Character)
	end

	-- Aplica o movimento em curso às juntas (por cima da animação normal) e mostra a
	-- contagem da recarga no botão do ataque forte.
	local function sample(move: Move, t: number, key: string): { number }
		for i = 1, #move - 1 do
			local a, b = move[i], move[i + 1]
			if t <= b[1] then
				local span = b[1] - a[1]
				local u = if span > 0 then (t - a[1]) / span else 1
				u = u * u * (3 - 2 * u) -- suaviza o arranque e a chegada
				local from = (a[2] :: Pose)[key] or ZERO
				local to = (b[2] :: Pose)[key] or ZERO
				return {
					from[1] + (to[1] - from[1]) * u,
					from[2] + (to[2] - from[2]) * u,
					from[3] + (to[3] - from[3]) * u,
				}
			end
		end
		return ZERO
	end
	game:GetService("RunService").PreSimulation:Connect(function()
		local now = os.clock()
		if strongButton then
			local left = strongReady - now
			if left > 0 then
				strongButton.Text = string.format("Ataque forte (%.1f s)", left)
				strongButton.BackgroundColor3 = Color3.fromRGB(80, 60, 90)
			elseif strongButton.Text ~= STRONG_TEXT then
				strongButton.Text = STRONG_TEXT
				strongButton.BackgroundColor3 = STRONG_COLOR
			end
		end
		local move = moveName and MOVES[moveName]
		local t = 0.5
		if move then
			t = (now - moveStart) / moveTime
			if t >= 1 then
				moveName = nil
				move = nil
			end
		end
		if not move and defending then
			move, t = MOVES.defesa, 0.5 -- guarda levantada: pose fixa
		end
		if not move then
			return
		end
		local character = player.Character
		if not character then
			return
		end
		local lean = math.sin(math.clamp(t, 0, 1) * math.pi) -- inclinação da esquiva: entra e sai
		local sign = if moveMirror then -1 else 1
		for key, path in JOINTS do
			local part = character:FindFirstChild(path[1])
			local joint = part and part:FindFirstChild(path[2])
			if joint and (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) then
				local angles = sample(move, t, if moveMirror then MIRROR[key] else key)
				local x, y, z = angles[1], angles[2] * sign, angles[3] * sign
				if key == "R" then
					x += moveLeanX * lean
					z += moveLeanZ * lean
				end
				(joint :: any).Transform = CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
			end
		end
		-- Avatares R6: só o braço direito.
		local torso = character:FindFirstChild("Torso")
		local r6 = torso and torso:FindFirstChild("Right Shoulder")
		if r6 and r6:IsA("Motor6D") then
			r6.Transform = CFrame.Angles(0, 0, math.rad(sample(move, t, "RS")[1]))
		end
	end)
end
-- Correr (genérico do kit; só existe se o jogo tiver Config.Corrida): manter Shift (ou o
-- botão no ecrã, ou L3 no comando, que ligam/desligam). O servidor controla a velocidade
-- e a energia; aqui mostra-se a barra (atributo "Energia", 0 a 100).
if (Config :: any).Corrida then
	local UIS = game:GetService("UserInputService")
	local toggled = false

	local runFrame = Instance.new("Frame")
	-- Por baixo da barra de vida (em baixo, ao centro).
	runFrame.Size = UDim2.fromOffset(320, 20)
	runFrame.Position = UDim2.new(0.5, -160, 1, -42)
	runFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	runFrame.BackgroundTransparency = 0.3
	runFrame.Parent = gui
	local runFill = Instance.new("Frame")
	runFill.Size = UDim2.fromScale(1, 1)
	runFill.BackgroundColor3 = Color3.fromRGB(90, 170, 255)
	runFill.Parent = runFrame
	local runLabel = Instance.new("TextLabel")
	runLabel.Size = UDim2.fromScale(1, 1)
	runLabel.BackgroundTransparency = 1
	runLabel.TextColor3 = Color3.new(1, 1, 1)
	runLabel.TextScaled = true
	runLabel.Font = Enum.Font.GothamBold
	runLabel.Text = "Energia"
	runLabel.ZIndex = 2
	runLabel.Parent = runFrame
	for _, item in { runFrame, runFill } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = item
	end

	local runButton = Instance.new("TextButton")
	runButton.Size = UDim2.fromOffset(170, 56)
	runButton.Position = UDim2.new(1, -190, 1, -268)
	runButton.BackgroundColor3 = Color3.fromRGB(50, 110, 200)
	runButton.TextColor3 = Color3.new(1, 1, 1)
	runButton.TextScaled = true
	runButton.Font = Enum.Font.GothamBold
	runButton.Text = "Correr (Shift)"
	runButton.Parent = gui
	local runCorner = Instance.new("UICorner")
	runCorner.CornerRadius = UDim.new(0, 12)
	runCorner.Parent = runButton

	local function send(on: boolean)
		task.spawn(function()
			Remotes.get("Correr"):FireServer(on)
		end)
	end
	local function toggle()
		toggled = not toggled
		send(toggled)
	end
	runButton.Activated:Connect(toggle)
	UIS.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift then
			send(true)
		elseif input.KeyCode == Enum.KeyCode.ButtonL3 then
			toggle()
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift then
			toggled = false
			send(false)
		end
	end)

	local function refreshEnergy()
		local value = player:GetAttribute("Energia")
		local ratio = if type(value) == "number" then math.clamp(value / 100, 0, 1) else 1
		runFill.Size = UDim2.fromScale(ratio, 1)
		local isRunning = player:GetAttribute("Correndo") == true
		runFill.BackgroundColor3 = if isRunning
			then Color3.fromRGB(255, 190, 70)
			else Color3.fromRGB(90, 170, 255)
		runButton.BackgroundColor3 = if isRunning
			then Color3.fromRGB(220, 150, 40)
			else Color3.fromRGB(50, 110, 200)
	end
	player:GetAttributeChangedSignal("Energia"):Connect(refreshEnergy)
	player:GetAttributeChangedSignal("Correndo"):Connect(refreshEnergy)
	refreshEnergy()
end

-- Vida do jogador sempre à vista (genérico do kit): barra por cima da energia.
do
	-- Em baixo, ao centro. A barra de vida do próprio Roblox (em cima, à direita) é escondida
	-- para não haver duas.
	task.spawn(function()
		for _ = 1, 10 do
			local ok = pcall(function()
				game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			end)
			if ok then
				break
			end
			task.wait(0.5) -- o CoreGui pode ainda não estar pronto quando o script arranca
		end
	end)
	local healthFrame = Instance.new("Frame")
	healthFrame.Size = UDim2.fromOffset(320, 28)
	healthFrame.Position = UDim2.new(0.5, -160, 1, -74)
	healthFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	healthFrame.BackgroundTransparency = 0.3
	healthFrame.Parent = gui
	local healthFill = Instance.new("Frame")
	healthFill.Size = UDim2.fromScale(1, 1)
	healthFill.BackgroundColor3 = Color3.fromRGB(90, 200, 90)
	healthFill.Parent = healthFrame
	local healthLabel = Instance.new("TextLabel")
	healthLabel.Size = UDim2.fromScale(1, 1)
	healthLabel.BackgroundTransparency = 1
	healthLabel.TextColor3 = Color3.new(1, 1, 1)
	healthLabel.TextScaled = true
	healthLabel.Font = Enum.Font.GothamBold
	healthLabel.ZIndex = 2
	healthLabel.Parent = healthFrame
	for _, item in { healthFrame, healthFill } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = item
	end

	local function showHealth(humanoid: Humanoid)
		local ratio = if humanoid.MaxHealth > 0
			then math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
			else 0
		healthFill.Size = UDim2.fromScale(ratio, 1)
		-- Verde com a vida cheia, amarelo a meio e vermelho quando está quase a morrer.
		healthFill.BackgroundColor3 = if ratio > 0.5
			then Color3.fromRGB(90, 200, 90)
			elseif ratio > 0.25 then Color3.fromRGB(235, 190, 60)
			else Color3.fromRGB(220, 60, 60)
		healthLabel.Text = `Vida {math.ceil(humanoid.Health)}/{math.floor(humanoid.MaxHealth)}`
	end
	local function watchHealth(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			showHealth(humanoid)
			humanoid.HealthChanged:Connect(function()
				showHealth(humanoid)
			end)
		end
	end
	player.CharacterAdded:Connect(watchHealth)
	if player.Character then
		task.spawn(watchHealth, player.Character)
	end
end

gui.Parent = player:WaitForChild("PlayerGui")
