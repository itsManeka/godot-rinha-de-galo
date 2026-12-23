class_name Lutador
extends CharacterBody2D

## Um galo na luta. Jogador e adversario sao o mesmo script: muda so o `Controlador` que o dirige e a origem do galo.
##
## Maquina de estados (tempos em `Balanceamento`):
##   LIVRE -> PREPARANDO -> ATIVO -> RECUPERANDO -> LIVRE          golpe leve (aperto curto)
##   LIVRE -> PREPARANDO -> CARREGANDO -> PREPARANDO -> ATIVO ...  golpe carregado (segurar alem do preparo e soltar)
##   LIVRE -> ESQUIVANDO -> LIVRE                                   esquiva (invulneravel no comeco)
##   qualquer -> ATORDOADO -> LIVRE                                 levou golpe: desliza ate parar
## O golpe acerta no maximo uma vez, na janela ATIVO, se o alvo estiver no alcance e no cone da direcao travada no inicio
## do golpe (andar de lado ou esquivar faz errar). Tontura acumulada multiplica o empurrao; folego paga golpe e esquiva.
##
## Visual (`GaloVisual`): `top_level`, desenhado na posicao projetada do chao; o tamanho da raca vai so nos shapes.
## `sem_visual` (estatico) desliga o visual para simulacao e teste de regra; `fisica_manual` troca o `move_and_slide` por
## integracao simples (lutador fora da arvore).

signal foi_atacado
signal ataque_acabou
## Emitido no atacante quando o golpe acerta. `empurrao` em px/s.
signal golpe_acertou(alvo: Lutador, pesado: bool, empurrao: float)
signal golpe_errou(pesado: bool)
signal esquivou_de_golpe
## A esquiva começou (com ou sem golpe para evitar).
signal esquiva_iniciada
## O comando pedia golpe ou esquiva e não havia fôlego (repete enquanto o pedido dura).
signal faltou_folego
## O golpe de `de` passou por este galo sem efeito (truque do chefe).
signal golpe_atravessou(de: Lutador)

enum Estado { LIVRE, PREPARANDO, CARREGANDO, ATIVO, RECUPERANDO, ESQUIVANDO, ATORDOADO }

const CLIPE_PARADO: String = "idle"
const CLIPE_ANDANDO: String = "walk"
const CLIPE_ATAQUE: String = "attack"
const CLIPE_CARREGANDO: String = "charge"
const CLIPE_PESADO: String = "heavy"
const CLIPE_ESQUIVA: String = "dodge"
const CLIPE_TONTO: String = "dizzy"
const CLIPE_ATACADO: String = "hurt"
## Abaixo disto o galo conta como parado para escolher entre `idle` e `walk`.
const VELOCIDADE_PARADO: float = 4.0
## Tempo minimo atordoado, mesmo com empurrao curto.
const ATORDOADO_MINIMO: float = 0.12

## Distancia (px do plano) que o movimento proprio guarda da borda do ringue.
const FOLGA_DA_BORDA: float = 8.0

## Simulacao e testes de regra: nenhum lutador monta `GaloVisual`.
static var sem_visual: bool = false

var dados_galo: Galo = null
var controlador: Controlador = null
var oponente: Lutador = null
var ringue: Ringue = null
var bal: Balanceamento = null

var forca: int = 0
var resistencia: int = 0
var tamanho: float = 1.0
var velocidade_maxima: float = 80.0

var estado: Estado = Estado.LIVRE
var velocidade: Vector2 = Vector2.ZERO
var tontura: float = 0.0
var folego: float = 0.0
var terminou: bool = false
## Integra a posicao sem o motor de fisica (lutador fora da arvore: simulacao).
var fisica_manual: bool = false
## Centro do ringue no plano; vazio usa `GeometriaRingue`. A simulacao injeta o dela.
var centro_do_ringue: Variant = null

