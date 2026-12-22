extends GutTest

# Jogador com GaloVisual: colisao com o tamanho efetivo da raca (so nos shapes), clipe de cada estado do `Lutador`,
# golpe esticado na janela do relogio do jogo, yaw derivado do look_at e corpo no plano com o visual na posicao
# projetada. O visual e um espiao injetado: nada aqui depende de GPU.

const CENA_JOGADOR: String = "res://jogador/Jogador.tscn"
const CENA_INIMIGO: String = "res://inimigo/Inimigo.tscn"
const PASTA_GALOS: String = "res://dados/galos/"
const GALO_RHODE: String = "res://dados/galos/rhode_island_red.tres"
const GALO_PLYMOUTH: String = "res://dados/galos/plymouth_rock.tres"
const DELTA: float = 1.0 / 60.0
const TOL: float = 0.001
## Passo curto para medir duracao de golpe.
const PASSO_FINO: float = 0.01

## Formato do HEAD, com o `scale = tamanho` aplicado ao no raiz.
const ROT_CORPO: float = 1.5708
const POS_AREA_LIMITE: Vector2 = Vector2(-6.0, 0.0)
const RAIO_CORPO: float = 7.0
const RAIO_AREA_LIMITE: float = 7.07107


class EspiaoVisual extends GaloVisual:
	var clipes: Array[String] = []
	var passos: Array[float] = []
	var giros: Array[float] = []
	var pontos: Array[Vector2] = []
	var duracoes: Dictionary = {}

	func _montar() -> void:
		sprite = Sprite2D.new()
		add_child(sprite)

	func duracao(clipe: String) -> float:
		return float(duracoes.get(clipe, 0.0))

	func tocar(clipe: String) -> void:
		clipes.append(clipe)

	func avancar(dt: float) -> void:
		passos.append(dt)

	func girar(yaw_graus: float) -> void:
		giros.append(yaw_graus)

	func posicionar(ponto_plano: Vector2) -> void:
		pontos.append(ponto_plano)
		super.posicionar(ponto_plano)


## Controlador que repete o comando que o teste escreveu.
class Roteiro extends Controlador:
	var cmd: Comando = Comando.new()

	func comando(_eu: Lutador, _outro: Lutador, _delta: float) -> Comando:
		return cmd


class Ticker:
	extends Node
	signal concluido
	var passo: Callable = Callable()
	var restantes: int = 0

	func _physics_process(_delta: float) -> void:
		if restantes <= 0:
			return
		passo.call()
		restantes -= 1
		if restantes == 0:
			concluido.emit.call_deferred()


var _ticker: Ticker = null


func before_each() -> void:
	Global.set_galo_selecionado(load(GALO_RHODE) as Galo)
	Global.set_galo_inimigo(load(GALO_PLYMOUTH) as Galo)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	_soltar_teclas()
	_ticker = add_child_autofree(Ticker.new()) as Ticker


func after_each() -> void:
	_soltar_teclas()
	Global.set_galo_selecionado(null)
	Global.set_galo_inimigo(null)
	Global.set_tipo_luta_iniciado(null)
	# Dois quadros antes do autofree liberar o GaloVisual montado (ver `_jogador_com_espiao`).
	await wait_process_frames(2)


func _soltar_teclas() -> void:
	for acao: String in ["ui_right", "ataque"]:
		Input.action_release(acao)


func _tres_do_disco() -> Array[String]:
	var tres: Array[String] = []
	for arquivo: String in DirAccess.get_files_at(PASTA_GALOS):
		if arquivo.ends_with(".tres"):
			tres.append(PASTA_GALOS + arquivo)
	return tres


func _jogador() -> Jogador:
	var j: Jogador = add_child_autofree((load(CENA_JOGADOR) as PackedScene).instantiate()) as Jogador
	j.set_physics_process(false)
	return j


func _jogador_com_espiao(duracoes: Dictionary = {}) -> Array:
	var j: Jogador = _jogador()
	# Com GPU o _ready montou o GaloVisual real; injetar o espiao o libera. Dois quadros antes, para o renderer ja ter
	# processado o quadro real (liberar no mesmo quadro da montagem imprime `Parameter "material" is null`).
	await wait_process_frames(2)
	var espiao: EspiaoVisual = EspiaoVisual.new()
	espiao.duracoes = duracoes
	j.injetar_visual(espiao)
	return [j, espiao]


