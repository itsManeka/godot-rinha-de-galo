extends Node2D

class_name Ringue

# Regra do gosto da Conexao (`gosto_da_luta`) mora na tela de fim de luta; o Rei a usa sem abrir a tela.
const LUTA_CONCLUIDA: GDScript = preload("res://menus/LutaConcluida.gd")
## Tremor curto do sprite do chefe no aviso do truque (px de amplitude e segundos).
const TREMOR_AVISO_PX: float = 2.0
const TREMOR_AVISO_SEGUNDOS: float = 0.3

## Camada dos botoes de toque: o Ringue a move para o pai da montagem, entao a referencia e guardada ja no `_ready`.
@onready var camada_toque: CanvasLayer = $CamadaToque
@onready var jogador: Jogador = $Jogador
@onready var inimigo: Inimigo = $Inimigo
@onready var label_tempo: Label = $Tempo
@onready var timer_aposta: Timer = $TimerAposta
@onready var timer_terminou: Timer = $TimerTerminou
@onready var faixa_fim: TextureRect = $Fim
@onready var pessoas: Node2D = $Pessoas
@onready var timer_empate: Timer = $Timer
@onready var controles: ControlesToque = $CamadaToque/ControlesToque
@onready var camera_legado: Camera2D = $Camera
@onready var fundo_arena: ColorRect = $Fundo
@onready var gramado: GramadoRingue = $Gramado
@onready var faixa_extra: Sprite2D = $FaixaExtra

var tempo: int = 0  # valor real vem do Balanceamento no _ready
var terminou : bool = false
var resultado_luta: Variant = null

var ataques_recebidos_jogador: int = 0
var ataques_recebidos_inimigo: int = 0

var is_rei_dos_galos: bool = false

# Sensacao do golpe (hitstop e tremida) e feitos de estilo da luta (gorjeta da torcida). Valores no Balanceamento.
var hud_luta: HudLuta = null
var efeitos: EfeitosDaLuta = null
var marca: MarcaJogador = null
var leitura: LeituraLuta = null
## Primeira luta guiada; null fora dela.
var tutorial: TutorialLuta = null
var _ia_parada_por_flag: bool = false
## Pote da plateia: não aparece na luta, só vira gorjeta no resultado.
var pote: PoteTorcida = PoteTorcida.new()
var duracao_luta: float = 0.0
## O jogador chegou a ficar bem mais tonto que o adversario (vencer assim e virada).
var jogador_esteve_atras: bool = false
## Fim por saida do ringue (e nao por tempo), e a decisao veio da trena do Fiscal: feitos de resultado.
var _fim_por_saida: bool = false
var pela_trena: bool = false
var _minuto_anunciado: bool = false
## Cartao de corte do grito do Canto e da decisao da trena (so visual); o nome do rival escolhe o retrato dele.
var cartao: CartaoDeCena = null
## Ajuste de debug que esta luta recebeu no `_ready` (vazio = luta normal)
var ajuste_debug: Dictionary = {}
var nome_adversario: String = ""
## Arte da arena (`RingueSprite`) fica 1 px abaixo do centro fisico (`AreaRingue`), como authorado: o encolhimento mantem
## essa diferenca na mesma proporcao, para os dois encolherem a partir do mesmo centro.
const DESLOCAMENTO_DA_ARTE: Vector2 = Vector2(0.0, 1.0)
const TEXTO_MINUTO_FINAL: String = "MINUTO FINAL!"
## Congelamento da faixa "CONTINUE?" (contagem 3, 2, 1).
const DURACAO_DO_CONTINUE: float = 2.1
const TEXTO_FISCAL: String = "O FISCAL MEDIU: %s"
const VIRADA_DIFERENCA: float = 30.0
## Alvo de debug `luta_marca_texto`: maior que a vida do texto (1,1 s), para sobrar um intervalo sem ele.
const CICLO_DA_PROVA_DE_TEXTO: float = 3.0
const TEXTO_DA_PROVA: String = "+12%"
var _pausa_impacto: float = 0.0
var _continue_resto: float = 0.0
var _tremida_resto: float = 0.0
var _tremida_forca: float = 0.0
var _rng_tremida: RandomNumberGenerator = RandomNumberGenerator.new()

# Move o Ringue (com a camera de centralizacao) para o SubViewport do mundo; CamadaToque e HudPausa (CanvasLayers) vao para
# o pai do container, fora do mundo (ADR 0006 clausula 7). Os filhos do Ringue nao mudam de caminho. O wrapper e liberado
# quando o Ringue sai da arvore (troca de cena, teste).
func _entrar_no_mundo(variante: MundoSubViewport.Variante) -> void:
	var pai: Node = get_parent()
	if pai == null or mundo != null or not is_inside_tree():
		# Sem container o raiz nao fica em `expand`: devolve o uso tomado no `_ready`
		_devolver_raiz()
		return
	var janela: Vector2 = Vector2(SafeAreaFonte.tamanho_janela())
	var quadro: Vector2 = Vector2(SafeAreaFonte.tamanho_logico())
	var montagem: MundoSubViewport.Montagem = MundoSubViewport.criar(variante, janela, quadro, Quadro.area_visivel())
	var indice: int = get_index()
	# Posse da cena: o remove_child zera `current_scene`; capturar ANTES. Sem repassar a posse a raiz da montagem, a troca de cena
	# nao libera a luta (ela fica viva no SubViewport). So vale com a montagem filha direta do root.
	var era_cena_atual: bool = get_tree().current_scene == self
	_reparentando = true
	pai.remove_child(self)
	montagem.mundo.add_child(self)
	for camada: CanvasLayer in [$CamadaToque as CanvasLayer, camada_pausa]:
		remove_child(camada)
		camada.owner = null
		montagem.raiz.add_child(camada)
	pai.add_child(montagem.raiz)
	pai.move_child(montagem.raiz, indice)
	if era_cena_atual and pai == get_tree().root:
		get_tree().current_scene = montagem.raiz
	_reparentando = false
	mundo = montagem
	tree_exited.connect(_liberar_mundo)

func _liberar_mundo() -> void:
	_devolver_raiz()
	if mundo != null and is_instance_valid(mundo.raiz):
		mundo.raiz.queue_free()
	mundo = null

# Devolve o uso do raiz em `expand` (variante A) e desliga o aviso de janela; o ultimo uso restaura o raiz do projeto.
func _devolver_raiz() -> void:
	var arvore: SceneTree = Engine.get_main_loop() as SceneTree
	if arvore == null:
		return
	if arvore.root.size_changed.is_connected(_ao_mudar_janela):
		arvore.root.size_changed.disconnect(_ao_mudar_janela)
	MundoSubViewport.restaurar_raiz(arvore.root, _usa_raiz)
	_usa_raiz = false

# Camera, Fundo e Gramado no quadro: a origem do mundo e a do retangulo seguro; a camera mostra a area visivel e o Fundo e o
# Gramado (ladrilhos do chao) a cobrem.
func _ajustar_camera_e_fundo() -> void:
	var visivel: Rect2 = Quadro.area_visivel()
	var origem_do_quadro: Vector2 = Quadro.retangulo_seguro().position
	camera_legado.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera_legado.position = visivel.position - origem_do_quadro
	fundo_arena.position = visivel.position - origem_do_quadro
	fundo_arena.size = visivel.size
	gramado.definir_area(Rect2(visivel.position - origem_do_quadro, visivel.size))

# A janela mudou de tamanho (rotacao, redimensionar): a area visivel muda, o retangulo seguro acompanha e tudo e refeito.
func _ao_mudar_janela() -> void:
	if not is_inside_tree():
		return
	if mundo != null:
		MundoSubViewport.ajustar_tamanho(
			mundo, mundo.variante, Vector2(SafeAreaFonte.tamanho_logico()), Quadro.area_visivel()
		)
	_ajustar_camera_e_fundo()
	_layout_pausa()
	# Sem reler a metrica: quem le o ambiente e `_ao_mudar_safe_area` (o `GameState` emite a cada `size_changed`, em qualquer variante)
	aplicar_safe_area(_insets)

# `GameState.safe_area_mudou` (emitido a cada `size_changed` da janela): le a metrica `{dpr, fator}` do ambiente (1x por mudanca de
# janela, nunca por frame) e refaz o layout. Os dois caminhos (este e `_ao_mudar_janela`, so na variante A) terminam com a
# metrica nova em qualquer ordem de chegada: `_ao_mudar_janela` reaplica a guardada e este a atualiza e reaplica.
func _ao_mudar_safe_area(insets: Dictionary) -> void:
	_metrica = fonte_metrica.call()
	# A metrica mudou: Retomar/Inicio (alvo e separacao em dp) seguem a nova, junto do HUD
	_layout_pausa()
	aplicar_safe_area(insets)

# Fonte da metrica dos controles (dp -> px logicos); vazia, vale `ControlesToqueConfig.metrica_atual`. Teste injeta uma.
var fonte_metrica: Callable = Callable()
var _metrica: Dictionary = ControlesToqueConfig.METRICA_REFERENCIA

# Debug `semderrota` (f778): a saida do jogador do ringue nao termina a luta (roteiros de smoke deterministas)
var sem_derrota: bool = false

# Valores de luta e plateia (f638). Teste injeta uma copia (duplicate) antes de entrar na arvore.
var balanceamento: Balanceamento = null

# Sorteio do lado da aposta da plateia (f642). Teste injeta um rng com seed fixa antes de entrar na arvore.
var rng: RandomNumberGenerator = null

# HUD de luta nos cantos da AREA VISIVEL (excecao registrada no adendo do ADR 0011): placa do jogador no canto sup. esq.,
# placa do rival no sup. dir., relogio pequeno no centro do topo e pausa abaixo da placa do rival. Tudo a `HUD_MARGEM` da
# borda, somado aos insets da safe area do HUD (medidos da borda da area visivel, `SafeAreaFonte.insets_hud_para`).
# A arte da pausa e desenho: a regiao de toque e o rect do no.
const HUD_LADO: float = 46.0
const HUD_MARGEM: float = 4.0
const HUD_VAO: float = 4.0
const RELOGIO_TAMANHO: Vector2 = Vector2(28.0, 20.0)
const RELOGIO_Y: float = 2.0
const CARTAO_TAMANHO: Vector2 = Vector2(200.0, 64.0)
# Entrada da faixa de K.O.: escala inicial, duracao e balanco (graus) que se apaga
const KO_ESCALA_INICIAL: float = 1.8
const KO_ENTRADA: float = 0.18
const KO_BALANCO: float = 4.0
const KO_BALANCO_PASSO: float = 0.05

