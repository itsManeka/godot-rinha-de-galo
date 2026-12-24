extends GutTest

## M6, itens 2 e 3: o ninhal completo do pos-jogo e o album de racas.

var _save_antes: String = ""


func before_each() -> void:
	_save_antes = Dados.caminho_save
	Dados.caminho_save = "user://test_m6_album.json"
	Dados._estado_inicial()


func after_each() -> void:
	DirAccess.remove_absolute(Dados.caminho_save)
	Dados.caminho_save = _save_antes
	Dados._estado_inicial()


func test_ninhal_so_abre_o_cofre_no_pos_jogo() -> void:
	var antes: PackedStringArray = load("res://menus/Ninhal.gd").racas_oferecidas(false, PackedStringArray())
	assert_eq(antes.size(), 5)
	var depois: PackedStringArray = load("res://menus/Ninhal.gd").racas_oferecidas(true, PackedStringArray(["Leghorn"]))
	assert_eq(depois.size(), GaloManager.racas_comuns().size() - 1)
	assert_false(depois.has("Leghorn"))
	assert_false(depois.has("Fantasma Prateado"))


func test_album_cobre_todas_as_racas_comuns_em_paginas_de_ate_oito() -> void:
	var soma: int = 0
	for familia: String in Familias.TODAS:
		var racas: PackedStringArray = AlbumRacas.racas_da_familia(familia)
		assert_between(racas.size(), 1, 8, familia)
		soma += racas.size()
	assert_eq(soma, GaloManager.racas_comuns().size())


func test_estados_contagem_e_familia_completa() -> void:
	var teve: PackedStringArray = AlbumRacas.racas_da_familia(Familias.PRATA_DA_CASA)
	var viu: PackedStringArray = ["Kelso"]
	assert_eq(AlbumRacas.estado(teve[0], teve, viu), AlbumRacas.Estado.TEVE)
	assert_eq(AlbumRacas.estado("Kelso", teve, viu), AlbumRacas.Estado.VIU)
	assert_eq(AlbumRacas.estado("Hatch", teve, viu), AlbumRacas.Estado.DESCONHECIDA)
	assert_true(AlbumRacas.completa(Familias.PRATA_DA_CASA, teve))
	assert_false(AlbumRacas.completa(Familias.TURMA_DO_ESPORTE, viu))
	assert_eq(AlbumRacas.contagem_total(teve), Vector2i(teve.size(), GaloManager.racas_comuns().size()))


func test_tela_do_album_folheia_e_marca_o_selo() -> void:
	Dados.galos.clear()
	for raca: String in AlbumRacas.racas_da_familia(Familias.PRATA_DA_CASA):
		Dados.galos.append(GaloManager.get_galo_por_raca(raca))
	var tela: Control = add_child_autofree((load(Global.CENA_ALBUM) as PackedScene).instantiate()) as Control
	assert_not_null(tela.get_node_or_null("Folha/Selo"))
	tela.call("folhear", 1)
	assert_eq(tela.get("pagina"), 1)
	assert_null(tela.get_node_or_null("Folha/Selo"))
	tela.call("folhear", -2)
	assert_eq(tela.get("pagina"), Familias.TODAS.size() - 1, "da a volta")
