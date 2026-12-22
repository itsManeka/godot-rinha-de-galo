extends GutTest
## Baseline de mecanica do E1 (f685 T1): numeros do HEAD antes de o galo virar GaloVisual (T6/T7). Os esperados sao
## constantes medidas no codigo atual; o teste nao toca em sprite nem em GPU. Fisica por tick: um no auxiliar chama o
## `_physics_process` do galo dentro de um quadro de fisica (fora dele o `move_and_slide` usa o delta do quadro de
## processo, que muda com `--fixed-fps`).

const CENA_JOGADOR: String = "res://jogador/Jogador.tscn"
const CENA_INIMIGO: String = "res://inimigo/Inimigo.tscn"
const CENA_RINGUE: String = "res://Ringue.tscn"
const GALO_RHODE: String = "res://dados/galos/rhode_island_red.tres"
const GALO_PLYMOUTH: String = "res://dados/galos/plymouth_rock.tres"
const GALO_INDIO: String = "res://dados/galos/indio_gigante.tres"
const DELTA: float = 1.0 / 60.0
const TOL: float = 0.001

## Trajetoria (C260): jogador em (104, 88) segurando a direita por 30 ticks, sem adversario.
const TRAJ_X: float = 138.25
const TRAJ_Y: float = 88.0
const TRAJ_VEL: Vector2 = Vector2(80.0, 0.0)
## Trajetoria com adversario em (200, 40): o `look_at` gira o galo.
const TRAJ_OLHAR_X: float = 138.25
const TRAJ_OLHAR_Y: float = 88.0
const TRAJ_OLHAR_ROT: float = -0.65043967962265

## Empurrao (C256): jogador (rhode, resistencia 20) x inimigo (plymouth, forca 60) e o inverso.
const PUSH_J_VEL: Vector2 = Vector2(-40.0, 0.0)
const PUSH_E_VEL: Vector2 = Vector2(80.0, 0.0)
const PUSH_INVERTIDO_VEL: Vector2 = Vector2(15.0, 0.0)
const RESISTENCIA_ALTA: int = 75

## Alcance (C258): distancia em x entre o jogador (em 100) e o inimigo; [maior distancia que entra, menor que nao entra].
const ALCANCE_RHODE: Array[int] = [11, 12]
const ALCANCE_INDIO: Array[int] = [19, 20]

## Ring-out (C257): distancia ao centro (240, 133) [maior que nao sai, menor que sai].
const SAIDA_JOGADOR: Array[int] = [90, 91]
const SAIDA_INIMIGO: Array[int] = [89, 90]

## IA com seed 42 (C259): a cada 20 ticks [estado, destino.x, destino.y, pos.x, pos.y] logo antes do timeout da troca de estado.
const IA_SEED: int = 42
## f855 T5: os mesmos valores do quadro legado com o deslocamento constante (80, 45) nas posicoes e nos destinos (o 1o destino,
## 0,0, e o inicial: nao e sorteado).
const IA_CHECKPOINTS: Array = [
	[2, 0.0, 0.0, 200.0, 133.0],
	[4, 131.244628906, 157.21396637, 179.432601929, 140.243354797],
	[3, 131.244628906, 157.21396637, 181.195083618, 143.399490356],
	[3, 131.244628906, 157.21396637, 209.37272644, 140.433700562],
	[3, 131.244628906, 157.21396637, 237.550521851, 137.467918396],
	[3, 131.244628906, 157.21396637, 260.643722534, 135.046524048],
	[4, 291.691436768, 99.177894592, 272.376022339, 116.034095764],
	[4, 202.905044556, 100.278621674, 266.023269653, 105.817707062],
	[3, 202.905044556, 100.278621674, 263.471969604, 116.765167236],
	[3, 202.905044556, 100.278621674, 277.080673218, 118.38193512],
	[3, 202.905044556, 100.278621674, 277.323303223, 118.365097046],
	[4, 315.787612915, 74.234268188, 291.463241577, 111.432876587],
]
## IA fora da area de controle, seed 7: 5 destinos.
const IA_FORA_SEED: int = 7
const IA_FORA_DESTINOS: Array[Vector2] = [
	Vector2(270.0833, 145.2931),
	Vector2(178.38851, 150.7964),
	Vector2(279.4067, 127.84325),
	Vector2(282.5931, 95.44601),
	Vector2(289.8319, 123.70116),
]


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
	Input.action_release("ui_right")
	_ticker = add_child_autofree(Ticker.new()) as Ticker


