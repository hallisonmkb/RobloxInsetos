--!strict
-- Configuração do jogo. Balanceie aqui, sem mexer no código dos serviços.

local Config = {}

Config.GameName = "Exemplo"

-- Dados iniciais de todo jogador novo. Campos novos aparecem
-- automaticamente para jogadores antigos (o DataService completa).
Config.DefaultData = {
	Coins = 0,
	TotalCoinsEarned = 0,
	Level = 1,
	XP = 0,
	Rebirths = 0,
	LastLogin = 0,
	DailyStreak = 0,
	RainhaDerrotada = false, -- já derrotou a formiga-rainha: pode usar o portal para o nível 2
	-- Insetos na fazenda do jogador: lista de { Tipo = "Pulgao", Nasceu = os.time() }.
	Fazenda = {},
}

Config.Currency = {
	Name = "Moedas",
	StartingMultiplier = 1,
	OfflinePerSecond = 0, -- renda offline por segundo (0 = desligada)
	MaxOfflineSeconds = 8 * 60 * 60, -- limite de 8 h de renda offline
}

-- (A mecânica de exemplo do kit, Config.Click + Mechanic.luau com o botão "Clique!", foi
-- retirada deste jogo: as moedas vêm da fazenda.)

-- Inimigos presos a uma zona. "Model" e "Zone" são os nomes no Workspace.
-- Em zonas com ovos (Config.Insetos), cada inseto alterna sozinho entre dormir e passear;
-- quem passeia ataca quem chegar a menos de AggroRange studs. Quando alguém com ovos entra
-- na zona, todos perseguem-no, mesmo para fora da zona (até Alcance studs do centro), mas
-- nunca dentro das ZonasSeguras. Campos opcionais por inseto: SonoChance (0 a 1, fração do
-- tempo a dormir, 0,5 por omissão), AggroRange (12) e Alcance (250).
Config.Enemies = {
	{
		Model = "Formiga",
		Vida = 25, -- 3 ataques rápidos no nível 1
		MaxAtacantes = 2,
		Moedas = 6,
		XP = 6, -- combate: vida e recompensa de quem o derrotar
		Zone = "ZonaFormiga",
		-- Modelo próprio da formiga-de-fogo (games/exemplo/server/Models/Formiga.luau).
		Build = "Formiga",
		Count = 6, -- quantas obreiras (Formiga1 ... Formiga6)
		-- Comportamento de formiga real:
		CarregaOvos = true, -- obreira: pelo trilho de feromonas leva ovos e comida entre os formigueiros
		Antenar = true, -- ao cruzar outra formiga, param e tocam as antenas
		Alarme = true, -- ao morder, as que estão por perto vêm a correr
		Rancor = true, -- lembram-se de quem roubou ovos (Config.Ovos.RancorSegundos)
		RancorAggro = 30, -- e atacam essa pessoa a partir desta distância
		-- Tamanhos proporcionais (cerca de 0,8 studs por mm real): formiga ~5 mm -> ~4 studs.
		Scale = 1, -- 4,3 studs das mandíbulas à ponta do gáster
		Damage = 10, -- dano por ataque
		AttackRange = 5, -- distância para morder (studs)
		AttackCooldown = 1, -- segundos entre ataques
		ChaseSpeed = 14, -- velocidade perseguindo (studs/s)
		WanderSpeed = 5, -- velocidade passeando
		EdgeMargin = 2, -- distância mínima da borda da zona
		FacingOffset = 0, -- graus para girar o modelo se ele andar de lado/de costas
		-- Realismo:
		TurnSpeed = 240, -- graus por segundo para virar
		Acceleration = 25, -- studs/s² para acelerar e frear
		WanderPause = 2, -- pausa máxima (s) ao chegar num ponto de passeio
		StepBob = 0.12, -- quanto o corpo sobe a cada passo
		StepRate = 0.3, -- ciclos de passo por stud andado
		TiltAngle = 3, -- balanço lateral do corpo ao andar (graus)
		LegSwing = 25, -- graus que cada pata vai para a frente/trás
		LegLift = 20, -- graus que cada pata levanta
		AttackSound = "rbxassetid://9125466770", -- som da mordida (ID de áudio)
	},
	{
		-- Formigas-soldado: a mesma espécie, maiores, mordem mais forte e ficam de guarda aos
		-- formigueiros (não carregam nada).
		Model = "FormigaSoldado",
		Vida = 50,
		MaxAtacantes = 2,
		Moedas = 12,
		XP = 12, -- combate: vida e recompensa de quem o derrotar
		Zone = "ZonaFormiga",
		Build = "Formiga",
		Count = 3,
		Guarda = true, -- patrulham e dormem à volta dos formigueiros
		Antenar = true,
		Alarme = true,
		Rancor = true,
		RancorAggro = 35,
		SonoChance = 0.3, -- passam mais tempo acordados (de vigia)
		Scale = 1.3,
		Damage = 15,
		AttackRange = 6,
		AttackCooldown = 1.2,
		ChaseSpeed = 12, -- mais pesados: um pouco mais lentos que as obreiras
		WanderSpeed = 3.5,
		EdgeMargin = 2,
		FacingOffset = 0,
		TurnSpeed = 200,
		Acceleration = 20,
		WanderPause = 3,
		StepBob = 0.12,
		StepRate = 0.25,
		TiltAngle = 3,
		LegSwing = 22,
		LegLift = 18,
		AttackSound = "rbxassetid://9125466770",
	},
	{
		Model = "Pulgao",
		Vida = 10, -- o primeiro inseto do jogo: cai com um ataque rápido
		MaxAtacantes = 1, -- só um pulgão de cada vez ataca o mesmo jogador
		Moedas = 3,
		XP = 3, -- combate: vida e recompensa de quem o derrotar
		Zone = "ZonaPulgao",
		Scale = 0.6, -- pulgão ~2,5 mm -> corpo ~2,2 studs (1 = 3,6 studs sem antenas)
		Damage = 3, -- pulgão é fraco
		AttackRange = 4,
		AttackCooldown = 1.2,
		ChaseSpeed = 8, -- pulgão é o mais lento (formiga 14)
		WanderSpeed = 3.2,
		EdgeMargin = 2,
		FacingOffset = 0,
		TurnSpeed = 150,
		Acceleration = 12,
		WanderPause = 3,
		StepBob = 0.05,
		StepRate = 0.6,
		TiltAngle = 2,
		LegSwing = 20,
		LegLift = 15,
		Lunge = 0.6, -- studs que avança ao atacar
		AttackSound = "rbxassetid://9125466770", -- som da mordida (ID de áudio)
		-- Modelo próprio, feito em código (games/exemplo/server/Models/Pulgao.luau).
		-- Não precisa de modelo no Workspace: nasce num ponto aleatório da zona.
		Build = "Pulgao",
		Count = 12, -- quantos pulgões (Pulgao1 ... Pulgao12)
		DormirEspalhado = true, -- cada um dorme no seu sítio, espalhados pela zona
	},
	{
		Model = "Besouro",
		Vida = 90,
		Moedas = 15,
		XP = 15, -- combate: vida e recompensa de quem o derrotar
		Zone = "ZonaBesouro",
		-- Modelo próprio (games/exemplo/server/Models/Besouro.luau): verde metálico e cobre.
		Build = "Besouro",
		Count = 4, -- quantos besouros
		Scale = 1, -- ~4,2 studs da cabeça à ponta dos élitros
		Damage = 12, -- carapaça dura e mordida forte: mais perigoso que o mosquito
		AttackRange = 5,
		AttackCooldown = 1.1,
		ChaseSpeed = 13,
		WanderSpeed = 3.5,
		EdgeMargin = 3,
		FacingOffset = 0,
		TurnSpeed = 200,
		Acceleration = 25,
		WanderPause = 2,
		StepBob = 0.05,
		StepRate = 0.4,
		TiltAngle = 2,
		LegSwing = 22,
		LegLift = 15,
		Lunge = 1,
		AttackSound = "rbxassetid://9125466770",
		LoopSound = "", -- passos enquanto anda (ex.: pesquisar "beetle click", "insect crawl")
	},
	{
		Model = "Gafanhoto",
		Vida = 120,
		Moedas = 25,
		XP = 20, -- combate: vida e recompensa de quem o derrotar
		Zone = "ZonaGafanhoto",
		-- Modelo próprio (games/exemplo/server/Models/Gafanhoto.luau).
		Build = "Gafanhoto",
		Count = 3, -- quantos gafanhotos
		-- Um gafanhoto real (~40 mm) teria ~30 studs; fica maior que os outros, mas não gigante.
		Scale = 2, -- ~8,8 studs da cabeça à ponta das asas
		Damage = 8,
		AttackRange = 6,
		AttackCooldown = 1.3,
		ChaseSpeed = 18, -- o mais rápido (mosquito 15, besouro 13)
		WanderSpeed = 6.5, -- mosquito passeia a 6
		EdgeMargin = 3,
		FacingOffset = 0,
		TurnSpeed = 180,
		Acceleration = 35,
		WanderPause = 2,
		StepBob = 0.05,
		StepRate = 0.5,
		TiltAngle = 2,
		LegSwing = 20,
		LegLift = 15,
		Lunge = 1,
		AttackSound = "rbxassetid://9125466770",
		-- Saltos:
		HopInterval = { 2, 5 }, -- segundos entre saltos (metade quando persegue)
		HopTime = 0.55, -- duração de cada salto
		HopHeight = 3, -- altura do salto (studs)
		HopDistance = 8, -- distância de cada salto (studs)
		HopSound = "", -- som de cada salto (ex.: pesquisar "grasshopper chirp", "jump")
	},
	{
		-- Abelha: modelo "Bee" da Toolbox (asset 17523769436), guardado no ServerStorage com
		-- o nome "Abelha" e limpo com o LimpezaScripts. O jogo cria as cópias a partir dele.
		Model = "Abelha",
		Vida = 60,
		Moedas = 30,
		XP = 25, -- combate: vida e recompensa de quem o derrotar
		Zone = "ZonaAbelha",
		Template = "Abelha",
		Count = 5,
		Scale = 10, -- o modelo da Toolbox é minúsculo (1 = ~1 stud); 10x pedido pelo utilizador
		Damage = 14, -- ferrão: o inseto mais perigoso
		AttackRange = 4,
		AttackCooldown = 1,
		ChaseSpeed = 21, -- a mais rápida de todos (gafanhoto 18)
		WanderSpeed = 7.5,
		EdgeMargin = 3,
		FacingOffset = 0, -- se voar de lado ou de costas, experimentar 90, 180 ou -90
		-- Voadora: voa, paira junto às flores e pousa um pouco.
		FlyHeight = 7,
		BobAmplitude = 0.5,
		BobSpeed = 1.6,
		VerticalSpeed = 8,
		Jitter = 0.3,
		FlyTime = { 8, 14 },
		GroundTime = { 3, 6 },
		GroundSpeed = 1.5,
		TurnSpeed = 300,
		Acceleration = 35,
		WanderPause = 1,
		TiltAngle = 12,
		Lunge = 1.2,
		LungePitch = 25, -- aponta o ferrão ao picar
		Alarme = true, -- como as abelhas reais: uma picada chama as outras
		Rancor = true,
		RancorAggro = 30,
		AttackSound = "rbxassetid://9125466770",
		LoopSound = "rbxassetid://109978104393702", -- zumbido enquanto voa
	},
	{
		-- CHEFE: a formiga-rainha (modelo "Ant Queen V4" da Creator Store, asset 16510864618,
		-- limpo e guardado no ServerStorage como "FormigaRainha"). Não tem ovos: ataca quem
		-- entrar na zona dela e é defendida pela escolta (entrada seguinte).
		Model = "FormigaRainha",
		Zone = "ZonaRainha",
		Template = "FormigaRainha",
		Chefe = true,
		NomeChefe = "Formiga-rainha",
		Scale = 0.4, -- o molde tem 50 studs de comprimento: fica com ~20
		Vida = 600,
		Renasce = 240, -- volta 4 minutos depois de derrotada
		Moedas = 600,
		XP = 500,
		Damage = 12,
		AttackRange = 13, -- medido do centro do corpo (ela é enorme)
		AttackCooldown = 2.4,
		AvisoAtaque = 0.8, -- segundos empinada e a vermelho antes de morder (dá para esquivar)
		RugidoTempo = 2.4, -- ao ver alguém: vira-se, ruge e só depois ataca
		ChaseSpeed = 11,
		WanderSpeed = 3,
		EdgeMargin = 12,
		FacingOffset = 0,
		TurnSpeed = 90,
		Acceleration = 10,
		WanderPause = 3,
		StepBob = 0.2,
		StepRate = 0.12,
		TiltAngle = 2,
		LegSwing = 18,
		LegLift = 12,
		Lunge = 2,
		AttackSound = "rbxassetid://9125466770",
		-- Golpe em área: círculo vermelho de aviso e depois o golpe.
		EspecialIntervalo = 13,
		EspecialAviso = 1.8,
		EspecialRaio = 20,
		EspecialDano = 16,
		EspecialAlcance = 35,
		-- Investida: faixa vermelha no chão e "!" por cima dela; depois corre em linha reta e
		-- fica cansada (parada) uns segundos, que é a melhor altura para lhe bater.
		InvestidaDano = 18,
		InvestidaIntervalo = 11,
		InvestidaAviso = 1.3,
		InvestidaDistancia = 60,
		InvestidaVelocidade = 50,
		InvestidaPausa = 2.5,
		InvestidaMin = 16,
		InvestidaMax = 90,
	},
	{
		-- Escolta da rainha: formigas que andam à volta dela, a defendem e atacam quem entrar.
		Model = "FormigaGuarda",
		Zone = "ZonaRainha",
		Build = "Formiga",
		Count = 3,
		Escolta = true,
		Antenar = true,
		Scale = 1.2,
		Vida = 60,
		Renasce = 40,
		Moedas = 8,
		XP = 8,
		Damage = 4,
		AttackRange = 5,
		AttackCooldown = 3,
		AvisoAtaque = 0.5,
		ChaseSpeed = 13,
		WanderSpeed = 5,
		EdgeMargin = 4,
		FacingOffset = 0,
		TurnSpeed = 220,
		Acceleration = 25,
		WanderPause = 1,
		StepBob = 0.12,
		StepRate = 0.28,
		TiltAngle = 3,
		LegSwing = 24,
		LegLift = 18,
		AttackSound = "rbxassetid://9125466770",
	},
	{
		Model = "Mosquito",
		Vida = 25,
		MaxAtacantes = 2,
		Moedas = 10,
		XP = 10, -- combate: vida e recompensa de quem o derrotar
		Zone = "ZonaMosquito",
		-- Modelo próprio do mosquito-tigre (games/exemplo/server/Models/MosquitoTigre.luau).
		Build = "MosquitoTigre",
		Count = 4, -- quantos mosquitos
		Scale = 1.2, -- mosquito-tigre ~5 mm -> corpo ~3,8 studs, 5,2 com a tromba
		WingFlap = 55, -- graus do bater de asas
		WingRate = 14, -- batidas de asa por segundo
		LegSwing = 15, -- patas compridas: passo mais curto no chão
		LegLift = 10,
		Damage = 5,
		AttackRange = 4,
		AttackCooldown = 0.8,
		ChaseSpeed = 15, -- um pouco mais rápido que a formiga (14)
		WanderSpeed = 6,
		EdgeMargin = 2,
		FacingOffset = 0,
		-- Voador:
		FlyHeight = 8, -- altura acima do topo da zona ao passear (studs)
		BobAmplitude = 0.6, -- quanto sobe/desce enquanto voa
		BobSpeed = 1.5, -- balanços por segundo
		VerticalSpeed = 8, -- velocidade para descer até o jogador e voltar a subir
		Jitter = 0.4, -- tremor do voo (studs)
		FlyTime = { 6, 12 }, -- segundos a voar antes de pousar (mín, máx)
		GroundTime = { 4, 8 }, -- segundos pousado a andar no chão (mín, máx)
		GroundSpeed = 2, -- velocidade a andar no chão
		StepBob = 0.03, -- passada no chão
		StepRate = 1,
		TurnSpeed = 360,
		Acceleration = 40,
		WanderPause = 1,
		TiltAngle = 15, -- inclina para a frente ao voar rápido e de lado nas curvas
		Lunge = 1.5, -- investida ao picar (studs)
		LungePitch = 25, -- aponta o ferrão para baixo ao picar (graus)
		AttackSound = "rbxassetid://9125466770", -- som da picada (ID de áudio)
		LoopSound = "rbxassetid://109978104393702", -- zumbido contínuo enquanto voa
	},
}