func _inimigo() -> Inimigo:
	var e: Inimigo = add_child_autofree((load(CENA_INIMIGO) as PackedScene).instantiate()) as Inimigo
	e.set_physics_process(false)
	return e


func _rodar(ticks: int, passo: Callable) -> void:
	_ticker.passo = passo
	_ticker.restantes = ticks
	await _ticker.concluido
	# O await retoma dentro da emissao do sinal: um quadro depois o Ticker pode ser liberado sem erro de engine
	await get_tree().process_frame


func _conferir_transform(obtido: Transform2D, esperado: Transform2D, rotulo: String) -> void:
	assert_lt(obtido.origin.distance_to(esperado.origin), TOL, "%s: posicao global = HEAD" % rotulo)
	assert_lt(obtido.x.distance_to(esperado.x), TOL, "%s: eixo x global (rotacao e escala) = HEAD" % rotulo)
	assert_lt(obtido.y.distance_to(esperado.y), TOL, "%s: eixo y global (rotacao e escala) = HEAD" % rotulo)


func _dif_angular(a: float, b: float) -> float:
	return absf(wrapf(a - b, -180.0, 180.0))


func test_C275_colisao_efetiva_igual_ao_calculo_antigo_nos_12_tamanhos() -> void:
	var tres: Array[String] = _tres_do_disco()
	assert_eq(tres.size(), 12, "12 .tres em dados/galos/")
	var tamanhos: Dictionary = {}
	var pos: Vector2 = Vector2(120.0, 70.0)
	var rot: float = 0.7
	for caminho: String in tres:
		var galo: Galo = load(caminho) as Galo
		assert_not_null(galo, "%s carrega como Galo" % caminho)
		if galo == null:
			continue
		tamanhos[galo.tamanho] = true
		Global.set_galo_selecionado(galo)
		var j: Jogador = _jogador()
		j.global_position = pos
		j.rotation = rot
		var s: float = galo.tamanho
		# calculo antigo: no raiz com scale = tamanho; o filho herdava base * escala * local
		var antigo: Transform2D = Transform2D(rot, pos) * Transform2D.IDENTITY.scaled(Vector2(s, s))
		var corpo: CollisionShape2D = j.get_node("Corpo") as CollisionShape2D
		var shape_limite: CollisionShape2D = j.get_node("AreaLimite/Shape") as CollisionShape2D
		_conferir_transform(corpo.global_transform, antigo * Transform2D(ROT_CORPO, Vector2.ZERO), "%s Corpo" % caminho)
		_conferir_transform(shape_limite.global_transform, antigo * Transform2D(0.0, POS_AREA_LIMITE), "%s AreaLimite" % caminho)
		assert_null(j.get_node_or_null("AreaColisao"), "%s: o golpe nao usa area de colisao" % caminho)
		var capsula: CapsuleShape2D = corpo.shape as CapsuleShape2D
		assert_almost_eq(capsula.radius * corpo.global_transform.get_scale().x, RAIO_CORPO * s, TOL, "%s: raio efetivo do Corpo = 7 * tamanho" % caminho)
		var limite: CircleShape2D = shape_limite.shape as CircleShape2D
		assert_almost_eq(limite.radius * shape_limite.global_transform.get_scale().x, RAIO_AREA_LIMITE * s, TOL, "%s: raio efetivo da AreaLimite = 7,07 * tamanho" % caminho)
		assert_eq(j.scale, Vector2.ONE, "%s: o no raiz nao escala" % caminho)
		assert_eq(j.visual.scale, Vector2.ONE, "%s: visual sem scale" % caminho)
		assert_eq(j.visual.sprite.scale, Vector2.ONE, "%s: Sprite2D do visual sem scale" % caminho)
		assert_true(j.visual.top_level, "%s: visual fora da hierarquia que gira" % caminho)
	assert_gt(tamanhos.size(), 1, "a varredura cobre mais de um tamanho")


