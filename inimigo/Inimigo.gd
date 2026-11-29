extends CharacterBody2D

class_name Inimigo

var dados_galo : Galo = null

var ACELERACAO: int = 500
var VELOCIDADE_MAXIMA: int = 70
var FRICCAO: int = 500

@onready var sprite: Sprite2D = $Sprite2D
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

func _ready() -> void:
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.REI_DOS_GALOS:
		dados_galo = Global.get_galo_inimigo()
	else:
		dados_galo = GaloManager.get_galo_aleatorio_normal()

	sprite.texture = dados_galo.get_sprite()
	scale.x = dados_galo.get_tamanho()
	scale.y = dados_galo.get_tamanho()
	VELOCIDADE_MAXIMA = dados_galo.get_velocidade_maxima()
	forca = dados_galo.get_forca()
	resistencia = dados_galo.get_resistencia()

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

	match estado:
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

			if global_position == destino_perambular:
				atualiza_perambular()

func processa_recebeu_ataque(delta: float) -> bool:
	velocidade = velocidade.move_toward(Vector2.ZERO, 200 * delta)
	set_velocity(velocidade)
	move_and_slide()
	velocidade = velocity

	if velocidade == Vector2.ZERO:
		troca_estado([BUSCAR, PARADO, PERAMBULAR])
	else:
		return false

	return true

func troca_estado(estados: Array) -> void:
	if dentro_da_area:
		estados.shuffle()
		estado = estados.pop_front()
	else:
		estado = PERAMBULAR

	if estado == PERAMBULAR:
		atualiza_perambular()

	timer_troca_estado.start(randf_range(0.2, 0.7))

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

	timer_atacar.start(0.1)

func _on_area_exited(_area: Area2D) -> void:
	entrou_area_jogador = false

func _on_TimerAtacar_timeout() -> void:
	if estado == ATACADO:
		return

	estado = ATAQUE
	animacao.play("ataque")
	jogador.recebeu_ataque()

func _on_TimerTrocaEstado_timeout() -> void:
	if not estado in [ATACADO, ATAQUE]:
		troca_estado([BUSCAR, PERAMBULAR, PARADO])

func _on_TimerPerambular_timeout() -> void:
	atualiza_perambular()

func atualiza_perambular() -> void:
	timer_perambular.start(randf_range(0.5, 4))
	if dentro_da_area:
		destino_perambular = Vector2(randf_range(0, ProjectSettings.get_setting("display/window/size/viewport_width")),
									 randf_range(0, ProjectSettings.get_setting("display/window/size/viewport_height")))
	else:
		#centro do ringue
		destino_perambular = Vector2(randf_range(92, 225),
									 randf_range(50, 125))

func _on_TimerControleRingue_timeout() -> void:
	if not dentro_da_area:
		atualiza_perambular()

func set_dentro_area_controle(dentro : bool) -> void:
	dentro_da_area = dentro
	if !dentro_da_area:
		estado = PERAMBULAR
		atualiza_perambular()

func set_terminou(b: bool) -> void:
	terminou = b
