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
@onready var controles: ControlesToque = $ControlesToque

var tempo: int = 0  # valor real vem do Balanceamento no _ready
var terminou : bool = false
var resultado_luta: Variant = null

var ataques_recebidos_jogador: int = 0
var ataques_recebidos_inimigo: int = 0

var is_rei_dos_galos: bool = false

# Valores de luta e plateia (f638). Teste injeta uma copia (duplicate) antes de entrar na arvore.
var balanceamento: Balanceamento = null

# Sorteio do lado da aposta da plateia (f642). Teste injeta um rng com seed fixa antes de entrar na arvore.
var rng: RandomNumberGenerator = null

# Folga da area da pausa (f681) a esquerda do Tempo: 24x24 logicos a 4 px dele (ADR 0007, decisao 6)
const PAUSA_LADO: float = 24.0
const PAUSA_FOLGA: float = 4.0

# Clipes do kit no fim da luta (f685 T9): quem saiu do ringue perde, o outro comemora; empate = os dois parados
const CLIPE_DERROTA: String = "lose"
const CLIPE_VITORIA: String = "powerup"
const CLIPE_EMPATE: String = "idle"

# Posicao do HUD no .tscn (sem safe area); o deslocamento e sempre calculado sobre ela, nunca acumulado
var _base_tempo: Vector2 = Vector2.ZERO
var _base_apostas: Vector2 = Vector2.ZERO
var _insets: Dictionary = SafeArea.zerados()

func _ready() -> void:
	# Ordem de desenho (f685 T8): torcedor e galo (GaloVisual, z_index = y do pe na tela) dividem a mesma escala de z, entao
	# quem tem o pe mais abaixo na tela desenha por cima. O Sprite2D do torcedor tem o pe em `position`. O HUD fica em
	# z 1000 no .tscn, acima de todo y de galo possivel.
	for pessoa: Node in pessoas.get_children():
		if pessoa is Node2D:
			(pessoa as Node2D).z_index = roundi((pessoa as Node2D).position.y)
	_base_tempo = label_tempo.position
	_base_apostas = aposta.position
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
	# Overlay de FPS so em build debug (release nao instancia nada); nao captura toque
	FpsOverlay.montar_em(self, OS.is_debug_build())
	# Posicao por frame so existe para a ponte web de debug; fora dela nenhum custo por frame
	set_physics_process(PonteEstado.deve_publicar(OS.has_feature("web"), OS.is_debug_build()))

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

# Regiao livre reservada a pausa: relativa ao Tempo deslocado (28 a 4 px a esquerda dele), de topo a topo + 24
func regiao_pausa() -> Rect2:
	var topo: float = float(_insets.get("topo", 0))
	return Rect2(
		label_tempo.position.x - PAUSA_LADO - PAUSA_FOLGA, topo, PAUSA_LADO, PAUSA_LADO
	)

func _physics_process(_delta: float) -> void:
	GameState.atualizar_posicoes()

func _on_saiu_do_ringue(area: Area2D) -> void:
	# Ringue sendo liberado na troca de cena: area_exited dispara com o Timer ja fora da arvore
	if not is_inside_tree() or not timer_terminou.is_inside_tree():
		return

	if area.get_parent() in [jogador, inimigo]:
		terminou = true

		para_timers()

		inimigo.set_terminou(terminou)
		jogador.set_terminou(terminou)
		controles.set_terminou(terminou)

		if area.get_parent() == jogador:
			resultado_luta = Global.resultado.PERDEU
			jogador.fim_de_luta(CLIPE_DERROTA)
			inimigo.fim_de_luta(CLIPE_VITORIA)
		else:
			resultado_luta = Global.resultado.GANHOU
			jogador.fim_de_luta(CLIPE_VITORIA)
			inimigo.fim_de_luta(CLIPE_DERROTA)

		label_fim.visible = true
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
		label_fim.visible = true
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