func test_C276_golpe_dura_a_janela_do_balanceamento_com_clipe_de_outra_duracao() -> void:
	var par: Array = await _jogador_com_espiao({"attack": 0.8})
	var j: Jogador = par[0]
	var espiao: EspiaoVisual = par[1]
	var roteiro: Roteiro = Roteiro.new()
	j.controlador = roteiro
	j.fisica_manual = true
	watch_signals(j)
	var janela: float = j.bal.golpe_preparo + j.bal.golpe_ativo + j.bal.golpe_recuperacao
	assert_almost_eq(janela, 0.46, TOL, "janela do golpe leve no balanceamento")
	roteiro.cmd.atacar = true
	j._physics_process(PASSO_FINO)
	roteiro.cmd = Comando.new()
	var ticks: int = 0
	while get_signal_emit_count(j, "ataque_acabou") == 0 and ticks < 100:
		assert_eq(espiao.clipes.back(), "attack", "tick %d: o clipe attack toca em toda a janela" % ticks)
		assert_almost_eq(espiao.passos.back(), PASSO_FINO * 0.8 / janela, TOL, "tick %d: clipe de 0,8 s cabe na janela" % ticks)
		j._physics_process(PASSO_FINO)
		ticks += 1
	var decorrido: float = ticks * PASSO_FINO
	assert_between(decorrido, janela - TOL, janela + 3.0 * PASSO_FINO, "o golpe termina ao fim da janela (%s s)" % decorrido)
	assert_eq(j.estado, Lutador.Estado.LIVRE, "volta a LIVRE")
	for i: int in range(60):
		j._physics_process(PASSO_FINO)
	assert_signal_emit_count(j, "ataque_acabou", 1, "termina uma vez so")


func test_C277_mapa_estado_para_clipe() -> void:
	var par: Array = await _jogador_com_espiao()
	var j: Jogador = par[0]
	var espiao: EspiaoVisual = par[1]
	var roteiro: Roteiro = Roteiro.new()
	j.controlador = roteiro
	j.fisica_manual = true
	j._physics_process(DELTA)
	assert_eq(espiao.clipes.back(), "idle", "LIVRE parado = idle")
	roteiro.cmd.direcao = Vector2.RIGHT
	j._physics_process(DELTA)
	assert_eq(espiao.clipes.back(), "walk", "LIVRE andando = walk")
	roteiro.cmd = Comando.new()
	j.velocidade = Vector2.ZERO
	j.tontura = j.bal.tontura_perigo
	j._physics_process(DELTA)
	assert_eq(espiao.clipes.back(), "dizzy", "LIVRE parado e muito tonto = dizzy")
	j.tontura = 0.0
	roteiro.cmd.esquivar = true
	j._physics_process(DELTA)
	assert_eq(espiao.clipes.back(), "dodge", "ESQUIVANDO = dodge")
	j.estado = Lutador.Estado.LIVRE
	roteiro.cmd = Comando.new()
	roteiro.cmd.atacar = true
	j._physics_process(DELTA)
	assert_eq(espiao.clipes.back(), "attack", "golpe leve = attack")
	for i: int in range(15):
		j._physics_process(DELTA)
	assert_eq(espiao.clipes.back(), "charge", "segurar alem do preparo = charge")
	roteiro.cmd = Comando.new()
	j._physics_process(DELTA)
	assert_eq(espiao.clipes.back(), "heavy", "soltar = golpe carregado")
	j.estado = Lutador.Estado.ATORDOADO
	j.velocidade = Vector2(50.0, 0.0)
	j._physics_process(DELTA)
	assert_eq(espiao.clipes.back(), "hurt", "ATORDOADO = hurt")


func test_C278_yaw_do_visual_deriva_do_look_at_nos_4_lados() -> void:
	var par: Array = await _jogador_com_espiao()
	var j: Jogador = par[0]
	var espiao: EspiaoVisual = par[1]
	var e: Inimigo = _inimigo()
	j.oponente = e
	var centro: Vector2 = Vector2(160.0, 88.0)
	j.global_position = centro
	# lado -> [deslocamento do inimigo, yaw do kit]: leste olha a direita (90), oeste a esquerda (-90), sul a camera (0)
	var lados: Dictionary = {
		"E": [Vector2(50.0, 0.0), 90.0],
		"N": [Vector2(0.0, -50.0), 180.0],
		"O": [Vector2(-50.0, 0.0), -90.0],
		"S": [Vector2(0.0, 50.0), 0.0],
	}
	var yaws: Array[float] = []
	for lado: String in lados.keys():
		var dados: Array = lados[lado]
		var deslocamento: Vector2 = dados[0]
		e.global_position = centro + deslocamento
		j._physics_process(DELTA)
		assert_almost_eq(angle_difference(j.global_rotation, deslocamento.angle()), 0.0, TOL, "%s: aponta para o oponente" % lado)
		var yaw: float = espiao.giros.back()
		assert_lt(_dif_angular(yaw, float(dados[1])), 0.01, "%s: yaw do kit = %s (obtido %s)" % [lado, str(dados[1]), str(yaw)])
		assert_lt(_dif_angular(yaw, GaloVisual.yaw_do_angulo(deslocamento.angle())), 0.01, "%s: Jogador usa a mesma conta do GaloVisual" % lado)
		yaws.append(yaw)
	for a: int in range(yaws.size()):
		for b: int in range(a + 1, yaws.size()):
			assert_gt(_dif_angular(yaws[a], yaws[b]), 45.0, "yaw distinto para cada lado (%d x %d)" % [a, b])


