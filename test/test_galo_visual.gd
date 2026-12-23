extends GutTest

# GaloVisual (f685 T5): Sprite2D do kit esteira3d. Sem GPU (GUT headless) o quadro nao e montado; os testes de
# clipe/yaw usam um quadro espiao injetado. O render real das 12 racas e coberto pela T11 (modo com GPU).

const PASTA_GALOS := "res://dados/galos/"
const MODELO_PADRAO := "res://assets/modelos/asil/asil.glb"
const CLIPES: Array[String] = ["idle", "walk", "attack", "lose", "powerup"]
const TOL: float = 0.0001


class EspiaoModelo extends Modelo3D:
	var duracoes: Dictionary = {}

	func duracao(clipe: String) -> float:
		return float(duracoes.get(clipe, 0.0))


class EspiaoQuadro extends QuadroLinhas:
	var giros: Array[float] = []
	var tempos: Array[float] = []

	func girar(yaw_graus: float) -> void:
		giros.append(yaw_graus)

	func tocar(_clipe: String, tempo: float) -> bool:
		tempos.append(tempo)
		return true


# Com GPU, liberar um GaloVisual no mesmo quadro em que ele montou o quadro (3 SubViewports + ShaderMaterial) faz o
# renderer acusar `Parameter "material" is null` no free_all do autofree: o RID do material some antes da 1a passada
# do renderer pelo canvas item. Dois quadros de processo entre o teste e o autofree bastam (a producao so libera o
# visual depois de rodar quadros). Medido: free() sincrono sem quadro = erro; apos 5 quadros, queue_free ou free = limpo.
func after_each() -> void:
	await wait_process_frames(2)


func _sem_gpu() -> bool:
	return DisplayServer.get_name() == "headless"


func _tres_do_disco() -> Array[String]:
	var tres: Array[String] = []
	for arquivo: String in DirAccess.get_files_at(PASTA_GALOS):
		if arquivo.ends_with(".tres"):
			tres.append(PASTA_GALOS + arquivo)
	return tres


func _galo_espiao(duracoes: Dictionary, porte: float = 1.0) -> GaloVisual:
	var galo: GaloVisual = GaloVisual.new()
	galo.modelo = MODELO_PADRAO
	galo.tamanho = porte
	add_child_autofree(galo)
	# Com GPU o _ready montou o quadro real; injetar o espiao o libera. Dois quadros antes, para o renderer ja ter
	# processado o quadro real (liberar no mesmo quadro da montagem imprime `Parameter "material" is null`).
	await wait_process_frames(2)
	var espiao: EspiaoQuadro = EspiaoQuadro.new()
	var cor: EspiaoModelo = EspiaoModelo.new()
	cor.duracoes = duracoes
	espiao.add_child(cor)
	espiao.cor = cor
	galo.injetar_quadro(espiao)
	return galo


func _espiao_de(galo: GaloVisual) -> EspiaoQuadro:
	return galo.quadro as EspiaoQuadro


func test_C268_porte_das_doze_racas_e_resolucao_do_quadro_sem_escala() -> void:
	var tres: Array[String] = _tres_do_disco()
	assert_eq(tres.size(), 23, "23 .tres em dados/galos/")
	for caminho: String in tres:
		var galo: Galo = load(caminho) as Galo
		assert_not_null(galo, "%s carrega como Galo" % caminho)
		if galo == null:
			continue
		var visual: GaloVisual = GaloVisual.new()
		visual.configurar(galo)
		add_child_autofree(visual)
		assert_eq(visual.lado_quadro, roundi(96.0 * galo.tamanho), "%s: quadro = roundi(96 * tamanho)" % caminho)
		assert_almost_eq(visual.px_por_unidade, 20.0 * galo.tamanho, TOL, "%s: px = 20 * tamanho" % caminho)
		assert_eq(visual.scale, Vector2.ONE, "%s: scale do no = ONE" % caminho)
		assert_not_null(visual.sprite, "%s: tem Sprite2D" % caminho)
		assert_eq(visual.sprite.scale, Vector2.ONE, "%s: scale do Sprite2D = ONE" % caminho)
		if visual.quadro != null:
			assert_eq(visual.quadro.tamanho, Vector2i(visual.lado_quadro, visual.lado_quadro), "%s: quadro montado com o lado" % caminho)


func test_C268_porte_1_e_1_3_dao_96_e_125_pixels() -> void:
	assert_eq(GaloVisual.lado_do_quadro(1.0), 96, "porte 1.0 = 96 px")
	assert_eq(GaloVisual.lado_do_quadro(1.3), 125, "porte 1.3 = 125 px")
	assert_almost_eq(GaloVisual.px_do_quadro(1.3), 26.0, TOL, "porte 1.3 = 26 px por unidade")