# Pausa por toque (f684 T8, ADR 0010): botao por codigo com a pastilha do kit e o glifo `icone-pausa.png` (f856 T6), na regiao_pausa(); pausado, o overlay
# oferece Retomar e Inicio. So toque: nenhuma tecla (teclado inalterado).
const CENA_INICIO: String = "res://menus/MenuIniciar.tscn"
const PAUSA_CAMADA: int = 20
const PAUSA_BOTAO_LARGURA: float = 96.0
const PAUSA_BOTAO_Y: float = 64.0
const PAUSA_TEXTURA_NORMAL: Texture2D = preload("res://assets/ui/botao_hud-normal.png")
const PAUSA_TEXTURA_APERTADO: Texture2D = preload("res://assets/ui/botao_hud-apertado.png")
const PAUSA_TEXTURA_GLIFO: Texture2D = preload("res://assets/ui/icone-pausa.png")
const PAUSA_COR_VEU: Color = Color(0.0, 0.0, 0.0, 0.6)
const PAUSA_AVISO: String = "Sair perde a entrada."
# Rotulo da saida da pausa: difere do "Início" da LutaConcluida (f857 T2, decisao D3 do dono)
const PAUSA_ROTULO_SAIR: String = "Sair"
# Retomar = acao principal: mesma variacao de tema (cor/estilo) do CTA da LutaConcluida (f857 T2)
const PAUSA_VARIACAO_CTA: StringName = &"Cta"
# Glifo da pausa escurecido com a luta pausada (f857 T2, D5): o `||` pausado nao fica igual ao ativo
const PAUSA_GLIFO_COR_ATIVO: Color = Color(1.0, 1.0, 1.0, 1.0)
const PAUSA_GLIFO_COR_PAUSADO: Color = Color(0.55, 0.55, 0.55, 1.0)
# Folga transparente (px) de cada lado de `botao-normal.png`, medida no PNG (conteudo opaco de (3,3) a (43,47) em 46x50)
const PAUSA_FOLGA_TEXTURA: float = 3.0

# Clipes do kit no fim da luta (f685 T9): quem saiu do ringue perde, o outro comemora; empate = os dois parados
const CLIPE_DERROTA: String = "lose"
const CLIPE_VITORIA: String = "powerup"
const CLIPE_EMPATE: String = "idle"

var _insets: Dictionary = SafeArea.zerados()

# Pausa: nos montados por codigo no _ready. `trocar_cena` e injetavel (teste); vazio, vale `_trocar_cena`.
var botao_pausa: Panel = null
var fundo_pausa: StyleBoxTexture = null
var glifo_pausa: TextureRect = null
var overlay_pausa: Control = null
var botao_retomar: Button = null
var botao_inicio: Button = null
var aviso_entrada: Label = null
var trocar_cena: Callable = Callable()
var camada_pausa: CanvasLayer = null
var veu_pausa: ColorRect = null

# Mundo em SubViewport (f851 T5): `variante_mundo` < 0 le a chave de debug `mundo`; teste injeta uma variante antes do
# add_child. `mundo` e a montagem (null sem container). A mudanca de pai roda adiada (o pai ainda esta montando os filhos).
var variante_mundo: int = -1
# Padrao da chave unica quando nem a chave nem `variante_mundo` mandam (teste prova o estado "sem container" como padrao)
var padrao_mundo: int = MundoSubViewport.PADRAO
var mundo: MundoSubViewport.Montagem = null
# Uso do raiz em `expand` (variante A) tomado por esta luta; `_reparentando` evita devolve-lo na mudanca de pai do mundo
var _usa_raiz: bool = false
var _reparentando: bool = false

# Plateia viva (luta/Torcida.gd): as figuras de Pessoas/* reagem aos golpes e ao fim; o mestre do galo rival (Rei dos
# Galos e campanha, com folha em assets/composicao/) nasce no _ready, fora de Pessoas (a contagem dos torcedores nao muda).
var figuras_torcida: Array[FiguraTorcida] = []
var mestre: FiguraTorcida = null
## Regra do ringue da fase (`RegraRingue`); "" = nenhuma.
var regra_ringue: String = ""
## Apoio da plateia (regra `torcida`); null fora dela.
var apoio: ApoioDaTorcida = null
## Altura da faixa de aviso quando o medidor da torcida ocupa o alto.
const FAIXA_Y_COM_TORCIDA: float = 56.0
const TEXTO_ATRAVESSOU: String = "ATRAVESSOU!"
const TEXTO_ESCURO: String = "ESCURO! TONTURA SÓ NA LUZ"
var _avisou_o_escuro: bool = false
const AVISO_DO_POS_JOGO_EM: float = 4.4
const DURACAO_DO_AVISO_NOVO: float = 2.2
var _anunciou_truque_novo: bool = false
## Segundos no relogio quando a luta comeca (uma trapaca pode encurtar).
var tempo_total: int = 0
## Trapacas da Torre: o selo debaixo do relogio (null sem truque que o use).
var selo_da_trapaca: Label = null
var _placa_do_selo: CanvasItem = null
## Regra `torre`: fracao atual do raio.
var _fator_da_torre: float = 1.0
## Cena da PRORROGACAO no ar (a luta fica pausada) e a aura de quem despertou.
var cena_da_prorrogacao: Control = null
var aura: AuraDespertar = null
const TEXTO_DESPERTAR: String = "DESPERTAR! CONEXÃO 5"
const TEXTO_PREVIU: String = "PREVI!"
const TEXTO_NA_BORDA: String = "AINDA NÃO!"
const TEXTO_FENIX: String = "FÊNIX!"
const COR_DESPERTO: Color = Color(1.2, 1.08, 0.7)
const DURACAO_DO_CLARAO: float = 0.7
const TREMIDA_DO_DESPERTAR: float = 2.5
const SELO_AREA: Rect2 = Rect2(184.0, 25.0, 112.0, 14.0)
## Regra `amplificadores`: o ritmo do tranco e o desenho dele (null fora dela); a faixa "TRANCO!" sai so no primeiro
## aviso.
var amplificadores: Amplificadores = null
var palco: PalcoRingue = null
const TEXTO_TRANCO: String = "TRANCO!"
const TREMIDA_DO_TRANCO: float = 0.8
## Melhor de tres (truque `quina`): o placar dos rounds; null na luta de um round so.
var rounds: MelhorDeTres = null
var placar_dos_rounds: Label = null
const DURACAO_ENTRE_ROUNDS: float = 1.4
const PLACAR_AREA: Rect2 = Rect2(184.0, 25.0, 112.0, 14.0)
## Regra `torneio`: as lampadas da plataforma; null fora dela.
var lampadas: LampadasDoTorneio = null
## Torcedores da frente que tapariam as lampadas da arena.
const TORCEDORES_NA_FRENTE_DAS_LAMPADAS: Array[String] = ["Torcedor5", "Torcedor6"]
## Faixa das notas de atualizacao (truque `notas`); null ate a primeira.
var nota_de_versao: NotaDeVersao = null
var contador_golpes: int = 0
const CENTRO_X_TORCIDA: float = 240.0
const MESTRE_POSICAO: Vector2 = Vector2(388.0, 152.0)
## Torcedor que cede o lugar ao mestre (os dois nao cabem do lado direito sem se cobrir).
const TORCEDOR_DO_LUGAR_DO_MESTRE: String = "Torcedor3"
const MESTRE_ESCALA: float = 0.8
## Folha do retrato (160x160) com os pes no `position`: metade da largura e 122 px de altura (0,76 do quadro)
const MESTRE_OFFSET: Vector2 = Vector2(-80.0, -122.0)
const MESTRE_DIRECAO: String = "s"

func _ready() -> void:
	var variante: MundoSubViewport.Variante = MundoSubViewport.variante_atual(padrao_mundo as MundoSubViewport.Variante)
	if variante_mundo >= 0:
		variante = variante_mundo as MundoSubViewport.Variante
	# A: o raiz vai a `expand` ja aqui, para o layout abaixo partir da area visivel real (janela inteira, sem barras)
	_usa_raiz = MundoSubViewport.aplicar_raiz(get_tree().root, variante)
	if _usa_raiz:
		get_tree().root.size_changed.connect(_ao_mudar_janela)
	if variante != MundoSubViewport.Variante.OFF:
		_entrar_no_mundo.call_deferred(variante)
	# Cena desenhada no quadro (f855 T5): a raiz fica em (0,0), o (0,0) do mundo cai na origem do retangulo seguro (camera sem
	# desvio em janela 16:9) e o Fundo cobre a area visivel inteira
	_ajustar_camera_e_fundo()
	FundoWeb.aplicar(true)
	# Ordem de desenho (f685 T8): torcedor e galo (GaloVisual, z_index = y do pe na tela) dividem a mesma escala de z, entao
	# quem tem o pe mais abaixo na tela desenha por cima. O Sprite2D do torcedor tem o pe em `position`. O HUD fica em
	# z 1000 no .tscn, acima de todo y de galo possivel.
	for pessoa: Node in pessoas.get_children():
		if pessoa is Node2D:
			(pessoa as Node2D).z_index = roundi((pessoa as Node2D).position.y)
	_preparar_torcida()
	if not trocar_cena.is_valid():
		trocar_cena = _trocar_cena
	_montar_pausa()
	if not fonte_metrica.is_valid():
		fonte_metrica = ControlesToqueConfig.metrica_atual
	_metrica = fonte_metrica.call()
	hud_luta = HudLuta.new()
	# Acima do Tempo (z 1000): z igual deixaria a ordem entre os dois depender do y-sort da raiz
	hud_luta.z_index = 1001
	add_child(hud_luta)
	# Cartao de corte (grito do Canto e trena): filho do HUD, recortado ao quadro logico
	cartao = CartaoDeCena.new()
	cartao.name = "CartaoDeCena"
	hud_luta.add_child(cartao)
	cartao.visibility_changed.connect(_ao_mudar_cartao)
	# `_montar_pausa` rodou antes da leitura da metrica: o overlay refaz o layout com a metrica lida
	_layout_pausa()
	GameState.safe_area_mudou.connect(_ao_mudar_safe_area)
	# Opcoes salvas (modo do stick e canhoto): antes do 1o layout, que parte do canhoto dos controles
	var opcoes: Dictionary = SaveUsuario.le_opcoes(Dados.caminho_save)
	var modo_salvo: ControlesToqueConfig.ModoStick = opcoes["modo"]
	var canhoto_salvo: bool = opcoes["canhoto"]
	controles.aplicar_opcoes(modo_salvo, canhoto_salvo)
	aplicar_safe_area(GameState.safe_insets)

	if rng == null:
		# RNG da plateia do Global: continua entre lutas e e reproduzivel com `?seed=N`, sem consumir a RNG global; teste injeta um rng com seed fixa
		rng = Global.rng_plateia
	if balanceamento == null:
		balanceamento = Balanceamento.padrao()
	tempo = balanceamento.tempo_rinha
	# O 1o disparo do TimerAposta continua o 2.0 da cena (Ringue.tscn); so o intervalo seguinte vem do recurso
	timer_terminou.wait_time = balanceamento.tempo_ko

	_montar_mestre()
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.REI_DOS_GALOS:
		is_rei_dos_galos = true
		label_tempo.visible = false

	faixa_fim.visible = false
	label_tempo.text = ("%02d" % tempo)
	jogador.inicia(self)
	inimigo.inicia(self)
	_aplicar_fase()
	tempo_total = balanceamento.tempo_rinha
	if inimigo.truque != null:
		tempo_total = inimigo.truque.tempo_da_luta(tempo_total)
	tempo = tempo_total
	label_tempo.text = ("%02d" % tempo)
	ajuste_debug = TelaDebug.consome_ajuste_luta()
	_aplicar_ajuste_debug(ajuste_debug)
	jogador.golpe_acertou.connect(_ao_acertar_golpe)
	inimigo.golpe_acertou.connect(_ao_acertar_golpe)
	jogador.cantou.connect(_ao_cantar.bind(jogador))
	inimigo.cantou.connect(_ao_cantar.bind(inimigo))
	nome_adversario = HudLuta.nome_do_adversario(
		Global.get_tipo_luta_iniciado(), Global.luta_campanha, Global.get_nome_campeao(), inimigo.dados_galo
	)
	hud_luta.ligar(jogador, inimigo, nome_adversario)
	efeitos = EfeitosDaLuta.new()
	efeitos.name = "Efeitos"
	add_child(efeitos)
	efeitos.ligar(jogador, inimigo)
	# Leitura da luta: carga do golpe forte, tontura de cada acerto, esquiva e falta de folego, em cima dos galos
	leitura = LeituraLuta.new()
	leitura.name = "Leitura"
	add_child(leitura)
	leitura.ligar(jogador, inimigo)
	_ligar_torcida()
	if apoio != null:
		leitura.faixa_y = FAIXA_Y_COM_TORCIDA
	if rounds != null:
		leitura.faixa_y = FAIXA_Y_COM_TORCIDA
		_montar_placar_dos_rounds()
	if regra_ringue == RegraRingue.TORRE:
		leitura.faixa_y = FAIXA_Y_COM_TORCIDA
		_montar_selo()
	inimigo.previu_o_golpe.connect(_ao_prever)
	jogador.parou_na_borda.connect(_ao_parar_na_borda.bind(jogador))
	inimigo.parou_na_borda.connect(_ao_parar_na_borda.bind(inimigo))
	controles.acompanhar(jogador)
	_mostrar_surpresa()
	# Quem joga no teclado nao tem os botoes na tela para lembrar os comandos (e o tutorial ja ensina na 1a luta)
	if not controles.visible and not TutorialLuta.deve_ensinar(
		Global.get_tipo_luta_iniciado(), Global.luta_campanha, Dados.lutas_vencidas
	):
		leitura.mostrar_dica(LeituraLuta.texto_da_dica(jogador.garra_ativa))
	if not Lutador.sem_visual:
		marca = MarcaJogador.new()
		marca.name = "Marca"
		add_child(marca)
		marca.ligar(jogador)
	_iniciar_tutorial()
	# Ajuste visual de debug (cartao, Canto parado, luta congelada): so depois que efeitos e cartao existem
	if not ajuste_debug.is_empty():
		_aplicar_visual_debug.call_deferred(ajuste_debug)

	GameState.iniciar_luta(self)
	# Overlay de FPS so em build debug com a flag `fps` (`-- --fps` nativo, `?fps` web); release nao instancia nada
	FpsOverlay.montar_em(self, FpsOverlay.ligado_por_flag(OS.is_debug_build(), DebugArgs.param("fps")))
	# Flag `semderrota` (so debug): teste que injetou `sem_derrota = true` antes do _ready o mantem
	sem_derrota = sem_derrota or sem_derrota_por_flag(OS.is_debug_build(), DebugArgs.param("semderrota"))
	# Posicao por frame so existe para a ponte web de debug; fora dela nenhum custo por frame
	set_physics_process(PonteEstado.deve_publicar(OS.has_feature("web"), OS.is_debug_build()))
	# Entrada direta `--tela=hud_ko` (so debug): a luta abre ja terminada por K.O., parada para captura
	if TelaDebug.forcar_ko:
		TelaDebug.forcar_ko = false
		_forcar_ko_debug.call_deferred()

