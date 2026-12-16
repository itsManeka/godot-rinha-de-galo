extends CharacterBody2D

class_name Inimigo

var dados_galo : Galo = null

var ACELERACAO: float = Balanceamento.padrao().aceleracao
# Fora do Balanceamento: o _ready sobrescreve com a velocidade do galo (dados_galo).
var VELOCIDADE_MAXIMA: int = 70
var FRICCAO: float = Balanceamento.padrao().friccao
var FREIO_AO_SER_ATACADO: float = Balanceamento.padrao().freio_ao_ser_atacado

# Relogio do ataque (0,5 s + ataque_finalizado). O visual (GaloVisual) e o clipe `attack` seguem esse relogio.
const DURACAO_ATAQUE: float = 0.5

@onready var animacao: AnimationPlayer = $AnimationPlayer
@onready var timer_atacar: Timer = $TimerAtacar
@onready var timer_troca_estado: Timer = $TimerTrocaEstado
@onready var timer_perambular: Timer = $TimerPerambular

signal foi_atacado

enum {
	ATAQUE,
	ATACADO,
	PARADO,
	BUSCAR,
	PERAMBULAR
}

var resistencia: int = 0
var forca: int = 0
var velocidade: Vector2 = Vector2.ZERO
var ringue: Ringue = null
var jogador : Jogador = null
var estado: int = BUSCAR
var entrou_area_jogador: bool = false
var destino_perambular: Vector2 = Vector2.ZERO
var dentro_da_area: bool = true

var terminou : bool = false

# Flag de debug `iaparada` (f778 T10): o adversario nao inicia nada (nem anda, nem ataca); recuo, dano e K.O. seguem.
var ia_parada: bool = false
# Costura de teste: valor cru da flag (o que `DebugArgs.param` devolveria) e `is_debug`, injetados antes do _ready.
var _flag_ia_injetada: bool = false
var _is_debug_injetado: bool = true
var _valor_flag_injetado: Variant = null

# Visual do galo (f685 T7): top_level, logo nao gira com o corpo (look_at) nem herda o scale da colisao.
var visual: GaloVisual = null

# Clipe de fim de luta (vazio = luta em curso)
var _clipe_fim: String = ""

## Clipe do kit para cada estado da IA (ATACADO mostra idle: o hurt e do E3).
static func clipe_do_estado(estado_ia: int) -> String:
	match estado_ia:
		ATAQUE:
			return "attack"
		BUSCAR, PERAMBULAR:
			return "walk"
	return "idle"

func _ready() -> void:
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.REI_DOS_GALOS:
		dados_galo = Global.get_galo_inimigo()
	else:
		dados_galo = GaloManager.get_galo_aleatorio_normal()

	# O tamanho vai so nos shapes (padrao do Jogador): a raiz fica com scale ONE e a colisao efetiva e a do HEAD.
	var tamanho: Vector2 = Vector2(dados_galo.get_tamanho(), dados_galo.get_tamanho())
	$Corpo.scale = tamanho
	$AreaColisao.scale = tamanho
	$AreaLimite.scale = tamanho
	VELOCIDADE_MAXIMA = dados_galo.get_velocidade_maxima()
	forca = dados_galo.get_forca()
	resistencia = dados_galo.get_resistencia()

	if _flag_ia_injetada:
		ia_parada = ia_parada_por_flag(_is_debug_injetado, _valor_flag_injetado)
	else:
		ia_parada = ia_parada_por_flag(OS.is_debug_build(), DebugArgs.param("iaparada"))

	visual = GaloVisual.new()
	visual.top_level = true
	visual.configurar(dados_galo)
	add_child(visual)
	_atualizar_visual(0.0)

# So desenho: posicao projetada, yaw e clipe. Nao toca a fisica nem o RNG.
func _process(delta: float) -> void:
	_atualizar_visual(delta)

func _atualizar_visual(delta: float) -> void:
	if visual == null:
		return
	visual.posicionar(global_position)
	visual.girar(GaloVisual.yaw_do_angulo(rotation))
	# Fim de luta: o clipe de fim substitui o mapa estado->clipe e toca ate o ultimo quadro
	var clipe: String = clipe_do_estado(estado) if _clipe_fim == "" else _clipe_fim
	visual.tocar(clipe)
	var passo: float = delta
	if clipe == "attack":
		passo = delta * GaloVisual.escala_tempo_ataque(visual.duracao("attack"), DURACAO_ATAQUE)
	visual.avancar(passo)

# Decisor puro da flag de debug `iaparada` (valor de `DebugArgs.param("iaparada")`: String ou null): so build debug com
# a flag presente (valor vazio vale). Release devolve false mesmo com a flag.
static func ia_parada_por_flag(is_debug: bool, valor_flag: Variant) -> bool:
	return is_debug and valor_flag != null

# Teste: injeta `is_debug` e o valor cru da flag; vale so se chamado antes de entrar na arvore (o _ready le).
func configurar_flag_ia_parada(is_debug: bool, valor_flag: Variant) -> void:
	_flag_ia_injetada = true
	_is_debug_injetado = is_debug
	_valor_flag_injetado = valor_flag

func inicia(_ringue : Ringue) -> void:
	ringue = _ringue
	jogador = ringue.get_jogador()

	troca_estado([BUSCAR, PARADO, PERAMBULAR])

