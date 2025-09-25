extends KinematicBody2D

class_name Jogador

# Controlador do jogador durante as lutas
# Gerencia movimento, ataques e interações com o inimigo

# Referência aos dados do galo selecionado
var dados_galo: Galo = null

# Constantes de movimento
const ACELERACAO: int = 500
const FRICCAO: int = 500
const FORCA_EMPURRAO: int = 200

# Variáveis de combate (definidas pelos dados do galo)
var velocidade_maxima: int = 80
var resistencia: int = 0
var forca: int = 0

# Estado de movimento
var velocidade: Vector2 = Vector2.ZERO
var terminou: bool = false

# Referências de nós
onready var sprite: Sprite = $Sprite
onready var animacao: AnimationPlayer = $AnimationPlayer

# Sinais
signal recebeu_ataque

# Estados possíveis do jogador
enum Estado {
	MOVIMENTO,
	ATAQUE,
	ATACADO
}

# Estado atual e variáveis de controle
var estado: int = Estado.MOVIMENTO
var entrou_area_inimigo: bool = false

# Referências para outros objetos da luta
var ringue: Ringue = null
var inimigo: Inimigo = null

# Inicializa o jogador com os dados do galo selecionado
func _ready() -> void:
	dados_galo = Global.get_galo_selecionado()
	if dados_galo == null:
		push_error("Jogador: Nenhum galo selecionado!")
		return
	
	# Configura visual e atributos baseados no galo
	sprite.texture = dados_galo.get_sprite()
	scale.x = dados_galo.get_tamanho()
	scale.y = dados_galo.get_tamanho()
	velocidade_maxima = dados_galo.get_velocidade_maxima()
	forca = dados_galo.get_forca()
	resistencia = dados_galo.get_resistencia()

# Inicializa as referências necessárias para a luta
# @param _ringue: referência para o ringue da luta
func inicia(_ringue: Ringue) -> void:
	ringue = _ringue
	inimigo = ringue.get_inimigo()

# Retorna a força de ataque atual do jogador
# @return: força como valor inteiro
func get_forca() -> int:
	return forca

# Processa a física do jogador a cada frame
# @param delta: tempo decorrido desde o último frame
func _physics_process(delta: float) -> void:
	if terminou:
		return
	
	# Sempre olha na direção do inimigo
	if inimigo:
		look_at(inimigo.global_position)
	
	# Processa o estado atual
	match estado:
		Estado.MOVIMENTO:
			processa_movimento(delta)
		Estado.ATAQUE:
			processa_ataque()
		Estado.ATACADO:
			processa_atacado(delta)

# Processa o estado "atacado" (sendo empurrado após receber dano)
# @param delta: tempo decorrido desde o último frame
func processa_atacado(delta: float) -> void:
	velocidade = velocidade.move_toward(Vector2.ZERO, FORCA_EMPURRAO * delta)
	velocidade = move_and_slide(velocidade)
	
	# Retorna ao movimento quando para de ser empurrado
	if velocidade.length() < 1.0:
		estado = Estado.MOVIMENTO

# Processa o movimento controlado pelo jogador
# @param delta: tempo decorrido desde o último frame
func processa_movimento(delta: float) -> void:
	var input_vector: Vector2 = obter_input_movimento()
	
	if input_vector != Vector2.ZERO:
		animacao.play("andando")
		velocidade = velocidade.move_toward(input_vector * velocidade_maxima, ACELERACAO * delta)
	else:
		animacao.play("parado")
		velocidade = velocidade.move_toward(Vector2.ZERO, FRICCAO * delta)
	
	velocidade = move_and_slide(velocidade)
	
	# Verifica se jogador quer atacar
	if Input.is_action_just_pressed("ataque"):
		estado = Estado.ATAQUE

# Obtém o vetor de movimento baseado no input do jogador
# @return: vetor normalizado de direção do movimento
func obter_input_movimento() -> Vector2:
	var input_vector: Vector2 = Vector2.ZERO
	input_vector.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	input_vector.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	return input_vector.normalized()

# Processa o estado de ataque
func processa_ataque() -> void:
	animacao.play("ataque")
	
	# Causa dano no inimigo se estiver na área de alcance
	if entrou_area_inimigo and inimigo:
		inimigo.recebeu_ataque()

# Processado quando o jogador recebe um ataque
func recebeu_ataque() -> void:
	emit_signal("recebeu_ataque")
	
	estado = Estado.ATACADO
	
	# Calcula direção do empurrão baseado na diferença de força
	if inimigo:
		var direction: Vector2 = (inimigo.global_position - global_position).normalized()
		var forca_empurrao: int = max(1, inimigo.get_forca() - resistencia)
		velocidade = -direction * forca_empurrao

# Chamado pela animação quando o ataque termina
func ataque_finalizado() -> void:
	estado = Estado.MOVIMENTO

# Callback quando entra na área de ataque do inimigo
# @param _area: área que foi detectada (não utilizada)
func _on_area_entered(_area: Area2D) -> void:
	entrou_area_inimigo = true

# Callback quando sai da área de ataque do inimigo
# @param _area: área que foi detectada (não utilizada)
func _on_area_exited(_area: Area2D) -> void:
	entrou_area_inimigo = false

# Define se a luta terminou (para parar o processamento)
# @param terminou_luta: true se a luta terminou, false caso contrário
func set_terminou(terminou_luta: bool) -> void:
	terminou = terminou_luta
