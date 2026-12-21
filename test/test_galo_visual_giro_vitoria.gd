extends GutTest

# Giro do vencedor (f891 T2): no clipe `powerup` o yaw enviado ao kit se aproxima de 0 pelo giro do quadro
# (GaloVisual.GIRO_VITORIA, absoluto por quadro) e volta ao `_yaw` do jogo no ultimo quadro. `_yaw` nunca recebe o giro.
# O quadro e um espiao (nada depende de GPU); com SubViewport filha ele cai no caminho "com viewports".

const CENA_RINGUE: String = "res://Ringue.tscn"
const MODELO_PADRAO: String = "res://assets/modelos/asil/asil.glb"
const CLIPES: Array[String] = ["idle", "walk", "attack", "lose", "powerup"]
const QUADROS: int = 8
const PASSO: float = 0.1
const TOL: float = 0.05


class EspiaoModelo extends Modelo3D:
	func duracao(_clipe: String) -> float:
		return 0.8


class EspiaoQuadro extends QuadroLinhas:
	var giros: Array[float] = []

	func girar(yaw_graus: float) -> void:
		giros.append(yaw_graus)

	func tocar(_clipe: String, _tempo: float) -> bool:
		return true


func after_each() -> void:
	await wait_process_frames(2)


func _sidecar() -> Dictionary:
	var animacoes: Dictionary = {}
	for clipe: String in CLIPES:
		animacoes[clipe] = {"frame_ms": [100, 100, 100, 100, 100, 100, 100, 100]}
	return {"animacoes": animacoes}


func _espiao_novo(com_viewport: bool) -> EspiaoQuadro:
	var espiao: EspiaoQuadro = EspiaoQuadro.new()
	var cor: EspiaoModelo = EspiaoModelo.new()
	cor.sidecar = _sidecar()
	espiao.add_child(cor)
	espiao.cor = cor
	if com_viewport:
		espiao.add_child(SubViewport.new())
	return espiao


func _galo(com_viewport: bool) -> GaloVisual:
	var galo: GaloVisual = GaloVisual.new()
	galo.modelo = MODELO_PADRAO
	add_child_autofree(galo)
	# Dois quadros antes de injetar: com GPU o quadro real montado no _ready so pode ser liberado depois do renderer.
	await wait_process_frames(2)
	galo.injetar_quadro(_espiao_novo(com_viewport))
	return galo


func _giros_do(galo: GaloVisual) -> Array[float]:
	return (galo.quadro as EspiaoQuadro).giros


## Yaws enviados ao kit nos 8 quadros do `powerup` (um por quadro de clipe), com o jogo em `yaw`.
func _powerup(yaw: float, com_viewport: bool) -> Array[float]:
	var galo: GaloVisual = await _galo(com_viewport)
	galo.girar(yaw)
	galo.tocar("powerup")
	_giros_do(galo).clear()
	for n: int in range(QUADROS):
		galo.avancar(0.0 if n == 0 else PASSO)
	var obtido: Array[float] = _giros_do(galo).duplicate()
	assert_eq(obtido.size(), QUADROS, "um yaw enviado por quadro do powerup (viewports: %s)" % com_viewport)
	assert_eq(galo._yaw, yaw, "_yaw do jogo intacto depois do clipe")
	return obtido


func _confere(esperado: Array[float], obtido: Array[float], texto: String) -> void:
	assert_eq(obtido.size(), esperado.size(), "%s: um valor por quadro" % texto)
	for n: int in range(mini(esperado.size(), obtido.size())):
		assert_almost_eq(obtido[n], esperado[n], TOL, "%s: quadro %d" % [texto, n])


func test_C2393_giro_em_powerup_por_quadro_com_yaw_positivo() -> void:
	var esperado: Array[float] = [47.0, 32.7, 27.0, 24.1, 24.1, 32.7, 44.2, 90.0]
	_confere(esperado, await _powerup(90.0, false), "sem viewports")
	_confere(esperado, await _powerup(90.0, true), "com viewports")


func test_C2394_giro_em_powerup_com_yaw_negativo_espelha() -> void:
	var esperado: Array[float] = [-47.0, -32.7, -27.0, -24.1, -24.1, -32.7, -44.2, -90.0]
	_confere(esperado, await _powerup(-90.0, false), "sem viewports")
	_confere(esperado, await _powerup(-90.0, true), "com viewports")


func test_C2395_yaw_menor_que_o_passo_para_em_zero_sem_ultrapassar() -> void:
	for yaw: float in [20.0, -20.0]:
		var obtido: Array[float] = await _powerup(yaw, false)
		for n: int in range(QUADROS - 1):
			assert_eq(obtido[n], 0.0, "yaw %s: quadro %d para em 0.0, sem passar" % [str(yaw), n])
		assert_eq(obtido[QUADROS - 1], yaw, "yaw %s: ultimo quadro volta ao yaw do jogo" % str(yaw))


