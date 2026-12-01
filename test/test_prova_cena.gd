extends GutTest

# Cena da prova 3D pixelado (f678 T2): estrutura, resolucao interna unica e LEIAME.

const CENA: String = "res://prova/Prova.tscn"
const LEIAME: String = "res://prova/LEIAME.md"


func _instanciar() -> Node:
	var cena: PackedScene = load(CENA) as PackedScene
	assert_not_null(cena, "carregou Prova.tscn")
	var no: Node = cena.instantiate()
	add_child(no)
	return no


func test_C145_prova_instancia_e_libera_com_viewport_e_filtro_nearest() -> void:
	var no: Node = _instanciar()
	await wait_process_frames(2)
	var viewport: SubViewport = no.get_node("Mundo3D") as SubViewport
	var quadro: TextureRect = no.get_node("Quadro3D") as TextureRect
	assert_eq(viewport.size, Vector2i(320, 180), "SubViewport diferente de 320x180")
	assert_eq(viewport.size, Prova.RESOLUCAO, "SubViewport diferente da constante unica")
	assert_eq(quadro.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "TextureRect sem filtro Nearest")
	assert_not_null(quadro.texture, "TextureRect sem a textura do SubViewport")
	no.queue_free()
	await wait_process_frames(2)
	assert_false(is_instance_valid(no), "Prova nao foi liberada")


func test_C146_viewport_vezes_escala_inteira_cabe_no_quadro() -> void:
	var escala: int = Prova.escala_inteira(Prova.RESOLUCAO, Prova.QUADRO)
	assert_gte(escala, 1, "escala inteira menor que 1")
	assert_eq(escala, 1, "escala de 320x180 em 320x180 deve ser x1")
	assert_lte(Prova.RESOLUCAO.x * escala, Prova.QUADRO.x, "largura do viewport ampliado passa do quadro")
	assert_lte(Prova.RESOLUCAO.y * escala, Prova.QUADRO.y, "altura do viewport ampliado passa do quadro")
	assert_eq(Prova.escala_inteira(Vector2i(160, 90), Vector2i(320, 180)), 2, "160x90 em 320x180 deve ser x2")
	assert_eq(Prova.escala_inteira(Vector2i(640, 360), Vector2i(320, 180)), 1, "viewport maior que o quadro cai para x1")


func test_C147_leiame_cita_a_resolucao_interna_da_constante() -> void:
	assert_true(FileAccess.file_exists(LEIAME), "prova/LEIAME.md nao existe")
	var texto: String = FileAccess.get_file_as_string(LEIAME)
	assert_eq(Prova.texto_resolucao(), "320x180", "texto da constante diferente de 320x180")
	assert_true(texto.contains(Prova.texto_resolucao()), "LEIAME nao cita a resolucao %s" % Prova.texto_resolucao())
