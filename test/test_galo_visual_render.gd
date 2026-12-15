extends GutTest

# Render sob pedido do GaloVisual (f685 T6/T7, correcao 1): as SubViewports do quadro ficam paradas e so renderizam
# quando o quadro do clipe ou o yaw mudam. Sem isso o web (sem GPU) gastava ~140 ms por quadro de jogo com os dois
# galos, o input do smoke chegava segundos tarde e o jogador saia do ringue antes de atacar. Nada aqui depende de GPU.

const MODELO_PADRAO := "res://assets/modelos/asil/asil.glb"
const QUADROS_MS: Array = [100, 100, 100, 100]


class EspiaoModelo extends Modelo3D:
	func duracao(_clipe: String) -> float:
		return 0.4


class EspiaoQuadro extends QuadroLinhas:
	func girar(_yaw_graus: float) -> void:
		pass

	func tocar(_clipe: String, _tempo: float) -> bool:
		return true


func _galo_com_viewports() -> Array:
	var galo: GaloVisual = GaloVisual.new()
	galo.modelo = MODELO_PADRAO
	add_child_autofree(galo)
	var espiao: EspiaoQuadro = EspiaoQuadro.new()
	var cor: EspiaoModelo = EspiaoModelo.new()
	cor.sidecar = {"animacoes": {"idle": {"frame_ms": QUADROS_MS}}}
	espiao.add_child(cor)
	espiao.cor = cor
	for i: int in range(3):
		var v: SubViewport = SubViewport.new()
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		espiao.add_child(v)
	galo.injetar_quadro(espiao)
	return [galo, espiao]


func _viewports(espiao: EspiaoQuadro) -> Array[SubViewport]:
	var achados: Array[SubViewport] = []
	for filho: Node in espiao.get_children():
		if filho is SubViewport:
			achados.append(filho as SubViewport)
	return achados


func _modos(espiao: EspiaoQuadro) -> Array[int]:
	var modos: Array[int] = []
	for v: SubViewport in _viewports(espiao):
		modos.append(v.render_target_update_mode)
	return modos


func _parar(espiao: EspiaoQuadro) -> void:
	for v: SubViewport in _viewports(espiao):
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED


func test_indice_do_quadro_segue_o_frame_ms_do_clipe() -> void:
	assert_eq(GaloVisual.indice_do_quadro(QUADROS_MS, 0.0), 0, "t=0 = quadro 0")
	assert_eq(GaloVisual.indice_do_quadro(QUADROS_MS, 0.099), 0, "t=99 ms ainda no quadro 0")
	assert_eq(GaloVisual.indice_do_quadro(QUADROS_MS, 0.1), 1, "t=100 ms = quadro 1")
	assert_eq(GaloVisual.indice_do_quadro(QUADROS_MS, 0.25), 2, "t=250 ms = quadro 2")
	assert_eq(GaloVisual.indice_do_quadro(QUADROS_MS, 5.0), 3, "depois do fim = ultimo quadro")
	assert_eq(GaloVisual.indice_do_quadro([], 0.3), -1, "sem lista de quadros = -1 (renderiza sempre)")


func test_precisa_renderizar_so_com_clipe_quadro_ou_yaw_novos() -> void:
	var antes: Dictionary = {"clipe": "idle", "indice": 2, "tempo": 0.25, "yaw": 90.0}
	assert_true(GaloVisual.precisa_renderizar({}, "idle", 2, 0.25, 90.0), "nunca renderizou = renderiza")
	assert_false(GaloVisual.precisa_renderizar(antes, "idle", 2, 0.28, 90.0), "mesmo quadro e yaw = nao renderiza")
	assert_true(GaloVisual.precisa_renderizar(antes, "idle", 3, 0.31, 90.0), "quadro novo = renderiza")
	assert_true(GaloVisual.precisa_renderizar(antes, "walk", 2, 0.25, 90.0), "clipe novo = renderiza")
	assert_false(GaloVisual.precisa_renderizar(antes, "idle", 2, 0.25, 90.4), "yaw 0,4 graus = nao renderiza")
	assert_true(GaloVisual.precisa_renderizar(antes, "idle", 2, 0.25, 90.6), "yaw 0,6 graus = renderiza")
	var no_corte: Dictionary = {"clipe": "idle", "indice": 0, "tempo": 0.0, "yaw": 179.9}
	assert_false(GaloVisual.precisa_renderizar(no_corte, "idle", 0, 0.0, -179.9), "yaw atravessa 180: 0,2 graus = nao renderiza")
	var sem_lista: Dictionary = {"clipe": "idle", "indice": -1, "tempo": 0.25, "yaw": 90.0}
	assert_false(GaloVisual.precisa_renderizar(sem_lista, "idle", -1, 0.25, 90.0), "sem lista, mesmo tempo = nao renderiza")
	assert_true(GaloVisual.precisa_renderizar(sem_lista, "idle", -1, 0.26, 90.0), "sem lista, tempo novo = renderiza")


