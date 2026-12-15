extends Node2D

class_name Ringue

@onready var jogador: Jogador = $Jogador
@onready var inimigo: Inimigo = $Inimigo
@onready var label_tempo: Label = $Tempo
@onready var aposta: Control = $Apostas
@onready var timer_aposta: Timer = $TimerAposta
@onready var timer_terminou: Timer = $TimerTerminou
@onready var label_fim: Label = $Fim
@onready var pessoas: Node2D = $Pessoas
@onready var timer_empate: Timer = $Timer
@onready var controles: ControlesToque = $CamadaToque/ControlesToque
@onready var camera_legado: Camera2D = $Camera
@onready var fundo_arena: ColorRect = $Fundo

var tempo: int = 0  # valor real vem do Balanceamento no _ready
var terminou : bool = false
var resultado_luta: Variant = null

var ataques_recebidos_jogador: int = 0
var ataques_recebidos_inimigo: int = 0

var is_rei_dos_galos: bool = false

# Move o Ringue (com a camera de centralizacao) para o SubViewport do mundo; CamadaToque e HudPausa (CanvasLayers) vao para
# o pai do container, fora do mundo (ADR 0006 clausula 7). Os filhos do Ringue nao mudam de caminho. O wrapper e liberado
# quando o Ringue sai da arvore (troca de cena, teste).
func _entrar_no_mundo(variante: MundoSubViewport.Variante) -> void:
	var pai: Node = get_parent()
	if pai == null or mundo != null or not is_inside_tree():
		return
	var janela: Vector2 = Vector2(SafeAreaFonte.tamanho_janela())
	var quadro: Vector2 = Vector2(SafeAreaFonte.tamanho_logico())
	var montagem: MundoSubViewport.Montagem = MundoSubViewport.criar(variante, janela, quadro)
	var indice: int = get_index()
	montagem.stretch_anterior = MundoSubViewport.aplicar_raiz(get_tree().root, variante)
	pai.remove_child(self)
	montagem.mundo.add_child(self)
	for camada: CanvasLayer in [$CamadaToque as CanvasLayer, camada_pausa]:
		remove_child(camada)
		camada.owner = null
		montagem.raiz.add_child(camada)
	pai.add_child(montagem.raiz)
	pai.move_child(montagem.raiz, indice)
	mundo = montagem
	tree_exited.connect(_liberar_mundo)

func _liberar_mundo() -> void:
	if mundo != null:
		var arvore: SceneTree = Engine.get_main_loop() as SceneTree
		MundoSubViewport.restaurar_raiz(arvore.root, mundo.stretch_anterior)
	if mundo != null and is_instance_valid(mundo.raiz):
		mundo.raiz.queue_free()
	mundo = null

# Debug `semderrota` (f778): a saida do jogador do ringue nao termina a luta (roteiros de smoke deterministas)
var sem_derrota: bool = false

# Valores de luta e plateia (f638). Teste injeta uma copia (duplicate) antes de entrar na arvore.
var balanceamento: Balanceamento = null

# Sorteio do lado da aposta da plateia (f642). Teste injeta um rng com seed fixa antes de entrar na arvore.
var rng: RandomNumberGenerator = null

# Area da pausa (f681): 24x24 logicos, a 68 px da borda direita do quadro (ADR 0007, decisao 6); fixa, nao acompanha o
# Tempo (f770). Fica na borda do quadro, nao do conteudo legado centralizado: o polegar alcanca a borda fisica.
const PAUSA_LADO: float = 24.0
const PAUSA_MARGEM_DIREITA: float = 68.0

