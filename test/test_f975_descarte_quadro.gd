extends GutTest

# f975 T6: o QuadroLinhas antigo so pode ser liberado depois do desenho (`RenderingServer.frame_post_draw`); liberado no
# quadro em que nasceu, o renderer acusa `Parameter "material" is null`. Headless nao desenha nem emite o sinal: aqui se
# prova so a ordem de descarte (o erro em si e conferido no export web e na rodada com janela).

const MODELO_A: String = "res://assets/modelos/asil/asil.glb"
const MODELO_B: String = "res://assets/modelos/shamo/shamo.glb"


class EspiaoQuadro extends QuadroLinhas:
	func girar(_yaw_graus: float) -> void:
		pass

	func tocar(_clipe: String, _tempo: float) -> bool:
		return true


func after_each() -> void:
	await wait_process_frames(2)


func _galo(adiar: bool) -> GaloVisual:
	var galo: GaloVisual = GaloVisual.new()
	galo.modelo = MODELO_A
	add_child_autofree(galo)
	await wait_process_frames(2)
	galo.set("adiar_descarte", adiar)
	return galo


func _injetar(galo: GaloVisual) -> EspiaoQuadro:
	var espiao: EspiaoQuadro = EspiaoQuadro.new()
	galo.injetar_quadro(espiao)
	return espiao


func _quadros_filhos(galo: GaloVisual) -> int:
	var total: int = 0
	for filho: Node in galo.get_children():
		if filho is QuadroLinhas:
			total += 1
	return total


func test_c2443_adiado_o_quadro_antigo_so_sai_depois_do_frame_post_draw() -> void:
	var galo: GaloVisual = await _galo(true)
	var velho: EspiaoQuadro = _injetar(galo)

	galo.trocar_modelo(MODELO_B)

	assert_true(is_instance_valid(velho), "c2443: antigo segue valido depois da troca")
	assert_false(velho.is_queued_for_deletion(), "c2443: antigo nao enfileirado antes do desenho")
	await wait_process_frames(2)
	assert_true(is_instance_valid(velho), "c2443: antigo segue vivo enquanto nada foi desenhado")

	RenderingServer.frame_post_draw.emit()

	assert_true(velho.is_queued_for_deletion(), "c2443: antigo enfileirado depois do frame_post_draw")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_false(is_instance_valid(velho), "c2443: antigo some no quadro seguinte")
	assert_lte(_quadros_filhos(galo), 1, "c2443: sobra no maximo o quadro corrente")


func test_c2444_sem_adiar_o_quadro_antigo_sai_na_troca() -> void:
	var padrao: GaloVisual = GaloVisual.new()
	autofree(padrao)
	assert_eq(padrao.get("adiar_descarte"), DisplayServer.get_name() != "headless", "c2444: padrao adia so com tela")
	var galo: GaloVisual = await _galo(false)
	var velho: EspiaoQuadro = _injetar(galo)
	var conexoes: int = RenderingServer.frame_post_draw.get_connections().size()

	galo.trocar_modelo(MODELO_B)

	assert_true(velho.is_queued_for_deletion(), "c2444: antigo liberado na propria troca")
	assert_eq(RenderingServer.frame_post_draw.get_connections().size(), conexoes, "c2444: nada ligado ao sinal")


func test_c2445_duas_trocas_no_mesmo_quadro_um_emit_libera_os_dois() -> void:
	var galo: GaloVisual = await _galo(true)
	var primeiro: EspiaoQuadro = _injetar(galo)
	galo.trocar_modelo(MODELO_B)
	var segundo: EspiaoQuadro = _injetar(galo)
	galo.trocar_modelo(MODELO_A)

	assert_false(primeiro.is_queued_for_deletion(), "c2445: o 1o antigo espera o desenho")
	assert_false(segundo.is_queued_for_deletion(), "c2445: o 2o antigo espera o desenho")

	RenderingServer.frame_post_draw.emit()

	assert_true(primeiro.is_queued_for_deletion(), "c2445: um emit libera o 1o")
	assert_true(segundo.is_queued_for_deletion(), "c2445: um emit libera o 2o")


func test_c2446_galo_liberado_antes_do_sinal_nao_deixa_conexao_nem_orfao() -> void:
	var conexoes: int = RenderingServer.frame_post_draw.get_connections().size()
	var galo: GaloVisual = GaloVisual.new()
	galo.modelo = MODELO_A
	add_child(galo)
	await wait_process_frames(2)
	galo.set("adiar_descarte", true)
	var velho: EspiaoQuadro = _injetar(galo)
	galo.trocar_modelo(MODELO_B)

	galo.free()

	assert_false(is_instance_valid(velho), "c2446: o antigo sai junto com o pai")
	assert_eq(RenderingServer.frame_post_draw.get_connections().size(), conexoes, "c2446: a conexao some com o no")
	RenderingServer.frame_post_draw.emit()
	await wait_process_frames(2)
	assert_no_new_orphans("c2446: sem no orfao")
