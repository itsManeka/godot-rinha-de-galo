extends GutTest
## Inimigo usa GaloVisual (f685 T7). O corpo segue no plano (fisica e colisao do HEAD); o visual e top_level, sem scale e
## sem rotacao. Sem GPU (GUT headless) o quadro nao e montado; o mapa estado->clipe e o tempo do ataque usam um quadro
## espiao injetado.

const CENA_INIMIGO: String = "res://inimigo/Inimigo.tscn"
const PASTA_GALOS: String = "res://dados/galos/"
const GALO_RHODE: String = "res://dados/galos/rhode_island_red.tres"
const GALO_PLYMOUTH: String = "res://dados/galos/plymouth_rock.tres"
const MODELO_PADRAO: String = "res://assets/modelos/asil/asil.glb"
const DELTA: float = 1.0 / 60.0
const TOL: float = 0.001

## IA com seed 42 (mesmos checkpoints da T1/C259): a cada 20 ticks [estado, destino.x, destino.y, pos.x, pos.y].
const IA_SEED: int = 42
## f855 T5: os mesmos valores do quadro legado com o deslocamento constante (80, 45).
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

## Sorteio da raca (C283): racas sorteadas por `get_galo_aleatorio_normal` com seed 1234, 8 chamadas seguidas (medido no GaloManager, que a T7 nao altera).
const RACA_SEED: int = 1234
const RACAS_SORTEADAS: Array[String] = [
	"Brahma", "American Game", "Shamo", "Plymouth Rock", "Plymouth Rock", "Asil", "American Game", "Índio Gigante"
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


class EspiaoModelo extends Modelo3D:
	var duracoes: Dictionary = {}

	func duracao(clipe: String) -> float:
		return float(duracoes.get(clipe, 0.0))


class EspiaoQuadro extends QuadroLinhas:
	var clipes: Array[String] = []
	var tempos: Array[float] = []
	var giros: Array[float] = []

	func girar(yaw_graus: float) -> void:
		giros.append(yaw_graus)

	func tocar(clipe: String, tempo: float) -> bool:
		clipes.append(clipe)
		tempos.append(tempo)
		return true


var _ticker: Ticker = null


func before_each() -> void:
	Global.set_galo_selecionado(load(GALO_RHODE) as Galo)
	Global.set_galo_inimigo(load(GALO_PLYMOUTH) as Galo)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	_ticker = add_child_autofree(Ticker.new()) as Ticker


func after_each() -> void:
	Global.set_galo_selecionado(null)
	Global.set_galo_inimigo(null)
	Global.set_tipo_luta_iniciado(null)
	randomize()
	# Dois quadros antes do autofree liberar o visual montado (ver `_com_espiao`).
	await wait_process_frames(2)


## Distancia angular (graus) entre `obtido` (reduzido a 0..360) e `esperado`, sem o salto do corte 0/360.
func _dif_mod360(obtido: float, esperado: float) -> float:
	return absf(wrapf(fposmod(obtido, 360.0) - esperado, -180.0, 180.0))


func _tres_do_disco() -> Array[String]:
	var tres: Array[String] = []
	for arquivo: String in DirAccess.get_files_at(PASTA_GALOS):
		if arquivo.ends_with(".tres"):
			tres.append(PASTA_GALOS + arquivo)
	return tres


func _inimigo() -> Inimigo:
	var e: Inimigo = add_child_autofree((load(CENA_INIMIGO) as PackedScene).instantiate()) as Inimigo
	e.set_physics_process(false)
	e.set_process(false)
	return e


func _rodar(ticks: int, passo: Callable) -> void:
	_ticker.passo = passo
	_ticker.restantes = ticks
	await _ticker.concluido
	await get_tree().process_frame


func _parar_timers(e: Inimigo) -> void:
	e.timer_atacar.stop()
	e.timer_troca_estado.stop()
	e.timer_perambular.stop()


func _com_espiao(e: Inimigo, duracoes: Dictionary) -> EspiaoQuadro:
	# Com GPU o _ready montou o quadro real; injetar o espiao o libera. Dois quadros antes, para o renderer ja ter
	# processado o quadro real (liberar no mesmo quadro da montagem imprime `Parameter "material" is null`).
	await wait_process_frames(2)
	var espiao: EspiaoQuadro = EspiaoQuadro.new()
	var cor: EspiaoModelo = EspiaoModelo.new()
	cor.duracoes = duracoes
	espiao.add_child(cor)
	espiao.cor = cor
	e.visual.injetar_quadro(espiao)
	return espiao


func test_C281_colisao_efetiva_igual_ao_head_para_as_doze_racas() -> void:
	var tres: Array[String] = _tres_do_disco()
	assert_eq(tres.size(), 12, "12 .tres em dados/galos/")
	var posicao: Vector2 = Vector2(57.0, 33.0)
	for caminho: String in tres:
		var galo: Galo = load(caminho) as Galo
		Global.set_galo_inimigo(galo)
		var e: Inimigo = _inimigo()
		e.global_position = posicao
		var t: float = galo.get_tamanho()
		# Calculo antigo: a colisao e a forma local do .tscn vezes o tamanho da raca, ao redor da posicao do corpo.
		var corpo: CollisionShape2D = e.get_node("Corpo") as CollisionShape2D
		var area: CollisionShape2D = e.get_node("AreaColisao/Shape") as CollisionShape2D
		var limite: CollisionShape2D = e.get_node("AreaLimite/Shape") as CollisionShape2D
		assert_almost_eq(corpo.global_transform.get_scale().x, t, TOL, "%s: escala x efetiva do Corpo = tamanho" % caminho)
		assert_almost_eq(corpo.global_transform.get_scale().y, t, TOL, "%s: escala y efetiva do Corpo = tamanho" % caminho)
		assert_almost_eq(corpo.global_position.x, posicao.x, TOL, "%s: Corpo na posicao do plano" % caminho)
		assert_almost_eq(area.global_position.x, posicao.x + 10.0 * t, TOL, "%s: AreaColisao a 10 * tamanho do corpo (x)" % caminho)
		assert_almost_eq(area.global_position.y, posicao.y, TOL, "%s: AreaColisao a 10 * tamanho do corpo (y)" % caminho)
		assert_almost_eq(limite.global_position.x, posicao.x - 6.0 * t, TOL, "%s: AreaLimite a -6 * tamanho do corpo" % caminho)
		assert_almost_eq(area.global_transform.get_scale().x, t, TOL, "%s: escala efetiva da AreaColisao = tamanho" % caminho)
		assert_almost_eq(limite.global_transform.get_scale().x, t, TOL, "%s: escala efetiva da AreaLimite = tamanho" % caminho)
		assert_almost_eq(corpo.global_transform.get_rotation(), 1.5708, TOL, "%s: Corpo deitado como no HEAD" % caminho)
		var capsula: CapsuleShape2D = corpo.shape as CapsuleShape2D
		assert_eq(capsula.radius, 7.0, "%s: raio do Corpo no .tscn" % caminho)
		assert_eq(capsula.height, 26.0, "%s: altura do Corpo no .tscn" % caminho)
		assert_eq((area.shape as CapsuleShape2D).height, 14.0, "%s: altura da AreaColisao no .tscn" % caminho)
		assert_eq((limite.shape as CircleShape2D).radius, 7.0, "%s: raio da AreaLimite no .tscn" % caminho)
		# O visual nao herda scale nem rotacao do corpo.
		assert_eq(e.visual.global_transform.get_scale(), Vector2.ONE, "%s: visual sem scale efetivo" % caminho)
		assert_eq(e.visual.scale, Vector2.ONE, "%s: scale do no visual = ONE" % caminho)
		assert_eq(e.visual.sprite.scale, Vector2.ONE, "%s: scale do Sprite2D = ONE" % caminho)
		assert_eq(e.visual.global_transform.get_rotation(), 0.0, "%s: visual sem rotacao efetiva" % caminho)


## Para cada raca de dados/galos/: instancia o Inimigo e confere o scale do no `caminho_no` ("" = a raiz); `tamanho` = true
## espera Vector2(tamanho, tamanho), false espera Vector2.ONE.
func _confere_scale_nas_doze_racas(caminho_no: String, com_tamanho: bool, rotulo: String) -> void:
	var tres: Array[String] = _tres_do_disco()
	assert_eq(tres.size(), 12, "12 .tres em dados/galos/")
	for caminho: String in tres:
		var galo: Galo = load(caminho) as Galo
		Global.set_galo_inimigo(galo)
		var e: Inimigo = _inimigo()
		var alvo: Node2D = e if caminho_no == "" else e.get_node(caminho_no) as Node2D
		var esperado: Vector2 = Vector2(galo.get_tamanho(), galo.get_tamanho()) if com_tamanho else Vector2.ONE
		assert_eq(alvo.scale, esperado, "%s: %s" % [caminho, rotulo])


func test_C411_inimigo_scale_da_raiz_e_one_nas_doze_racas() -> void:
	var tres: Array[String] = _tres_do_disco()
	assert_eq(tres.size(), 12, "12 .tres em dados/galos/")
	for caminho: String in tres:
		Global.set_galo_inimigo(load(caminho) as Galo)
		var e: Inimigo = _inimigo()
		assert_eq(e.scale, Vector2.ONE, "Inimigo.scale = ONE")


func test_C412_corpo_scale_igual_ao_tamanho_nas_doze_racas() -> void:
	_confere_scale_nas_doze_racas("Corpo", true, "Corpo.scale = tamanho")


func test_C413_area_colisao_scale_igual_ao_tamanho_nas_doze_racas() -> void:
	_confere_scale_nas_doze_racas("AreaColisao", true, "AreaColisao.scale = tamanho")


func test_C414_area_limite_scale_igual_ao_tamanho_nas_doze_racas() -> void:
	_confere_scale_nas_doze_racas("AreaLimite", true, "AreaLimite.scale = tamanho")


func test_C281_visual_nao_gira_com_o_corpo_e_fica_na_posicao_projetada() -> void:
	var e: Inimigo = _inimigo()
	e.global_position = Vector2(200.0, 40.0)
	e.rotation = 1.0
	e._process(DELTA)
	assert_eq(e.visual.global_transform.get_rotation(), 0.0, "corpo girado e visual parado")
	assert_eq(e.visual.sprite.rotation, 0.0, "Sprite2D sem rotacao")
	assert_eq(e.global_position, Vector2(200.0, 40.0), "corpo continua no plano (nao vai para a tela)")
	# f855 T5: a projecao do chao gira em torno do centro vigente do ringue (GeometriaRingue)
	var ponto: Vector2 = GeometriaRingue.plano_para_tela(e.global_position)
	var apoio: Vector2 = e.visual.apoio()
	assert_eq(e.visual.sprite.position, (ponto - apoio).round(), "Sprite2D na posicao projetada, arredondado")
	assert_eq(e.visual.z_index, roundi(ponto.y), "profundidade = y projetado")


func test_C282_mapa_estado_clipe_do_inimigo() -> void:
	assert_eq(Inimigo.clipe_do_estado(Inimigo.PARADO), "idle", "PARADO = idle")
	assert_eq(Inimigo.clipe_do_estado(Inimigo.BUSCAR), "walk", "BUSCAR = walk")
	assert_eq(Inimigo.clipe_do_estado(Inimigo.PERAMBULAR), "walk", "PERAMBULAR = walk")
	assert_eq(Inimigo.clipe_do_estado(Inimigo.ATAQUE), "attack", "ATAQUE = attack")
	assert_eq(Inimigo.clipe_do_estado(Inimigo.ATACADO), "idle", "ATACADO = idle")


func test_C282_o_visual_toca_o_clipe_do_estado_em_cada_quadro() -> void:
	var e: Inimigo = _inimigo()
	var espiao: EspiaoQuadro = await _com_espiao(e, {"idle": 1.0, "walk": 0.8, "attack": 0.5})
	var esperado: Dictionary = {
		Inimigo.PARADO: "idle",
		Inimigo.BUSCAR: "walk",
		Inimigo.PERAMBULAR: "walk",
		Inimigo.ATAQUE: "attack",
		Inimigo.ATACADO: "idle",
	}
	for estado_ia: int in esperado:
		e.estado = estado_ia
		e._process(DELTA)
		assert_eq(e.visual.clipe_atual, esperado[estado_ia], "estado %d toca o clipe %s" % [estado_ia, esperado[estado_ia]])
		assert_eq(espiao.clipes.back(), esperado[estado_ia], "estado %d: o quadro recebe o clipe %s" % [estado_ia, esperado[estado_ia]])


func test_C282_clipe_attack_cabe_na_janela_de_meio_segundo_do_relogio() -> void:
	var e: Inimigo = _inimigo()
	var espiao: EspiaoQuadro = await _com_espiao(e, {"idle": 1.0, "attack": 1.0})
	e.estado = Inimigo.ATAQUE
	e._process(0.0)
	espiao.tempos.clear()
	e._process(0.25)
	assert_almost_eq(espiao.tempos.back(), 0.5, 0.01, "0,25 s de relogio = meio clipe de 1,0 s")
	e._process(0.25)
	assert_almost_eq(espiao.tempos.back(), 0.999, 0.01, "0,5 s de relogio = clipe de 1,0 s inteiro (ultimo quadro)")
	assert_almost_eq(GaloVisual.escala_tempo_ataque(0.0, Inimigo.DURACAO_ATAQUE), 1.0, TOL, "sem duracao do kit (headless) o tempo nao muda")
	assert_almost_eq(GaloVisual.escala_tempo_ataque(0.25, Inimigo.DURACAO_ATAQUE), 0.5, TOL, "clipe de 0,25 s e esticado para 0,5 s")


func test_C282_ataque_finalizado_a_meio_segundo_de_relogio() -> void:
	var e: Inimigo = _inimigo()
	_parar_timers(e)
	e.dentro_da_area = true
	var anim: Animation = e.animacao.get_animation("ataque")
	assert_eq(anim.length, 0.5, "animacao de ataque dura 0,5 s")
	var faixa: int = -1
	for i: int in range(anim.get_track_count()):
		if anim.track_get_type(i) == Animation.TYPE_METHOD:
			faixa = i
	assert_ne(faixa, -1, "faixa de metodo presente")
	assert_eq(anim.track_get_key_time(faixa, 0), 0.5, "chamada a 0,5 s")
	assert_eq(anim.method_track_get_name(faixa, 0), &"ataque_finalizado", "chama ataque_finalizado")
	e.estado = Inimigo.ATAQUE
	e.animacao.play("ataque")
	e.animacao.advance(0.4)
	await get_tree().process_frame
	assert_eq(e.estado, Inimigo.ATAQUE, "aos 0,4 s ainda em ataque")
	e.animacao.advance(0.2)
	await get_tree().process_frame
	assert_ne(e.estado, Inimigo.ATAQUE, "passados 0,5 s o ataque terminou")
	_parar_timers(e)


func test_C282_sair_do_ataque_antes_de_0_5_s_cancela_o_ataque_finalizado_pendente() -> void:
	var e: Inimigo = _inimigo()
	_parar_timers(e)
	var j: Jogador = add_child_autofree((load("res://jogador/Jogador.tscn") as PackedScene).instantiate()) as Jogador
	j.set_physics_process(false)
	j.global_position = Vector2(300.0, 88.0)
	j.terminou = true
	e.jogador = j
	e.dentro_da_area = true
	e.global_position = Vector2(120.0, 88.0)
	seed(77)
	var esperado: int = randi()
	seed(77)
	e.estado = Inimigo.ATAQUE
	e.animacao.play("ataque")
	e.animacao.advance(0.2)
	e.estado = Inimigo.PARADO
	e._physics_process(DELTA)
	e.animacao.advance(0.5)
	await get_tree().process_frame
	assert_eq(e.estado, Inimigo.PARADO, "ataque cancelado: nenhum ataque_finalizado tardio troca o estado")
	assert_eq(randi(), esperado, "ataque cancelado: nenhum sorteio extra de estado")
	_parar_timers(e)


func test_C282_segundo_ataque_reinicia_o_relogio_e_finaliza_de_novo() -> void:
	var e: Inimigo = _inimigo()
	_parar_timers(e)
	e.dentro_da_area = true
	for volta: int in range(2):
		e.estado = Inimigo.ATAQUE
		e.animacao.play("ataque")
		e.animacao.advance(0.6)
		await get_tree().process_frame
		assert_ne(e.estado, Inimigo.ATAQUE, "ataque %d terminou a 0,5 s" % (volta + 1))
		_parar_timers(e)
		e.animacao.play("parado")
		e.animacao.advance(0.05)


func test_C282_yaw_deriva_do_angulo_do_look_at_nos_quatro_lados() -> void:
	# Faixa canonica -180..180 (GaloVisual, D2): os valores 90/0/270/180 de antes comparam por fposmod(., 360).
	assert_almost_eq(_dif_mod360(GaloVisual.yaw_do_angulo(0.0), 90.0), 0.0, TOL, "adversario a direita (E) = 90")
	assert_almost_eq(_dif_mod360(GaloVisual.yaw_do_angulo(PI / 2.0), 0.0), 0.0, TOL, "adversario abaixo (S) = 0")
	assert_almost_eq(_dif_mod360(GaloVisual.yaw_do_angulo(PI), 270.0), 0.0, TOL, "adversario a esquerda (O) = 270")
	assert_almost_eq(_dif_mod360(GaloVisual.yaw_do_angulo(-PI / 2.0), 180.0), 0.0, TOL, "adversario acima (N) = 180")
	var e: Inimigo = _inimigo()
	var espiao: EspiaoQuadro = await _com_espiao(e, {"idle": 1.0, "walk": 1.0})
	e.rotation = PI / 2.0
	e._process(DELTA)
	assert_almost_eq(_dif_mod360(espiao.giros.back(), 0.0), 0.0, TOL, "o yaw do quadro deriva da rotacao do corpo (S = 0)")
	e.rotation = PI
	e._process(DELTA)
	assert_almost_eq(_dif_mod360(espiao.giros.back(), 270.0), 0.0, TOL, "o yaw do quadro deriva da rotacao do corpo (O = 270)")
	e.rotation = 0.7
	e._process(DELTA)
	assert_almost_eq(espiao.giros.back(), GaloVisual.yaw_do_angulo(0.7), TOL, "Inimigo usa a mesma conta do GaloVisual (sem copia propria)")


func test_C407_inimigo_devolve_o_yaw_do_galo_visual_nos_4_lados_e_8_intermediarios() -> void:
	var e: Inimigo = _inimigo()
	var espiao: EspiaoQuadro = await _com_espiao(e, {"idle": 1.0, "walk": 1.0})
	# angulo do plano (graus, 0 = +x) -> yaw pela conta 90 - graus, comparado mod 360
	var tabela: Array = [
		[0.0, 90.0], [90.0, 0.0], [180.0, 270.0], [-90.0, 180.0],
		[30.0, 60.0], [60.0, 30.0], [120.0, 330.0], [150.0, 300.0],
		[-30.0, 120.0], [-60.0, 150.0], [-120.0, 210.0], [-150.0, 240.0],
	]
	for linha: Array in tabela:
		e.rotation = deg_to_rad(float(linha[0]))
		e._process(DELTA)
		var yaw: float = espiao.giros.back()
		assert_almost_eq(_dif_mod360(yaw, float(linha[1])), 0.0, 0.01, "angulo %s: yaw = %s mod 360 (obtido %s)" % [str(linha[0]), str(linha[1]), str(yaw)])
		assert_almost_eq(_dif_mod360(yaw, GaloVisual.yaw_do_angulo(e.rotation)), 0.0, TOL, "angulo %s: mesmo yaw do GaloVisual" % str(linha[0]))


func test_C280_ia_com_seed_com_visual_ligado_mantem_estados_destinos_e_posicoes() -> void:
	var e: Inimigo = _inimigo()
	assert_not_null(e.visual, "visual ligado")
	var j: Jogador = add_child_autofree((load("res://jogador/Jogador.tscn") as PackedScene).instantiate()) as Jogador
	j.set_physics_process(false)
	j.inimigo = e
	e.jogador = j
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
		e._process(DELTA)
		var i: int = contador[0]
		contador[0] = i + 1
		if i % 20 == 19:
			registro.append([e.estado, e.destino_perambular.x, e.destino_perambular.y, e.global_position.x, e.global_position.y])
			e._on_TimerTrocaEstado_timeout()
	)
	assert_eq(registro.size(), IA_CHECKPOINTS.size(), "mesmo numero de checkpoints")
	for k: int in range(mini(registro.size(), IA_CHECKPOINTS.size())):
		var obtido: Array = registro[k]
		var esperado: Array = IA_CHECKPOINTS[k]
		assert_eq(obtido[0], esperado[0], "estado no checkpoint %d" % k)
		for c: int in range(1, 5):
			assert_almost_eq(float(obtido[c]), float(esperado[c]), TOL, "campo %d do checkpoint %d" % [c, k])
	var ponto: Vector2 = GeometriaRingue.plano_para_tela(e.global_position)
	assert_eq(e.visual.sprite.position, (ponto - e.visual.apoio()).round(), "visual acompanhou o corpo ate o fim")
	assert_true(Inimigo.chegou_ao_destino(Vector2.ZERO, Vector2(1.0, 0.0), 2.0), "chegou_ao_destino: abaixo do limiar chega")
	assert_false(Inimigo.chegou_ao_destino(Vector2.ZERO, Vector2(2.0, 0.0), 2.0), "chegou_ao_destino: no limiar exato nao chega")


func test_C283_sorteio_da_raca_consome_o_rng_na_mesma_ordem_do_head() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	seed(RACA_SEED)
	var direto: Array[String] = []
	for i: int in range(8):
		direto.append(GaloManager.get_galo_aleatorio_normal().get_raca())
	var depois_direto: int = randi()
	seed(RACA_SEED)
	var pelo_inimigo: Array[String] = []
	for i: int in range(8):
		var e: Inimigo = _inimigo()
		pelo_inimigo.append(e.dados_galo.get_raca())
	var depois_inimigo: int = randi()
	gut.p("MED racas %s" % str(direto))
	assert_eq(pelo_inimigo, direto, "Inimigo sorteia a raca como uma chamada direta, na mesma ordem")
	assert_eq(depois_inimigo, depois_direto, "o visual nao consome RNG: proximo randi() igual")
	assert_eq(pelo_inimigo, RACAS_SORTEADAS, "sequencia de racas do HEAD com seed %d" % RACA_SEED)