-- Sons do jogo (AudioService do kit). Ponha o ID de cada som (Toolbox -> Audio -> botão
-- direito -> Copy Asset ID), ex.: "rbxassetid://123456". Vazio ("") = sem som.
Config.Sons = {
	PegarOvos = "", -- ao pegar ovos (ex.: pesquisar "pop", "pick up")
	SoltarOvos = "", -- ovos a cair no chão ("drop", "thud soft")
	Entregar = "", -- ovos entregues na fazenda ("success chime", "reward")
	Chocar = "", -- ovos a chocar na fazenda ("egg crack", "hatch")
	SubirNivel = "", -- subir de nível ("level up", "fanfare")
	Moedas = "", -- moedas da fazenda, no máximo a cada 10 s ("coin")
	Alerta = "", -- os insetos acordaram ("alert", "insect hiss")
	Ambiente = "", -- som de fundo em repetição ("forest ambience", "birds")
	MusicaDescanso = "", -- música calma nas áreas de descanso ("calm music", "relaxing")
	Chuva = "", -- som da chuva em repetição ("rain loop", "rain ambience")
	Golpe = "rbxasset://sounds/swordslash.wav", -- (som do próprio Roblox; pode trocar por um ID) pancada que acerta num inseto ("hit", "punch", "slap")
	GolpeForte = "rbxasset://sounds/swordlunge.wav", -- ataque forte a acertar (som do próprio Roblox; pode trocar por um ID)
	GolpeFalha = "", -- ataque que não acerta em nada ("swoosh", "whoosh")
	InsetoMorre = "", -- inseto derrotado ("squish", "bug splat")
	Portal = "", -- atravessar um portal ("portal", "teleport")
	PortalAbre = "", -- o portal da arena aparece ("portal open", "magic appear")
	Lava = "", -- queimar-se na lava ("sizzle", "burn")
	ChefeRugido = "", -- a rainha vê o jogador e ruge ("monster roar", "creature roar")
	ChefeInvestida = "", -- a rainha arranca na investida ("charge", "whoosh")
	Esquiva = "",
	Defesa = "", -- golpe aparado com a guarda ("block", "thud")
	DefesaPerfeita = "rbxasset://sounds/unsheath.wav", -- defesa no momento certo (som do próprio Roblox) -- o jogador esquiva ("dodge", "swoosh")
	ChefeAviso = "", -- a rainha prepara o golpe em área ou a investida ("warning", "charge up")
	ChefeEspecial = "", -- o golpe em área ("ground slam", "explosion")
	ChefeMorre = "", -- rainha derrotada ("boss defeat", "victory")
	MusicaChefe = "", -- música na zona da rainha ("boss music", "battle theme")
	VolumeChuva = 0.5,
	Volume = 0.7, -- volume dos sons curtos
	VolumeAmbiente = 0.3,
}