func after_each() -> void:
	Input.action_release("ui_right")
	Global.set_galo_selecionado(null)
	Global.set_galo_inimigo(null)
	Global.set_tipo_luta_iniciado(null)


func _jogador() -> Jogador:
	var j: Jogador = add_child_autofree((load(CENA_JOGADOR) as PackedScene).instantiate()) as Jogador
	j.set_physics_process(false)
	return j


func _inimigo() -> Inimigo:
	var e: Inimigo = add_child_autofree((load(CENA_INIMIGO) as PackedScene).instantiate()) as Inimigo
	e.set_physics_process(false)
	return e


func _par() -> Array:
	var j: Jogador = _jogador()
	var e: Inimigo = _inimigo()
	j.inimigo = e
	e.jogador = j
	return [j, e]


func _parar_timers(e: Inimigo) -> void:
	e.timer_atacar.stop()
	e.timer_troca_estado.stop()
	e.timer_perambular.stop()


func _rodar(ticks: int, passo: Callable) -> void:
	_ticker.passo = passo
	_ticker.restantes = ticks
	await _ticker.concluido
	# O await retoma dentro da emissao do sinal: um quadro depois o Ticker pode ser liberado sem erro de engine
	await get_tree().process_frame


func _andar_a_direita(j: Jogador, ticks: int) -> void:
	Input.action_press("ui_right")
	await _rodar(ticks, func() -> void: j._physics_process(DELTA))
	Input.action_release("ui_right")


func test_C260_trajetoria_andando_a_direita_igual_ao_head() -> void:
	var j: Jogador = _jogador()
	j.global_position = Vector2(104.0, 88.0)
	await _andar_a_direita(j, 30)
	gut.p("MED traj x=%s y=%s vel=%s" % [str(j.global_position.x), str(j.global_position.y), str(j.velocidade)])
	assert_almost_eq(j.global_position.x, TRAJ_X, TOL, "x apos 30 ticks andando a direita")
	assert_eq(j.global_position.y, TRAJ_Y, "y inalterado")
	assert_eq(j.velocidade, TRAJ_VEL, "velocidade no fim = velocidade maxima do galo")
	assert_eq(j.VELOCIDADE_MAXIMA, load(GALO_RHODE).get_velocidade_maxima(), "velocidade maxima vem do .tres")
	assert_eq(j.ACELERACAO, Balanceamento.padrao().aceleracao, "aceleracao vem do balanceamento.tres")


func test_C260_trajetoria_com_adversario_gira_o_galo_igual_ao_head() -> void:
	var j: Jogador = _jogador()
	var e: Inimigo = _inimigo()
	j.inimigo = e
	e.terminou = true
	e.global_position = Vector2(200.0, 40.0)
	j.global_position = Vector2(104.0, 88.0)
	await _andar_a_direita(j, 30)
	gut.p("MED traj_olhar x=%s y=%s rot=%s" % [str(j.global_position.x), str(j.global_position.y), str(j.rotation)])
	assert_almost_eq(j.global_position.x, TRAJ_OLHAR_X, TOL, "x com adversario")
	assert_almost_eq(j.global_position.y, TRAJ_OLHAR_Y, TOL, "y com adversario")
	assert_almost_eq(j.rotation, TRAJ_OLHAR_ROT, TOL, "look_at no inimigo (rotation do corpo)")


func test_C261_trajetoria_nao_depende_de_sprite_nem_de_gpu() -> void:
	var j: Jogador = _jogador()
	j.visual.sprite.texture = null
	j.visual.sprite.visible = false
	j.global_position = Vector2(104.0, 88.0)
	await _andar_a_direita(j, 30)
	assert_almost_eq(j.global_position.x, TRAJ_X, TOL, "mesma trajetoria sem textura nem sprite visivel")
	assert_eq(j.global_position.y, TRAJ_Y, "y igual sem sprite")