# Decisor puro da flag de debug `semderrota` (valor de `DebugArgs.param("semderrota")`: String ou null): so build debug
# com a flag presente (`--semderrota`/`?semderrota`, valor vazio vale). Release devolve false mesmo com a flag.
static func sem_derrota_por_flag(is_debug: bool, valor_flag: Variant) -> bool:
	return is_debug and valor_flag != null

# Debug: o jogador cai do ringue (K.O.); o timer de fim para para a tela nao trocar sozinha
func _forcar_ko_debug() -> void:
	_terminar_por_saida(jogador)
	timer_terminou.stop()

# Posicoes do HUD (coordenadas do raiz) para uma area visivel e os insets logicos: `placa_jogador` e `placa_rival` (Vector2,
# cantos sup. esq. e dir.), `tempo` (Rect2 centrado entre os insets), `pausa` (Rect2 abaixo da placa do rival) e `cartao`
# (Rect2 do tutorial, embaixo no centro). Funcao pura: o inset soma na borda da area visivel, nunca no retangulo seguro,
# e a borda direita vem do fim da area visivel (sem arredondar a folga do seguro).
#
# A REGIAO DE TOQUE da pausa e `max(HUD_LADO, alvo)` (alvo = 48 dp em px logicos da `metrica`). O vao entre a placa e a pausa
# e `HUD_VAO` enquanto a regiao nao cresce e vira a separacao (8 dp) quando ela cresce.
static func layout_hud(
	visivel: Rect2, insets: Dictionary, metrica: Dictionary = ControlesToqueConfig.METRICA_REFERENCIA
) -> Dictionary:
	var esq: float = float(insets.get("esq", 0))
	var topo: float = float(insets.get("topo", 0))
	var dir: float = float(insets.get("dir", 0))
	var base: float = float(insets.get("base", 0))
	var y: float = visivel.position.y + topo + HUD_MARGEM
	var borda_esq: float = visivel.position.x + esq
	var borda_dir: float = visivel.end.x - dir
	var centro_x: float = floorf((borda_esq + borda_dir) / 2.0)
	var lado: float = lado_pausa(metrica)
	var vao: float = HUD_VAO if lado <= HUD_LADO else ControlesToqueConfig.separacao_px(metrica)
	var pausa: Rect2 = Rect2(borda_dir - HUD_MARGEM - lado, y + PlacaLutador.ALTURA + vao, lado, lado)
	return {
		"placa_jogador": Vector2(borda_esq + HUD_MARGEM, y),
		"placa_rival": Vector2(borda_dir - HUD_MARGEM - PlacaLutador.LARGURA, y),
		"tempo": Rect2(Vector2(centro_x - RELOGIO_TAMANHO.x / 2.0, y + RELOGIO_Y), RELOGIO_TAMANHO),
		"pausa": pausa,
		"cartao": Rect2(
			Vector2(centro_x - CARTAO_TAMANHO.x / 2.0, visivel.end.y - base - HUD_MARGEM - CARTAO_TAMANHO.y),
			CARTAO_TAMANHO
		),
	}

# Lado da regiao de toque da pausa: nunca menor que `HUD_LADO` (46) e nunca menor que o alvo de 48 dp convertido.
static func lado_pausa(metrica: Dictionary = ControlesToqueConfig.METRICA_REFERENCIA) -> float:
	return maxf(HUD_LADO, ControlesToqueConfig.alvo_px(metrica))

# Leva o HUD aos cantos da area visivel somados aos insets (sempre recalculado, nunca acumulado). O mundo tem a origem no
# retangulo seguro, entao as placas e o Tempo (filhos do mundo) descontam essa origem; a pausa vive na camada do raiz.
func aplicar_safe_area(insets: Dictionary) -> void:
	_insets = insets
	var insets_hud: Dictionary = insets_do_hud(insets)
	var hud: Dictionary = layout_hud(Quadro.area_visivel(), insets_hud, _metrica)
	var origem_do_mundo: Vector2 = Quadro.retangulo_seguro().position
	label_tempo.position = (hud["tempo"] as Rect2).position - origem_do_mundo
	if hud_luta != null:
		hud_luta.posicionar(
			(hud["placa_jogador"] as Vector2) - origem_do_mundo,
			(hud["placa_rival"] as Vector2) - origem_do_mundo,
			(hud["cartao"] as Rect2).position - origem_do_mundo,
			Rect2((hud["tempo"] as Rect2).position - origem_do_mundo, (hud["tempo"] as Rect2).size)
		)
	# Controles de toque: o layout sai sempre dos insets (calculo sobre a base, idempotente), nunca da posicao anterior. Os mesmos
	# insets do HUD (medidos da borda da janela): `area_segura_em` ja desconta a folga entre a area visivel e o retangulo seguro,
	# e os insets do quadro (folga descontada) a descontariam 2x. Tamanhos pela metrica guardada (dp -> px logicos).
	controles.definir_metrica(_metrica)
	controles.aplicar_layout(insets_hud, controles.canhoto)
	if botao_pausa != null:
		var regiao: Rect2 = regiao_pausa()
		botao_pausa.position = regiao.position
		botao_pausa.size = regiao.size
		_centrar_glifo_pausa()

# Monta o botao de pausa (pastilha do kit, opaca como o Tempo) e o overlay Retomar/Inicio. A camada fica
# em PROCESS_MODE_ALWAYS: a luta pausa, o overlay segue vivo. O botao so aparece quando os controles de toque aparecem.
func _montar_pausa() -> void:
	var camada: CanvasLayer = CanvasLayer.new()
	camada.name = "HudPausa"
	camada.layer = PAUSA_CAMADA
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	camada_pausa = camada

	overlay_pausa = Control.new()
	overlay_pausa.name = "OverlayPausa"
	overlay_pausa.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_pausa.visible = false
	camada.add_child(overlay_pausa)
	# O veu cobre a area visivel inteira (sem barras); os botoes e o aviso ficam no retangulo seguro (`_layout_pausa`)
	veu_pausa = ColorRect.new()
	veu_pausa.color = PAUSA_COR_VEU
	veu_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_pausa.add_child(veu_pausa)
	botao_retomar = _botao_overlay("Retomar", Vector2.ZERO, PAUSA_VARIACAO_CTA)
	botao_retomar.pressed.connect(retomar)
	botao_inicio = _botao_overlay(PAUSA_ROTULO_SAIR, Vector2.ZERO)
	botao_inicio.pressed.connect(ir_para_inicio)
	# Aviso (decisao do dono): desistir perde a entrada ja debitada; nada e devolvido nem pago
	aviso_entrada = Label.new()
	aviso_entrada.name = "AvisoEntrada"
	aviso_entrada.text = PAUSA_AVISO
	aviso_entrada.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso_entrada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# So a rinha cobra entrada (SelecionarGalo); o tipo da luta nao muda durante ela, entao decide na montagem
	aviso_entrada.visible = Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA
	overlay_pausa.add_child(aviso_entrada)
	_layout_pausa()

	botao_pausa = Panel.new()
	botao_pausa.name = "BotaoPausa"
	botao_pausa.mouse_filter = Control.MOUSE_FILTER_STOP
	# Opaca (decisao do dono): a 0,45 do stick e do ataque o roxo se mistura ao fundo e parece botao desligado
	# Pastilha do kit (mesmas margens e expand do Tempo: margem 17/17/17/19, expand 3 cobre a folga do PNG); a regiao de toque e o
	# rect do no, o expand e so desenho.
	fundo_pausa = StyleBoxTexture.new()
	fundo_pausa.texture = PAUSA_TEXTURA_NORMAL
	fundo_pausa.texture_margin_left = 17.0
	fundo_pausa.texture_margin_top = 17.0
	fundo_pausa.texture_margin_right = 17.0
	fundo_pausa.texture_margin_bottom = 19.0
	fundo_pausa.expand_margin_left = 3.0
	fundo_pausa.expand_margin_top = 3.0
	fundo_pausa.expand_margin_right = 3.0
	fundo_pausa.expand_margin_bottom = 3.0
	botao_pausa.add_theme_stylebox_override("panel", fundo_pausa)
	glifo_pausa = TextureRect.new()
	glifo_pausa.name = "Glifo"
	glifo_pausa.texture = PAUSA_TEXTURA_GLIFO
	glifo_pausa.stretch_mode = TextureRect.STRETCH_KEEP
	glifo_pausa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glifo_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glifo_pausa.size = PAUSA_TEXTURA_GLIFO.get_size()
	botao_pausa.add_child(glifo_pausa)
	botao_pausa.gui_input.connect(_ao_tocar_pausa)
	# Escondido com o dedo em cima: a soltura nao chega, a pastilha volta ao normal
	botao_pausa.visibility_changed.connect(_soltar_visual_pausa)
	camada.add_child(botao_pausa)
	controles.visibility_changed.connect(_sincronizar_botao_pausa)
	_sincronizar_botao_pausa()