-- Música por zona (cliente do kit): toca enquanto o jogador estiver numa Part com este prefixo.
Config.MusicaZonas = {
	{ Prefixo = "ZonaDescanso", Som = "MusicaDescanso", Volume = 0.4 },
	-- Atributo: só toca enquanto este atributo do Workspace for verdadeiro (a rainha põe-no
	-- quando ruge e tira-o quando deixa de ver jogadores ou é derrotada).
	{ Prefixo = "ZonaRainha", Som = "MusicaChefe", Volume = 0.6, Atributo = "ChefeEmCombate" },
}

-- Combate (módulo Combate.luau): ataque rápido (clique, F, R2 ou botão) e ataque forte. Cada inseto tem
-- Vida, Moedas e XP na sua entrada de Config.Enemies. Não se ataca com ovos nas mãos.
Config.Combate = {
	Dano = 10, -- dano de cada pancada no nível 1
	DanoPorNivel = 0.15, -- +15 % de dano por cada nível do jogador
	Alcance = 6, -- studs até ao corpo do inseto
	Intervalo = 0.45, -- segundos entre ataques rápidos
	-- Ataque forte (R, L2 ou o botão roxo): muito dano, mas lento.
	Forte = {
		Multiplicador = 3.5, -- dano = ataque rápido x isto
		Recarga = 4, -- segundos até poder usar outra vez
		Pausa = 0.9, -- depois dele, fica este tempo sem poder atacar
		Alcance = 7,
	},
}