func test_C407_jogador_devolve_o_yaw_do_galo_visual_nos_4_lados_e_8_intermediarios() -> void:
	var par: Array = await _jogador_com_espiao()
	var j: Jogador = par[0]
	var espiao: EspiaoVisual = par[1]
	var e: Inimigo = _inimigo()
	j.oponente = e
	var centro: Vector2 = Vector2(160.0, 88.0)
	j.global_position = centro
	# angulo do plano (graus, 0 = +x) -> yaw pela conta 90 - graus, comparado mod 360
	var tabela: Array = [
		[0.0, 90.0], [90.0, 0.0], [180.0, 270.0], [-90.0, 180.0],
		[30.0, 60.0], [60.0, 30.0], [120.0, 330.0], [150.0, 300.0],
		[-30.0, 120.0], [-60.0, 150.0], [-120.0, 210.0], [-150.0, 240.0],
	]
	for linha: Array in tabela:
		var rad: float = deg_to_rad(float(linha[0]))
		e.global_position = centro + Vector2.from_angle(rad) * 50.0
		j._physics_process(DELTA)
		var yaw: float = espiao.giros.back()
		assert_lt(absf(wrapf(fposmod(yaw, 360.0) - float(linha[1]), -180.0, 180.0)), 0.01, "angulo %s: yaw = %s mod 360 (obtido %s)" % [str(linha[0]), str(linha[1]), str(yaw)])
		assert_lt(_dif_angular(yaw, GaloVisual.yaw_do_angulo(j.global_rotation)), 0.001, "angulo %s: mesmo yaw do GaloVisual" % str(linha[0]))


func test_C279_corpo_fica_no_plano_e_o_visual_na_posicao_projetada() -> void:
	var par: Array = await _jogador_com_espiao()
	var j: Jogador = par[0]
	var espiao: EspiaoVisual = par[1]
	j.global_position = Vector2(100.0, 40.0)
	Input.action_press("ui_right")
	await _rodar(10, func() -> void: j._physics_process(DELTA))
	Input.action_release("ui_right")
	assert_gt(j.global_position.x, 100.0, "o corpo andou para a direita")
	assert_eq(j.global_position.y, 40.0, "y do corpo segue no plano (nao vai para a tela)")
	assert_eq(espiao.pontos.back(), j.global_position, "o visual recebe a posicao do plano e projeta sozinho")
	var tela: Vector2 = GeometriaRingue.plano_para_tela(j.global_position)
	assert_ne(tela.y, j.global_position.y, "fixture: a projecao muda o y")
	assert_eq(espiao.sprite.position, (tela - espiao.apoio()).round(), "Sprite2D na posicao projetada, pe no ponto")
	assert_eq(espiao.z_index, roundi(tela.y), "profundidade = y projetado")
	assert_eq(espiao.position, Vector2.ZERO, "o no do visual nao anda com o corpo")


func test_C279_ataques_iniciados_incrementa_uma_vez_por_tecla() -> void:
	var par: Array = await _jogador_com_espiao()
	var j: Jogador = par[0]
	assert_eq(j.ataques_iniciados, 0, "comeca em 0")
	Input.action_press("ataque")
	await _rodar(30, func() -> void: j._physics_process(DELTA))
	assert_eq(j.ataques_iniciados, 1, "uma tecla = um ataque iniciado")
	assert_eq(j.estado, Lutador.Estado.CARREGANDO, "segurando, o golpe carrega")
	Input.action_release("ataque")
	await _rodar(60, func() -> void: j._physics_process(DELTA))
	assert_eq(j.ataques_iniciados, 1, "soltar dispara o mesmo golpe, sem contar outro")
	assert_eq(j.estado, Lutador.Estado.LIVRE, "golpe terminado")