func test_yaw_no_meio_da_tabela_para_em_zero_so_no_pico() -> void:
	var esperado: Array[float] = [17.0, 2.7, 0.0, 0.0, 0.0, 2.7, 14.2, 60.0]
	_confere(esperado, await _powerup(60.0, false), "yaw 60")


func test_C2396_yaw_de_costas_nunca_chega_a_zero_e_volta_a_180() -> void:
	var positivo: Array[float] = await _powerup(180.0, false)
	assert_almost_eq(positivo[3], 114.1, TOL, "yaw 180: pico no quadro 3 = 114.1, nunca 0")
	assert_almost_eq(positivo[4], 114.1, TOL, "yaw 180: pico no quadro 4 = 114.1, nunca 0")
	assert_eq(positivo[QUADROS - 1], 180.0, "yaw 180: ultimo quadro volta a 180.0")
	var negativo: Array[float] = await _powerup(-180.0, false)
	assert_almost_eq(negativo[3], -114.1, TOL, "yaw -180: pico no quadro 3 = -114.1")
	assert_almost_eq(negativo[4], -114.1, TOL, "yaw -180: pico no quadro 4 = -114.1")
	assert_eq(negativo[QUADROS - 1], -180.0, "yaw -180: ultimo quadro volta a -180.0")


func test_C2397_clipes_que_nao_sao_powerup_nao_giram() -> void:
	for clipe: String in ["idle", "walk", "attack", "lose"]:
		for com_viewport: bool in [false, true]:
			var galo: GaloVisual = await _galo(com_viewport)
			galo.girar(90.0)
			galo.tocar(clipe)
			_giros_do(galo).clear()
			for n: int in range(QUADROS):
				galo.avancar(0.0 if n == 0 else PASSO)
				galo.girar(90.0)
			var obtido: Array[float] = _giros_do(galo)
			assert_gt(obtido.size(), 0, "%s (viewports %s): o kit recebeu yaw" % [clipe, com_viewport])
			for n: int in range(obtido.size()):
				assert_eq(obtido[n], 90.0, "%s (viewports %s): yaw enviado %d = _yaw do jogo" % [clipe, com_viewport, n])


func test_C2398_powerup_para_no_ultimo_quadro_com_o_yaw_do_jogo() -> void:
	for com_viewport: bool in [false, true]:
		var galo: GaloVisual = await _galo(com_viewport)
		galo.girar(90.0)
		galo.tocar("powerup")
		for n: int in range(QUADROS):
			galo.avancar(0.0 if n == 0 else PASSO)
		galo.avancar(50.0)
		galo.avancar(50.0)
		assert_eq(_giros_do(galo).back(), 90.0, "viewports %s: depois do clipe o yaw enviado e o do jogo" % com_viewport)
		assert_eq(galo._yaw, 90.0, "viewports %s: _yaw igual antes, durante e depois" % com_viewport)
		assert_eq(galo.clipe_atual, "powerup", "viewports %s: segue no powerup" % com_viewport)


func test_C2399_girar_a_cada_quadro_nao_anula_o_giro_em_nenhuma_ordem() -> void:
	var esperado: Array[float] = [47.0, 32.7, 27.0, 24.1, 24.1, 32.7, 44.2, 90.0]
	for com_viewport: bool in [false, true]:
		for girar_antes: bool in [true, false]:
			var galo: GaloVisual = await _galo(com_viewport)
			galo.girar(90.0)
			galo.tocar("powerup")
			var obtido: Array[float] = []
			for n: int in range(QUADROS):
				var passo: float = 0.0 if n == 0 else PASSO
				if girar_antes:
					galo.girar(90.0)
					galo.avancar(passo)
				else:
					galo.avancar(passo)
					galo.girar(90.0)
				obtido.append(_giros_do(galo).back())
			_confere(esperado, obtido, "viewports %s, girar %s" % [com_viewport, "antes" if girar_antes else "depois"])


