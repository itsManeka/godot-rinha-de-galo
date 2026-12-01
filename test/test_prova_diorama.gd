extends GutTest

# Diorama da prova 3D pixelado (f678 T5): helper de icone com imagem sintetica e estrutura da cena, sem renderer.

const CENA: PackedScene = preload("res://prova/Diorama.tscn")


func _novo(resolucao: Vector2i) -> Diorama:
	var diorama: Diorama = CENA.instantiate() as Diorama
	diorama.resolucao_mundo = resolucao
	add_child_autofree(diorama)
	return diorama


func _opacos(img: Image) -> int:
	var contagem: int = 0
	for y: int in img.get_height():
		for x: int in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				contagem += 1
	return contagem


func test_C153_painel_usa_a_escala_do_quadro_e_nao_a_do_subviewport() -> void:
	var cheio: Diorama = _novo(Vector2i(320, 180))
	var painel_cheio: Control = cheio.get_node("Painel") as Control
	assert_eq(painel_cheio.size, Vector2(Diorama.PAINEL_PX), "painel com mundo 320x180 fora do tamanho em px do quadro")
	var metade: Diorama = _novo(Vector2i(160, 90))
	var painel_metade: Control = metade.get_node("Painel") as Control
	var mundo: SubViewport = metade.get_node("Mundo3D") as SubViewport
	var quadro: TextureRect = metade.get_node("Quadro3D") as TextureRect
	assert_eq(mundo.size, Vector2i(160, 90), "SubViewport nao usa a resolucao pedida")
	assert_eq(quadro.size, Vector2(320.0, 180.0), "o mundo 160x90 deve ocupar o quadro 320x180 (x2)")
	assert_eq(painel_metade.size, Vector2(Diorama.PAINEL_PX), "painel acompanhou a escala do SubViewport (x2) em vez do quadro")
	assert_false(mundo.is_ancestor_of(painel_metade), "painel 2D nao pode viver dentro do SubViewport 3D")


func test_C154_icone_tem_tamanho_fixo_e_nao_e_vazio() -> void:
	var pequeno: Image = Image.create_empty(50, 40, false, Image.FORMAT_RGBA8)
	pequeno.set_pixel(10, 5, Color8(200, 10, 10, 255))
	pequeno.set_pixel(14, 9, Color8(10, 200, 10, 255))
	var icone: Image = Diorama.enquadrar_icone(pequeno, 32)
	assert_eq(icone.get_size(), Vector2i(32, 32), "icone fora do tamanho fixo")
	assert_eq(_opacos(icone), 2, "icone vazio ou sem os pixels do modelo")
	var grande: Image = Image.create_empty(200, 120, false, Image.FORMAT_RGBA8)
	grande.fill_rect(Rect2i(20, 10, 100, 90), Color8(10, 10, 200, 255))
	var cortado: Image = Diorama.enquadrar_icone(grande, 32)
	assert_eq(cortado.get_size(), Vector2i(32, 32), "conteudo maior que o icone mudou o tamanho")
	assert_eq(_opacos(cortado), 32 * 32, "recorte do conteudo grande deveria encher o icone")
	var vazia: Image = Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	var transparente: Image = Diorama.enquadrar_icone(vazia, 32)
	assert_eq(transparente.get_size(), Vector2i(32, 32), "imagem vazia mudou o tamanho do icone")
	assert_eq(_opacos(transparente), 0, "imagem vazia nao pode gerar pixel visivel")


func test_C155_diorama_instancia_e_libera_sem_rng_com_o_mesmo_estado() -> void:
	var primeiro: Diorama = _novo(Prova.RESOLUCAO)
	var estado_a: Array = primeiro.assinatura()
	var segundo: Diorama = _novo(Prova.RESOLUCAO)
	var estado_b: Array = segundo.assinatura()
	assert_gt(estado_a.size(), 8, "diorama sem balcao, vendedor, galo, camera e luz")
	assert_eq(estado_a, estado_b, "duas instanciacoes deram estados diferentes")
	primeiro.queue_free()
	segundo.queue_free()
	await get_tree().process_frame
	assert_false(is_instance_valid(primeiro), "diorama nao foi liberado")
