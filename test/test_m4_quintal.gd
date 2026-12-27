extends GutTest

# M4: galo do quintal nao para em cima de construcao nem de etiqueta, e as etiquetas sao desenhadas acima dos galos.

const CAMINHO: String = "user://t_m4_quintal.json"

var _antes: Dictionary = {}


func before_each() -> void:
	_antes = {
		"caminho": Dados.caminho_save, "galos": Dados.galos.duplicate(), "granja": Dados.granja.duplicate(true),
		"vencidas": Dados.lutas_vencidas.duplicate(), "vistas": Dados.introducoes_vistas.duplicate(),
	}
	Dados.caminho_save = CAMINHO
	Dados.apaga_progresso()


func after_each() -> void:
	Dados.caminho_save = _antes["caminho"]
	Dados.galos.clear()
	Dados.galos.append_array(_antes["galos"] as Array)
	Dados.granja = _antes["granja"]
	Dados.lutas_vencidas = _antes["vencidas"]
	Dados.introducoes_vistas = _antes["vistas"]
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


func _granja_cheia() -> Node:
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		Dados.introducoes_vistas.append(bairro.id)
		if bairro.id == "vila_pintinho":
			break
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)
	Dados.galos.clear()
	for raca: String in ["Índio Combatente", "Brahma", "Leghorn", "Shamo", "Asil", "Peloco"]:
		Dados.galos.append(GaloManager.get_galo_por_raca(raca))
	Dados.marca_tutorial_granja_visto()
	var cena: Node = (load(Global.CENA_GRANJA) as PackedScene).instantiate()
	add_child_autofree(cena)
	return cena


func test_galos_nascem_e_passeiam_fora_das_zonas() -> void:
	var granja: Node = _granja_cheia()
	var quintal: Quintal = granja.quintal
	assert_false(quintal.zonas.is_empty(), "a granja informa as zonas")
	assert_eq(quintal.bichos.size(), Quintal.MAX_GALOS)
	for passo: int in 1200:
		quintal._process(0.1)
		for bicho: Dictionary in quintal.bichos:
			var porte: float = (bicho["visual"] as GaloVisual).tamanho
			if not quintal.lugar_livre(bicho["alvo"], porte, bicho["trabalha"]):
				fail_test("destino em cima de zona no passo %d: %s" % [passo, bicho["alvo"]])
				return
	pass_test("nenhum destino em zona")


func test_etiquetas_sao_desenhadas_acima_dos_galos() -> void:
	var granja: Node = _granja_cheia()
	var quintal: Node = granja.quintal
	var mundo: Node = quintal.get_parent()
	for id: String in granja.construcoes:
		var etiqueta: Label = granja.construcoes[id]["etiqueta"]
		assert_eq(etiqueta.get_parent(), mundo, "%s no mesmo mundo" % id)
		assert_gt(etiqueta.get_index(), quintal.get_index(), "%s acima do quintal" % id)
