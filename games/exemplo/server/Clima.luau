--!strict
-- Clima: ciclo de dia e noite, luzes que se acendem ao anoitecer e chuva de vez em quando.
-- - Dia/noite: avança Lighting.ClockTime (um dia inteiro dura Config.Clima.DuracaoDia s).
-- - Luzes: tudo o que tiver a etiqueta "LuzNoturna" (CollectionService) acende de noite.
--   Numa Light liga/desliga Enabled; numa peça (a lâmpada) troca entre Neon e apagada.
-- - Chuva: de tempos a tempos o céu fecha (nuvens, menos luz, mais névoa) e o atributo
--   "Chuva" do Workspace passa a true; o cliente do kit mostra as gotas e toca o som.
-- Tudo decidido no servidor, por isso todos os jogadores veem o mesmo tempo.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Config"))

local Clima = {}

local TAG = "LuzNoturna"
local LAMP_ON = Color3.fromRGB(255, 230, 160)
local LAMP_OFF = Color3.fromRGB(120, 115, 100)

local function range(pair: { number }?, default: number): number
	if not pair then
		return default
	end
	local lo, hi = pair[1], pair[2] or pair[1]
	return lo + math.random() * (hi - lo)
end

local function isNight(clock: number, settings: any): boolean
	return clock >= (settings.Anoitece or 18.2) or clock < (settings.Amanhece or 6)
end

local function setLamps(on: boolean)
	for _, item in CollectionService:GetTagged(TAG) do
		if item:IsA("Light") then
			item.Enabled = on
		elseif item:IsA("BasePart") then
			item.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			item.Color = if on then LAMP_ON else LAMP_OFF
		end
	end
end

function Clima.start()
	local settings: any = (Config :: any).Clima
	if not settings then
		return
	end

	-- Nuvens e névoa (criadas se o place não as tiver) para o céu poder fechar na chuva.
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if not clouds then
		clouds = Instance.new("Clouds")
		clouds.Cover = 0.45
		clouds.Density = 0.6
		clouds.Parent = workspace.Terrain
	end
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local clearCover = (clouds :: Clouds).Cover
	local clearDensity = if atmosphere then atmosphere.Density else 0.3
	local clearExposure = Lighting.ExposureCompensation

	Lighting.ClockTime = settings.HoraInicial or 9
	workspace:SetAttribute("Chuva", false)

	-- Dia e noite.
	task.spawn(function()
		local hoursPerSecond = 24 / math.max(settings.DuracaoDia or 600, 30)
		local nightHoursPerSecond = hoursPerSecond * (settings.NoiteMaisRapida or 1)
		local lampsOn: boolean? = nil
		while true do
			local dt = task.wait(0.25)
			local night = isNight(Lighting.ClockTime, settings)
			Lighting.ClockTime = (
				Lighting.ClockTime + dt * (if night then nightHoursPerSecond else hoursPerSecond)
			) % 24
			if night ~= lampsOn then
				lampsOn = night
				setLamps(night)
				workspace:SetAttribute("Noite", night)
			end
		end
	end)
	-- Luzes criadas depois (ex.: candeeiros feitos por outros módulos) entram no estado certo.
	CollectionService:GetInstanceAddedSignal(TAG):Connect(function()
		setLamps(isNight(Lighting.ClockTime, settings))
	end)

	-- Chuva de vez em quando.
	if (settings.ChuvaChance or 0) <= 0 then
		return
	end
	task.spawn(function()
		local fade = TweenInfo.new(8, Enum.EasingStyle.Sine)
		while true do
			task.wait(range(settings.IntervaloChuva, 240))
			if math.random() < settings.ChuvaChance then
				workspace:SetAttribute("Chuva", true)
				TweenService:Create(clouds :: Clouds, fade, { Cover = 0.95 }):Play()
				TweenService:Create(Lighting, fade, { ExposureCompensation = clearExposure - 0.6 }):Play()
				if atmosphere then
					TweenService:Create(atmosphere, fade, { Density = math.min(clearDensity + 0.2, 0.7) })
						:Play()
				end
				task.wait(range(settings.DuracaoChuva, 90))
				workspace:SetAttribute("Chuva", false)
				TweenService:Create(clouds :: Clouds, fade, { Cover = clearCover }):Play()
				TweenService:Create(Lighting, fade, { ExposureCompensation = clearExposure }):Play()
				if atmosphere then
					TweenService:Create(atmosphere, fade, { Density = clearDensity }):Play()
				end
			end
		end
	end)
end

return Clima