# Posiciona o overlay da pausa sobre a area visivel e os botoes/aviso no retangulo seguro (coordenadas do overlay = raiz menos
# a origem da area visivel). Retomar/Inicio acompanham o conteudo legado centralizado: x no centro do retangulo seguro, y do
# desenho antigo + deslocamento.
func _layout_pausa() -> void:
	var visivel: Rect2 = Quadro.area_visivel()
	var seguro: Rect2 = Quadro.retangulo_seguro()
	var origem: Vector2 = visivel.position
	overlay_pausa.position = origem
	overlay_pausa.size = visivel.size
	veu_pausa.size = visivel.size
	# f856 T5: altura = alvo (48 dp) e vao = separacao (8 dp) pela metrica guardada; reaplicados a cada layout (a metrica muda)
	var alvo: float = ControlesToqueConfig.alvo_px(_metrica)
	var separacao: float = ControlesToqueConfig.separacao_px(_metrica)
	var largura: float = maxf(PAUSA_BOTAO_LARGURA, alvo)
	botao_retomar.size = Vector2(largura, alvo)
	botao_inicio.size = Vector2(largura, alvo)
	var x: float = seguro.position.x - origem.x + (seguro.size.x - largura) / 2.0
	# y do Retomar: PAUSA_BOTAO_Y no quadro legado, acompanhando o centro do ringue (mesmo lugar de antes na tela)
	var y_do_mundo: float = PAUSA_BOTAO_Y + GeometriaRingue.centro().y - GeometriaRingue.CENTRO_LEGADO.y
	botao_retomar.position = Vector2(x, seguro.position.y + y_do_mundo - origem.y)
	# O Button cresce ate o minimo do tema (fonte): o Inicio parte do fim real do Retomar
	botao_inicio.position = Vector2(x, botao_retomar.position.y + botao_retomar.size.y + separacao)
	aviso_entrada.size = Vector2(seguro.size.x, aviso_entrada.get_minimum_size().y)
	# Acima do Retomar: abaixo do Inicio o texto passaria do quadro logico (o Button cresce ate o minimo do tema)
	aviso_entrada.position = Vector2(
		seguro.position.x - origem.x, botao_retomar.position.y - aviso_entrada.size.y - separacao
	)

# O glifo fica no tamanho nativo do PNG, centrado em px inteiro na regiao (que cresce com a metrica).
func _centrar_glifo_pausa() -> void:
	if glifo_pausa == null:
		return
	glifo_pausa.position = ((botao_pausa.size - glifo_pausa.size) / 2.0).floor()

func _soltar_visual_pausa() -> void:
	if fundo_pausa != null:
		fundo_pausa.texture = PAUSA_TEXTURA_NORMAL

func _botao_overlay(texto: String, posicao: Vector2, variacao: StringName = &"") -> Button:
	var botao: Button = Button.new()
	botao.text = texto
	# Antes de copiar os estilos: a copia parte da variacao
	botao.theme_type_variation = variacao
	botao.focus_mode = Control.FOCUS_NONE
	botao.position = posicao
	botao.size = Vector2(PAUSA_BOTAO_LARGURA, ControlesToqueConfig.alvo_px(_metrica))
	overlay_pausa.add_child(botao)
	# A textura do botao tem 3 px de folga transparente por lado: o expand desenha a pastilha no tamanho do alvo tocavel. Copia por
	# botao: o StyleBox do tema e compartilhado com todos os outros botoes do jogo.
	for estado: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var estilo: StyleBox = botao.get_theme_stylebox(estado, "Button")
		if estilo is StyleBoxTexture:
			var copia: StyleBoxTexture = estilo.duplicate() as StyleBoxTexture
			copia.expand_margin_left = PAUSA_FOLGA_TEXTURA
			copia.expand_margin_top = PAUSA_FOLGA_TEXTURA
			copia.expand_margin_right = PAUSA_FOLGA_TEXTURA
			copia.expand_margin_bottom = PAUSA_FOLGA_TEXTURA
			botao.add_theme_stylebox_override(estado, copia)
	return botao

func _sincronizar_botao_pausa() -> void:
	botao_pausa.visible = controles.visible

# So o toque (ScreenTouch pressionado) alterna a pausa: o mouse emulado do toque chegaria como segundo evento.
func _ao_tocar_pausa(evento: InputEvent) -> void:
	if not evento is InputEventScreenTouch:
		return
	if (evento as InputEventScreenTouch).pressed:
		fundo_pausa.texture = PAUSA_TEXTURA_APERTADO
		alternar_pausa()
	else:
		# Soltura (ou toque cancelado): chega mesmo com a arvore pausada e o overlay aberto
		_soltar_visual_pausa()

func alternar_pausa() -> void:
	if get_tree().paused:
		retomar()
	else:
		pausar()

# Pausar solta as acoes de toque pelo NOTIFICATION_PAUSED do ControlesToque. Luta terminada nao pausa.
func pausar() -> void:
	if terminou:
		return
	get_tree().paused = true
	overlay_pausa.visible = true
	glifo_pausa.modulate = PAUSA_GLIFO_COR_PAUSADO

func retomar() -> void:
	get_tree().paused = false
	overlay_pausa.visible = false
	glifo_pausa.modulate = PAUSA_GLIFO_COR_ATIVO

# Saida segura: despausa e volta ao menu sem Global.set_dados_luta, sem pagar e sem gravar resultado.
func ir_para_inicio() -> void:
	retomar()
	trocar_cena.call(cena_de_saida())

## Para onde a saida pela pausa leva: a tela da campanha na luta dela; senao a base do jogador.
static func cena_de_saida() -> String:
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.CAMPANHA:
		return Global.CENA_CAMPANHA
	return Global.cena_de_volta()

func _trocar_cena(destino: String) -> void:
	get_tree().change_scene_to_file(destino)

func _exit_tree() -> void:
	# Ringue liberado pausado (cena trocada, teste): a arvore nao pode ficar pausada para a proxima cena
	if _reparentando:
		# Mudanca de pai para o SubViewport do mundo: a luta segue (inclusive pausada), nada a devolver
		return
	FundoWeb.aplicar(false)
	GeometriaRingue.definir_fator_raio(1.0)
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false
	_devolver_raiz()

# Regiao da pausa: `max(HUD_LADO, alvo)` (46 na referencia) junto da borda direita da area visivel, abaixo da placa do
# rival, somada aos insets direito e de topo (`layout_hud`).
func regiao_pausa() -> Rect2:
	return layout_hud(Quadro.area_visivel(), insets_do_hud(_insets), _metrica)["pausa"] as Rect2

# Insets do HUD dentro do dicionario da safe area: o GameState poe os medidos da area visivel na chave `hud` quando diferem dos
# do quadro (janela mais larga que 16:9 sob A); sem a chave, valem os proprios insets. O HUD e os controles de toque usam estes
# (`area_segura_em` espera inset medido da borda da janela); os do quadro, de folga ja descontada, ficam para a ponte.
static func insets_do_hud(insets: Dictionary) -> Dictionary:
	var hud: Variant = insets.get("hud", null)
	return hud as Dictionary if hud is Dictionary else insets

func _physics_process(delta: float) -> void:
	_passo_do_palco(delta)
	GameState.atualizar_posicoes()

# Relogio da luta, pausa de impacto e tremida. Roda em tempo real (o hitstop para os galos, nao o relogio).
func _process(delta: float) -> void:
	if not terminou:
		if tutorial != null:
			tutorial.passar(delta)
		# A faixa do continue nao gasta o tempo da luta
		if _continue_resto > 0.0:
			_continue_resto -= delta
		else:
			duracao_luta += delta
		_aplicar_regra()
		if regra_ringue == RegraRingue.TORRE:
			_aplicar_torre(delta if _continue_resto <= 0.0 else 0.0)
		else:
			_aplicar_minuto_final()
		_atualizar_selo()
		_avisa_truque_da_carga()
		if duracao_luta >= AVISO_DO_POS_JOGO_EM:
			_anunciar_truque_novo()
		if jogador.tontura - inimigo.tontura >= VIRADA_DIFERENCA:
			jogador_esteve_atras = true
	if _pausa_impacto > 0.0:
		_pausa_impacto = maxf(_pausa_impacto - delta, 0.0)
	if _tremida_resto > 0.0:
		_tremida_resto = maxf(_tremida_resto - delta, 0.0)
		var forca_agora: float = _tremida_forca * _tremida_resto / maxf(balanceamento.tremida_duracao, 0.001)
		camera_legado.offset = Vector2(
			roundf(_rng_tremida.randf_range(-forca_agora, forca_agora)),
			roundf(_rng_tremida.randf_range(-forca_agora, forca_agora))
		)
	elif camera_legado.offset != Vector2.ZERO:
		camera_legado.offset = Vector2.ZERO

## A faixa do truque novo (pos-jogo), uma vez por luta, depois das faixas de abertura do truque original.
func _anunciar_truque_novo() -> void:
	var pos: LutaPosJogo = Global.luta_campanha as LutaPosJogo
	if _anunciou_truque_novo or pos == null or pos.aviso == "" or leitura == null:
		return
	if Global.get_tipo_luta_iniciado() != Global.tipo_luta.CAMPANHA:
		return
	_anunciou_truque_novo = leitura.faixa(pos.aviso, LeituraLuta.COR_CARGA, DURACAO_DO_AVISO_NOVO) != null


## Os galos param por um instante no acerto (hitstop): o `Lutador` consulta antes de cada tick.
func em_pausa_de_impacto() -> bool:
	return _pausa_impacto > 0.0

func _ao_acertar_golpe(alvo: Lutador, pesado: bool, _empurrao: float) -> void:
	_pausa_impacto = balanceamento.hitstop_pesado if pesado else balanceamento.hitstop_leve
	_tremida_forca = balanceamento.tremida_pesado if pesado else balanceamento.tremida_leve
	_tremida_resto = balanceamento.tremida_duracao
	_reagir_a_golpe(alvo == jogador, pesado)

# Liga cada figura de Pessoas/* a folha do proprio JSON (mesmo nome da textura). A direcao vem da regiao que a cena ja
# mostra; a fase e o indice, para o idle nao sincronizar.
func _preparar_torcida() -> void:
	var indice: int = 0
	for no: Node in pessoas.get_children():
		if not (no is FiguraTorcida):
			continue
		var figura: FiguraTorcida = no as FiguraTorcida
		if figura.texture == null:
			continue
		figura.configurar(figura.texture.resource_path.get_basename() + ".json", "", indice)
		figuras_torcida.append(figura)
		indice += 1