# Pausa por toque (f684 T8, ADR 0010): botao plano por codigo (sem arte do kit), na regiao_pausa(); pausado, o overlay
# oferece Retomar e Inicio. So toque: nenhuma tecla (teclado inalterado).
const CENA_INICIO: String = "res://menus/MenuIniciar.tscn"
const PAUSA_CAMADA: int = 20
const PAUSA_BOTAO_LARGURA: float = 96.0
const PAUSA_BOTAO_Y: float = 64.0
const PAUSA_COR_BOTAO: Color = Color(0.85, 0.85, 0.85)
const PAUSA_COR_GLIFO: Color = Color(0.1, 0.1, 0.1)
const PAUSA_COR_VEU: Color = Color(0.0, 0.0, 0.0, 0.6)
const PAUSA_AVISO: String = "Sair perde a entrada."

# Clipes do kit no fim da luta (f685 T9): quem saiu do ringue perde, o outro comemora; empate = os dois parados
const CLIPE_DERROTA: String = "lose"
const CLIPE_VITORIA: String = "powerup"
const CLIPE_EMPATE: String = "idle"

# Posicao do HUD no .tscn (sem safe area); o deslocamento e sempre calculado sobre ela, nunca acumulado
var _base_tempo: Vector2 = Vector2.ZERO
var _base_apostas: Vector2 = Vector2.ZERO
var _insets: Dictionary = SafeArea.zerados()

# Pausa: nos montados por codigo no _ready. `trocar_cena` e injetavel (teste); vazio, vale `_trocar_cena`.
var botao_pausa: Panel = null
var overlay_pausa: Control = null
var botao_retomar: Button = null
var botao_inicio: Button = null
var aviso_entrada: Label = null
var trocar_cena: Callable = Callable()
var camada_pausa: CanvasLayer = null

# Mundo em SubViewport (f851 T5): `variante_mundo` < 0 le a chave de debug `mundo`; teste injeta uma variante antes do
# add_child. `mundo` e a montagem (null sem container). A mudanca de pai roda adiada (o pai ainda esta montando os filhos).
var variante_mundo: int = -1
var mundo: MundoSubViewport.Montagem = null

func _ready() -> void:
	var variante: MundoSubViewport.Variante = MundoSubViewport.variante_atual()
	if variante_mundo >= 0:
		variante = variante_mundo as MundoSubViewport.Variante
	if variante != MundoSubViewport.Variante.OFF:
		_entrar_no_mundo.call_deferred(variante)
	# Layout provisorio (f851 T3): a raiz fica em (0,0); a camera centraliza o mundo 320x180 no quadro e o Fundo o cobre
	LayoutLegado.ajustar_camera(camera_legado)
	LayoutLegado.ajustar_fundo(fundo_arena)
	# Ordem de desenho (f685 T8): torcedor e galo (GaloVisual, z_index = y do pe na tela) dividem a mesma escala de z, entao
	# quem tem o pe mais abaixo na tela desenha por cima. O Sprite2D do torcedor tem o pe em `position`. O HUD fica em
	# z 1000 no .tscn, acima de todo y de galo possivel.
	for pessoa: Node in pessoas.get_children():
		if pessoa is Node2D:
			(pessoa as Node2D).z_index = roundi((pessoa as Node2D).position.y)
	_base_tempo = label_tempo.position
	_base_apostas = aposta.position
	if not trocar_cena.is_valid():
		trocar_cena = _trocar_cena
	_montar_pausa()
	GameState.safe_area_mudou.connect(aplicar_safe_area)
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

	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.REI_DOS_GALOS:
		is_rei_dos_galos = true
		pessoas.visible = false
		aposta.visible = false
		label_tempo.visible = false

	label_fim.visible = false
	label_tempo.text = ("%02d" % tempo)
	jogador.inicia(self)
	inimigo.inicia(self)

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