# Contadores lidos pela ponte de estado, pela gorjeta e pela simulacao
var ataques_iniciados: int = 0
var golpes_acertados: int = 0
var pesados_acertados: int = 0
var golpes_errados: int = 0
var esquivas_boas: int = 0
var maior_tontura: float = 0.0

var visual: GaloVisual = null
## Truque do chefe (`TruqueChefe`); null na luta comum.
var truque: TruqueChefe = null
## Opacidade pedida pela regra do ringue (borda de mato): multiplica a do truque.
var opacidade_regra: float = 1.0
var _modelo_mostrado: String = ""

var _t_estado: float = 0.0
var _pesado: bool = false
var _carga: float = 0.0
var _acertou: bool = false
var _direcao_golpe: float = 0.0
var _direcao_esquiva: Vector2 = Vector2.ZERO
var _atacar_antes: bool = false
var _buffer_ataque: float = 0.0
var _pausa_folego: float = 0.0
var _clipe: String = ""
var _clipe_fim: String = ""

@onready var corpo: CollisionShape2D = get_node_or_null("Corpo") as CollisionShape2D
@onready var area_limite: Area2D = get_node_or_null("AreaLimite") as Area2D


func _ready() -> void:
	if dados_galo == null:
		dados_galo = _galo_da_luta()
	if controlador == null:
		controlador = _controlador_padrao()
	configurar(dados_galo, controlador, bal)
	if corpo != null:
		corpo.scale = Vector2(tamanho, tamanho)
	if area_limite != null:
		area_limite.scale = Vector2(tamanho, tamanho)
	if not sem_visual:
		var novo: GaloVisual = GaloVisual.new()
		novo.configurar(dados_galo)
		injetar_visual(novo)


## Galo deste lutador quando ninguem o definiu antes do `_ready` (subclasse decide).
func _galo_da_luta() -> Galo:
	return null


## Controlador quando ninguem o definiu antes do `_ready` (subclasse decide).
func _controlador_padrao() -> Controlador:
	return Controlador.new()


## Liga galo, controlador e balanceamento e zera o estado da luta. Vale fora da arvore (simulacao).
func configurar(galo: Galo, quem_dirige: Controlador, balanceamento: Balanceamento = null) -> void:
	dados_galo = galo
	controlador = quem_dirige
	bal = balanceamento if balanceamento != null else Balanceamento.padrao()
	forca = galo.get_forca()
	resistencia = galo.get_resistencia()
	tamanho = galo.get_tamanho()
	velocidade_maxima = float(galo.get_velocidade_maxima())
	tontura = 0.0
	folego = bal.folego_max
	estado = Estado.LIVRE
	velocidade = Vector2.ZERO
	terminou = false


## Troca o visual (teste com espiao). Libera o anterior; o novo vira filho `top_level` se ainda nao tiver pai.
func injetar_visual(novo: GaloVisual) -> void:
	if visual != null and visual != novo:
		visual.queue_free()
	visual = novo
	visual.top_level = true
	if visual.get_parent() == null:
		add_child(visual)
	visual.posicionar(global_position)


func inicia(ringue_da_luta: Ringue) -> void:
	ringue = ringue_da_luta
	if visual != null:
		visual.posicionar(global_position)


func get_forca() -> int:
	return forca


func get_resistencia() -> int:
	return resistencia


func set_terminou(valor: bool) -> void:
	terminou = valor


## Fim de luta: fixa o clipe de fim (`lose`, `powerup` ou `idle`); o visual segue avancando ate o ultimo quadro.
func fim_de_luta(clipe: String) -> void:
	_clipe_fim = clipe
	_tocar(clipe)


func esta_golpeando() -> bool:
	return estado == Estado.PREPARANDO or estado == Estado.ATIVO


func invulneravel() -> bool:
	return estado == Estado.ESQUIVANDO and _t_estado <= bal.esquiva_invulneravel


func pode_pagar(custo: float) -> bool:
	return folego >= custo