func test_C269_yaw_continuo_vai_ao_quadro_sem_passo_e_o_no_nao_gira() -> void:
	var galo: GaloVisual = await _galo_espiao({})
	var espiao: EspiaoQuadro = _espiao_de(galo)
	galo.girar(17.0)
	galo.girar(133.0)
	assert_eq(espiao.giros.size(), 2, "duas chamadas de girar")
	var giros: Array[float] = espiao.giros.duplicate()
	giros.resize(2)
	assert_almost_eq(giros[0], 17.0, TOL, "1o yaw = 17 exato (sem passo de 45)")
	assert_almost_eq(giros[1], 133.0, TOL, "2o yaw = 133 exato (sem passo de 45)")
	assert_eq(galo.rotation, 0.0, "o no nao gira")
	assert_eq(galo.sprite.rotation, 0.0, "o Sprite2D nao gira")


func test_C407_yaw_do_angulo_nos_4_lados_e_8_intermediarios() -> void:
	# angulo do plano em graus (0 = +x, y para baixo) -> yaw esperado pela conta 90 - graus, reduzido a 0..360
	var tabela: Array = [
		[0.0, 90.0], [90.0, 0.0], [180.0, 270.0], [-90.0, 180.0],
		[30.0, 60.0], [60.0, 30.0], [120.0, 330.0], [150.0, 300.0],
		[-30.0, 120.0], [-60.0, 150.0], [-120.0, 210.0], [-150.0, 240.0],
	]
	for linha: Array in tabela:
		var graus: float = float(linha[0])
		var obtido: float = GaloVisual.yaw_do_angulo(deg_to_rad(graus))
		var dif: float = absf(wrapf(fposmod(obtido, 360.0) - float(linha[1]), -180.0, 180.0))
		assert_lt(dif, 0.001, "angulo %s: yaw = %s mod 360 (obtido %s)" % [str(graus), str(linha[1]), str(obtido)])
		assert_between(obtido, -180.0, 180.0, "angulo %s: yaw na faixa canonica -180..180" % str(graus))


func test_C408_escala_tempo_ataque_cabe_o_clipe_na_janela() -> void:
	assert_almost_eq(GaloVisual.escala_tempo_ataque(0.0, 0.5), 1.0, TOL, "sem duracao do kit o tempo nao muda")
	for duracao_clipe: float in [0.25, 0.5, 0.8, 1.0, 2.0]:
		assert_almost_eq(GaloVisual.escala_tempo_ataque(duracao_clipe, 0.5), duracao_clipe / 0.5, TOL, "clipe de %s s na janela de 0,5 s" % str(duracao_clipe))
	assert_almost_eq(GaloVisual.escala_tempo_ataque(0.6, 0.3), 2.0, TOL, "a janela e argumento, nao constante")
	for classe: GDScript in [Inimigo, Jogador]:
		var lutador: Lutador = autofree(classe.new()) as Lutador
		lutador.bal = Balanceamento.padrao()
		assert_almost_eq(lutador.janela_do_clipe("attack"), 0.46, TOL, "janela do golpe leve = preparo + ativo + recuperacao")


func test_C270_doze_racas_tem_duracao_nos_cinco_clipes() -> void:
	var tres: Array[String] = _tres_do_disco()
	assert_eq(tres.size(), 23, "23 .tres em dados/galos/")
	for caminho: String in tres:
		var galo: Galo = load(caminho) as Galo
		if galo == null:
			continue
		if _sem_gpu():
			# sem GPU o GaloVisual nao monta o quadro: mede a duracao direto no .glb (sem render)
			var cena: PackedScene = load(galo.modelo) as PackedScene
			assert_not_null(cena, "%s: .glb carrega" % caminho)
			if cena == null:
				continue
			var instancia: Node = cena.instantiate()
			autofree(instancia)
			var achados: Array[Node] = instancia.find_children("*", "AnimationPlayer", true, false)
			assert_gt(achados.size(), 0, "%s: tem AnimationPlayer" % caminho)
			if achados.is_empty():
				continue
			var reprodutor: AnimationPlayer = achados[0] as AnimationPlayer
			for clipe: String in CLIPES:
				assert_true(reprodutor.has_animation(clipe), "%s: clipe %s existe" % [caminho, clipe])
				if reprodutor.has_animation(clipe):
					assert_gt(reprodutor.get_animation(clipe).length, 0.0, "%s: duracao de %s > 0" % [caminho, clipe])
		else:
			var visual: GaloVisual = GaloVisual.new()
			visual.configurar(galo)
			add_child_autofree(visual)
			for clipe: String in CLIPES:
				assert_gt(visual.duracao(clipe), 0.0, "%s: GaloVisual.duracao(%s) > 0" % [caminho, clipe])
	if _sem_gpu():
		pending("headless: GaloVisual.duracao() exige o kit com GPU (T11 cobre); medido direto nos .glb")