# Desloca o HUD para dentro da area segura (insets logicos). Apostas: +esq, +topo; Tempo: -dir, +topo. A base nao move.
func aplicar_safe_area(insets: Dictionary) -> void:
	_insets = insets
	var esq: float = float(insets.get("esq", 0))
	var topo: float = float(insets.get("topo", 0))
	var dir: float = float(insets.get("dir", 0))
	aposta.position = _base_apostas + Vector2(esq, topo)
	label_tempo.position = _base_tempo + Vector2(-dir, topo)
	# Controles de toque: o layout sai sempre dos insets (calculo sobre a base, idempotente), nunca da posicao anterior
	controles.aplicar_layout(insets, controles.canhoto)
	if botao_pausa != null:
		var regiao: Rect2 = regiao_pausa()
		botao_pausa.position = regiao.position
		botao_pausa.size = regiao.size

# Monta o botao de pausa (forma plana semitransparente, como stick e ataque) e o overlay Retomar/Inicio. A camada fica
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
	var quadro: Vector2 = ControlesToqueConfig.logico()
	overlay_pausa.size = quadro
	overlay_pausa.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay_pausa.visible = false
	camada.add_child(overlay_pausa)
	var veu: ColorRect = ColorRect.new()
	veu.color = PAUSA_COR_VEU
	veu.size = quadro
	veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_pausa.add_child(veu)
	# Retomar/Inicio acompanham o conteudo legado centralizado: x no centro do quadro, y do desenho antigo + deslocamento
	var x: float = (quadro.x - PAUSA_BOTAO_LARGURA) / 2.0
	botao_retomar = _botao_overlay("Retomar", Vector2(x, PAUSA_BOTAO_Y + LayoutLegado.deslocamento().y))
	botao_retomar.pressed.connect(retomar)
	# O Button cresce ate o minimo do tema (fonte): o Inicio parte do fim real do Retomar
	var y_inicio: float = botao_retomar.position.y + botao_retomar.size.y + ControlesToqueConfig.SEPARACAO
	botao_inicio = _botao_overlay("Início", Vector2(x, y_inicio))
	botao_inicio.pressed.connect(ir_para_inicio)
	# Aviso (decisao do dono): desistir perde a entrada ja debitada; nada e devolvido nem pago
	aviso_entrada = Label.new()
	aviso_entrada.name = "AvisoEntrada"
	aviso_entrada.text = PAUSA_AVISO
	aviso_entrada.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso_entrada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aviso_entrada.size = Vector2(quadro.x, aviso_entrada.get_minimum_size().y)
	# Acima do Retomar: abaixo do Inicio o texto passaria do quadro logico (o Button cresce ate o minimo do tema)
	aviso_entrada.position = Vector2(0.0, botao_retomar.position.y - aviso_entrada.size.y - ControlesToqueConfig.SEPARACAO)
	overlay_pausa.add_child(aviso_entrada)

	botao_pausa = Panel.new()
	botao_pausa.name = "BotaoPausa"
	botao_pausa.mouse_filter = Control.MOUSE_FILTER_STOP
	botao_pausa.modulate = Color(1.0, 1.0, 1.0, ControlesToqueAparencia.OPACIDADE_PADRAO)
	var fundo: StyleBoxFlat = StyleBoxFlat.new()
	fundo.bg_color = PAUSA_COR_BOTAO
	botao_pausa.add_theme_stylebox_override("panel", fundo)
	for deslocamento: float in [8.0, 14.0]:
		var barra: ColorRect = ColorRect.new()
		barra.color = PAUSA_COR_GLIFO
		barra.position = Vector2(deslocamento, 6.0)
		barra.size = Vector2(3.0, 12.0)
		barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		botao_pausa.add_child(barra)
	botao_pausa.gui_input.connect(_ao_tocar_pausa)
	camada.add_child(botao_pausa)
	controles.visibility_changed.connect(_sincronizar_botao_pausa)
	_sincronizar_botao_pausa()

func _botao_overlay(texto: String, posicao: Vector2) -> Button:
	var botao: Button = Button.new()
	botao.text = texto
	botao.focus_mode = Control.FOCUS_NONE
	botao.position = posicao
	botao.size = Vector2(PAUSA_BOTAO_LARGURA, ControlesToqueConfig.ALVO)
	overlay_pausa.add_child(botao)
	return botao

