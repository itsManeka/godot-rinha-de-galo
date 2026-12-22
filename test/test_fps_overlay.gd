extends GutTest

## Overlay de FPS da luta (f680 T3, f685 T10): decisor debug/release, instanciacao so em debug, toque ignorado, fonte no piso.


func test_C222_deve_mostrar_so_em_debug() -> void:
	assert_true(FpsOverlay.deve_mostrar(true), "debug mostra o overlay")
	assert_false(FpsOverlay.deve_mostrar(false), "release nao mostra o overlay")


func test_C222_release_nao_instancia_e_debug_instancia() -> void:
	var pai_release: Node = Node.new()
	add_child_autofree(pai_release)
	var nenhum: FpsOverlay = FpsOverlay.montar_em(pai_release, false)
	assert_null(nenhum, "release devolve null")
	assert_eq(pai_release.get_child_count(), 0, "release nao poe nenhum no FpsOverlay na arvore")
	var pai_debug: Node = Node.new()
	add_child_autofree(pai_debug)
	var overlay: FpsOverlay = FpsOverlay.montar_em(pai_debug, true)
	assert_not_null(overlay, "debug instancia")
	assert_eq(pai_debug.get_child_count(), 1, "debug poe 1 no FpsOverlay na arvore")


func test_C223_overlay_ignora_toque() -> void:
	var pai: Node = Node.new()
	add_child_autofree(pai)
	var overlay: FpsOverlay = FpsOverlay.montar_em(pai, true)
	assert_eq(
		overlay.rotulo().mouse_filter,
		Control.MOUSE_FILTER_IGNORE,
		"o Label do overlay deve ignorar o mouse/toque"
	)


func test_C224_fonte_do_overlay_nao_fica_abaixo_do_piso() -> void:
	assert_gte(FpsOverlay.FONTE_TAMANHO, FpsOverlay.FONTE_MINIMA, "fonte abaixo do piso declarado")
	var pai: Node = Node.new()
	add_child_autofree(pai)
	var overlay: FpsOverlay = FpsOverlay.montar_em(pai, true)
	var aplicado: int = overlay.rotulo().get_theme_font_size("font_size")
	assert_gte(aplicado, FpsOverlay.FONTE_MINIMA, "fonte aplicada no Label abaixo do piso")


func test_C224_texto_do_overlay_nao_cobre_o_painel_de_apostas() -> void:
	# Placa de Apostas da luta em px logicos (hud.yaml, f770): x 24-116, y 4-50
	var apostas: Rect2 = Rect2(24, 4, 92, 46)
	var pai: Node = Node.new()
	add_child_autofree(pai)
	var overlay: FpsOverlay = FpsOverlay.montar_em(pai, true)
	var rotulo: Label = overlay.rotulo()
	var caixa: Rect2 = Rect2(rotulo.position, rotulo.get_combined_minimum_size())
	assert_false(caixa.intersects(apostas), "texto do overlay (%s) cobre o painel de Apostas (%s)" % [caixa, apostas])


func test_overlay_liga_a_medicao_ao_entrar_e_desliga_ao_sair() -> void:
	var pai: Node = Node.new()
	add_child_autofree(pai)
	var overlay: FpsOverlay = FpsOverlay.montar_em(pai, true)
	assert_true(GameState.is_processing(), "medicao ligada com o overlay na arvore")
	pai.remove_child(overlay)
	assert_false(GameState.is_processing(), "medicao desligada quando o overlay sai")
	overlay.free()


func test_overlay_segue_ligado_apos_reparentar_o_pai() -> void:
	# Ringue se reparenta para o SubViewport do mundo: o overlay sai e volta a arvore sem novo _ready
	var pai: Node = Node.new()
	add_child_autofree(pai)
	var overlay: FpsOverlay = FpsOverlay.montar_em(pai, true)
	assert_not_null(overlay, "debug instancia")
	remove_child(pai)
	assert_false(GameState.is_processing(), "medicao desligada enquanto o pai esta fora da arvore")
	add_child(pai)
	assert_true(GameState.is_processing(), "medicao religada ao voltar a arvore (sem _ready novo)")


func test_overlay_desliga_ao_sair_de_vez_apos_reparentar() -> void:
	var pai: Node = Node.new()
	add_child_autofree(pai)
	var overlay: FpsOverlay = FpsOverlay.montar_em(pai, true)
	remove_child(pai)
	add_child(pai)
	pai.remove_child(overlay)
	assert_false(GameState.is_processing(), "sair de vez continua desligando a medicao")
	overlay.free()


func test_texto_sem_janela_e_com_janela() -> void:
	assert_eq(FpsOverlay.texto_para(0, 0), "FPS --", "sem janela fechada")
	assert_eq(FpsOverlay.texto_para(58, 31), "FPS 58  min 31", "com janela fechada")
	assert_eq(FpsOverlay.texto_para(-1, 0), "FPS --", "valor degenerado negativo")