func get_forca() -> int:
	return forca

func _physics_process(delta: float) -> void:
	if terminou:
		return

	if jogador:
		look_at(jogador.global_position)

	# IA parada: BUSCAR e PERAMBULAR (movimento iniciado pela IA) viram PARADO; o recuo do ATACADO segue igual.
	var estado_ia: int = estado
	if ia_parada and (estado == BUSCAR or estado == PERAMBULAR):
		estado_ia = PARADO

	match estado_ia:
		ATACADO:
			if not processa_recebeu_ataque(delta):
				return

		PARADO:
			animacao.play("parado")

			velocidade = velocidade.move_toward(Vector2.ZERO, FRICCAO * delta)
			set_velocity(velocidade)
			move_and_slide()
			velocidade = velocity

		BUSCAR:
			animacao.play("andando")

			var direcao: Vector2 = global_position.direction_to(jogador.global_position)
			velocidade = velocidade.move_toward(direcao * VELOCIDADE_MAXIMA, ACELERACAO * delta)
			set_velocity(velocidade)
			move_and_slide()
			velocidade = velocity

		PERAMBULAR:
			animacao.play("andando")

			var direcao: Vector2 = global_position.direction_to(destino_perambular)
			velocidade = velocidade.move_toward(direcao * VELOCIDADE_MAXIMA, ACELERACAO * delta)
			set_velocity(velocidade)
			move_and_slide()
			velocidade = velocity

			if chegou_ao_destino(global_position, destino_perambular, Balanceamento.padrao().perambular_chegada):
				atualiza_perambular()

# Chegada por distancia minima (estrito <): a igualdade exata de float nunca dispara com o move_and_slide.
static func chegou_ao_destino(pos: Vector2, destino: Vector2, limiar: float) -> bool:
	return pos.distance_to(destino) < limiar

func processa_recebeu_ataque(delta: float) -> bool:
	velocidade = velocidade.move_toward(Vector2.ZERO, FREIO_AO_SER_ATACADO * delta)
	set_velocity(velocidade)
	move_and_slide()
	velocidade = velocity

	if velocidade == Vector2.ZERO:
		troca_estado([BUSCAR, PARADO, PERAMBULAR])
	else:
		return false

	return true

func troca_estado(estados: Array) -> void:
	if ia_parada:
		estado = PARADO
	elif dentro_da_area:
		estados.shuffle()
		estado = estados.pop_front()
	else:
		estado = PERAMBULAR

	if estado == PERAMBULAR:
		atualiza_perambular()

	var bal: Balanceamento = Balanceamento.padrao()
	timer_troca_estado.start(randf_range(bal.troca_de_estado_min, bal.troca_de_estado_max))

func recebeu_ataque() -> void:
	emit_signal("foi_atacado")

	estado = ATACADO
	var direction: Vector2 = (jogador.get_transform().origin - get_transform().origin).normalized()
	velocidade = -direction * (jogador.get_forca() - resistencia)

func ataque_finalizado() -> void:
	if !dentro_da_area:
		troca_estado([PERAMBULAR])
	else:
		troca_estado([BUSCAR, PERAMBULAR, PARADO])

func _on_area_entered(_area: Area2D) -> void:
	entrou_area_jogador = true
	if ia_parada:
		return

	timer_atacar.start(Balanceamento.padrao().atacar)

func _on_area_exited(_area: Area2D) -> void:
	entrou_area_jogador = false

func _on_TimerAtacar_timeout() -> void:
	if estado == ATACADO or ia_parada:
		return

	estado = ATAQUE
	animacao.play("ataque")
	if visual != null and _clipe_fim == "":
		visual.tocar("attack")
	jogador.recebeu_ataque()

func _on_TimerTrocaEstado_timeout() -> void:
	if not estado in [ATACADO, ATAQUE]:
		troca_estado([BUSCAR, PERAMBULAR, PARADO])

func _on_TimerPerambular_timeout() -> void:
	atualiza_perambular()

func atualiza_perambular() -> void:
	var bal: Balanceamento = Balanceamento.padrao()
	timer_perambular.start(randf_range(bal.perambular_min, bal.perambular_max))
	if dentro_da_area:
		var area: Rect2 = GeometriaRingue.limites_perambular()
		destino_perambular = Vector2(randf_range(area.position.x, area.end.x),
									 randf_range(area.position.y, area.end.y))
	else:
		#centro do ringue
		var retorno: Rect2 = GeometriaRingue.limites_retorno()
		destino_perambular = Vector2(randf_range(retorno.position.x, retorno.end.x),
									 randf_range(retorno.position.y, retorno.end.y))

func _on_TimerControleRingue_timeout() -> void:
	if not dentro_da_area:
		atualiza_perambular()

func set_dentro_area_controle(dentro : bool) -> void:
	dentro_da_area = dentro
	if !dentro_da_area and not ia_parada:
		estado = PERAMBULAR
		atualiza_perambular()

func set_terminou(b: bool) -> void:
	terminou = b

## Fim de luta (f685 T9): fixa o clipe de fim (`lose`, `powerup` ou `idle` no empate); o _process o mantem no lugar do
## mapa estado->clipe e o visual segue avancando ate o ultimo quadro.
func fim_de_luta(clipe: String) -> void:
	_clipe_fim = clipe
	if visual != null:
		visual.tocar(clipe)