func test_C256_empurrao_velocidade_e_modulo_forca_menos_resistencia() -> void:
	var par: Array = _par()
	var j: Jogador = par[0]
	var e: Inimigo = par[1]
	j.global_position = Vector2(100.0, 88.0)
	e.global_position = Vector2(140.0, 88.0)
	var galo_j: Galo = load(GALO_RHODE) as Galo
	var galo_e: Galo = load(GALO_PLYMOUTH) as Galo
	assert_gt(galo_e.get_forca(), galo_j.get_resistencia(), "fixture: forca do atacante > resistencia do alvo")
	j.recebeu_ataque()
	e.recebeu_ataque()
	assert_eq(j.velocidade, PUSH_J_VEL, "jogador empurrado para longe do inimigo (x negativo)")
	assert_eq(e.velocidade, PUSH_E_VEL, "inimigo empurrado para longe do jogador (x positivo)")
	assert_eq(j.velocidade.length(), float(galo_e.get_forca() - galo_j.get_resistencia()), "modulo = forca do inimigo - resistencia do jogador (.tres)")
	assert_eq(e.velocidade.length(), float(galo_j.get_forca() - galo_e.get_resistencia()), "modulo = forca do jogador - resistencia do inimigo (.tres)")
	assert_eq(j.estado, Jogador.ATACADO, "jogador em ATACADO")
	assert_eq(e.estado, Inimigo.ATACADO, "inimigo em ATACADO")


func test_C256_empurrao_com_forca_menor_que_resistencia_mantem_o_modulo() -> void:
	var par: Array = _par()
	var j: Jogador = par[0]
	var e: Inimigo = par[1]
	j.global_position = Vector2(100.0, 88.0)
	e.global_position = Vector2(140.0, 88.0)
	j.resistencia = RESISTENCIA_ALTA
	assert_lt(e.get_forca(), j.resistencia, "fixture: forca < resistencia (ordem invertida)")
	j.recebeu_ataque()
	assert_eq(j.velocidade, PUSH_INVERTIDO_VEL, "HEAD: forca menor que resistencia inverte o sentido, modulo = |forca - resistencia|")
	assert_eq(j.velocidade.length(), float(absi(e.get_forca() - j.resistencia)), "modulo = |forca - resistencia|")


## Devolve se o jogador (galo `galo_j`, em x=100) registrou o inimigo (rhode) dentro da AreaColisao a `d` px em x,
## chegando de longe (a area precisa entrar).
func _entrou_area(j: Jogador, e: Inimigo, d: int) -> bool:
	e.global_position = Vector2(300.0, 88.0)
	await wait_physics_frames(3)
	_parar_timers(e)
	e.global_position = Vector2(100.0 + d, 88.0)
	await wait_physics_frames(3)
	_parar_timers(e)
	return j.entrou_area_inimigo


func _alcance(galo_j: String, limites: Array[int]) -> void:
	Global.set_galo_selecionado(load(galo_j) as Galo)
	Global.set_galo_inimigo(load(GALO_RHODE) as Galo)
	var par: Array = _par()
	var j: Jogador = par[0]
	var e: Inimigo = par[1]
	j.terminou = true
	e.terminou = true
	j.global_position = Vector2(100.0, 88.0)
	var dentro: bool = await _entrou_area(j, e, limites[0])
	var fora: bool = await _entrou_area(j, e, limites[1])
	assert_true(dentro, "a %d px o inimigo entra na AreaColisao" % limites[0])
	assert_false(fora, "a %d px o inimigo fica fora da AreaColisao" % limites[1])


func test_C258_alcance_do_ataque_tamanho_08() -> void:
	await _alcance(GALO_RHODE, ALCANCE_RHODE)


func test_C258_alcance_do_ataque_tamanho_13() -> void:
	assert_eq((load(GALO_INDIO) as Galo).get_tamanho(), 1.3, "fixture: tamanho 1.3 no .tres")
	await _alcance(GALO_INDIO, ALCANCE_INDIO)


func _ringue() -> Ringue:
	var r: Ringue = add_child_autofree((load(CENA_RINGUE) as PackedScene).instantiate()) as Ringue
	await wait_physics_frames(3)
	r.jogador.terminou = true
	r.inimigo.terminou = true
	_parar_timers(r.inimigo)
	r.timer_terminou.stop()
	return r


## Teleporta o galo ao centro, espera o contato registrar, leva-o a `d` px do centro e devolve se a luta terminou.
func _saiu(r: Ringue, galo: CharacterBody2D, lado: float, d: int) -> bool:
	r.terminou = false
	r.resultado_luta = null
	galo.global_position = Vector2(240.0, 133.0)
	await wait_physics_frames(3)
	r.timer_terminou.stop()
	r.terminou = false
	galo.global_position = Vector2(240.0 + lado * d, 133.0)
	await wait_physics_frames(3)
	r.timer_terminou.stop()
	return r.terminou