func test_C271_idle_e_walk_repetem_ao_passar_da_duracao() -> void:
	var galo: GaloVisual = await _galo_espiao({"idle": 1.0, "walk": 0.8})
	var espiao: EspiaoQuadro = _espiao_de(galo)
	galo.tocar("idle")
	galo.avancar(0.7)
	galo.avancar(0.7)
	assert_almost_eq(espiao.tempos.back(), 0.4, 0.001, "idle: 1.4 s numa duracao de 1.0 volta para 0.4")
	galo.tocar("walk")
	galo.avancar(0.6)
	galo.avancar(0.6)
	assert_almost_eq(espiao.tempos.back(), 0.4, 0.001, "walk: 1.2 s numa duracao de 0.8 volta para 0.4")


func test_C271_attack_lose_e_powerup_ficam_no_ultimo_quadro() -> void:
	var duracoes: Dictionary = {"attack": 0.5, "lose": 0.6, "powerup": 0.7}
	for clipe: String in ["attack", "lose", "powerup"]:
		var galo: GaloVisual = await _galo_espiao(duracoes)
		var espiao: EspiaoQuadro = _espiao_de(galo)
		var dur: float = float(duracoes[clipe])
		galo.tocar(clipe)
		galo.avancar(dur * 0.8)
		galo.avancar(dur * 0.8)
		var depois_de_passar: float = espiao.tempos.back()
		galo.avancar(5.0)
		assert_almost_eq(espiao.tempos.back(), depois_de_passar, TOL, "%s: tempo > duracao = mesmo quadro final" % clipe)
		assert_almost_eq(espiao.tempos.back(), dur, 0.01, "%s: parado no ultimo quadro (~duracao)" % clipe)
		assert_lt(espiao.tempos.back(), dur, "%s: nunca passa da duracao" % clipe)


func test_C272_posicionar_deixa_sprite_inteiro_e_pe_a_1_px_do_ponto() -> void:
	var pontos: Array[Vector2] = [Vector2(160.6, 100.4), Vector2(100.4, 60.5), Vector2(33.25, 149.75)]
	for porte: float in [1.0, 1.3]:
		var galo: GaloVisual = await _galo_espiao({}, porte)
		var apoio_esperado: float = 1.2 * cos(deg_to_rad(ProjecaoChao.ANGULO_CAMERA_GRAUS)) * 20.0 * porte
		for plano: Vector2 in pontos:
			# f855 T5: a projecao do chao gira em torno do centro vigente do ringue (GeometriaRingue), nao do legado
			var ponto: Vector2 = GeometriaRingue.plano_para_tela(plano)
			galo.posicionar(plano)
			var p: Vector2 = galo.sprite.position
			assert_eq(p, p.round(), "porte %s, ponto %s: posicao do Sprite2D inteira" % [porte, ponto])
			var pe: Vector2 = p + Vector2(0.0, apoio_esperado)
			assert_lte(absf(pe.x - ponto.x), 1.0, "porte %s, ponto %s: x do pe a 1 px" % [porte, ponto])
			assert_lte(absf(pe.y - ponto.y), 1.0, "porte %s, ponto %s: y do pe a 1 px" % [porte, ponto])
			assert_eq(galo.z_index, roundi(ponto.y), "profundidade = y do ponto")


func test_C273_headless_nao_monta_o_quadro_e_nao_da_erro() -> void:
	if not _sem_gpu():
		pending("so no modo headless (com GPU o quadro e montado; T11 cobre o render)")
		return
	var galo: GaloVisual = GaloVisual.new()
	galo.modelo = MODELO_PADRAO
	add_child_autofree(galo)
	assert_true(galo.sem_gpu, "detectou o modo headless")
	assert_null(galo.quadro, "quadro nao montado")
	assert_not_null(galo.sprite, "Sprite2D existe")
	assert_null(galo.sprite.texture, "sem textura sem quadro")
	galo.tocar("walk")
	galo.avancar(0.5)
	galo.girar(45.0)
	galo.posicionar(Vector2(160.0, 88.0))
	assert_eq(galo.sprite.position, galo.sprite.position.round(), "posicionar segue valendo sem quadro")
	assert_eq(galo.clipe_atual, "", "sem quadro nao ha clipe")


func test_C274_nao_consome_rng_global_nem_o_da_plateia() -> void:
	# o galo nasce antes de semear: os quadros que a montagem espera nao podem mexer na sequencia medida
	var galo: GaloVisual = await _galo_espiao({"idle": 1.0, "attack": 0.5})
	seed(4242)
	var esperado: Array = [randi(), randf(), randi()]
	seed(4242)
	var estado_original: int = Global.rng_plateia.state
	Global.rng_plateia.seed = 77
	var estado_plateia: int = Global.rng_plateia.state
	galo.tocar("idle")
	galo.avancar(0.3)
	galo.tocar("attack")
	galo.avancar(0.9)
	galo.girar(17.0)
	galo.posicionar(Vector2(160.6, 100.4))
	var obtido: Array = [randi(), randf(), randi()]
	assert_eq(obtido, esperado, "RNG global: mesma sequencia depois de criar e animar o GaloVisual")
	assert_eq(Global.rng_plateia.state, estado_plateia, "rng_plateia: estado inalterado")
	Global.rng_plateia.state = estado_original
	randomize()
