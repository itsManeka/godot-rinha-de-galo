extends CharacterBody2D

class_name Jogador

# Visual (f685 T6): GaloVisual (Sprite2D do kit esteira3d) desacoplado da hierarquia que gira e escala: `top_level`,
# desenhado na posicao projetada do chao (ProjecaoChao). O corpo fisico fica no plano; o `look_at` segue na fisica.
# O tamanho da raca vai so nos shapes (Corpo, AreaColisao, AreaLimite), nunca no no raiz nem no visual.
# O AnimationPlayer (sem trilhas de quadro) segue como relogio do ataque: a trilha `ataque` chama
# ataque_finalizado a 0,5 s; o clipe `attack` do kit e mapeado nessa janela (_sincronizar_visual).

const ATAQUE_DURACAO: float = 0.5
const CLIPE_PARADO: String = "idle"
const CLIPE_ANDANDO: String = "walk"
const CLIPE_ATAQUE: String = "attack"
const CLIPE_ATACADO: String = "idle"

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

var visual: GaloVisual = null
var sprite: Sprite2D = null

@onready var animacao: AnimationPlayer = $AnimationPlayer
@onready var corpo: CollisionShape2D = $Corpo
@onready var area_colisao: Area2D = $AreaColisao
@onready var area_limite: Area2D = $AreaLimite

signal foi_atacado
signal ataque_acabou

enum {
	MOVIMENTO,
	ATAQUE,
	ATACADO
}

var estado: int = MOVIMENTO
var entrou_area_inimigo: bool = false

var ringue: Ringue = null
var inimigo: Inimigo = null

# Clipe do kit em curso; o AnimationPlayer segue como relogio do ataque (0,5 s + ataque_finalizado).
var _clipe: String = ""
# Clipe de fim de luta (vazio = luta em curso)
var _clipe_fim: String = ""

func _ready() -> void:
	dados_galo = Global.get_galo_selecionado()
	var tamanho: Vector2 = Vector2(dados_galo.get_tamanho(), dados_galo.get_tamanho())
	corpo.scale = tamanho
	area_colisao.scale = tamanho
	area_limite.scale = tamanho
	VELOCIDADE_MAXIMA = dados_galo.get_velocidade_maxima()
	forca = dados_galo.get_forca()
	resistencia = dados_galo.get_resistencia()

	var novo: GaloVisual = GaloVisual.new()
	novo.configurar(dados_galo)
	injetar_visual(novo)

## Troca o visual (teste com espiao). Libera o anterior; o novo vira filho `top_level` se ainda nao tiver pai.
func injetar_visual(novo: GaloVisual) -> void:
	if visual != null and visual != novo:
		visual.queue_free()
	visual = novo
	visual.top_level = true
	if visual.get_parent() == null:
		add_child(visual)
	sprite = visual.sprite
	visual.posicionar(global_position)

func inicia(_ringue: Ringue) -> void:
	ringue = _ringue
	inimigo = ringue.get_inimigo()
	visual.posicionar(global_position)

func get_forca() -> int:
	return forca

func _physics_process(delta: float) -> void:
	if terminou:
		# Fim de luta: so o visual segue andando (o clipe de fim toca ate o ultimo quadro); fisica, movimento e IA param.
		if _clipe_fim != "":
			visual.avancar(delta)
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

	_sincronizar_visual(delta)

func atacado(delta: float) -> void:
	_tocar(CLIPE_ATACADO)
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
		_tocar(CLIPE_ANDANDO)
		velocidade = velocidade.move_toward(input_vector * VELOCIDADE_MAXIMA, ACELERACAO * delta)
	else:
		animacao.play("parado")
		_tocar(CLIPE_PARADO)
		velocidade = velocidade.move_toward(Vector2.ZERO, FRICCAO * delta)

	set_velocity(velocidade)
	move_and_slide()
	velocidade = velocity

	if Input.is_action_just_pressed("ataque"):
		estado = ATAQUE
		ataques_iniciados += 1

func ataque() -> void:
	animacao.play("ataque")
	_tocar(CLIPE_ATAQUE)

	if entrou_area_inimigo:
		inimigo.recebeu_ataque()

func recebeu_ataque() -> void:
	emit_signal("foi_atacado")

	estado = ATACADO
	var direction: Vector2 = (inimigo.get_transform().origin - get_transform().origin).normalized()
	velocidade = -direction * (inimigo.get_forca() - resistencia)

func ataque_finalizado() -> void:
	estado = MOVIMENTO
	ataque_acabou.emit()

func _on_area_entered(_area: Area2D) -> void:
	entrou_area_inimigo = true

func _on_area_exited(_area: Area2D) -> void:
	entrou_area_inimigo = false

func set_terminou(b: bool) -> void:
	terminou = b

## Fim de luta (f685 T9): fixa o clipe de fim (`lose`, `powerup` ou `idle` no empate). Depois de `terminou`, o visual
## continua avancando e o clipe fica no ultimo quadro (os clipes fora de CLIPES_EM_LACO nao repetem).
func fim_de_luta(clipe: String) -> void:
	_clipe_fim = clipe
	_tocar(clipe)

func _tocar(clipe: String) -> void:
	_clipe = clipe
	visual.tocar(clipe)

# Pose, yaw e posicao do visual. O clipe de ataque e mapeado na janela do relogio (o tempo do kit se ajusta).
func _sincronizar_visual(delta: float) -> void:
	var passo: float = delta
	if _clipe == CLIPE_ATAQUE:
		var duracao_clipe: float = visual.duracao(CLIPE_ATAQUE)
		if duracao_clipe > 0.0:
			passo = delta * duracao_clipe / ATAQUE_DURACAO
	visual.avancar(passo)
	if inimigo:
		visual.girar(yaw_do_angulo(global_rotation))
	visual.posicionar(global_position)

## Yaw do kit (graus) para o angulo `angulo_rad` do plano (0 = olhando +x = yaw 90; sul = yaw 0, de frente para a camera).
static func yaw_do_angulo(angulo_rad: float) -> float:
	return wrapf(GaloVisual.YAW_INICIAL_GRAUS - rad_to_deg(angulo_rad), -180.0, 180.0)