func test_C257_ring_out_do_jogador_perde() -> void:
	var r: Ringue = await _ringue()
	var dentro: bool = await _saiu(r, r.jogador, 1.0, SAIDA_JOGADOR[0])
	assert_false(dentro, "a %d px do centro o jogador ainda esta no ringue" % SAIDA_JOGADOR[0])
	var fora: bool = await _saiu(r, r.jogador, 1.0, SAIDA_JOGADOR[1])
	assert_true(fora, "a %d px do centro o jogador saiu" % SAIDA_JOGADOR[1])
	assert_eq(r.resultado_luta, Global.resultado.PERDEU, "jogador fora -> PERDEU")
	assert_true(r.label_fim.visible, "K.O! visivel")


func test_C257_ring_out_do_inimigo_ganha() -> void:
	var r: Ringue = await _ringue()
	var dentro: bool = await _saiu(r, r.inimigo, -1.0, SAIDA_INIMIGO[0])
	assert_false(dentro, "a %d px do centro o inimigo ainda esta no ringue" % SAIDA_INIMIGO[0])
	var fora: bool = await _saiu(r, r.inimigo, -1.0, SAIDA_INIMIGO[1])
	assert_true(fora, "a %d px do centro o inimigo saiu" % SAIDA_INIMIGO[1])
	assert_eq(r.resultado_luta, Global.resultado.GANHOU, "inimigo fora -> GANHOU")


func test_C257_ring_out_pelo_handler_decide_o_resultado_pelo_lado() -> void:
	var r: Ringue = await _ringue()
	r._on_saiu_do_ringue(r.inimigo.get_node("AreaLimite") as Area2D)
	r.timer_terminou.stop()
	assert_eq(r.resultado_luta, Global.resultado.GANHOU, "area do inimigo saindo -> GANHOU")
	assert_true(r.terminou, "luta terminou")
	var r2: Ringue = await _ringue()
	r2._on_saiu_do_ringue(r2.jogador.get_node("AreaLimite") as Area2D)
	r2.timer_terminou.stop()
	assert_eq(r2.resultado_luta, Global.resultado.PERDEU, "area do jogador saindo -> PERDEU")


func _forma(area: Area2D) -> CircleShape2D:
	for filho: Node in area.get_children():
		if filho is CollisionShape2D:
			return (filho as CollisionShape2D).shape as CircleShape2D
	return null


func _centro(area: Area2D) -> Vector2:
	for filho: Node in area.get_children():
		if filho is CollisionShape2D:
			return (filho as CollisionShape2D).global_position
	return Vector2.INF


func test_C257_geometria_do_ringue_e_do_limite_da_ia() -> void:
	var r: Ringue = await _ringue()
	var ringue: Area2D = r.get_node("Ringue") as Area2D
	var limite: Area2D = r.get_node("LimiteIA") as Area2D
	assert_eq(_forma(ringue).radius, 80.0, "AreaRingue r=80")
	assert_eq(_forma(limite).radius, 64.0, "LimiteIA r=64")
	assert_eq(_centro(ringue), Vector2(240.0, 133.0), "centro do ringue")
	assert_eq(_centro(limite), Vector2(240.0, 133.0), "centro do limite da IA")


