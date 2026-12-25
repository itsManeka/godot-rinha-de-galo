extends GutTest

# Album das reliquias: medalhoes achados e em silhueta, contador, texto, e abre na reliquia recolhida no lote.

var _granja: Dictionary = {}
var _galos: Array[Galo] = []
var _fama: int = 0
var _vencidas: PackedStringArray = []


func before_each() -> void:
	_vencidas = Dados.lutas_vencidas
	var ids: PackedStringArray = []
	for luta: LutaDef in Campanha.bairro_por_id(CampanhaDef.padrao(), "granja_lenora").lutas:
		ids.append(luta.id)
	Dados.lutas_vencidas = ids
	_granja = Dados.granja.duplicate(true)
	_galos = Dados.galos.duplicate()
	_fama = Dados.fama
	Dados.granja = GranjaRegras.estado_inicial(EstruturaDef.catalogo(), Dados.agora())
	Dados.marca_tutorial_granja_visto()


func after_each() -> void:
	Dados.granja = _granja
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Dados.fama = _fama
	Dados.lutas_vencidas = _vencidas


func _granja_na_tela() -> Node:
	var granja: Node = (load(Global.CENA_GRANJA) as PackedScene).instantiate()
	add_child_autofree(granja)
	return granja


func test_album_mostra_achadas_e_silhuetas() -> void:
	var album: AlbumReliquias = AlbumReliquias.new()
	add_child_autofree(album)
	album.atualizar([LotesRegras.RELIQUIAS[0], LotesRegras.RELIQUIAS[2], LotesRegras.RELIQUIAS[6]])
	assert_eq((album.find_child("Contador", true, false) as Label).text, "3/12")
	for i: int in Reliquias.TOTAL:
		assert_not_null(album.find_child("Medalhao%d" % i, true, false))
		assert_eq(album.achada(i), i in [0, 2, 6], "medalhao %d" % i)
	assert_eq(album.escolhida, 0, "abre na primeira achada")
	album.mostrar(2)
	assert_eq((album.find_child("Titulo", true, false) as Label).text, Reliquias.titulo(2))
	assert_eq((album.find_child("Texto", true, false) as Label).text, Reliquias.texto(2))
	album.mostrar(1)
	assert_ne((album.find_child("Titulo", true, false) as Label).text, Reliquias.titulo(1), "nao achada nao conta")


func test_texto_de_toda_reliquia_cabe_no_album() -> void:
	var album: AlbumReliquias = AlbumReliquias.new()
	add_child_autofree(album)
	album.atualizar(LotesRegras.RELIQUIAS.duplicate())
	var texto: Label = album.find_child("Texto", true, false) as Label
	var titulo: Label = album.find_child("Titulo", true, false) as Label
	for i: int in Reliquias.TOTAL:
		album.mostrar(i)
		await get_tree().process_frame
		assert_eq(texto.get_visible_line_count(), texto.get_line_count(), "texto %d inteiro" % i)
		assert_lte(texto.position.y + texto.size.y, AlbumReliquias.TAMANHO.y, "texto %d dentro do album" % i)
		assert_eq(titulo.get_visible_line_count(), titulo.get_line_count(), "titulo %d inteiro" % i)


func test_caixote_abre_o_album_e_fechar_volta() -> void:
	var granja: Node = _granja_na_tela()
	var alvo: Button = granja.find_child("Alvo_caixote", true, false) as Button
	assert_not_null(alvo, "o caixote e um alvo")
	assert_gte(minf(alvo.size.x, alvo.size.y), PecasUI.ALVO_MINIMO)
	alvo.pressed.emit()
	assert_not_null(granja.get("painel_album"))
	granja.call("fechar_painel")
	assert_null(granja.get("painel_album"))


func test_recolher_reliquia_abre_o_album_nela_depois_da_subida() -> void:
	# O terceiro achado do lote 2 e a reliquia r02
	Dados.granja["lotes"]["lote_02"] = {"estado": LotesRegras.ESTADO_ACHADO, "galo": "", "fim": 0, "achados": 2}
	var granja: Node = _granja_na_tela()
	var subindo: AchadoSubindo = granja.call("recolher_lote", "lote_02") as AchadoSubindo
	assert_not_null(subindo)
	assert_null(granja.get("painel_album"), "espera o tesouro subir")
	subindo.avancar(60.0)
	var album: AlbumReliquias = granja.get("painel_album") as AlbumReliquias
	assert_not_null(album, "o album abre ao fim da subida")
	if album != null:
		assert_eq(album.escolhida, LotesRegras.RELIQUIAS.find("reliquia:r02"), "na reliquia recolhida")