-- NÍVEL 2 (zonas criadas pelo tools/Nivel2.luau; sem ovos: os insetos atacam quem entra).
-- Cada entrada parte de um inseto do nível 1 (De = Model dele, para herdar os movimentos) e
-- substitui os campos indicados. Ordem das zonas: joaninha, vespa, mosquito vermelho,
-- besouro roxo, gafanhoto dourado, abelha vermelha e, no fim, a chefe: a VESPA-RAINHA.
-- - Joaninha: modelo próprio em código (Models/Joaninha.luau).
-- - Vespa e Vespa-rainha: modelo "Wasp" da Creator Store (asset 109668829335642, autor
--   cube3D), guardado no ServerStorage como "Vespa" e "VespaRainha" (uma malha só, sem scripts).
do
	local RED = Color3.fromRGB(230, 50, 30)
	local NIVEL2: { { De: string, Campos: { [string]: any } } } = {
		{
			De = "Besouro",
			Campos = {
				Model = "Joaninha",
				Build = "Joaninha",
				Zone = "ZonaPulgaoN2",
				Count = 8,
				Scale = 1.1,
				Vida = 60,
				Damage = 8,
				Moedas = 12,
				XP = 12,
				MaxAtacantes = 2,
			},
		},
		{
			De = "Abelha",
			Campos = {
				Model = "Vespa",
				Template = "Vespa",
				Zone = "ZonaFormigaN2",
				Count = 6,
				Scale = 4.5, -- a malha tem 1,4 studs de comprimento: fica com ~6
				Vida = 110,
				Damage = 12,
				Moedas = 24,
				XP = 24,
				MaxAtacantes = 2,
			},
		},
		{
			De = "Mosquito",
			Campos = {
				Model = "MosquitoVermelho",
				Zone = "ZonaMosquitoN2",
				Tinta = RED,
				Count = 5,
				Vida = 110,
				Moedas = 26,
				XP = 26,
			},
		},
		{
			De = "Besouro",
			Campos = {
				Model = "BesouroRoxo",
				Zone = "ZonaBesouroN2",
				Tinta = Color3.fromRGB(70, 40, 110),
				Count = 5,
				Scale = 1.3,
				Vida = 280,
				Moedas = 40,
				XP = 40,
			},
		},
		{
			De = "Gafanhoto",
			Campos = {
				Model = "GafanhotoDourado",
				Zone = "ZonaGafanhotoN2",
				Tinta = Color3.fromRGB(235, 190, 40),
				Count = 4,
				Vida = 340,
				Moedas = 55,
				XP = 55,
			},
		},
		{
			De = "Abelha",
			Campos = {
				Model = "AbelhaVermelha",
				Zone = "ZonaAbelhaN2",
				Tinta = RED,
				Count = 6,
				Vida = 200,
				Moedas = 45,
				XP = 45,
			},
		},
		{
			-- CHEFE do nível 2: voa, pousa, morde, investe e tem o golpe em área.
			De = "Abelha",
			Campos = {
				Model = "VespaRainha",
				Template = "VespaRainha",
				Zone = "ZonaRainhaN2",
				Chefe = true,
				NomeChefe = "Vespa-rainha",
				Count = 1,
				Scale = 15, -- ~21 studs de comprimento
				Vida = 900,
				Renasce = 240,
				Moedas = 1500,
				XP = 1200,
				Damage = 16,
				AttackRange = 13,
				AttackCooldown = 2.2,
				AvisoAtaque = 0.8,
				RugidoTempo = 2.4,
				ChaseSpeed = 15,
				EdgeMargin = 12,
				EspecialIntervalo = 12,
				EspecialAviso = 1.8,
				EspecialRaio = 20,
				EspecialDano = 20,
				EspecialAlcance = 35,
				InvestidaDano = 22,
				InvestidaIntervalo = 10,
				InvestidaAviso = 1.3,
				InvestidaDistancia = 70,
				InvestidaVelocidade = 60,
				InvestidaPausa = 2.5,
				InvestidaMin = 16,
				InvestidaMax = 100,
			},
		},
		{
			-- Escolta da vespa-rainha.
			De = "Abelha",
			Campos = {
				Model = "VespaGuarda",
				Template = "Vespa",
				Zone = "ZonaRainhaN2",
				Escolta = true,
				Count = 3,
				Scale = 5,
				Vida = 120,
				Renasce = 40,
				Damage = 6,
				AttackCooldown = 3,
				AvisoAtaque = 0.5,
				Moedas = 20,
				XP = 20,
			},
		},
	}
	for _, novo in NIVEL2 do
		for _, base in Config.Enemies do
			if (base :: any).Model == novo.De then
				local entry: any = table.clone(base :: any)
				-- Mais fortes e um pouco mais rápidos que os do nível 1; sem ovos nem ninho.
				entry.Damage = math.floor((entry.Damage or 5) * 1.7 + 0.5)
				entry.ChaseSpeed = (entry.ChaseSpeed or 10) * 1.1
				entry.CarregaOvos = nil
				entry.Rancor = nil
				for field, value in novo.Campos do
					entry[field] = value
				end
				if novo.Campos.Build then
					entry.Template = nil
				elseif novo.Campos.Template then
					entry.Build = nil
				end
				table.insert(Config.Enemies :: any, entry)
				break
			end
		end
	end