# Fase da luta da campanha: a arte do ringue, a regra dele e o truque do chefe. Fora da campanha, tudo no padrao.
func _aplicar_fase() -> void:
	var luta: LutaDef = Global.luta_campanha if Global.get_tipo_luta_iniciado() == Global.tipo_luta.CAMPANHA else null
	var bairro: BairroDef = Campanha.bairro_da_luta(CampanhaDef.padrao(), luta)
	# Pos-jogo: nao ha fase, a propria luta diz o ringue e a regra
	var pos: LutaPosJogo = luta as LutaPosJogo
	if bairro != null or pos != null:
		regra_ringue = pos.regra_ringue if pos != null else bairro.regra_ringue
		_vestir_ringue(pos.ringue if pos != null else bairro.ringue)
		if RegraRingue.fracao_da_luz(regra_ringue) > 0.0:
			add_child(EscuridaoRingue.new(RegraRingue.fracao_da_luz(regra_ringue)))
		if regra_ringue == RegraRingue.AMPLIFICADORES:
			amplificadores = Amplificadores.new()
			palco = PalcoRingue.new()
			palco.name = "Palco"
			add_child(palco)
			palco.montar_caixas(get_node("Ringue/RingueSprite") as Sprite2D)
		if regra_ringue == RegraRingue.TORNEIO and bairro != null:
			_montar_torneio(bairro)
	if pos != null:
		inimigo.turbinar(pos.fator_velocidade, pos.fator_forca)
		inimigo.resistencia = roundi(float(inimigo.resistencia) * pos.fator_resistencia)
	if luta != null and luta.finta_a_cada > 0.0 and inimigo.controlador is ControladorIA:
		(inimigo.controlador as ControladorIA).finta_intervalo = luta.finta_a_cada
	if luta != null and luta.truque != "":
		inimigo.truque = TruqueChefe.criar(luta.truque)
		if inimigo.truque != null:
			inimigo.truque.avisou.connect(_ao_avisar_truque)
			inimigo.truque.continuou.connect(_ao_continuar)
			inimigo.truque.anunciou.connect(_ao_anunciar_nota)
			inimigo.truque.cortou_o_relogio.connect(_ao_cortar_o_relogio)
			inimigo.truque.prorrogou.connect(_ao_prorrogar, CONNECT_DEFERRED)
			inimigo.golpe_atravessou.connect(_ao_atravessar)
			inimigo.truque.preparar(inimigo)
			inimigo.truque.semear(Global.rng_plateia.randi())
			_vestir_controlador_do_chefe()
			if inimigo.truque.em_rounds():
				rounds = MelhorDeTres.new()
				inimigo.truque.comecar_round(inimigo, 0)


## Regra `torneio`: o cansaco do Galo pesa no folego e a plataforma acende uma lampada por luta ja vencida.
func _montar_torneio(bairro: BairroDef) -> void:
	jogador.cansar(jogador.dados_galo.cansaco)
	lampadas = LampadasDoTorneio.new()
	lampadas.name = "Lampadas"
	lampadas.acesas = Campanha.progresso_do_bairro(bairro, Dados.lutas_vencidas).x
	get_node("Ringue/RingueSprite").add_child(lampadas)
	for nome: String in TORCEDORES_NA_FRENTE_DAS_LAMPADAS:
		var torcedor: Node2D = pessoas.get_node_or_null(nome) as Node2D
		if torcedor != null:
			torcedor.visible = false


func _montar_placar_dos_rounds() -> void:
	PecasUI.faixa(hud_luta, PLACAR_AREA)
	placar_dos_rounds = PecasUI.rotulo(hud_luta, "", PLACAR_AREA, HORIZONTAL_ALIGNMENT_CENTER)
	placar_dos_rounds.name = "PlacarDosRounds"
	_atualizar_placar()


func _atualizar_placar() -> void:
	if placar_dos_rounds != null:
		placar_dos_rounds.text = "VOCÊ %d x %d LAERTE" % [rounds.jogador, rounds.rival]


## Fecha o round (`vencedor`: 1 jogador, -1 rival, 0 ninguem). Devolve true quando a luta inteira acabou; senao arma o
## proximo round: os dois voltam inteiros, o relogio recomeca e o Galo do chefe troca de jeito.
func _fechar_round(vencedor_do_round: int) -> bool:
	var acabou: bool = rounds.registrar(vencedor_do_round)
	_atualizar_placar()
	if acabou:
		return true
	var centro: Vector2 = GeometriaRingue.centro()
	jogador.novo_round(centro - Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0))
	inimigo.novo_round(centro + Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0))
	jogador.rotation = 0.0
	inimigo.rotation = PI
	inimigo.set_dentro_area_controle(true)
	inimigo.truque.comecar_round(inimigo, rounds.jogados)
	duracao_luta = 0.0
	_minuto_anunciado = false
	tempo = tempo_total
	label_tempo.text = ("%02d" % tempo)
	_pausa_impacto = maxf(_pausa_impacto, DURACAO_ENTRE_ROUNDS)
	_continue_resto = DURACAO_ENTRE_ROUNDS
	timer_empate.paused = true
	get_tree().create_timer(DURACAO_ENTRE_ROUNDS).timeout.connect(func() -> void: timer_empate.paused = false)
	if leitura != null:
		leitura.faixa("ROUND %d" % rounds.round_atual())
	return false


## Regra `torcida`: o medidor comeca onde o truque do chefe mandar e muda com golpe forte e esquiva limpa.
func _ligar_torcida() -> void:
	if regra_ringue != RegraRingue.TORCIDA:
		return
	apoio = ApoioDaTorcida.new(inimigo.truque.torcida_inicial() if inimigo.truque != null else 0)
	apoio.ligar(jogador, inimigo)
	apoio.virou.connect(_ao_virar_torcida)
	hud_luta.mostrar_torcida(apoio)


## A plateia do lado que passou a ter o apoio comemora.
func _ao_virar_torcida(lado: int) -> void:
	if leitura != null:
		leitura.esconder_faixa()
	var lado_na_tela: int = Torcida.Lado.JOGADOR if lado == ApoioDaTorcida.JOGADOR else Torcida.Lado.RIVAL
	for figura: FiguraTorcida in figuras_torcida:
		if Torcida.lado_do_torcedor(figura.position.x, CENTRO_X_TORCIDA) == lado_na_tela:
			figura.reagir_golpe(true)


# Chefe de padrao fixo (continue): troca a IA, mantendo a flag de debug `iaparada`
func _vestir_controlador_do_chefe() -> void:
	var padrao: ControladorIA = inimigo.truque.criar_controlador(
		Temperamento.por_id(inimigo.dados_galo.temperamento), NivelIA.por_numero(Global.nivel_ia)
	)
	if padrao != null:
		padrao.parada = inimigo.ia_parada()
		inimigo.controlador = padrao


## O Wendel pos a ficha: a luta e o relogio congelam enquanto a faixa conta.
func _ao_continuar() -> void:
	_pausa_impacto = maxf(_pausa_impacto, DURACAO_DO_CONTINUE)
	_continue_resto = DURACAO_DO_CONTINUE
	timer_empate.paused = true
	if leitura != null:
		leitura.faixa_de_continue(DURACAO_DO_CONTINUE)
	get_tree().create_timer(DURACAO_DO_CONTINUE).timeout.connect(func() -> void: timer_empate.paused = false)


func _vestir_ringue(id: String) -> void:
	if ArteRingue.e_padrao(id):
		return
	var ladrilho: Texture2D = ArteRingue.chao(id)
	for no: Node in get_node("Chao").get_children():
		if no is Sprite2D:
			(no as Sprite2D).texture = ladrilho
	gramado.definir_textura(ladrilho)
	(get_node("Ringue/RingueSprite") as Sprite2D).texture = ArteRingue.circulo(id)
	# A faixa extra e um recorte do chao padrao: com outro chao, o gramado cobre a area inteira
	faixa_extra.visible = false


## Aviso do truque do chefe: a faixa de sempre e um tremor curto no sprite do chefe (o dono do truque).
func _ao_avisar_truque(texto: String) -> void:
	# Um aviso por vez debaixo do medidor da torcida: o ultimo ganha
	if hud_luta != null and hud_luta.torcida != null:
		hud_luta.torcida.aviso.hide()
	if leitura != null:
		leitura.faixa(texto)
	inimigo.tremer_visual(TREMOR_AVISO_PX, TREMOR_AVISO_SEGUNDOS)

## Nota de atualizacao do chefe: a faixa de changelog, criada na primeira.
func _ao_anunciar_nota(texto: String, antes: float, duracao: float) -> void:
	if hud_luta == null:
		return
	if nota_de_versao == null:
		nota_de_versao = NotaDeVersao.new()
		hud_luta.add_child(nota_de_versao)
		nota_de_versao.position = Vector2(roundf((PecasUI.QUADRO.x - NotaDeVersao.TAMANHO.x) / 2.0), NotaDeVersao.TOPO)
	if leitura != null:
		leitura.esconder_faixa()
	nota_de_versao.anunciar(texto, antes, duracao)
	inimigo.tremer_visual(TREMOR_AVISO_PX, TREMOR_AVISO_SEGUNDOS)


## Regra `amplificadores`: avanca o ritmo junto com os galos (o hitstop para os dois).
func _passo_do_palco(delta: float) -> void:
	if amplificadores == null or terminou or em_pausa_de_impacto() or _continue_resto > 0.0:
		return
	var evento: Amplificadores.Evento = amplificadores.passo(delta, [jogador, inimigo], GeometriaRingue.centro())
	if evento == Amplificadores.Evento.TRANCO:
		palco.trancar()
		_tremida_forca = balanceamento.tremida_pesado * TREMIDA_DO_TRANCO
		_tremida_resto = balanceamento.tremida_duracao
		return
	palco.mostrar_aviso(amplificadores.avisando, amplificadores.fracao_do_aviso())
	if evento == Amplificadores.Evento.AVISO and amplificadores.trancos == 0 and leitura != null:
		leitura.faixa(TEXTO_TRANCO)


## Carga do jogador a cada tick: o truque do chefe pode avisar antes do golpe que o afeta.
func _avisa_truque_da_carga() -> void:
	if inimigo.truque != null:
		inimigo.truque.ao_carga_do_rival(jogador.fracao_carga())


func _ao_atravessar(_de: Lutador) -> void:
	if leitura != null:
		var texto: String = inimigo.truque.texto_do_atravessar() if inimigo.truque != null else TEXTO_ATRAVESSOU
		leitura.soltar_texto(texto, inimigo, LeituraLuta.COR_ESQUIVA)


# Regra do ringue da fase aplicada aos dois galos (a borda de mato esconde quem entra nela).
func _aplicar_regra() -> void:
	if regra_ringue == "":
		return
	var centro: Vector2 = GeometriaRingue.centro()
	var raio: float = GeometriaRingue.raio_colisao()
	for galo: Lutador in [jogador, inimigo]:
		var distancia: float = galo.global_position.distance_to(centro)
		galo.opacidade_regra = RegraRingue.opacidade(regra_ringue, distancia, raio)
		galo.na_sombra = RegraRingue.na_sombra(regra_ringue, distancia, raio)
	if RegraRingue.fracao_da_luz(regra_ringue) > 0.0 and not _avisou_o_escuro and leitura != null:
		_avisou_o_escuro = leitura.faixa(TEXTO_ESCURO) != null


