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
coins.Size = UDim2.fromOffset(260, 50)
coins.Position = UDim2.new(0.5, -130, 0, 20)
coins.BackgroundTransparency = 0.3
coins.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
coins.TextColor3 = Color3.fromRGB(255, 220, 80)
coins.TextScaled = true
coins.Font = Enum.Font.GothamBold
coins.Parent = gui

local coinsCorner = Instance.new("UICorner")
coinsCorner.CornerRadius = UDim.new(0, 12)
coinsCorner.Parent = coins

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
	coins.Text = `{Config.Currency.Name}: {value or "..."}`
end

player:GetAttributeChangedSignal("Coins"):Connect(refresh)
refresh()

-- Nível e barra de XP (atributos "Level", "XP" e "XPNext" do ProgressionService).
local levelFrame = Instance.new("Frame")
levelFrame.Size = UDim2.fromOffset(200, 50)
levelFrame.Position = UDim2.new(0, 16, 1, -70)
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

local zoneMusic: { { prefix: string, sound: Sound, volume: number } } = {}
for _, entry in (Config :: any).MusicaZonas or {} do
	local volume = entry.Volume or 0.4
	local sound = makeSound(entry.Som, true, 0)
	if sound then
		sound:Play()
		table.insert(zoneMusic, { prefix = entry.Prefixo, sound = sound, volume = volume })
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
			task.wait(1)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local anyOn = false
			for _, music in zoneMusic do
				local on = root ~= nil and insidePrefix(root.Position, music.prefix)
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

-- Segurar com as duas mãos (genérico do kit): enquanto o atributo "Segurando" do jogador
-- for verdadeiro, os braços ficam esticados para a frente, por cima da animação normal.
-- Funciona com personagens R15 (RightShoulder/LeftShoulder) e R6 ("Right/Left Shoulder").
local RunServiceHold = game:GetService("RunService")
local HOLD_R15 = CFrame.Angles(math.rad(80), 0, 0)
local HOLD_ELBOW = CFrame.Angles(math.rad(15), 0, 0)
RunServiceHold.Stepped:Connect(function()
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
		if shoulder and shoulder:IsA("Motor6D") then
			shoulder.Transform = HOLD_R15
			local lower = character:FindFirstChild(`{side}LowerArm`)
			local elbow = lower and lower:FindFirstChild(`{side}Elbow`)
			if elbow and elbow:IsA("Motor6D") then
				elbow.Transform = HOLD_ELBOW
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

gui.Parent = player:WaitForChild("PlayerGui")