## Fracao da carga do golpe carregado (0 a 1); 0 fora do estado CARREGANDO.
func fracao_carga() -> float:
	if estado != Estado.CARREGANDO:
		return 0.0
	return clampf(_carga / maxf(bal.carga_max, 0.001), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if terminou:
		# Fim de luta: so o visual segue (o clipe de fim toca ate o ultimo quadro)
		if _clipe_fim != "" and visual != null:
			visual.avancar(delta)
		return
	if ringue != null and ringue.em_pausa_de_impacto():
		return
	passo(controlador.comando(self, oponente, delta), delta)
	_sincronizar_visual(delta)


## Um tick da luta com o comando dado. Publico para a simulacao e os testes dirigirem o lutador sem `Input`.
func passo(cmd: Comando, delta: float) -> void:
	_t_estado += delta
	if truque != null:
		truque.ao_passo(self, delta)
	_recuperar_folego(delta)
	var apertou: bool = cmd.atacar and not _atacar_antes
	_atacar_antes = cmd.atacar
	if apertou:
		_buffer_ataque = bal.buffer_ataque
	elif _buffer_ataque > 0.0:
		_buffer_ataque = maxf(_buffer_ataque - delta, 0.0)

	match estado:
		Estado.LIVRE:
			_encarar_oponente()
			_andar(cmd.direcao, 1.0, delta)
			if cmd.esquivar and _gastar(bal.custo_esquiva):
				_iniciar_esquiva(cmd.direcao)
			elif _buffer_ataque > 0.0 and _gastar(bal.custo_leve):
				_iniciar_golpe()
		Estado.PREPARANDO:
			_andar(Vector2.ZERO, 1.0, delta)
			var preparo: float = bal.pesado_preparo if _pesado else bal.golpe_preparo
			if _t_estado >= preparo:
				# Ainda segurando no fim do preparo do golpe leve: vira carga (paga a diferenca do golpe carregado)
				if not _pesado and cmd.atacar and _gastar(bal.custo_pesado - bal.custo_leve):
					_carga = 0.0
					_trocar(Estado.CARREGANDO)
				else:
					_acertou = false
					_trocar(Estado.ATIVO)
		Estado.CARREGANDO:
			_encarar_oponente()
			_andar(cmd.direcao, bal.carga_movimento, delta)
			_carga += delta
			# Solta sozinho pouco depois da carga cheia: segurar para sempre nao e postura
			if not cmd.atacar or _carga >= bal.carga_max * 1.5:
				_pesado = true
				_direcao_golpe = rotation
				_trocar(Estado.PREPARANDO)
		Estado.ATIVO:
			velocidade = Vector2.from_angle(_direcao_golpe) * bal.golpe_avanco * (1.5 if _pesado else 1.0)
			_mover(delta)
			if not _acertou:
				_tentar_acertar()
			if _t_estado >= (bal.pesado_ativo if _pesado else bal.golpe_ativo):
				if not _acertou:
					golpes_errados += 1
					golpe_errou.emit(_pesado)
				_trocar(Estado.RECUPERANDO)
		Estado.RECUPERANDO:
			_andar(Vector2.ZERO, 1.0, delta)
			if _t_estado >= (bal.pesado_recuperacao if _pesado else bal.golpe_recuperacao):
				_trocar(Estado.LIVRE)
				ataque_acabou.emit()
		Estado.ESQUIVANDO:
			if _t_estado <= bal.esquiva_duracao:
				velocidade = _direcao_esquiva * bal.esquiva_velocidade
				_mover(delta)
			else:
				_andar(Vector2.ZERO, 1.0, delta)
				if _t_estado >= bal.esquiva_duracao + bal.esquiva_recuperacao:
					_trocar(Estado.LIVRE)
		Estado.ATORDOADO:
			velocidade = velocidade.move_toward(Vector2.ZERO, bal.freio_ao_ser_atacado * delta)
			_mover(delta)
			if velocidade.is_zero_approx() and _t_estado >= ATORDOADO_MINIMO:
				_trocar(Estado.LIVRE)


## Leva um golpe de `de`. Devolve false se esquivou (invulneravel). `tontura_base` antes da resistencia.
func receber_golpe(de: Lutador, mult_golpe: float, tontura_base: float, pesado: bool = false) -> bool:
	if terminou:
		return false
	if truque != null and truque.atravessa(self):
		golpe_atravessou.emit(de)
		return false
	if invulneravel():
		esquivas_boas += 1
		esquivou_de_golpe.emit()
		return false
	tontura += RegrasLuta.ganho_tontura(tontura_base, float(resistencia), bal)
	maior_tontura = maxf(maior_tontura, tontura)
	var direcao: Vector2 = (global_position - de.global_position).normalized()
	if direcao.is_zero_approx():
		direcao = Vector2.from_angle(de.rotation)
	velocidade = direcao * RegrasLuta.empurrao(float(de.forca), float(resistencia), mult_golpe, tontura, bal)
	_trocar(Estado.ATORDOADO)
	if truque != null:
		truque.ao_levar_golpe(self, pesado)
	foi_atacado.emit()
	return true


func _iniciar_golpe() -> void:
	_buffer_ataque = 0.0
	_pesado = false
	_direcao_golpe = rotation
	ataques_iniciados += 1
	_trocar(Estado.PREPARANDO)


func _iniciar_esquiva(direcao_pedida: Vector2) -> void:
	_direcao_esquiva = direcao_pedida.normalized()
	if _direcao_esquiva.is_zero_approx():
		# Sem direcao: para tras, afastando do adversario
		_direcao_esquiva = -Vector2.from_angle(rotation)
	_trocar(Estado.ESQUIVANDO)
	esquiva_iniciada.emit()


func _tentar_acertar() -> void:
	if oponente == null or oponente.terminou:
		return
	var alcance_px: float = RegrasLuta.alcance(tamanho, oponente.tamanho, bal)
	if not RegrasLuta.acerta(global_position, _direcao_golpe, oponente.global_position, alcance_px, bal):
		return
	# Uma tentativa por golpe: acertou ou o alvo esquivou, a janela fecha
	_acertou = true
	var mult: float = RegrasLuta.mult_pesado(_carga, bal) if _pesado else 1.0
	var base: float = RegrasLuta.tontura_pesado(_carga, bal) if _pesado else bal.tontura_leve
	if oponente.receber_golpe(self, mult, base, _pesado):
		golpes_acertados += 1
		if _pesado:
			pesados_acertados += 1
		golpe_acertou.emit(oponente, _pesado, oponente.velocidade.length())
	else:
		golpes_errados += 1
		golpe_errou.emit(_pesado)


func _trocar(novo: Estado) -> void:
	estado = novo
	_t_estado = 0.0


func _gastar(custo: float) -> bool:
	if folego < custo:
		faltou_folego.emit()
		return false
	folego -= custo
	_pausa_folego = bal.folego_pausa
	return true


func _recuperar_folego(delta: float) -> void:
	if _pausa_folego > 0.0:
		_pausa_folego = maxf(_pausa_folego - delta, 0.0)
		return
	folego = minf(folego + RegrasLuta.regen_folego(velocidade_maxima, bal) * delta, bal.folego_max)


func _encarar_oponente() -> void:
	if oponente != null:
		rotation = (oponente.global_position - global_position).angle()


func _andar(direcao: Vector2, fator: float, delta: float) -> void:
	if direcao.is_zero_approx():
		velocidade = velocidade.move_toward(Vector2.ZERO, bal.friccao * delta)
	else:
		var alvo: Vector2 = direcao.normalized() * velocidade_maxima * fator
		velocidade = velocidade.move_toward(alvo, bal.aceleracao * delta)
	_mover(delta)


func _mover(delta: float) -> void:
	var distancia_antes: float = global_position.distance_to(_centro_do_ringue())
	if fisica_manual or not is_inside_tree():
		position += velocidade * delta
	else:
		set_velocity(velocidade)
		move_and_slide()
		velocidade = velocity
	if estado != Estado.ATORDOADO:
		_segurar_na_borda(distancia_antes)


func _centro_do_ringue() -> Vector2:
	if centro_do_ringue != null:
		return centro_do_ringue as Vector2
	return GeometriaRingue.centro()


## Movimento proprio (andar, esquiva, avanco do golpe) nao cruza a borda: so o empurrao de um golpe tira do ringue.
## Quem ja passou da borda empurrado nao e puxado de volta, so nao se afasta mais.
func _segurar_na_borda(distancia_antes: float) -> void:
	var centro: Vector2 = _centro_do_ringue()
	var limite: float = maxf(GeometriaRingue.raio_colisao() - FOLGA_DA_BORDA, distancia_antes)
	var do_centro: Vector2 = global_position - centro
	if do_centro.length() <= limite:
		return
	var para_fora: Vector2 = do_centro.normalized()
	global_position = centro + para_fora * limite
	var saindo: float = velocidade.dot(para_fora)
	if saindo > 0.0:
		velocidade -= para_fora * saindo


## Clipe do kit para o estado atual.
func clipe_do_estado() -> String:
	match estado:
		Estado.PREPARANDO, Estado.ATIVO, Estado.RECUPERANDO:
			return CLIPE_PESADO if _pesado else CLIPE_ATAQUE
		Estado.CARREGANDO:
			return CLIPE_CARREGANDO
		Estado.ESQUIVANDO:
			return CLIPE_ESQUIVA
		Estado.ATORDOADO:
			return CLIPE_ATACADO
	if velocidade.length() > VELOCIDADE_PARADO:
		return CLIPE_ANDANDO
	return CLIPE_TONTO if tontura >= bal.tontura_perigo else CLIPE_PARADO


## Duracao (s) em que o clipe de um tiro so deve caber; 0 = clipe em laco ou no tempo proprio.
func janela_do_clipe(clipe: String) -> float:
	match clipe:
		CLIPE_ATAQUE:
			return bal.golpe_preparo + bal.golpe_ativo + bal.golpe_recuperacao
		CLIPE_PESADO:
			return bal.pesado_preparo + bal.pesado_ativo + bal.pesado_recuperacao
		CLIPE_ESQUIVA:
			return bal.esquiva_duracao + bal.esquiva_recuperacao
		CLIPE_CARREGANDO:
			return bal.carga_max
	return 0.0


func _tocar(clipe: String) -> void:
	_clipe = clipe
	if visual != null:
		visual.tocar(clipe)


func _sincronizar_visual(delta: float) -> void:
	if visual == null:
		return
	if _clipe_fim == "":
		_tocar(clipe_do_estado())
	var escala_do_tempo: float = 1.0
	var janela: float = janela_do_clipe(_clipe)
	if janela > 0.0:
		var duracao_clipe: float = visual.duracao(_clipe)
		if duracao_clipe > 0.0:
			escala_do_tempo = GaloVisual.escala_tempo_ataque(duracao_clipe, janela)
	visual.avancar(delta * escala_do_tempo)
	_aplicar_truque_no_visual()
	visual.girar(GaloVisual.yaw_do_angulo(global_rotation))
	visual.posicionar(global_position)


## Opacidade com que o galo e desenhado: a do truque do chefe vezes a da regra do ringue.
func opacidade() -> float:
	return (truque.opacidade(self) if truque != null else 1.0) * opacidade_regra


func _aplicar_truque_no_visual() -> void:
	visual.modulate.a = opacidade()
	if truque == null:
		return
	var pedido: String = truque.modelo(self)
	if pedido == _modelo_mostrado or (pedido != "" and not ResourceLoader.exists(pedido)):
		return
	_modelo_mostrado = pedido
	visual.trocar_modelo(pedido if pedido != "" else dados_galo.modelo)