# Mestre do galo rival, em pe na beira do ringue (lado direito, acima dos controles): so com folha do campeao ou do
# adversario da campanha; sem ela nao ha mestre.
func _montar_mestre() -> void:
	var caminho: String = ""
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.REI_DOS_GALOS:
		caminho = Torcida.caminho_retrato(str(Global.get_nome_campeao()))
	elif Global.get_tipo_luta_iniciado() == Global.tipo_luta.CAMPANHA and Global.luta_campanha != null:
		# Criatura (raposa, gamba) nao tem mestre: quem fala na beira do ringue e o Fiscal
		if Global.luta_campanha.criatura:
			return
		caminho = Torcida.caminho_retrato(Global.luta_campanha.adversario)
	if caminho == "":
		return
	mestre = FiguraTorcida.new()
	mestre.name = "Mestre"
	mestre.texture = load(caminho.get_basename() + ".png") as Texture2D
	mestre.region_enabled = true
	mestre.centered = false
	mestre.offset = MESTRE_OFFSET
	mestre.scale = Vector2.ONE * MESTRE_ESCALA
	mestre.position = MESTRE_POSICAO
	mestre.z_index = roundi(MESTRE_POSICAO.y)
	mestre.configurar(caminho, MESTRE_DIRECAO, 0)
	add_child(mestre)
	var cede: Node2D = pessoas.get_node_or_null(TORCEDOR_DO_LUGAR_DO_MESTRE) as Node2D
	if cede != null:
		cede.visible = false

# Golpe que acertou: uns torcedores comemoram (todos no pesado), e o mestre comemora se o galo dele acertou.
func _reagir_a_golpe(rival_acertou: bool, pesado: bool) -> void:
	for i: int in figuras_torcida.size():
		figuras_torcida[i].reagir_golpe(Torcida.comemora_no_golpe(i, pesado, contador_golpes))
	contador_golpes += 1
	if mestre != null:
		mestre.tocar(Torcida.clipe_do_mestre_no_golpe(rival_acertou), false)

# Fim por K.O. ou tempo: a plateia do lado do vencedor comemora em laco; a outra metade vaia ou fica triste.
func _reagir_ao_fim() -> void:
	var vencedor: int = Torcida.Vencedor.EMPATE
	if resultado_luta == Global.resultado.GANHOU:
		vencedor = Torcida.Vencedor.JOGADOR
	elif resultado_luta == Global.resultado.PERDEU:
		vencedor = Torcida.Vencedor.RIVAL
	for i: int in figuras_torcida.size():
		var figura: FiguraTorcida = figuras_torcida[i]
		var lado: int = Torcida.lado_do_torcedor(figura.position.x, CENTRO_X_TORCIDA)
		figura.reagir_fim(Torcida.clipe_do_fim(i, lado, vencedor))
	if mestre != null:
		mestre.reagir_fim(Torcida.clipe_do_mestre_no_fim(vencedor))

## Feitos de estilo da luta, para a gorjeta da torcida (`RegrasLuta.fracao_gorjeta`) e o resultado da Conexao.
func feitos() -> Dictionary:
	return {
		"vitoria": resultado_luta == Global.resultado.GANHOU,
		"duracao": duracao_luta,
		"virada": jogador_esteve_atras,
		"pesados": jogador.pesados_acertados,
		"esquivas": jogador.esquivas_boas,
		"gosto": jogador.gosto,
		"feitos_do_gosto": jogador.feitos_do_gosto(),
		"saiu_do_ringue": _fim_por_saida and resultado_luta == Global.resultado.GANHOU,
		"canto": jogador.canto_usado,
		"pela_trena": pela_trena,
	}


## Trena do Fiscal no fim do tempo: 1 se o jogador leva, -1 se o rival, 0 sem decisao (empate).
func _sentido_da_trena() -> int:
	var centro: Vector2 = GeometriaRingue.centro()
	return GeometriaRingue.decide_trena(
		jogador.tontura,
		inimigo.tontura,
		jogador.global_position.distance_to(centro),
		inimigo.global_position.distance_to(centro),
		balanceamento
	)


## Minuto final: o raio encolhe no fim da luta (`GeometriaRingue.fator_minuto_final`); o aviso sai uma vez. A borda
## desenhada e o shape de saida acompanham o mesmo fator.
func _aplicar_minuto_final() -> void:
	# Rei dos Galos nao tem relogio nem fim por tempo (`_on_TimerAposta_timeout`): sem minuto final, o ringue fica inteiro
	if is_rei_dos_galos:
		return
	var total: float = float(balanceamento.tempo_rinha)
	var fator: float = GeometriaRingue.fator_minuto_final(duracao_luta, total, balanceamento)
	if not _minuto_anunciado and duracao_luta >= total - balanceamento.minuto_final_segundos:
		_minuto_anunciado = true
		if leitura != null:
			leitura.faixa(TEXTO_MINUTO_FINAL)
	_encolher_ringue(fator)


## Regra `torre`: o circulo encolhe aos poucos, no ritmo da trapaca; depois do Despertar a casa para de mexer.
func _aplicar_torre(delta: float) -> void:
	if not jogador.despertou:
		var ritmo: float = inimigo.truque.ritmo_do_encolhimento() if inimigo.truque != null else 1.0
		_fator_da_torre = RegraRingue.encolher(_fator_da_torre, delta, ritmo)
	_encolher_ringue(_fator_da_torre)


func _encolher_ringue(fator: float) -> void:
	if is_equal_approx(fator, GeometriaRingue.fator_raio()):
		return
	GeometriaRingue.definir_fator_raio(fator)
	var arena: Node2D = get_node("Ringue/AreaRingue") as Node2D
	var arte: Node2D = get_node("Ringue/RingueSprite") as Node2D
	arena.scale = Vector2.ONE * fator
	arte.scale = Vector2.ONE * fator
	# A arte encolhe a partir do centro do limite fisico (o mesmo do `AreaRingue`), nao do proprio ponto de apoio
	arte.position = arena.position + DESLOCAMENTO_DA_ARTE * fator


func _montar_selo() -> void:
	_placa_do_selo = PecasUI.faixa(hud_luta, SELO_AREA)
	selo_da_trapaca = PecasUI.rotulo(hud_luta, "", SELO_AREA, HORIZONTAL_ALIGNMENT_CENTER)
	selo_da_trapaca.name = "SeloDaTrapaca"
	_atualizar_selo()


func _atualizar_selo() -> void:
	if selo_da_trapaca == null:
		return
	var texto: String = inimigo.truque.selo() if inimigo.truque != null else ""
	selo_da_trapaca.text = texto
	selo_da_trapaca.visible = texto != ""
	_placa_do_selo.visible = texto != ""


func _ao_cortar_o_relogio(segundos: int) -> void:
	tempo = maxi(tempo - segundos, 1)
	label_tempo.text = ("%02d" % tempo)


func _ao_prever(_de: Lutador) -> void:
	if leitura != null:
		leitura.soltar_texto(TEXTO_PREVIU, inimigo, LeituraLuta.COR_ESQUIVA)


func _ao_parar_na_borda(galo: Lutador) -> void:
	if leitura != null:
		var fenix: bool = galo.valor_do_dom(Dom.TONTURA_NA_BORDA) < 1.0
		leitura.soltar_texto(TEXTO_FENIX if fenix else TEXTO_NA_BORDA, galo, LeituraLuta.COR_CARGA)


## Dom Ovo azul: a surpresa sorteada aparece na faixa antes de a luta andar (a do jogador tem a vez).
func _mostrar_surpresa() -> void:
	for galo: Lutador in [jogador, inimigo]:
		if galo.valor_do_dom(Dom.OVO_AZUL) > 0.0:
			var surpresa: String = Dom.texto_da_surpresa(galo.atributo_sorteado)
			var dom: String = Dom.nome(galo.dados_galo.raca)
			leitura.faixa("%s: %s!" % [dom, surpresa], LeituraLuta.COR_ESQUIVA, DURACAO_DO_AVISO_NOVO)
			return


## PRORROGACAO: a luta para, a cena da prateleira 13 toca por cima e o Despertar vem quando ela acaba. Sem falas
## (luta fora da campanha, teste) o Despertar vem na hora.
func _ao_prorrogar() -> void:
	if terminou or cena_da_prorrogacao != null or jogador.despertou:
		return
	var luta: LutaDef = Global.luta_campanha
	if luta == null or luta.falas_prorrogacao.is_empty():
		despertar()
		return
	_pausa_impacto = 0.0
	Global.falas_pendentes = luta.falas_prorrogacao
	Global.fundo_falas = "cofre"
	Global.cena_apos_falas = ""
	var cena: Control = (load(Global.CENA_DIALOGO) as PackedScene).instantiate() as Control
	cena.set("trocar_cena", _fechar_prorrogacao)
	cena.position = Quadro.retangulo_seguro().position
	cena_da_prorrogacao = cena
	get_tree().paused = true
	camada_toque.visible = false
	botao_pausa.visible = false
	camada_pausa.add_child(cena)


func _fechar_prorrogacao(_destino: String) -> void:
	if cena_da_prorrogacao != null:
		cena_da_prorrogacao.queue_free()
		cena_da_prorrogacao = null
	get_tree().paused = false
	camada_toque.visible = true
	_sincronizar_botao_pausa()
	GameState.iniciar_luta(self)
	despertar()


## O segundo tempo do chefe final: os dois voltam as posicoes, o relogio recomeca e o Galo do jogador desperta.
func despertar() -> void:
	if terminou or inimigo.truque == null or jogador.despertou:
		return
	var centro: Vector2 = GeometriaRingue.centro()
	inimigo.truque.despertar(inimigo)
	jogador.reposicionar(centro - Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0))
	inimigo.reposicionar(centro + Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0))
	jogador.rotation = 0.0
	inimigo.rotation = PI
	inimigo.set_dentro_area_controle(true)
	tempo = balanceamento.tempo_rinha
	label_tempo.text = ("%02d" % tempo)
	_tremida_forca = balanceamento.tremida_pesado * TREMIDA_DO_DESPERTAR
	_tremida_resto = balanceamento.tremida_duracao * TREMIDA_DO_DESPERTAR
	_pausa_impacto = maxf(_pausa_impacto, DURACAO_DO_CLARAO)
	if jogador.visual != null:
		jogador.visual.modulate = Color(COR_DESPERTO, jogador.visual.modulate.a)
		jogador.sincronizar_visual()
		inimigo.sincronizar_visual()
	aura = AuraDespertar.new()
	aura.name = "Aura"
	aura.galo = jogador
	aura.z_index = 1
	add_child(aura)
	_clarao()
	if leitura != null:
		leitura.faixa(TEXTO_DESPERTAR, LeituraLuta.COR_CARGA, 2.0)
	for figura: FiguraTorcida in figuras_torcida:
		figura.reagir_golpe(true)


func _clarao() -> void:
	if Lutador.sem_visual:
		return
	var clarao: ColorRect = ColorRect.new()
	clarao.name = "Clarao"
	clarao.color = Color(1.0, 0.97, 0.8, 0.9)
	clarao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var visivel: Rect2 = Quadro.area_visivel()
	clarao.position = visivel.position
	clarao.size = visivel.size
	camada_pausa.add_child(clarao)
	var apaga: Tween = clarao.create_tween()
	apaga.tween_property(clarao, "color:a", 0.0, DURACAO_DO_CLARAO)
	apaga.tween_callback(clarao.queue_free)


## Feitos do Canto: o grito (`Canto.grito`) sai em letra grande num cartao de corte com o retrato de quem grita; a luta
## congela enquanto ele aparece (`Canto.CONGELA`, o mesmo tempo do cartao).
func _ao_cantar(id: String, quem: Lutador) -> void:
	_pausa_impacto = maxf(_pausa_impacto, Canto.CONGELA)
	if cartao != null:
		cartao.mostrar(
			_retrato_de_quem_canta(quem), _grito_de_quem_canta(id, quem), ApresentacaoCanto.DURACAO_CARTAO_GRITO, quem == jogador
		)


