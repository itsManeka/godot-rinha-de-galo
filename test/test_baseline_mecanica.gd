extends GutTest
## Baseline de mecanica do `Lutador` nas cenas reais: trajetoria, empurrao, alcance, ring-out e IA com seed. Os
## esperados sao contas escritas a mao com os numeros do balanceamento; o teste nao toca em sprite nem em GPU. Fisica por
## tick: um no auxiliar chama o `_physics_process` do galo dentro de um quadro de fisica (fora dele o `move_and_slide` usa
## o delta do quadro de processo, que muda com `--fixed-fps`).

const CENA_JOGADOR: String = "res://jogador/Jogador.tscn"
const CENA_INIMIGO: String = "res://inimigo/Inimigo.tscn"
const CENA_RINGUE: String = "res://Ringue.tscn"
const GALO_RHODE: String = "res://dados/galos/rhode_island_red.tres"
const GALO_PLYMOUTH: String = "res://dados/galos/plymouth_rock.tres"
const GALO_INDIO: String = "res://dados/galos/indio_gigante.tres"
const DELTA: float = 1.0 / 60.0
const TOL: float = 0.001

## Trajetoria (C260): jogador em (104, 88) segurando a direita por 30 ticks. Aceleracao 900 px/s2 = 15 px/s por tick:
## 15+30+45+60+75 nos 5 primeiros e 80 (maxima do galo) nos 25 seguintes = 2225/60 px.
const TRAJ_X: float = 104.0 + 2225.0 / 60.0
const TRAJ_Y: float = 88.0
const TRAJ_VEL: Vector2 = Vector2(80.0, 0.0)


## Alcance (C258), sem o passo a frente: (tamanho atacante + tamanho alvo) x 13 + 14 x tamanho do atacante.
## Rhode (0,8) x Rhode = 32 px; Indio (1,3) x Rhode = 45,5 px. [distancia que acerta, distancia que erra].
const ALCANCE_RHODE: Array[float] = [31.9, 32.1]
const ALCANCE_INDIO: Array[float] = [45.4, 45.6]

## Ring-out (C257): distancia ao centro (240, 133) [maior que nao sai, menor que sai].
const SAIDA_JOGADOR: Array[int] = [90, 91]
const SAIDA_INIMIGO: Array[int] = [89, 90]

const IA_SEED: int = 42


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
	j.oponente = e
	e.oponente = j
	return [j, e]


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


func test_C260_trajetoria_andando_a_direita() -> void:
	var j: Jogador = _jogador()
	j.global_position = Vector2(104.0, 88.0)
	await _andar_a_direita(j, 30)
	assert_almost_eq(j.global_position.x, TRAJ_X, TOL, "x apos 30 ticks andando a direita")
	assert_eq(j.global_position.y, TRAJ_Y, "y inalterado")
	assert_eq(j.velocidade, TRAJ_VEL, "velocidade no fim = velocidade maxima do galo")
	assert_eq(j.velocidade_maxima, float(load(GALO_RHODE).get_velocidade_maxima()), "velocidade maxima vem do .tres")
	assert_eq(j.bal.aceleracao, 900.0, "aceleracao vem do balanceamento.tres")


func test_C260_trajetoria_com_adversario_gira_o_galo() -> void:
	var j: Jogador = _jogador()
	var e: Inimigo = _inimigo()
	j.oponente = e
	e.terminou = true
	e.global_position = Vector2(200.0, 40.0)
	j.global_position = Vector2(104.0, 88.0)
	await _andar_a_direita(j, 30)
	assert_almost_eq(j.global_position.x, TRAJ_X, TOL, "x com adversario")
	assert_almost_eq(j.global_position.y, TRAJ_Y, TOL, "y com adversario")
	# O galo encara o adversario no comeco do tick: a posicao antes do ultimo passo (80 px/s)
	var antes_do_passo: Vector2 = Vector2(TRAJ_X - 80.0 * DELTA, TRAJ_Y)
	assert_almost_eq(j.rotation, (e.global_position - antes_do_passo).angle(), TOL, "rotacao aponta para o adversario")


func test_C261_trajetoria_nao_depende_de_sprite_nem_de_gpu() -> void:
	var j: Jogador = _jogador()
	j.visual.sprite.texture = null
	j.visual.sprite.visible = false
	j.global_position = Vector2(104.0, 88.0)
	await _andar_a_direita(j, 30)
	assert_almost_eq(j.global_position.x, TRAJ_X, TOL, "mesma trajetoria sem textura nem sprite visivel")
	assert_eq(j.global_position.y, TRAJ_Y, "y igual sem sprite")