end
-- Portais (módulo Portais.luau). Ao derrotar a rainha abre-se um portal na arena que leva ao
-- início (ZonaPrincipal); no início há um portal fixo para o NÍVEL 2, que só deixa passar
-- quem já derrotou a rainha. O nível 2 é um lugar igual ao nível 1 (as mesmas zonas, criadas
-- pelo tools/Nivel2.luau) mas com outros insetos (bloco no fim de Config.Enemies).
Config.Portais = {
	ZonaChefe = "ZonaRainha",
	ZonaInicio = "ZonaPrincipal",
	ZonaNivel2 = "ZonaPrincipalN2",
	NomeLava = "LavaN2", -- Parts com este nome queimam quem lhes tocar
	DuracaoPortalChefe = 180, -- segundos que o portal da arena fica aberto
	Raio = 5, -- distância ao centro do portal para ser transportado
	Espera = 4, -- segundos sem poder usar outro portal depois de chegar
	LavaDano = 15, -- dano de cada "queimadela"
	LavaIntervalo = 0.5, -- segundos entre queimadelas
}
-- Defesa (manter C, o botão do ecrã ou L1 no comando). Levantar a guarda mesmo antes de o
-- inseto morder (ele empina-se e fica vermelho) é uma DEFESA PERFEITA: sem dano e o inseto
-- fica tonto. Fora desse instante, defender só reduz o dano. Não se ataca a defender.
Config.Defesa = {
	JanelaPerfeita = 0.45, -- segundos depois de levantar a guarda em que a defesa é perfeita
	Reducao = 0.6, -- a defender, o dano baixa 60 %
	Descanso = 0.7, -- a guarda tem de estar em baixo este tempo para a janela perfeita contar
}