## Grito do cartao: o Tiao berra pelo Galo do jogador (as comidas sao dele); o rival grita so o nome do Canto.
func _grito_de_quem_canta(id: String, quem: Lutador) -> String:
	if quem == jogador:
		var grito: String = Canto.grito(id, rng.randi(), true)
		# Desperto, quem grita e a cidade inteira
		return "TODOS: " + grito if jogador.despertou else grito
	return Canto.nome(id).to_upper() + "!"


## Retrato (quadro falando) de quem canta: o Tiao no canto do jogador; o adversario da luta, ou o retrato do galo quando
## ele nao tem folha. Null quando nao ha arte (o cartao segue sem retrato).
func _retrato_de_quem_canta(quem: Lutador) -> Texture2D:
	if quem == jogador:
		var folha_tiao: Texture2D = load(ApresentacaoCanto.CAMINHO_RETRATO_JOGADOR) as Texture2D
		return Retratos.quadro(folha_tiao, ApresentacaoCanto.QUADRO_FALANDO) if folha_tiao != null else null
	var folha_rival: Texture2D = Retratos.folha_do_adversario(nome_adversario)
	if folha_rival != null:
		return Retratos.quadro(folha_rival, ApresentacaoCanto.QUADRO_FALANDO)
	return PlacaLutador.retrato_de(inimigo.dados_galo)


## Debug (`TelaDebug.ajuste_luta`, so build debug): o relogio comeca `decorrido` s adiante, a Garra do jogador comeca
## cheia, o rival fica parado e o jogador pode ser posto no centro (trena decidida pela distancia). Vazio nao faz nada.
func _aplicar_ajuste_debug(ajuste: Dictionary) -> void:
	if ajuste.is_empty():
		return
	if ajuste.has("decorrido"):
		var decorrido: float = float(ajuste["decorrido"])
		duracao_luta = decorrido
		tempo = tempo_total - int(decorrido)
		label_tempo.text = ("%02d" % tempo)
	if bool(ajuste.get("garra_cheia", false)) and jogador.garra_ativa:
		jogador.garra = Canto.GARRA_MAXIMA
	if bool(ajuste.get("ia_parada", false)) and inimigo.controlador is ControladorIA:
		(inimigo.controlador as ControladorIA).parada = true
	if ajuste.has("jogador_no_centro"):
		jogador.position = GeometriaRingue.centro() - Vector2(float(ajuste["jogador_no_centro"]), 0.0)

## Com o cartao do grito ou da trena na tela a luta esta congelada: os botoes de toque nao servem e cobririam a frase
## (a camada de toque e desenhada por cima do HUD). Somem enquanto o cartao estiver visivel.
func _ao_mudar_cartao() -> void:
	if cartao != null:
		camada_toque.visible = not cartao.visible


## Ajuste visual de debug (`TelaDebug`, so build debug): o cartao do grito ou da trena fica seguro na posicao final, o
## efeito do Canto para parado no meio, e por fim a luta congela (nada mais anda nem sai de cena) para o print.
func _aplicar_visual_debug(ajuste: Dictionary) -> void:
	if ajuste.has("grito") and cartao != null:
		var quem: Lutador = jogador if str(ajuste["grito"]) == "jogador" else inimigo
		_ao_cantar(str(ajuste["canto_id"]), quem)
		cartao.segurar()
	if bool(ajuste.get("mostra_trena", false)) and cartao != null:
		_mostrar_decisao_da_trena(1)
		cartao.segurar()
	if bool(ajuste.get("segura_canto", false)):
		_segura_canto()
	if apoio != null and ajuste.has("torcida"):
		apoio.valor = int(ajuste["torcida"])
		apoio.aplicar(jogador, inimigo)
		hud_luta.torcida.atualizar()
	if apoio != null and bool(ajuste.get("torcida_virou", false)):
		# Do rival para o jogador, com o aviso parado na tela
		apoio.valor = 0
		apoio._ultimo_lado = ApoioDaTorcida.RIVAL
		apoio.feito(ApoioDaTorcida.JOGADOR)
		apoio.aplicar(jogador, inimigo)
		hud_luta.torcida.segurar_aviso()
	if bool(ajuste.get("lag", false)) and inimigo.truque != null:
		inimigo.truque.avisou.emit(TruqueChefe.Lag.TEXTO)
		_segura_faixa()
	if bool(ajuste.get("fantasia_balanca", false)) and inimigo.truque != null:
		inimigo.truque.ao_carga_do_rival(1.0)
		_segura_faixa()
	if bool(ajuste.get("rival_no_centro", false)):
		var do_rival: float = float(ajuste.get("rival_x", ajuste.get("jogador_no_centro", 0.0)))
		inimigo.position = GeometriaRingue.centro() + Vector2(do_rival, 0.0)
		jogador.rotation = 0.0
		inimigo.rotation = PI
		# A regra do ringue vale para a posicao nova mesmo com a luta congelada
		_aplicar_regra()
		jogador.sincronizar_visual()
		inimigo.sincronizar_visual()
	if bool(ajuste.get("sem_cabeca", false)) and inimigo.truque != null:
		inimigo.truque.avisou.emit(TruqueChefe.SemCabeca.TEXTO)
		_segura_faixa()
	if bool(ajuste.get("quina", false)) and rounds != null:
		inimigo.truque.avisou.emit((inimigo.truque as TruqueChefe.Quina).texto_do_round(0))
		_segura_faixa()
	if bool(ajuste.get("continue", false)) and inimigo.truque != null:
		inimigo.position = GeometriaRingue.centro() + Vector2(GeometriaRingue.raio_colisao() + 8.0, 0.0)
		inimigo.truque.segura_saida(inimigo, GeometriaRingue.centro())
		_segura_continue()
	if ajuste.has("tranco") and amplificadores != null:
		_segura_tranco(bool(ajuste["tranco"]))
	if bool(ajuste.get("nota_de_versao", false)) and inimigo.truque != null:
		inimigo.truque.anunciou.emit(str(TruqueChefe.Notas.FIXAS[0]["texto"]), 0.0, TruqueChefe.Notas.DURACAO)
		nota_de_versao.set_process(false)
	if bool(ajuste.get("trapaca", false)) and inimigo.truque != null:
		# O primeiro passo liga a trapaca e a anuncia (a luta congelada nao anda sozinha)
		inimigo.truque.ao_passo(inimigo, TruqueChefe.Trapaca.AVISA_EM + 0.1)
		_atualizar_selo()
		_segura_faixa()
	if bool(ajuste.get("prorrogacao", false)) and inimigo.truque != null:
		inimigo.truque.acabou_o_tempo(inimigo)
	if ajuste.has("despertar"):
		_segura_despertar(str(ajuste["despertar"]) == "instante")
	if bool(ajuste.get("faixa_pos", false)):
		_anunciar_truque_novo()
		_segura_faixa()
	if bool(ajuste.get("encostar", false)):
		_encostar_galos()
	if bool(ajuste.get("marca_texto", false)):
		_ciclar_marca_e_texto()
	if bool(ajuste.get("congela", false)):
		_congela_luta()


## Debug: o jogador avanca ate a fisica acusar o rival, e a dupla volta a ficar centrada no ringue.
func _encostar_galos() -> void:
	# Parados: o contato empurra um galo para longe do outro, e o print quer os dois colados
	for galo: Lutador in [jogador, inimigo]:
		galo.set_physics_process(false)
	# O servidor de fisica so ve a posicao nova do rival no passo seguinte
	await get_tree().physics_frame
	jogador.move_and_collide(inimigo.global_position - jogador.global_position)
	var desvio: Vector2 = GeometriaRingue.centro() - (jogador.position + inimigo.position) * 0.5
	for galo: Lutador in [jogador, inimigo]:
		galo.position += desvio
		galo.sincronizar_visual()
		# Sem o passo de fisica, o desenho nao acompanha sozinho a direcao do corpo
		if galo.visual != null:
			galo.visual.girar(GaloVisual.yaw_do_angulo(galo.global_rotation))
			galo.visual.avancar(0.0)
			galo.visual.renderizar_de_novo()


## Debug: o texto de golpe dura 1,1 s e a marca 4 s; reemitidos neste ciclo, sobra um intervalo so com a marca.
func _ciclar_marca_e_texto() -> void:
	var ciclo: Timer = Timer.new()
	ciclo.name = "CicloMarcaTexto"
	ciclo.wait_time = CICLO_DA_PROVA_DE_TEXTO
	ciclo.autostart = true
	ciclo.timeout.connect(_emitir_marca_e_texto)
	add_child(ciclo)
	_emitir_marca_e_texto()


func _emitir_marca_e_texto() -> void:
	if terminou or leitura == null:
		return
	leitura.soltar_texto(TEXTO_DA_PROVA, jogador, LeituraLuta.COR_ACERTO)
	if marca != null:
		marca.mostrar()


## Debug: o Despertar. No instante, o clarao e a faixa param no meio; depois dele, so a faixa (com o modelo de erro).
func _segura_despertar(no_instante: bool) -> void:
	despertar()
	for galo: Lutador in [jogador, inimigo]:
		if galo.visual != null:
			galo._aplicar_truque_no_visual()
			galo.visual.girar(GaloVisual.yaw_do_angulo(galo.global_rotation))
			galo.visual.avancar(0.0)
	_atualizar_selo()
	# O modelo do chefe acabou de ser trocado e o ringue esta parado: pede o quadro dele outra vez
	for _quadro: int in 2:
		await get_tree().process_frame
	for galo: Lutador in [jogador, inimigo]:
		if galo.visual != null:
			galo.visual.renderizar_de_novo()
	if not no_instante:
		_segura_faixa()
		return
	await get_tree().create_timer(0.5).timeout
	if leitura != null:
		leitura.process_mode = Node.PROCESS_MODE_DISABLED
	var clarao: Node = camada_pausa.get_node_or_null("Clarao")
	if clarao != null:
		clarao.process_mode = Node.PROCESS_MODE_DISABLED


## Debug: o palco parado no meio do aviso (com a faixa "TRANCO!") ou logo depois do tranco.
func _segura_tranco(no_tranco: bool) -> void:
	amplificadores.relogio = amplificadores.proximo - (0.0 if no_tranco else Amplificadores.AVISO * 0.45)
	_passo_do_palco(0.0)
	if no_tranco:
		palco.onda = PalcoRingue.DURACAO_DA_ONDA * 0.6
	else:
		_segura_faixa()
	palco.set_process(false)
	palco.tremer()
	palco.queue_redraw()


## Debug: a faixa do continue assenta e para no meio da contagem.
func _segura_continue() -> void:
	await get_tree().create_timer(0.9).timeout
	if leitura != null:
		leitura.process_mode = Node.PROCESS_MODE_DISABLED


## Debug: espera a faixa de aviso assentar no tamanho normal e a para ali (o tween dela e do proprio rotulo).
func _segura_faixa() -> void:
	await get_tree().create_timer(0.4).timeout
	if leitura != null:
		leitura.process_mode = Node.PROCESS_MODE_DISABLED


