extends KinematicBody2D

class_name Inimigo

# Controlador da IA inimiga durante as lutas
# Gerencia comportamentos autônomos, ataques e movimentação inteligente

# Referência aos dados do galo inimigo
var dados_galo: Galo = null

# Constantes de movimento
const ACELERACAO: int = 500
const FRICCAO: int = 500
const FORCA_EMPURRAO: int = 200

# Variáveis de combate (definidas pelos dados do galo)
var velocidade_maxima: int = 70
var resistencia: int = 0
var forca: int = 0

# Referências de nós
onready var sprite: Sprite = $Sprite
onready var animacao: AnimationPlayer = $AnimationPlayer
onready var timer_atacar: Timer = $TimerAtacar
onready var timer_troca_estado: Timer = $TimerTrocaEstado
onready var timer_perambular: Timer = $TimerPerambular

# Sinais
signal recebeu_ataque

# Estados possíveis da IA
enum Estado {
	ATAQUE,
	ATACADO,
	PARADO,
	BUSCAR,
	PERAMBULAR
}

# Variáveis de estado e controle
var velocidade: Vector2 = Vector2.ZERO
var ringue: Ringue = null
var jogador: Jogador = null
var estado: int = Estado.BUSCAR
var entrou_area_jogador: bool = false
var destino_perambular: Vector2 = Vector2.ZERO
var dentro_da_area: bool = true
var terminou: bool = false

# Constantes para IA
const TEMPO_MIN_TROCA_ESTADO: float = 0.2
const TEMPO_MAX_TROCA_ESTADO: float = 0.7
const TEMPO_MIN_PERAMBULAR: float = 0.5
const TEMPO_MAX_PERAMBULAR: float = 4.0
const TEMPO_ATAQUE: float = 0.1

# Inicializa o inimigo com dados do galo apropriado
func _ready() -> void:
	# Seleciona galo baseado no tipo de luta
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.REI_DOS_GALOS:
		dados_galo = Global.get_galo_inimigo()
	else:
		dados_galo = GaloManager.get_galo_aleatorio_normal()
	
	if dados_galo == null:
		push_error("Inimigo: Falha ao obter dados do galo!")
		return
	
	# Configura visual e atributos baseados no galo
	sprite.texture = dados_galo.get_sprite()
	scale.x = dados_galo.get_tamanho()
	scale.y = dados_galo.get_tamanho()
	velocidade_maxima = dados_galo.get_velocidade_maxima()
	forca = dados_galo.get_forca()
	resistencia = dados_galo.get_resistencia()

# Inicializa as referências necessárias e inicia a IA
# @param _ringue: referência para o ringue da luta
func inicia(_ringue: Ringue) -> void:
	ringue = _ringue
	jogador = ringue.get_jogador()
	
	# Inicia a IA com comportamentos variados
	troca_estado([Estado.BUSCAR, Estado.PARADO, Estado.PERAMBULAR])

# Retorna a força de ataque atual do inimigo
# @return: força como valor inteiro
func get_forca() -> int:
	return forca
	
# Processa a lógica da IA a cada frame
# @param delta: tempo decorrido desde o último frame
func _physics_process(delta: float) -> void:
	if terminou:
		return
	
	# Sempre olha na direção do jogador
	if jogador:
		look_at(jogador.global_position)
	
	# Processa o estado atual da IA
	match estado:
		Estado.ATACADO:
			if not processa_recebeu_ataque(delta):
				return
		Estado.PARADO:
			processa_parado(delta)
		Estado.BUSCAR:
			processa_buscar(delta)
		Estado.PERAMBULAR:
			processa_perambular(delta)

# Processa o estado parado (inimigo fica imóvel)
# @param delta: tempo decorrido desde o último frame
func processa_parado(delta: float) -> void:
	animacao.play("parado")
	velocidade = velocidade.move_toward(Vector2.ZERO, FRICCAO * delta)
	velocidade = move_and_slide(velocidade)

# Processa o estado buscar (IA vai direto ao jogador)
# @param delta: tempo decorrido desde o último frame
func processa_buscar(delta: float) -> void:
	if not jogador:
		return
	
	animacao.play("andando")
	var direcao: Vector2 = global_position.direction_to(jogador.global_position)
	velocidade = velocidade.move_toward(direcao * velocidade_maxima, ACELERACAO * delta)
	velocidade = move_and_slide(velocidade)

# Processa o estado perambular (IA se move aleatoriamente)
# @param delta: tempo decorrido desde o último frame
func processa_perambular(delta: float) -> void:
	animacao.play("andando")
	
	var direcao: Vector2 = global_position.direction_to(destino_perambular)
	velocidade = velocidade.move_toward(direcao * velocidade_maxima, ACELERACAO * delta)
	velocidade = move_and_slide(velocidade)
	
	# Verifica se chegou ao destino
	if global_position.distance_to(destino_perambular) < 5.0:
		atualiza_perambular()

