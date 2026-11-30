extends CharacterBody2D

class_name Jogador

var dados_galo : Galo = null

var ACELERACAO: float = Balanceamento.padrao().aceleracao
# Fora do Balanceamento: o _ready sobrescreve com a velocidade do galo (dados_galo).
var VELOCIDADE_MAXIMA: int = 80
var FRICCAO: float = Balanceamento.padrao().friccao
var FREIO_AO_SER_ATACADO: float = Balanceamento.padrao().freio_ao_ser_atacado

var resistencia: int = 0
var forca: int = 0
var velocidade: Vector2 = Vector2.ZERO

var terminou : bool = false

# Ataques iniciados pelo jogador (tecla `ataque`); so a ponte de estado le
var ataques_iniciados: int = 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var animacao: AnimationPlayer = $AnimationPlayer

signal foi_atacado

enum {
	MOVIMENTO,
	ATAQUE,
	ATACADO
}

var estado: int = MOVIMENTO
var entrou_area_inimigo: bool = false

var ringue: Ringue = null
var inimigo: Inimigo = null

func _ready() -> void:
	dados_galo = Global.get_galo_selecionado()
	sprite.texture = dados_galo.get_sprite()
	scale.x = dados_galo.get_tamanho()
	scale.y = dados_galo.get_tamanho()
	VELOCIDADE_MAXIMA = dados_galo.get_velocidade_maxima()
	forca = dados_galo.get_forca()
	resistencia = dados_galo.get_resistencia()

func inicia(_ringue: Ringue) -> void:
	ringue = _ringue
	inimigo = ringue.get_inimigo()

func get_forca() -> int:
	return forca

func _physics_process(delta: float) -> void:
	if terminou:
		return

	if inimigo:
		look_at(inimigo.global_position)

	match estado:
		MOVIMENTO:
			movimento(delta)

		ATAQUE:
			ataque()

		ATACADO:
			atacado(delta)

func atacado(delta: float) -> void:
	velocidade = velocidade.move_toward(Vector2.ZERO, FREIO_AO_SER_ATACADO * delta)
	set_velocity(velocidade)
	move_and_slide()
	velocidade = velocity

	if velocidade == Vector2.ZERO:
		estado = MOVIMENTO

func movimento(delta: float) -> void:
	var input_vector: Vector2 = Vector2.ZERO
	input_vector.x = int(Input.is_action_pressed("ui_right")) - int(Input.is_action_pressed("ui_left"))
	input_vector.y = int(Input.is_action_pressed("ui_down")) - int(Input.is_action_pressed("ui_up"))
	input_vector = input_vector.normalized()

	if input_vector != Vector2.ZERO:
		animacao.play("andando")
		velocidade = velocidade.move_toward(input_vector * VELOCIDADE_MAXIMA, ACELERACAO * delta)
	else:
		animacao.play("parado")
		velocidade = velocidade.move_toward(Vector2.ZERO, FRICCAO * delta)

	set_velocity(velocidade)
	move_and_slide()
	velocidade = velocity

	if Input.is_action_just_pressed("ataque"):
		estado = ATAQUE
		ataques_iniciados += 1

func ataque() -> void:
	animacao.play("ataque")

	if entrou_area_inimigo:
		inimigo.recebeu_ataque()

func recebeu_ataque() -> void:
	emit_signal("foi_atacado")

	estado = ATACADO
	var direction: Vector2 = (inimigo.get_transform().origin - get_transform().origin).normalized()
	velocidade = -direction * (inimigo.get_forca() - resistencia)

func ataque_finalizado() -> void:
	estado = MOVIMENTO

func _on_area_entered(_area: Area2D) -> void:
	entrou_area_inimigo = true

func _on_area_exited(_area: Area2D) -> void:
	entrou_area_inimigo = false

func set_terminou(b: bool) -> void:
	terminou = b