## Canto do jogador parado no meio da execucao (o temperamento do alvo escolhe o Canto): entra na execucao sem andar, o
## cartao do grito sai, e o laco (rasante atras, espelho na postura) ou o pisao/rajada ficam no quadro em que pararam.
func _segura_canto() -> void:
	jogador._iniciar_canto()
	if cartao != null:
		cartao.avancar(ApresentacaoCanto.DURACAO_CARTAO_GRITO)
	jogador.velocidade = Vector2.from_angle(jogador.rotation) * Canto.RASANTE_VELOCIDADE
	jogador._passo_canto(0.0)
	if efeitos == null:
		return
	efeitos.atualizar()
	if jogador.canto_id == Canto.PISAO:
		efeitos._canto_pisou(jogador)
	elif jogador.canto_id == Canto.RAJADA:
		efeitos._canto_bicou(1, jogador)


## Para a luta por inteiro (Ringue, galos e efeitos), inclusive os efeitos ja criados: o quadro fica como esta.
func _congela_luta() -> void:
	# O visual dos galos so acompanha o corpo no fisico: antes de congelar, o desenho vai para onde o corpo esta
	jogador.sincronizar_visual()
	inimigo.sincronizar_visual()
	set_process(false)
	set_physics_process(false)
	jogador.set_physics_process(false)
	inimigo.set_physics_process(false)
	if efeitos != null:
		efeitos.set_process(false)
		for filho: Node in efeitos.get_children():
			filho.set_process(false)


## Cartao da trena: o Fiscal Galdino (quadro falando) e o texto da decisao, antes do clipe de vitoria ou derrota.
func _mostrar_decisao_da_trena(sentido: int) -> void:
	if cartao == null:
		return
	var folha_fiscal: Texture2D = Retratos.folha(ApresentacaoCanto.NOME_FISCAL)
	var retrato: Texture2D = Retratos.quadro(folha_fiscal, ApresentacaoCanto.QUADRO_FALANDO) if folha_fiscal != null else null
	var quem: String = "VOCÊ, MAIS PERTO DO CENTRO" if sentido > 0 else "RIVAL, MAIS PERTO DO CENTRO"
	cartao.mostrar(retrato, TEXTO_FISCAL % quem, ApresentacaoCanto.DURACAO_CARTAO_TRENA, sentido > 0)


## Primeira luta guiada: liga os cartoes, o que o jogador faz e o ritmo da IA.
func _iniciar_tutorial() -> void:
	if not TutorialLuta.deve_ensinar(Global.get_tipo_luta_iniciado(), Global.luta_campanha, Dados.lutas_vencidas):
		return
	tutorial = TutorialLuta.new()
	_ia_parada_por_flag = inimigo.ia_parada()
	jogador.golpe_acertou.connect(_tutorial_golpe)
	jogador.esquiva_iniciada.connect(tutorial.esquivou)
	tutorial.passo_mudou.connect(_aplicar_passo_do_tutorial)
	_aplicar_passo_do_tutorial(tutorial.passo)

func _tutorial_golpe(_alvo: Lutador, pesado: bool, _empurrao: float) -> void:
	tutorial.golpe_acertado(pesado)

func _aplicar_passo_do_tutorial(passo: TutorialLuta.Passo) -> void:
	hud_luta.cartao.mostrar(passo)
	var ia: ControladorIA = inimigo.controlador as ControladorIA
	if ia != null:
		# A flag de debug `iaparada` continua valendo depois do tutorial
		ia.parada = _ia_parada_por_flag or tutorial.ia_parada()
		ia.fator_intervalo = tutorial.fator_intervalo_ia()

# Entrada da faixa de K.O.: cai grande, assenta e balanca.
func _animar_faixa_fim() -> void:
	faixa_fim.visible = true
	faixa_fim.scale = Vector2.ONE * KO_ESCALA_INICIAL
	faixa_fim.rotation = 0.0
	var entrada: Tween = faixa_fim.create_tween()
	entrada.tween_property(faixa_fim, "scale", Vector2.ONE, KO_ENTRADA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for graus: float in [KO_BALANCO, -KO_BALANCO / 2.0, KO_BALANCO / 4.0, 0.0]:
		entrada.tween_property(faixa_fim, "rotation", deg_to_rad(graus), KO_BALANCO_PASSO)

func _on_saiu_do_ringue(area: Area2D) -> void:
	# Ringue sendo liberado na troca de cena: area_exited dispara com o Timer ja fora da arvore
	if not is_inside_tree() or not timer_terminou.is_inside_tree():
		return

	# Debug `semderrota` (f778): a saida do jogador nao termina a luta; a do adversario e o tempo seguem como sempre
	var galo: Node = area.get_parent()
	if galo == jogador and marca != null:
		marca.mostrar()
	if sem_derrota and galo == jogador:
		return
	# Truque do chefe: o continue segura a primeira saida
	if galo == inimigo and inimigo.truque != null and not terminou:
		if inimigo.truque.segura_saida(inimigo, GeometriaRingue.centro()):
			return
	if galo in [jogador, inimigo]:
		if rounds != null and not terminou:
			# No intervalo ninguem perde outro round
			if _continue_resto > 0.0 or not _fechar_round(1 if galo == inimigo else -1):
				return
		_terminar_por_saida(galo)

# Fim por K.O.: quem saiu do ringue perde, o outro comemora
func _terminar_por_saida(quem_saiu: Node) -> void:
	terminou = true
	_fim_por_saida = true

	para_timers()

	inimigo.set_terminou(terminou)
	jogador.set_terminou(terminou)
	controles.set_terminou(terminou)

	if quem_saiu == jogador:
		resultado_luta = Global.resultado.PERDEU
		jogador.fim_de_luta(CLIPE_DERROTA)
		inimigo.fim_de_luta(CLIPE_VITORIA)
	else:
		resultado_luta = Global.resultado.GANHOU
		jogador.fim_de_luta(CLIPE_VITORIA)
		inimigo.fim_de_luta(CLIPE_DERROTA)
	_reagir_ao_fim()

	efeitos.saiu(quem_saiu as Lutador)
	_animar_faixa_fim()
	# Fim por K.O.: so a faixa; placas, cartao do tutorial e Tempo saem
	if hud_luta != null:
		hud_luta.visible = false
	label_tempo.visible = false
	timer_terminou.start(balanceamento.tempo_ko)

func para_timers() -> void:
	timer_aposta.stop()
	timer_empate.stop()

func get_inimigo() -> Inimigo:
	return inimigo

func get_jogador() -> Jogador:
	return jogador

func _on_saiu_limite_ia(area: Area2D) -> void:
	if area.get_parent() == inimigo:
		inimigo.set_dentro_area_controle(false)

func _on_entrou_limite_ia(area: Area2D) -> void:
	if area.get_parent() == inimigo:
		inimigo.set_dentro_area_controle(true)

func _on_timeout() -> void:
	if terminou or is_rei_dos_galos:
		return

	tempo -= 1
	label_tempo.text = ("%02d" % tempo)

	if tempo <= 0:
		# PRORROGACAO: a casa nao deixa o tempo acabar
		if inimigo.truque != null and inimigo.truque.acabou_o_tempo(inimigo):
			tempo = 0
			label_tempo.text = ("%02d" % tempo)
			return
		# Melhor de tres: o tempo fecha o round (a trena decide) e a luta so acaba com o placar
		if rounds != null and not _fechar_round(_sentido_da_trena()):
			return
		terminou = true

		para_timers()

		inimigo.set_terminou(terminou)
		jogador.set_terminou(terminou)
		controles.set_terminou(terminou)
		resultado_luta = Global.resultado.EMPATE
		pela_trena = false
		var sentido: int = rounds.vencedor() if rounds != null else _sentido_da_trena()
		if sentido != 0:
			# A trena do Fiscal decide a luta que deu empate na tontura: vence quem esta mais perto do centro
			pela_trena = true
			resultado_luta = Global.resultado.GANHOU if sentido > 0 else Global.resultado.PERDEU
			_mostrar_decisao_da_trena(sentido)
		var clipe_do_jogador: String = CLIPE_EMPATE
		var clipe_do_rival: String = CLIPE_EMPATE
		if pela_trena:
			clipe_do_jogador = CLIPE_VITORIA if resultado_luta == Global.resultado.GANHOU else CLIPE_DERROTA
			clipe_do_rival = CLIPE_DERROTA if resultado_luta == Global.resultado.GANHOU else CLIPE_VITORIA
		jogador.fim_de_luta(clipe_do_jogador)
		inimigo.fim_de_luta(clipe_do_rival)
		_reagir_ao_fim()
		# "K.O!" so no fim por K.O. (hud_ko, f770): empate por tempo nao mostra o letreiro
		timer_terminou.start(balanceamento.tempo_ko)

func _on_Jogador_foi_atacado() -> void:
	ataques_recebidos_jogador += 1

func _on_Inimigo_foi_atacado() -> void:
	ataques_recebidos_inimigo += 1

func _on_TimerAposta_timeout() -> void:
	if terminou or is_rei_dos_galos:
		return

	var b: Balanceamento = balanceamento
	timer_aposta.wait_time = randf_range(b.intervalo_aposta_min, b.intervalo_aposta_max)

	# Intervalo e valor seguem na RNG global; so o lado da aposta usa `rng` (reproduzivel pela rng da plateia)
	var valor: float = randf_range(b.aposta_plateia_min, b.aposta_plateia_max)
	if ApostaPlateia.lado(ataques_recebidos_jogador, ataques_recebidos_inimigo, rng) == ApostaPlateia.Lado.GALO:
		pote.adiciona_aposta_galo(valor)
	else:
		pote.adiciona_aposta_adv(valor)

func _on_TimerTerminou_timeout() -> void:
	trocar_cena.call(prepara_destino())

# Decide o destino do fim da luta e aplica os efeitos (dados da luta, avanco do campeao) sem trocar de cena (testavel).
# Rei dos Galos: vencer o campeao != 4 avanca o campeao aqui, antes de abrir ReiDosGalos.
func prepara_destino() -> String:
	const CENA_RESULTADO: String = "res://menus/LutaConcluida.tscn"
	# Toda luta termina sem registro guardado: o da anterior nao pode impedir o desta (derrota no Rei)
	Global.conexao_da_luta = {}
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA:
		Global.set_dados_luta(resultado_luta, pote.get_total_aposta())
		Global.feitos_luta = feitos()
		return CENA_RESULTADO
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.CAMPANHA:
		Global.set_dados_luta(resultado_luta, pote.get_total_aposta())
		Global.feitos_luta = feitos()
		return CENA_RESULTADO
	if resultado_luta == Global.resultado.PERDEU:
		Global.set_dados_luta(resultado_luta, 0)
		return CENA_RESULTADO
	if Global.get_campeao() == 4:
		Global.set_dados_luta(Global.resultado.REI_DOS_GALOS, 0)
		return CENA_RESULTADO
	_registra_conexao_intermediaria()
	Global.proximo_campeao()
	return "res://menus/ReiDosGalos.tscn"

## Luta intermediaria do Rei dos Galos que segue (vitoria ou empate) vai direto a proxima (sem `LutaConcluida`): a
## Conexao soma aqui, uma vez, como luta normal. `Global.conexao_da_luta` fica zerado para a ultima registrar a sua.
func _registra_conexao_intermediaria() -> void:
	var galo: Galo = Global.get_galo_selecionado()
	if galo == null:
		return
	var gosto: Dictionary = LUTA_CONCLUIDA.gosto_da_luta(galo, feitos())
	Dados.registra_conexao_da_luta(galo, resultado_luta == Global.resultado.GANHOU, int(gosto["feitos"]))