# Processa o estado "atacado" (sendo empurrado após receber dano)
# @param delta: tempo decorrido desde o último frame
# @return: true se processou completamente, false se ainda em movimento
func processa_recebeu_ataque(delta: float) -> bool:
	velocidade = velocidade.move_toward(Vector2.ZERO, FORCA_EMPURRAO * delta)
	velocidade = move_and_slide(velocidade)

	# Retorna ao comportamento normal quando para de ser empurrado
	if velocidade.length() < 1.0:
		troca_estado([Estado.BUSCAR, Estado.PARADO, Estado.PERAMBULAR])
		return true
	
	return false

# Troca para um novo estado aleatório baseado na situação atual
# @param estados_possiveis: array com estados que podem ser escolhidos
func troca_estado(estados_possiveis: Array) -> void:
	var novos_estados: Array = estados_possiveis.duplicate()
	
	if dentro_da_area:
		novos_estados.shuffle()
		estado = novos_estados.pop_front()
	else:
		# Se fora da área, força retorno ao centro
		estado = Estado.PERAMBULAR
	
	if estado == Estado.PERAMBULAR:
		atualiza_perambular()
	
	# Agenda próxima troca de estado
	timer_troca_estado.start(rand_range(TEMPO_MIN_TROCA_ESTADO, TEMPO_MAX_TROCA_ESTADO))

# Processado quando o inimigo recebe um ataque
func recebeu_ataque() -> void:
	emit_signal("recebeu_ataque")
	
	estado = Estado.ATACADO
	
	# Calcula direção do empurrão baseado na diferença de força
	if jogador:
		var direction: Vector2 = (jogador.global_position - global_position).normalized()
		var forca_empurrao: int = max(1, jogador.get_forca() - resistencia)
		velocidade = -direction * forca_empurrao

# Chamado pela animação quando o ataque termina
func ataque_finalizado() -> void:
	if not dentro_da_area:
		troca_estado([Estado.PERAMBULAR])
	else:
		troca_estado([Estado.BUSCAR, Estado.PERAMBULAR, Estado.PARADO])

# Callback quando jogador entra na área de ataque
# @param _area: área que foi detectada (não utilizada)
func _on_area_entered(_area: Area2D) -> void:
	entrou_area_jogador = true
	timer_atacar.start(TEMPO_ATAQUE)

# Callback quando jogador sai da área de ataque
# @param _area: área que foi detectada (não utilizada)
func _on_area_exited(_area: Area2D) -> void:
	entrou_area_jogador = false

# Callback do timer de ataque - executa o ataque
func _on_TimerAtacar_timeout() -> void:
	if estado == Estado.ATACADO:
		return
	
	estado = Estado.ATAQUE
	animacao.play("ataque")
	if jogador:
		jogador.recebeu_ataque()

# Callback do timer de troca de estado - muda comportamento da IA
func _on_TimerTrocaEstado_timeout() -> void:
	if not estado in [Estado.ATACADO, Estado.ATAQUE]:
		troca_estado([Estado.BUSCAR, Estado.PERAMBULAR, Estado.PARADO])

# Callback do timer de perambular - atualiza destino aleatório
func _on_TimerPerambular_timeout() -> void:
	atualiza_perambular()

# Atualiza o destino para onde o inimigo deve perambular
func atualiza_perambular() -> void:
	timer_perambular.start(rand_range(TEMPO_MIN_PERAMBULAR, TEMPO_MAX_PERAMBULAR))
	
	if dentro_da_area:
		# Perambula por toda a tela
		var largura: int = ProjectSettings.get_setting("display/window/size/width")
		var altura: int = ProjectSettings.get_setting("display/window/size/height")
		destino_perambular = Vector2(rand_range(0, largura), rand_range(0, altura))
	else:
		# Retorna ao centro do ringue
		destino_perambular = Vector2(rand_range(92, 225), rand_range(50, 125))

# Callback do timer de controle do ringue
func _on_TimerControleRingue_timeout() -> void:
	if not dentro_da_area:
		atualiza_perambular()

# Define se o inimigo está dentro da área de controle do ringue
# @param dentro: true se está dentro da área, false caso contrário
func set_dentro_area_controle(dentro: bool) -> void:
	dentro_da_area = dentro
	if not dentro_da_area:
		estado = Estado.PERAMBULAR
		atualiza_perambular()

# Define se a luta terminou (para parar o processamento)
# @param terminou_luta: true se a luta terminou, false caso contrário
func set_terminou(terminou_luta: bool) -> void:
	terminou = terminou_luta