func test_C2400_giro_funciona_sem_viewports_e_renderiza_de_novo_com_viewports() -> void:
	# sem viewports: avancar e girar chamam o espiao direto
	var sem: GaloVisual = await _galo(false)
	sem.girar(90.0)
	sem.tocar("powerup")
	sem.avancar(0.0)
	assert_almost_eq(_giros_do(sem).back(), 47.0, TOL, "sem viewports: avancar reenvia o yaw do quadro 0")
	var antes: int = _giros_do(sem).size()
	sem.girar(100.0)
	assert_eq(_giros_do(sem).size(), antes + 1, "sem viewports: girar chama o kit na hora")
	assert_almost_eq(_giros_do(sem).back(), 57.0, TOL, "sem viewports: girar(100) no quadro 0 = 100 - 43")
	# com viewports: mesmo quadro do clipe, yaw efetivo muda >= YAW_MIN_RENDER -> novo render
	var com: GaloVisual = await _galo(true)
	com.girar(90.0)
	com.tocar("powerup")
	com.avancar(0.0)
	assert_almost_eq(_giros_do(com).back(), 47.0, TOL, "com viewports: render do quadro 0")
	var renders: int = _giros_do(com).size()
	com.avancar(0.01)
	assert_eq(_giros_do(com).size(), renders, "com viewports: mesmo quadro e mesmo yaw = sem novo render")
	com.girar(100.0)
	assert_eq(_giros_do(com).size(), renders + 1, "com viewports: yaw efetivo mudou no mesmo quadro = novo render")
	assert_almost_eq(_giros_do(com).back(), 57.0, TOL, "com viewports: yaw do novo render = 100 - 43")
	var anterior: Dictionary = {"clipe": "powerup", "indice": 0, "tempo": 0.0, "yaw": 47.0}
	assert_true(GaloVisual.precisa_renderizar(anterior, "powerup", 0, 0.0, 57.0), "precisa_renderizar: yaw efetivo +10 renderiza")
	assert_false(GaloVisual.precisa_renderizar(anterior, "powerup", 0, 0.0, 47.2), "precisa_renderizar: yaw efetivo +0.2 nao renderiza")


# --- Cena Ringue (instancia sem GPU, molde de test_ringue_fim_luta.gd) ---

class EspiaoRingue extends QuadroLinhas:
	var clipes: Array[String] = []
	var giros: Array[float] = []

	func girar(yaw_graus: float) -> void:
		giros.append(yaw_graus)

	func tocar(clipe: String, _tempo: float) -> bool:
		clipes.append(clipe)
		return true


var _galo_anterior: Galo = null


func _ringue_montado() -> Ringue:
	_galo_anterior = Global.get_galo_selecionado()
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	ringue.jogador.set_physics_process(false)
	ringue.inimigo.set_physics_process(false)
	ringue.inimigo.set_process(false)
	ringue.inimigo.timer_atacar.stop()
	ringue.inimigo.timer_troca_estado.stop()
	ringue.inimigo.timer_perambular.stop()
	ringue.inimigo.rotation = 0.0
	return ringue


func _espiar_ringue(visual: GaloVisual) -> EspiaoRingue:
	var espiao: EspiaoRingue = EspiaoRingue.new()
	var cor: EspiaoModelo = EspiaoModelo.new()
	cor.sidecar = _sidecar()
	espiao.add_child(cor)
	espiao.cor = cor
	visual.injetar_quadro(espiao)
	return espiao


func _luta_ate_o_quadro_1(jogador_vence: bool) -> Array[EspiaoRingue]:
	var ringue: Ringue = _ringue_montado()
	var qj: EspiaoRingue = _espiar_ringue(ringue.jogador.visual)
	var qi: EspiaoRingue = _espiar_ringue(ringue.inimigo.visual)
	ringue.jogador.visual.girar(90.0)
	ringue.inimigo.visual.girar(90.0)
	var perdedor: Area2D = ringue.inimigo.get_node("AreaColisao") as Area2D if jogador_vence else ringue.jogador.area_colisao
	ringue._on_saiu_do_ringue(perdedor)
	qj.giros.clear()
	qi.giros.clear()
	ringue.jogador._physics_process(PASSO)
	ringue.inimigo._process(PASSO)
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_tipo_luta_iniciado(null)
	return [qj, qi]


func test_C2401_jogador_vencedor_gira_e_o_inimigo_perdedor_nao() -> void:
	var quadros: Array[EspiaoRingue] = _luta_ate_o_quadro_1(true)
	assert_eq(quadros[0].clipes.back(), "powerup", "jogador vencedor toca powerup")
	assert_eq(quadros[1].clipes.back(), "lose", "inimigo perdedor toca lose")
	assert_gt(quadros[0].giros.size(), 0, "o kit do jogador recebeu yaw")
	assert_almost_eq(quadros[0].giros.back(), 32.7, TOL, "jogador vencedor: quadro 1 do powerup = 90 - 57.3")
	assert_gt(quadros[1].giros.size(), 0, "o kit do inimigo recebeu yaw")
	for g: float in quadros[1].giros:
		assert_eq(g, 90.0, "inimigo perdedor (lose) nao gira")


func test_C2401_inimigo_vencedor_gira_e_o_jogador_perdedor_nao() -> void:
	var quadros: Array[EspiaoRingue] = _luta_ate_o_quadro_1(false)
	assert_eq(quadros[1].clipes.back(), "powerup", "inimigo vencedor toca powerup")
	assert_eq(quadros[0].clipes.back(), "lose", "jogador perdedor toca lose")
	assert_gt(quadros[1].giros.size(), 0, "o kit do inimigo recebeu yaw")
	assert_almost_eq(quadros[1].giros.back(), 32.7, TOL, "inimigo vencedor: quadro 1 do powerup = 90 - 57.3")
	for g: float in quadros[0].giros:
		assert_eq(g, 90.0, "jogador perdedor (lose) nao gira")