func test_C256_empurrao_para_longe_do_atacante_com_forca_resistencia_e_tontura() -> void:
	var par: Array = _par()
	var j: Jogador = par[0]
	var e: Inimigo = par[1]
	j.global_position = Vector2(100.0, 88.0)
	e.global_position = Vector2(140.0, 88.0)
	assert_eq([j.forca, j.resistencia, e.forca], [load(GALO_RHODE).get_forca(), 20, 104], "fixture: atributos dos .tres (Plymouth Rock forca 104)")
	assert_true(j.receber_golpe(e, 1.0, 11.0), "jogador leva o golpe")
	assert_true(e.receber_golpe(j, 1.0, 11.0), "inimigo leva o golpe")
	# tontura = 11 x 50 / (50 + resistencia); empurrao = (45 + 0,25 x (forca - resistencia)) x (1 + tontura/100)
	var tontura_j: float = 11.0 * 50.0 / 70.0
	var empurrao_j: float = (45.0 + 0.25 * float(e.forca - j.resistencia)) * (1.0 + tontura_j / 100.0)
	var tontura_e: float = 11.0 * 50.0 / (50.0 + float(e.resistencia))
	var empurrao_e: float = (45.0 + 0.25 * float(j.forca - e.resistencia)) * (1.0 + tontura_e / 100.0)
	assert_almost_eq(j.velocidade.x, -empurrao_j, TOL, "jogador empurrado para longe do inimigo (x negativo)")
	assert_almost_eq(e.velocidade.x, empurrao_e, TOL, "inimigo empurrado para longe do jogador (x positivo)")
	assert_eq([j.velocidade.y, e.velocidade.y], [0.0, 0.0], "empurrao na linha entre os dois")
	assert_almost_eq(j.tontura, tontura_j, TOL, "tontura do jogador subiu")
	assert_eq(j.estado, Lutador.Estado.ATORDOADO, "jogador atordoado")
	assert_eq(e.estado, Lutador.Estado.ATORDOADO, "inimigo atordoado")


func test_C256_forca_menor_que_resistencia_nao_inverte_o_empurrao() -> void:
	var par: Array = _par()
	var j: Jogador = par[0]
	var e: Inimigo = par[1]
	j.global_position = Vector2(100.0, 88.0)
	e.global_position = Vector2(140.0, 88.0)
	# Resistencia logo acima da forca do atacante (a forca vem do .tres, nao fixa aqui)
	j.resistencia = e.get_forca() + 10
	assert_lt(e.get_forca(), j.resistencia, "fixture: forca < resistencia")
	j.receber_golpe(e, 1.0, 11.0)
	var diferenca: float = float(e.get_forca() - j.resistencia)
	var esperado: float = (45.0 + 0.25 * diferenca) * (1.0 + 11.0 * 50.0 / (50.0 + float(j.resistencia)) / 100.0)
	assert_almost_eq(j.velocidade.x, -esperado, TOL, "empurrao menor, sempre para longe do atacante")


## Golpe leve do jogador em x=100 virado para a direita, inimigo a `d` px, sem o passo a frente: acertou?
func _acerta_a(d: float, galo_j: String) -> bool:
	Global.set_galo_selecionado(load(galo_j) as Galo)
	Global.set_galo_inimigo(load(GALO_RHODE) as Galo)
	var j: Jogador = _jogador()
	var e: Inimigo = _inimigo()
	var bal: Balanceamento = Balanceamento.padrao().duplicate() as Balanceamento
	bal.golpe_avanco = 0.0
	j.bal = bal
	j.fisica_manual = true
	j.oponente = e
	j.global_position = Vector2(100.0, 88.0)
	e.global_position = Vector2(100.0 + d, 88.0)
	var ataca: Comando = Comando.new()
	ataca.atacar = true
	j.passo(ataca, DELTA)
	for i: int in range(40):
		j.passo(Comando.new(), DELTA)
	assert_eq(j.golpes_acertados + j.golpes_errados, 1, "o golpe aconteceu e foi decidido")
	return j.golpes_acertados == 1


func test_C258_alcance_do_golpe_tamanho_08() -> void:
	assert_true(_acerta_a(ALCANCE_RHODE[0], GALO_RHODE), "a %s px acerta" % ALCANCE_RHODE[0])
	assert_false(_acerta_a(ALCANCE_RHODE[1], GALO_RHODE), "a %s px erra" % ALCANCE_RHODE[1])


func test_C258_alcance_do_golpe_tamanho_13() -> void:
	assert_eq((load(GALO_INDIO) as Galo).get_tamanho(), 1.3, "fixture: tamanho 1.3 no .tres")
	assert_true(_acerta_a(ALCANCE_INDIO[0], GALO_INDIO), "a %s px acerta" % ALCANCE_INDIO[0])
	assert_false(_acerta_a(ALCANCE_INDIO[1], GALO_INDIO), "a %s px erra" % ALCANCE_INDIO[1])


func _ringue() -> Ringue:
	var r: Ringue = add_child_autofree((load(CENA_RINGUE) as PackedScene).instantiate()) as Ringue
	await wait_physics_frames(3)
	r.jogador.terminou = true
	r.inimigo.terminou = true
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
	assert_true(r.faixa_fim.visible, "K.O! visivel")


