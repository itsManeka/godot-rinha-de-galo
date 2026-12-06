extends GutTest

# Render real das 12 racas (f685 T11): com GPU (janela) cada raca e montada num GaloVisual e posada nos 5 clipes; a
# textura do quadro nao pode ser vazia e todo pixel com alfa 255 pertence a paleta do .materiais.json da raca
# (ramp, linha_tom, cor_contorno). Sombra de contato (alfa parcial), HUD e controles ficam fora da medida.
# No GUT headless (sem GPU) os testes de render marcam `pending`; o .verify.mjs segue verde.

const PASTA_GALOS := "res://dados/galos/"
const CLIPES: Array[String] = ["idle", "walk", "attack", "lose", "powerup"]
const QUADROS_ESPERA: int = 4


func _sem_gpu() -> bool:
	return DisplayServer.get_name() == "headless"


func _tres_do_disco() -> Array[String]:
	var tres: Array[String] = []
	for arquivo: String in DirAccess.get_files_at(PASTA_GALOS):
		if arquivo.ends_with(".tres"):
			tres.append(PASTA_GALOS + arquivo)
	return tres


static func _chave(cor: Color) -> int:
	return (roundi(cor.r * 255.0) << 16) | (roundi(cor.g * 255.0) << 8) | roundi(cor.b * 255.0)


## Conjunto de chaves RGB (int) da paleta de uma raca: ramp, linha_tom, cor_contorno de todos os materiais.
static func paleta_do_sidecar(caminho_glb: String) -> Dictionary:
	var texto: String = FileAccess.get_file_as_string(caminho_glb.get_basename() + ".materiais.json")
	var dados: Variant = JSON.parse_string(texto)
	var paleta: Dictionary = {}
	if not (dados is Dictionary):
		return paleta
	var materiais: Dictionary = (dados as Dictionary)["materiais"] as Dictionary
	for nome: String in materiais:
		var m: Dictionary = materiais[nome] as Dictionary
		for hex: Variant in (m["ramp"] as Array):
			paleta[_chave(Color.html(hex as String))] = true
		paleta[_chave(Color.html(m["linha_tom"] as String))] = true
		paleta[_chave(Color.html(m["cor_contorno"] as String))] = true
	return paleta


## Pixels com alfa 255 da imagem: {opacos: int, fora: Array[int] (chaves fora da paleta, sem repeticao)}.
static func medir(imagem: Image, paleta: Dictionary) -> Dictionary:
	var img: Image = imagem.duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	var dados: PackedByteArray = img.get_data()
	var opacos: int = 0
	var fora: Dictionary = {}
	var i: int = 0
	while i + 3 < dados.size():
		if dados[i + 3] == 255:
			opacos += 1
			var chave: int = (dados[i] << 16) | (dados[i + 1] << 8) | dados[i + 2]
			if not paleta.has(chave):
				fora[chave] = true
		i += 4
	return {"opacos": opacos, "fora": fora.keys()}


func _posar(visual: GaloVisual, clipe: String) -> void:
	visual.tocar(clipe)
	visual.avancar(visual.duracao(clipe) * 0.5)
	await wait_process_frames(QUADROS_ESPERA)


func _montar_raca(caminho: String) -> GaloVisual:
	var galo: Galo = load(caminho) as Galo
	var visual: GaloVisual = GaloVisual.new()
	visual.configurar(galo)
	add_child_autofree(visual)
	return visual


func test_C299_medir_acusa_pixel_fora_da_paleta() -> void:
	var paleta: Dictionary = {_chave(Color.html("#26100c")): true, _chave(Color.html("#f2bb1e")): true}
	var img: Image = Image.create(4, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color.html("#26100c"))
	img.set_pixel(1, 0, Color.html("#f2bb1e"))
	img.set_pixel(2, 0, Color(0.0, 0.0, 0.0, 0.4))
	img.set_pixel(3, 0, Color.html("#123456"))
	var r: Dictionary = medir(img, paleta)
	assert_eq(r["opacos"], 3, "alfa parcial nao conta como opaco")
	var fora: Array = r["fora"] as Array
	assert_eq(fora.size(), 1, "um pixel fora da paleta e acusado")
	assert_eq(fora[0], _chave(Color.html("#123456")), "o pixel acusado e o #123456")
	var limpa: Dictionary = medir(img.get_region(Rect2i(0, 0, 3, 1)), paleta)
	assert_eq((limpa["fora"] as Array).size(), 0, "sem pixel fora, nada e acusado")


func test_C298_doze_racas_renderizam_os_cinco_clipes_com_textura_nao_vazia() -> void:
	if _sem_gpu():
		pending("headless: render real exige GPU/janela (T11 roda sem --headless sob o lock)")
		return
	var tres: Array[String] = _tres_do_disco()
	assert_eq(tres.size(), 12, "12 .tres em dados/galos/")
	for caminho: String in tres:
		var visual: GaloVisual = _montar_raca(caminho)
		await wait_process_frames(QUADROS_ESPERA)
		assert_not_null(visual.quadro, "%s: quadro montado" % caminho)
		if visual.quadro == null:
			continue
		for clipe: String in CLIPES:
			assert_gt(visual.duracao(clipe), 0.0, "%s: duracao(%s) > 0" % [caminho, clipe])
			await _posar(visual, clipe)
			var imagem: Image = visual.quadro.textura().get_image()
			assert_not_null(imagem, "%s/%s: textura legivel" % [caminho, clipe])
			if imagem == null:
				continue
			var r: Dictionary = medir(imagem, {})
			assert_gt(int(r["opacos"]), 0, "%s/%s: textura do quadro com pixel de alfa 255" % [caminho, clipe])


func test_C299_todo_pixel_opaco_do_quadro_pertence_a_paleta_da_raca() -> void:
	if _sem_gpu():
		pending("headless: render real exige GPU/janela (T11 roda sem --headless sob o lock)")
		return
	for caminho: String in _tres_do_disco():
		var galo: Galo = load(caminho) as Galo
		var paleta: Dictionary = paleta_do_sidecar(galo.modelo)
		assert_gt(paleta.size(), 0, "%s: paleta lida do .materiais.json" % caminho)
		var visual: GaloVisual = _montar_raca(caminho)
		await wait_process_frames(QUADROS_ESPERA)
		if visual.quadro == null:
			fail_test("%s: quadro nao montado" % caminho)
			continue
		for clipe: String in CLIPES:
			await _posar(visual, clipe)
			var r: Dictionary = medir(visual.quadro.textura().get_image(), paleta)
			var fora: Array = r["fora"] as Array
			var amostra: String = ""
			if not fora.is_empty():
				amostra = "#%06x" % int(fora[0])
			assert_eq(fora.size(), 0, "%s/%s: %d cor(es) opaca(s) fora da paleta (ex.: %s)" % [caminho, clipe, fora.size(), amostra])