func test_C491_baseline_relativo_ao_centro_ring_out_perambular_e_trajetoria() -> void:
	var centro: Vector2 = GeometriaRingue.centro()
	assert_eq(centro, Vector2(240.0, 133.0), "C491: centro do ringue do quadro novo")
	# Ring-out: as mesmas distancias do baseline (90/91 jogador, 89/90 inimigo), agora medidas a partir do centro vigente
	var r: Ringue = await _ringue()
	assert_false(await _saiu(r, r.jogador, 1.0, SAIDA_JOGADOR[0]), "C491: a %d px do centro o jogador segue no ringue" % SAIDA_JOGADOR[0])
	assert_true(await _saiu(r, r.jogador, 1.0, SAIDA_JOGADOR[1]), "C491: a %d px do centro o jogador saiu" % SAIDA_JOGADOR[1])
	assert_false(await _saiu(r, r.inimigo, -1.0, SAIDA_INIMIGO[0]), "C491: a %d px do centro o inimigo segue no ringue" % SAIDA_INIMIGO[0])
	assert_true(await _saiu(r, r.inimigo, -1.0, SAIDA_INIMIGO[1]), "C491: a %d px do centro o inimigo saiu" % SAIDA_INIMIGO[1])
	# Perambular: o retangulo de retorno e a area do baseline legado deslocados por (80, 45)
	var desloc: Vector2 = Vector2(80.0, 45.0)
	assert_eq(GeometriaRingue.limites_retorno().position, Vector2(92.0, 50.0) + desloc, "C491: canto min do retorno = legado + (80, 45)")
	assert_eq(GeometriaRingue.limites_retorno().end, Vector2(225.0, 125.0) + desloc, "C491: canto max do retorno = legado + (80, 45)")
	assert_eq(GeometriaRingue.limites_perambular().position, desloc, "C491: area de perambular = legado + (80, 45)")
	# Trajetoria: 30 ticks a direita a partir da entrada do jogador andam a mesma distancia relativa ao centro
	r.timer_terminou.stop()
	r.queue_free()
	await get_tree().process_frame
	var j: Jogador = _jogador()
	j.global_position = GeometriaRingue.entrada_jogador()
	await _andar_a_direita(j, 30)
	assert_almost_eq(j.global_position.x - centro.x, TRAJ_X - 160.0, TOL, "C491: deslocamento em x apos 30 ticks relativo ao centro")
	assert_almost_eq(j.global_position.y - centro.y, TRAJ_Y - 88.0, TOL, "C491: y relativo ao centro inalterado")


func test_C259_ia_com_seed_mesma_sequencia_de_estados_e_destinos() -> void:
	var par: Array = _par()
	var j: Jogador = par[0]
	var e: Inimigo = par[1]
	j.terminou = true
	j.global_position = Vector2(280.0, 133.0)
	e.global_position = Vector2(200.0, 133.0)
	e.dentro_da_area = true
	seed(IA_SEED)
	e.troca_estado([Inimigo.BUSCAR, Inimigo.PARADO, Inimigo.PERAMBULAR])
	var registro: Array = []
	var contador: Array[int] = [0]
	await _rodar(240, func() -> void:
		_parar_timers(e)
		e._physics_process(DELTA)
		var i: int = contador[0]
		contador[0] = i + 1
		if i % 20 == 19:
			registro.append([e.estado, e.destino_perambular.x, e.destino_perambular.y, e.global_position.x, e.global_position.y])
			e._on_TimerTrocaEstado_timeout()
	)
	gut.p("MED ia %s" % str(registro))
	assert_eq(registro.size(), IA_CHECKPOINTS.size(), "mesmo numero de checkpoints")
	for k: int in range(mini(registro.size(), IA_CHECKPOINTS.size())):
		var obtido: Array = registro[k]
		var esperado: Array = IA_CHECKPOINTS[k]
		assert_eq(obtido[0], esperado[0], "estado no checkpoint %d" % k)
		for c: int in range(1, 5):
			assert_almost_eq(float(obtido[c]), float(esperado[c]), TOL, "campo %d do checkpoint %d" % [c, k])


func test_C259_destino_fora_da_area_cai_no_retangulo_do_balanceamento() -> void:
	var par: Array = _par()
	var e: Inimigo = par[1]
	e.dentro_da_area = false
	seed(IA_FORA_SEED)
	var retorno: Rect2 = GeometriaRingue.limites_retorno()
	var sorteados: Array[Vector2] = []
	for i: int in range(5):
		e.atualiza_perambular()
		_parar_timers(e)
		sorteados.append(e.destino_perambular)
		assert_between(e.destino_perambular.x, retorno.position.x, retorno.end.x, "x do destino %d dentro do retangulo de retorno da GeometriaRingue" % i)
		assert_between(e.destino_perambular.y, retorno.position.y, retorno.end.y, "y do destino %d dentro do retangulo de retorno da GeometriaRingue" % i)
		if i < IA_FORA_DESTINOS.size():
			assert_almost_eq(e.destino_perambular.x, IA_FORA_DESTINOS[i].x, TOL, "x do destino %d com seed" % i)
			assert_almost_eq(e.destino_perambular.y, IA_FORA_DESTINOS[i].y, TOL, "y do destino %d com seed" % i)
	gut.p("MED ia_fora %s" % str(sorteados))
	assert_eq(IA_FORA_DESTINOS.size(), 5, "5 destinos do HEAD gravados")