func test_C257_ring_out_do_inimigo_ganha() -> void:
	var r: Ringue = await _ringue()
	var dentro: bool = await _saiu(r, r.inimigo, -1.0, SAIDA_INIMIGO[0])
	assert_false(dentro, "a %d px do centro o inimigo ainda esta no ringue" % SAIDA_INIMIGO[0])
	var fora: bool = await _saiu(r, r.inimigo, -1.0, SAIDA_INIMIGO[1])
	assert_true(fora, "a %d px do centro o inimigo saiu" % SAIDA_INIMIGO[1])
	assert_eq(r.resultado_luta, Global.resultado.GANHOU, "inimigo fora -> GANHOU")


func test_C257_ring_out_pelo_handler_decide_o_resultado_pelo_lado() -> void:
	var r: Ringue = await _ringue()
	r._on_saiu_do_ringue(r.inimigo.area_limite)
	r.timer_terminou.stop()
	assert_eq(r.resultado_luta, Global.resultado.GANHOU, "area do inimigo saindo -> GANHOU")
	assert_true(r.terminou, "luta terminou")
	var r2: Ringue = await _ringue()
	r2._on_saiu_do_ringue(r2.jogador.area_limite)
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


func test_C491_baseline_relativo_ao_centro_ring_out_retangulos_e_trajetoria() -> void:
	var centro: Vector2 = GeometriaRingue.centro()
	assert_eq(centro, Vector2(240.0, 133.0), "C491: centro do ringue do quadro novo")
	# Ring-out: as mesmas distancias do baseline (90/91 jogador, 89/90 inimigo), agora medidas a partir do centro vigente
	var r: Ringue = await _ringue()
	assert_false(await _saiu(r, r.jogador, 1.0, SAIDA_JOGADOR[0]), "C491: a %d px do centro o jogador segue no ringue" % SAIDA_JOGADOR[0])
	assert_true(await _saiu(r, r.jogador, 1.0, SAIDA_JOGADOR[1]), "C491: a %d px do centro o jogador saiu" % SAIDA_JOGADOR[1])
	assert_false(await _saiu(r, r.inimigo, -1.0, SAIDA_INIMIGO[0]), "C491: a %d px do centro o inimigo segue no ringue" % SAIDA_INIMIGO[0])
	assert_true(await _saiu(r, r.inimigo, -1.0, SAIDA_INIMIGO[1]), "C491: a %d px do centro o inimigo saiu" % SAIDA_INIMIGO[1])
	# Os retangulos derivados do centro sao a area do baseline legado deslocada por (80, 45)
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
	assert_almost_eq(j.global_position.x - centro.x, GeometriaRingue.entrada_jogador().x - centro.x + TRAJ_X - 104.0, TOL, "C491: 30 ticks andam a mesma distancia")
	assert_almost_eq(j.global_position.y - centro.y, GeometriaRingue.entrada_jogador().y - centro.y, TOL, "C491: y relativo ao centro inalterado")


## Roda 240 ticks da IA (seed dada) contra um jogador parado e devolve [posicao, estado] a cada 20 ticks.
func _roda_ia(semente: int) -> Array:
	var par: Array = _par()
	var j: Jogador = par[0]
	var e: Inimigo = par[1]
	j.terminou = true
	var sorteio: RandomNumberGenerator = RandomNumberGenerator.new()
	sorteio.seed = semente
	e.controlador = ControladorIA.new(Temperamento.por_id("agressivo"), NivelIA.por_numero(3), sorteio)
	j.global_position = Vector2(280.0, 133.0)
	e.global_position = Vector2(200.0, 133.0)
	var registro: Array = []
	var contador: Array[int] = [0]
	seed(1)
	var esperado_global: int = randi()
	seed(1)
	await _rodar(240, func() -> void:
		e._physics_process(DELTA)
		contador[0] += 1
		if contador[0] % 20 == 0:
			registro.append([e.global_position, e.estado, e.ataques_iniciados])
	)
	assert_eq(randi(), esperado_global, "a IA sorteia so na propria RNG")
	j.queue_free()
	e.queue_free()
	await get_tree().process_frame
	return registro


func test_C259_ia_com_seed_repete_posicoes_estados_e_golpes_sem_a_rng_global() -> void:
	var primeira: Array = await _roda_ia(IA_SEED)
	var segunda: Array = await _roda_ia(IA_SEED)
	var outra: Array = await _roda_ia(IA_SEED + 1)
	assert_eq(primeira.size(), 12, "12 checkpoints")
	assert_eq(segunda, primeira, "mesma seed, mesma luta")
	assert_ne(outra, primeira, "outra seed, outra luta")
	assert_gt(int((primeira.back() as Array)[2]), 0, "a IA golpeou nos 4 s")


func test_C259_ia_na_borda_volta_para_o_centro() -> void:
	var par: Array = _par()
	var j: Jogador = par[0]
	var e: Inimigo = par[1]
	j.terminou = true
	var centro: Vector2 = GeometriaRingue.centro()
	j.global_position = centro
	e.global_position = centro + Vector2(72.0, 0.0)
	await _rodar(20, func() -> void: e._physics_process(DELTA))
	assert_lt(e.global_position.distance_to(centro), 66.0, "a IA saiu da borda na direcao do centro")