func test_viewports_ficam_paradas_e_so_renderizam_quando_o_quadro_muda() -> void:
	var par: Array = _galo_com_viewports()
	var galo: GaloVisual = par[0]
	var espiao: EspiaoQuadro = par[1]
	assert_eq(_viewports(espiao).size(), 3, "fixture: tres viewports no quadro")
	assert_eq(_modos(espiao), [SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_DISABLED] as Array[int], "ao ligar o quadro as viewports param (nada de render por frame)")
	galo.tocar("idle")
	galo.avancar(0.0)
	assert_eq(_modos(espiao), [SubViewport.UPDATE_ONCE, SubViewport.UPDATE_ONCE, SubViewport.UPDATE_ONCE] as Array[int], "1o quadro pede um render so")
	_parar(espiao)
	galo.avancar(0.05)
	assert_eq(_modos(espiao), [SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_DISABLED] as Array[int], "50 ms: mesmo quadro do clipe, sem render")
	galo.avancar(0.04)
	assert_eq(_modos(espiao), [SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_DISABLED] as Array[int], "90 ms: ainda o quadro 0, sem render")
	galo.avancar(0.02)
	assert_eq(_modos(espiao), [SubViewport.UPDATE_ONCE, SubViewport.UPDATE_ONCE, SubViewport.UPDATE_ONCE] as Array[int], "110 ms: quadro 1, renderiza")


func test_yaw_pequeno_nao_renderiza_e_yaw_grande_renderiza() -> void:
	var par: Array = _galo_com_viewports()
	var galo: GaloVisual = par[0]
	var espiao: EspiaoQuadro = par[1]
	galo.tocar("idle")
	galo.avancar(0.0)
	galo.girar(90.0)
	_parar(espiao)
	galo.girar(90.3)
	assert_eq(_modos(espiao), [SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_DISABLED, SubViewport.UPDATE_DISABLED] as Array[int], "yaw +0,3 graus: sem render")
	galo.girar(95.0)
	assert_eq(_modos(espiao), [SubViewport.UPDATE_ONCE, SubViewport.UPDATE_ONCE, SubViewport.UPDATE_ONCE] as Array[int], "yaw +5 graus: renderiza")


func _espiao_com_sidecar(sidecar: Dictionary) -> EspiaoQuadro:
	var espiao: EspiaoQuadro = EspiaoQuadro.new()
	var cor: EspiaoModelo = EspiaoModelo.new()
	cor.sidecar = sidecar
	espiao.add_child(cor)
	espiao.cor = cor
	for i: int in range(3):
		espiao.add_child(SubViewport.new())
	return espiao


func test_C409_frame_ms_nao_e_relido_a_cada_quadro() -> void:
	var par: Array = _galo_com_viewports()
	var galo: GaloVisual = par[0]
	var espiao: EspiaoQuadro = par[1]
	espiao.cor.sidecar["animacoes"]["walk"] = {"frame_ms": QUADROS_MS}
	galo.tocar("walk")
	galo.avancar(0.15)
	assert_eq(int(galo._ultimo_render["indice"]), 1, "fixture: 150 ms em quadros de 100 ms = indice 1")
	espiao.cor.sidecar["animacoes"]["walk"]["frame_ms"] = [1000]
	galo.avancar(0.0)
	assert_eq(int(galo._ultimo_render["indice"]), 1, "sidecar alterado depois do tocar: o indice segue o frame_ms lido no tocar")


func test_C410_tocar_do_mesmo_clipe_mantem_frame_ms_e_outro_clipe_carrega_o_novo() -> void:
	var par: Array = _galo_com_viewports()
	var galo: GaloVisual = par[0]
	var espiao: EspiaoQuadro = par[1]
	espiao.cor.sidecar["animacoes"]["walk"] = {"frame_ms": QUADROS_MS}
	galo.tocar("walk")
	espiao.cor.sidecar["animacoes"]["walk"]["frame_ms"] = [1000]
	galo.tocar("walk")
	galo.avancar(0.15)
	assert_eq(int(galo._ultimo_render["indice"]), 1, "mesmo clipe e no-op: mantem o frame_ms antigo (indice 1)")
	galo.tocar("idle")
	galo.tocar("walk")
	galo.avancar(0.15)
	assert_eq(int(galo._ultimo_render["indice"]), 0, "outro clipe e de volta: carrega o frame_ms novo (indice 0)")
	# injetar_quadro zera clipe_atual: o mesmo clipe "walk" volta a carregar, agora o frame_ms do quadro novo (indice 0)
	var novo: EspiaoQuadro = _espiao_com_sidecar({"animacoes": {"walk": {"frame_ms": [50, 50, 50, 50]}}})
	galo.injetar_quadro(novo)
	galo.tocar("walk")
	galo.avancar(0.15)
	assert_eq(int(galo._ultimo_render["indice"]), 3, "tocar depois de injetar_quadro carrega o frame_ms do quadro novo (indice 3)")


func test_clipe_novo_renderiza_mesmo_no_quadro_zero() -> void:
	var par: Array = _galo_com_viewports()
	var galo: GaloVisual = par[0]
	var espiao: EspiaoQuadro = par[1]
	espiao.cor.sidecar["animacoes"]["walk"] = {"frame_ms": QUADROS_MS}
	galo.tocar("idle")
	galo.avancar(0.0)
	_parar(espiao)
	galo.tocar("walk")
	galo.avancar(0.0)
	assert_eq(_modos(espiao), [SubViewport.UPDATE_ONCE, SubViewport.UPDATE_ONCE, SubViewport.UPDATE_ONCE] as Array[int], "idle -> walk: renderiza")