-- Esquiva (Q, botão do ecrã ou B no comando): um salto rápido para o lado para onde se anda
-- (ou para trás, se estiver parado), com um instante em que nenhum ataque acerta.
Config.Esquiva = {
	Recarga = 1.2, -- segundos entre esquivas
	Invulneravel = 0.45, -- segundos sem levar dano
	Velocidade = 55, -- studs por segundo durante o impulso
	Duracao = 0.22, -- segundos de impulso (cerca de 12 studs)
	Custo = 18, -- energia gasta
}

-- Corrida com energia (Shift, botão ou L3). Os insetos mais rápidos correm a 18-21.
Config.Corrida = {
	VelocidadeNormal = 16,
	Velocidade = 25, -- a correr
	Energia = 100,
	GastoPorSegundo = 22, -- cerca de 4,5 s de corrida seguida
	RecuperaPorSegundo = 14,
	MinimoParaCorrer = 15, -- depois de esgotar, só volta a correr com esta energia
}

-- Clima (módulo Clima.luau): dia e noite, luzes à noite e chuva de vez em quando.
Config.Clima = {
	DuracaoDia = 720, -- segundos que dura um dia inteiro (24 h do jogo) se a noite não for acelerada
	NoiteMaisRapida = 2, -- a noite passa 2x mais depressa que o dia (fica menos tempo escuro)
	HoraInicial = 9, -- hora do jogo quando o servidor arranca
	Anoitece = 18.2, -- a partir desta hora acendem-se as luzes
	Amanhece = 6,
	ChuvaChance = 0.5, -- probabilidade de chover em cada "tentativa"
	IntervaloChuva = { 180, 420 }, -- segundos entre tentativas de chuva (mín, máx)
	DuracaoChuva = { 60, 150 }, -- quanto dura cada chuvada (mín, máx)
}