func _sincronizar_botao_pausa() -> void:
	botao_pausa.visible = controles.visible

# So o toque (ScreenTouch pressionado) alterna a pausa: o mouse emulado do toque chegaria como segundo evento.
func _ao_tocar_pausa(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed:
		alternar_pausa()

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

func retomar() -> void:
	get_tree().paused = false
	overlay_pausa.visible = false

# Saida segura: despausa e volta ao menu sem Global.set_dados_luta, sem pagar e sem gravar resultado.
func ir_para_inicio() -> void:
	retomar()
	trocar_cena.call(CENA_INICIO)

func _trocar_cena(destino: String) -> void:
	get_tree().change_scene_to_file(destino)

func _exit_tree() -> void:
	# Ringue liberado pausado (cena trocada, teste): a arvore nao pode ficar pausada para a proxima cena
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false

# Regiao livre reservada a pausa: a `PAUSA_MARGEM_DIREITA` da borda direita do quadro, deslocada so pelo inset direito;
# independe da posicao do Tempo. Vai de topo a topo + 24.
func regiao_pausa() -> Rect2:
	var topo: float = float(_insets.get("topo", 0))
	var dir: float = float(_insets.get("dir", 0))
	return Rect2(ControlesToqueConfig.logico().x - PAUSA_MARGEM_DIREITA - dir, topo, PAUSA_LADO, PAUSA_LADO)

func _physics_process(_delta: float) -> void:
	GameState.atualizar_posicoes()

func _on_saiu_do_ringue(area: Area2D) -> void:
	# Ringue sendo liberado na troca de cena: area_exited dispara com o Timer ja fora da arvore
	if not is_inside_tree() or not timer_terminou.is_inside_tree():
		return

	# Debug `semderrota` (f778): a saida do jogador nao termina a luta; a do adversario e o tempo seguem como sempre
	var galo: Node = area.get_parent()
	if sem_derrota and galo == jogador:
		return
	if galo in [jogador, inimigo]:
		_terminar_por_saida(galo)

# Fim por K.O.: quem saiu do ringue perde, o outro comemora
func _terminar_por_saida(quem_saiu: Node) -> void:
	terminou = true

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

	label_fim.visible = true
	# hud_ko (f770): so o letreiro no fim por K.O.; placa de Apostas e Tempo saem
	aposta.visible = false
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
		terminou = true

		para_timers()

		inimigo.set_terminou(terminou)
		jogador.set_terminou(terminou)
		controles.set_terminou(terminou)
		resultado_luta = Global.resultado.EMPATE
		jogador.fim_de_luta(CLIPE_EMPATE)
		inimigo.fim_de_luta(CLIPE_EMPATE)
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
		aposta.adiciona_aposta_galo(valor)
	else:
		aposta.adiciona_aposta_adv(valor)

func _on_TimerTerminou_timeout() -> void:
	get_tree().change_scene_to_file(prepara_destino())

# Decide o destino do fim da luta e aplica os efeitos (dados da luta, avanco do campeao) sem trocar de cena (testavel).
# Rei dos Galos: vencer o campeao != 4 avanca o campeao aqui, antes de abrir ReiDosGalos.
func prepara_destino() -> String:
	const CENA_RESULTADO: String = "res://menus/LutaConcluida.tscn"
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA:
		Global.set_dados_luta(resultado_luta, aposta.get_total_aposta())
		return CENA_RESULTADO
	if resultado_luta == Global.resultado.PERDEU:
		Global.set_dados_luta(resultado_luta, 0)
		return CENA_RESULTADO
	if Global.get_campeao() == 4:
		Global.set_dados_luta(Global.resultado.REI_DOS_GALOS, 0)
		return CENA_RESULTADO
	Global.proximo_campeao()
	return "res://menus/ReiDosGalos.tscn"