-- Perseguição: quando alguém leva ovos, só os insetos mais perto dele o atacam.
Config.Perseguicao = {
	-- Máximo de insetos a atacar o mesmo jogador ao mesmo tempo (os mais perto; os outros
	-- esperam). Cada inseto pode ter o seu limite em MaxAtacantes (pulgão 1, formiga e mosquito 2).
	MaxPorJogador = 3,
}

-- Ovos e ninhos. A chave é o tipo de inseto; "Zone" é a zona onde está o ninho (os insetos
-- dessa zona dormem até alguém pegar o ovo). Ordem de dificuldade: Pulgao < Formiga <
-- Mosquito < Besouro < Gafanhoto < Abelha. Quanto mais difícil, mais moedas rende. Os ovos seguem as fotos
-- reais de cada inseto (forma e cor), por isso a cor já não indica a dificuldade.
Config.Insetos = {
	Pulgao = {
		Nome = "Pulgão",
		Zone = "ZonaPulgao",
		Build = "Pulgao", -- modelo usado na fazenda
		Ninho = "Folha", -- cada postura numa folha grande
		FormaOvo = "Pulgao", -- cacho de ovos alongados amarelos
		OvosNaZona = 4, -- quantas posturas há ao mesmo tempo na zona
		CorOvo = Color3.fromRGB(250, 205, 45), -- amarelo
		CorPintas = Color3.fromRGB(235, 150, 20), -- tom mais alaranjado (variação)
		Dificuldade = 1,
		ChocaEm = 30, -- segundos até o ovo chocar na fazenda
		CresceEm = 120, -- segundos (desde que nasceu) até ficar adulto
		Rende = 1, -- moedas por segundo quando adulto (bebé rende metade)
		EscalaFazenda = 0.6,
	},
	Formiga = {
		Nome = "Formiga-de-fogo",
		Zone = "ZonaFormiga",
		Build = "Formiga",
		Ninho = "Formigueiro", -- monte de terra em cone (sobe-se a andar); uma postura no topo
		FormaOvo = "Formiga", -- monte de ovos brancos-creme em forma de grão de arroz
		OvosNaZona = 4,
		CorOvo = Color3.fromRGB(240, 230, 200), -- creme
		CorPintas = Color3.fromRGB(70, 55, 40), -- pinta escura na ponta
		Dificuldade = 2,
		ChocaEm = 45,
		CresceEm = 180,
		Rende = 3,
		EscalaFazenda = 0.8,
	},
	Mosquito = {
		Nome = "Mosquito-tigre",
		Zone = "ZonaMosquito",
		Build = "MosquitoTigre",
		Ninho = "Poca", -- a jangada de ovos flutua numa poça
		FormaOvo = "Mosquito", -- jangada de ovos castanhos em forma de tubo
		OvosNaZona = 3,
		CorOvo = Color3.fromRGB(125, 85, 45), -- castanho
		CorPintas = Color3.fromRGB(45, 28, 15), -- ponta escura
		Dificuldade = 3,
		ChocaEm = 60,
		CresceEm = 240,
		Rende = 6,
		EscalaFazenda = 0.9,
	},
	Besouro = {
		Nome = "Besouro",
		Zone = "ZonaBesouro",
		Build = "Besouro",
		Ninho = "Folha", -- postura numa folha grande, como nas fotos
		FormaOvo = "Besouro", -- cacho compacto de ovos amarelo-alaranjados
		OvosNaZona = 3,
		CorOvo = Color3.fromRGB(255, 170, 30), -- amarelo-alaranjado
		CorPintas = Color3.fromRGB(235, 120, 15),
		Dificuldade = 4,
		ChocaEm = 75,
		CresceEm = 300,
		Rende = 9,
		EscalaFazenda = 0.9,
	},
	Gafanhoto = {
		Nome = "Gafanhoto",
		Zone = "ZonaGafanhoto",
		Build = "Gafanhoto",
		Ninho = "Toca", -- casulo meio enterrado em terra remexida
		FormaOvo = "Gafanhoto", -- casulo de terra com ovos alongados cor de creme
		OvosNaZona = 3,
		CorOvo = Color3.fromRGB(230, 210, 165), -- creme
		CorPintas = Color3.fromRGB(125, 110, 85), -- cor da terra do casulo
		Dificuldade = 5, -- o mais difícil (último da fila)
		ChocaEm = 90,
		CresceEm = 360,
		Rende = 15,
		EscalaFazenda = 1.2,
	},
}

Config.Insetos.Abelha = {
	Nome = "Abelha",
	Zone = "ZonaAbelha",
	Template = "Abelha", -- molde no ServerStorage (usado também na fazenda)
	Ninho = "Colmeia", -- tronco cortado com o favo em cima e flores à volta
	FormaOvo = "Abelha", -- pedaço de favo com um ovo branco em cada célula
	OvosNaZona = 3,
	CorOvo = Color3.fromRGB(250, 248, 235), -- ovos brancos
	CorPintas = Color3.fromRGB(235, 175, 40), -- cera do favo
	Dificuldade = 6, -- a última e a mais difícil
	ChocaEm = 100,
	CresceEm = 420,
	Rende = 20,
	EscalaFazenda = 10, -- o molde é minúsculo (ver Scale da abelha em Config.Enemies)
}

Config.Ovos = {
	Altura = 5, -- tamanho de cada postura em studs ("tamanho de dinossauro")
	VoltaEm = 20, -- segundos até aparecer uma postura nova no sítio de onde foi levada
	SegurarPor = 0.5, -- segundos a carregar E para pegar no ovo
	CaiAoSerPicado = true, -- se um inseto picar quem leva os ovos, eles caem ao chão
	CaidoVoltaEm = 30, -- segundos que uma postura caída fica no chão antes de voltar ao ninho
	VezesPorPostura = 4, -- cada postura dá para 4 jogadores levarem ovos (cada um leva 1/4)
	RancorSegundos = 60, -- quanto tempo os insetos com Rancor se lembram de quem lhes roubou ovos
}

-- Fazenda pessoal: a Part "ZonaFazenda" é dividida em lotes, um por jogador. Se a Part não
-- existir, o jogo cria-a ao lado da ZonaPrincipal (ou do spawn).
Config.Fazenda = {
	Zone = "ZonaFazenda",
	Lotes = 12, -- quantos jogadores ao mesmo tempo (duas filas de 6); o servidor deve ter no máximo isto
	MaxInsetos = 12, -- máximo de insetos por jogador
	RendeBebe = 0.5, -- fração do rendimento enquanto é bebé
	-- Cada nível do jogador encurta o tempo de chocar e de crescer:
	-- fator = max(FatorMinimo, 1 - ReducaoPorNivel * (nível - 1)).
	-- Ex.: nível 1 = 100 % do tempo, nível 5 = 76 %, nível 10 = 46 %, nível 13+ = 30 %.
	ReducaoPorNivel = 0.06,
	FatorMinimo = 0.3,
	XPPorDificuldade = 25, -- XP ao entregar ovos = Dificuldade do inseto x isto
	TamanhoAuto = Vector3.new(220, 1, 120), -- tamanho da ZonaFazenda criada automaticamente
}

-- Níveis do jogador (ProgressionService do kit).
-- XP para passar do nível N ao N+1 = XPBase * Crescimento^(N-1).
Config.Progressao = {
	XPBase = 100,
	Crescimento = 1.35,
	NivelMax = 50,
	Nome = "Nível", -- nome na tabela de jogadores (leaderstats)
}

-- Áreas de descanso: todas as Parts cujo nome começa por "ZonaDescanso".
Config.Descanso = {
	Prefixo = "ZonaDescanso",
	CuraPorSegundo = 8, -- vida recuperada por segundo dentro da área
}

-- TEMPORÁRIO, só para testes (módulo Teste.luau). Apagar este bloco antes de publicar.
Config.Teste = {
	NascerEm = "ZonaDescanso7", -- nascer na área de descanso entre a abelha e a rainha
}

return Config
