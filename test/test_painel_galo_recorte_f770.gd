extends GutTest

# f770 T7 correcao 1 (achados do 06-review e do 08-game-review): o retrato do `PainelGalo` e o icone do `GaloPanel` mostram
# UM quadro da folha (nao a folha inteira), o galo desenhado nao cobre os atributos, o nome da raca mais longa cabe, a
# descricao longa fica dentro da placa nas 3 cenas consumidoras e o tamanho sai com virgula. Galos REAIS do catalogo
# (`dados/galos/*.tres`) e dos campeoes (`Global.get_galo_campeao`). Nada grava em `user://`.

const RACA_SEM_ARTE: String = "Raça Sem Arte"
const CENA_SELECAO: String = "res://menus/SelecionarGalo.tscn"
const CENA_AVIARIO: String = "res://menus/Aviario.tscn"
const CENA_REI: String = "res://menus/ReiDosGalos.tscn"
const CENA_ITEM: String = "res://menus/grids/GaloPanel.tscn"
const PASTA_GALOS: String = "res://dados/galos"
const QUADRO_RETRATO: Vector2 = Vector2(96, 96)
const QUADRO_ICONE: Vector2 = Vector2(48, 48)
const QUADRO_SHEET: Vector2 = Vector2(32, 32)
const MARGEM_PLACA: float = 4.0
const FONTE_MINIMA_NOME: int = 8
const ROTULOS: Array[String] = [
	"TamanhoTexto", "Tamanho", "ForcaTexto", "Forca", "VelocidadeTexto", "Velocidade", "ResistenciaTexto", "Resistencia"
]
const JSON_RETRATOS: Array[String] = [
	"res://assets/composicao/retratos/hell_galo_retrato_galo.json",
	"res://assets/composicao/retratos/rhode_island_red_retrato_galo.json",
]
const JSON_ICONES: Array[String] = [
	"res://assets/composicao/icones/brahma_icone_galo.json",
	"res://assets/composicao/icones/rhode_island_red_icone_galo.json",
	"res://assets/composicao/icones/shamo_icone_galo.json",
]

var _tipo_luta: Variant = null
var _campeao: int = -1
var _galo_inimigo: Galo = null
var _galo_selecionado: Galo = null
var _galos: Array[Galo] = []


func before_each() -> void:
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao
	_galo_inimigo = Global.galo_inimigo
	_galo_selecionado = Global.galo_selecionado
	_galos.clear()
	_galos.append_array(Dados.galos)


func after_each() -> void:
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao
	Global.galo_inimigo = _galo_inimigo
	Global.galo_selecionado = _galo_selecionado
	Dados.galos.clear()
	Dados.galos.append_array(_galos)


func _galo(raca: String) -> Galo:
	return (GaloManager.get_galo_por_raca(raca) as Galo).duplicate() as Galo


# Todas as racas do catalogo tem retrato e icone novos: a reserva (sprite antigo) so se testa com uma raca sem arte
func _galo_sem_arte() -> Galo:
	var galo: Galo = _galo("Asil")
	galo.raca = RACA_SEM_ARTE
	return galo


func _catalogo() -> Array[Galo]:
	var galos: Array[Galo] = []
	var dir: DirAccess = DirAccess.open(PASTA_GALOS)
	assert_not_null(dir, "abriu %s" % PASTA_GALOS)
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		if not dir.current_is_dir() and nome.ends_with(".tres"):
			galos.append((load("%s/%s" % [PASTA_GALOS, nome]) as Galo).duplicate() as Galo)
		nome = dir.get_next()
	dir.list_dir_end()
	assert_gt(galos.size(), 10, "o catalogo real tem os galos de dados/galos")
	return galos


func _campeoes() -> Array[Galo]:
	var galos: Array[Galo] = []
	for fase: int in range(5):
		Global.campeao = fase
		galos.append(Global.get_galo_campeao().duplicate() as Galo)
	return galos


# Cena consumidora montada e pronta; o painel e o do proprio no `PainelGalo`.
func _monta(caminho: String, fase_campeao: int = -1) -> Control:
	Dados.galos.clear()
	Dados.galos.append(_galo("Rhode Island Red"))
	if caminho == CENA_REI:
		Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	else:
		Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.campeao = fase_campeao
	var cena: Control = (load(caminho) as PackedScene).instantiate() as Control
	add_child_autofree(cena)
	await wait_process_frames(3)
	if caminho == CENA_REI:
		# `MovimentoUI.entra_tela` anima o painel (escala/posicao): medir so depois de a animacao acabar
		await wait_seconds(1.5)
	return cena


func _painel(cena: Control) -> Panel:
	return cena.get_node("PainelGalo") as Panel


func _retrato(painel: Panel) -> TextureRect:
	return painel.get_node("Retrato") as TextureRect


# Retangulo opaco do galo no retrato, em coordenada global (o `Retrato` desenha centrado, sem esticar).
func _rect_desenhado(painel: Panel) -> Rect2:
	var retrato: TextureRect = _retrato(painel)
	assert_eq(retrato.stretch_mode, TextureRect.STRETCH_KEEP_CENTERED, "o retrato desenha o quadro no tamanho nativo, centrado")
	var textura: Texture2D = retrato.texture
	var imagem: Image = textura.get_image()
	if imagem.is_compressed():
		imagem.decompress()
	var usado: Rect2i = imagem.get_used_rect()
	var origem: Vector2 = retrato.get_global_rect().position + (retrato.size - textura.get_size()) / 2.0
	return Rect2(origem + Vector2(usado.position), Vector2(usado.size))


func _confere_nao_cobre_atributos(painel: Panel, galo: Galo, onde: String) -> void:
	painel.preenche(galo)
	var desenhado: Rect2 = _rect_desenhado(painel)
	for nome_no: String in ROTULOS:
		var rotulo: Rect2 = (painel.get_node(nome_no) as Label).get_global_rect()
		assert_false(
			desenhado.intersects(rotulo),
			"%s / %s: o galo desenhado %s cobre %s %s" % [onde, galo.get_raca(), desenhado, nome_no, rotulo]
		)


func _confere_retrato_96(painel: Panel, galo: Galo, onde: String) -> void:
	painel.preenche(galo)
	var retrato: TextureRect = _retrato(painel)
	assert_true(retrato.texture is AtlasTexture, "%s / %s: o retrato e um recorte de quadro" % [onde, galo.get_raca()])
	assert_eq(retrato.texture.get_size(), QUADRO_RETRATO, "%s / %s: quadro 96x96, nao a folha 768x1344" % [onde, galo.get_raca()])
	assert_gte(retrato.size.x, QUADRO_RETRATO.x, "%s / %s: o no cabe o quadro (largura)" % [onde, galo.get_raca()])
	assert_gte(retrato.size.y, QUADRO_RETRATO.y, "%s / %s: o no cabe o quadro (altura)" % [onde, galo.get_raca()])


# 1. Retrato = quadro 96x96 da composicao (rhode_island_red e HellGalo), nas 3 cenas


func test_retrato_rhode_island_red_e_quadro_96_na_selecao() -> void:
	var cena: Control = await _monta(CENA_SELECAO)
	_confere_retrato_96(_painel(cena), _galo("Rhode Island Red"), "selecao")


func test_retrato_rhode_island_red_e_quadro_96_no_aviario() -> void:
	var cena: Control = await _monta(CENA_AVIARIO)
	_confere_retrato_96(_painel(cena), _galo("Rhode Island Red"), "aviario")


func test_retrato_hellgalo_e_quadro_96_na_selecao() -> void:
	var cena: Control = await _monta(CENA_SELECAO)
	_confere_retrato_96(_painel(cena), _galo("HellGalo"), "selecao")


func test_retrato_hellgalo_e_quadro_96_no_aviario() -> void:
	var cena: Control = await _monta(CENA_AVIARIO)
	_confere_retrato_96(_painel(cena), _galo("HellGalo"), "aviario")


func test_retrato_hellgalo_e_quadro_96_no_rei_campeao_3() -> void:
	var cena: Control = await _monta(CENA_REI, 3)
	assert_eq((_painel(cena).get_node("Raca") as Label).text, "HellGalo", "o campeao 3 e o HellGalo")
	_confere_retrato_96(_painel(cena), Global.get_galo_campeao(), "rei")


func test_retrato_de_raca_sem_composicao_e_o_quadro_de_frente_em_escala_inteira() -> void:
	var cena: Control = await _monta(CENA_SELECAO)
	var painel: Panel = _painel(cena)
	for raca: String in [RACA_SEM_ARTE]:
		painel.preenche(_galo_sem_arte())
		var textura: Texture2D = _retrato(painel).texture
		assert_not_null(textura, "%s: tem retrato (fallback)" % raca)
		assert_eq(textura.get_size(), QUADRO_RETRATO, "%s: no mesmo quadro 96x96 do retrato da composicao" % raca)
		var lado_max: float = QUADRO_SHEET.x * float(RecorteFolha.ESCALA_FALLBACK)
		var desenhado: Rect2 = _rect_desenhado(painel)
		assert_lte(desenhado.size.x, lado_max, "%s: o galo ocupa no maximo o quadro 32x32 em escala inteira (largura)" % raca)
		assert_lte(desenhado.size.y, lado_max, "%s: o galo ocupa no maximo o quadro 32x32 em escala inteira (altura)" % raca)
		assert_gt(desenhado.size.x, QUADRO_SHEET.x, "%s: o galo foi ampliado, nao ficou no tamanho do pixel" % raca)


func test_slug_da_raca_cobre_espaco_e_emenda_minuscula_maiuscula() -> void:
	assert_eq(RecorteFolha.slug_raca("HellGalo"), "hell_galo", "HellGalo vira hell_galo")
	assert_eq(RecorteFolha.slug_raca("Rhode Island Red"), "rhode_island_red", "espaco vira _")
	assert_eq(RecorteFolha.slug_raca("Galo 3D"), "galo_3d", "3D nao quebra")
	assert_eq(RecorteFolha.slug_raca(""), "", "raca vazia")
	assert_not_null(RecorteFolha.retrato_composicao("HellGalo"), "HellGalo acha o retrato da composicao")
	assert_null(RecorteFolha.retrato_composicao(RACA_SEM_ARTE), "raca sem retrato da composicao devolve null")


# 2. Icone do GaloPanel = quadro 48x48 (composicao) ou 32x32 coerente (fallback), inclusive com no reusado


func _item(galo: Galo) -> Panel:
	var item: Panel = (load(CENA_ITEM) as PackedScene).instantiate() as Panel
	item.set_dados(galo)
	add_child_autofree(item)
	await wait_process_frames(1)
	return item


func _quadro_do_sprite(item: Panel) -> Vector2:
	var sprite: Sprite2D = item.get_node("Sprite2D") as Sprite2D
	return sprite.texture.get_size() / Vector2(sprite.hframes, sprite.vframes)


func _confere_sprite_dentro_do_cartao(item: Panel, onde: String) -> void:
	var sprite: Sprite2D = item.get_node("Sprite2D") as Sprite2D
	var lado: Vector2 = _quadro_do_sprite(item) * sprite.scale
	var desenhado: Rect2 = Rect2(sprite.position - lado / 2.0, lado)
	assert_true(Rect2(Vector2.ZERO, item.size).encloses(desenhado), "%s: o icone %s cabe no cartao %s" % [onde, desenhado, item.size])
	assert_eq(sprite.scale, Vector2(floorf(sprite.scale.x), floorf(sprite.scale.y)), "%s: escala inteira" % onde)


func test_icone_com_composicao_e_quadro_48_por_48() -> void:
	for raca: String in ["Brahma", "Rhode Island Red", "Shamo"]:
		var item: Panel = await _item(_galo(raca))
		var sprite: Sprite2D = item.get_node("Sprite2D") as Sprite2D
		assert_eq(_quadro_do_sprite(item), QUADRO_ICONE, "%s: quadro 48x48, nao a folha 384x672" % raca)
		assert_true(sprite.texture is AtlasTexture, "%s: o icone e um recorte de quadro" % raca)
		assert_eq(sprite.frame, 0, "%s: quadro 0 do recorte" % raca)
		_confere_sprite_dentro_do_cartao(item, raca)


func test_icone_sem_composicao_cai_no_quadro_de_frente_32_por_32() -> void:
	var item: Panel = await _item(_galo_sem_arte())
	var sprite: Sprite2D = item.get_node("Sprite2D") as Sprite2D
	assert_eq(_quadro_do_sprite(item), QUADRO_SHEET, "Asil: quadro 32x32 da folha 3x3")
	assert_eq(sprite.hframes, RecorteFolha.FRAMES_SHEET, "Asil: hframes da folha 3x3")
	assert_eq(sprite.vframes, RecorteFolha.FRAMES_SHEET, "Asil: vframes da folha 3x3")
	assert_eq(sprite.frame, RecorteFolha.INDICE_FRENTE, "Asil: quadro de frente")
	_confere_sprite_dentro_do_cartao(item, "Asil")


func test_no_reusado_icone_para_fallback_e_de_volta_nao_herda_frames() -> void:
	var item: Panel = await _item(_galo("Brahma"))
	var sprite: Sprite2D = item.get_node("Sprite2D") as Sprite2D
	assert_eq(_quadro_do_sprite(item), QUADRO_ICONE, "comeca com o icone 48x48")
	item.set_dados(_galo_sem_arte())
	assert_eq(_quadro_do_sprite(item), QUADRO_SHEET, "icone -> raca sem icone: quadro 32x32")
	assert_eq([sprite.hframes, sprite.vframes, sprite.frame], [3, 3, 6], "icone -> fallback: hframes/vframes/frame explicitos")
	_confere_sprite_dentro_do_cartao(item, "reusado fallback")
	item.set_dados(_galo("Shamo"))
	assert_eq(_quadro_do_sprite(item), QUADRO_ICONE, "fallback -> icone: quadro 48x48")
	assert_eq([sprite.hframes, sprite.vframes, sprite.frame], [1, 1, 0], "fallback -> icone: 1x1 quadro 0")
	_confere_sprite_dentro_do_cartao(item, "reusado icone")


# 3. O galo desenhado no Retrato nao cobre os atributos (composicao e fallback), nas 3 cenas


func test_galo_desenhado_nao_cobre_atributos_na_selecao() -> void:
	var cena: Control = await _monta(CENA_SELECAO)
	for galo: Galo in _catalogo():
		_confere_nao_cobre_atributos(_painel(cena), galo, "selecao")


func test_galo_desenhado_nao_cobre_atributos_no_aviario() -> void:
	var cena: Control = await _monta(CENA_AVIARIO)
	for galo: Galo in _catalogo():
		_confere_nao_cobre_atributos(_painel(cena), galo, "aviario")


func test_galo_desenhado_nao_cobre_atributos_no_rei_nos_5_campeoes() -> void:
	var cena: Control = await _monta(CENA_REI, 0)
	for galo: Galo in _campeoes():
		_confere_nao_cobre_atributos(_painel(cena), galo, "rei")


# 4. O nome da raca (a mais longa inclusive) cabe sem corte


func _confere_nomes(cena: Control, onde: String) -> void:
	var painel: Panel = _painel(cena)
	var raca: Label = painel.get_node("Raca") as Label
	var galos: Array[Galo] = _catalogo()
	galos.append_array(_campeoes())
	for galo: Galo in galos:
		painel.preenche(galo)
		var fonte: int = raca.get_theme_font_size("font_size")
		var largura_texto: float = raca.get_theme_font("font").get_string_size(raca.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x
		var largura_no: float = raca.size.x - raca.get_theme_stylebox("normal").get_minimum_size().x
		assert_lte(
			largura_texto, largura_no, "%s / %s: nome com %s px (fonte %d) em %s px" % [onde, galo.get_raca(), largura_texto, fonte, largura_no]
		)
		assert_gte(fonte, FONTE_MINIMA_NOME, "%s / %s: a fonte nao encolhe alem do legivel" % [onde, galo.get_raca()])


func test_nome_da_raca_mais_longa_sem_corte_na_selecao() -> void:
	_confere_nomes(await _monta(CENA_SELECAO), "selecao")


func test_nome_da_raca_mais_longa_sem_corte_no_aviario() -> void:
	_confere_nomes(await _monta(CENA_AVIARIO), "aviario")


func test_nome_da_raca_mais_longa_sem_corte_no_rei() -> void:
	_confere_nomes(await _monta(CENA_REI, 0), "rei")


# 5. Janela da descricao e barra dentro da placa, nas 3 cenas (descricao > 300 caracteres)


func _confere_descricao_na_placa(cena: Control, onde: String) -> void:
	var painel: Panel = _painel(cena)
	var galo: Galo = _galo("Shamo")
	galo.descricao = "Galo de briga muito antigo, criado para o combate corpo a corpo. ".repeat(6)
	assert_gt(galo.descricao.length(), 300, "%s: a fixture passa de 300 caracteres" % onde)
	painel.preenche(galo)
	await wait_process_frames(3)
	var rolagem: ScrollContainer = painel.get_node("Rolagem") as ScrollContainer
	var texto: RichTextLabel = painel.get_node("Rolagem/Descricao") as RichTextLabel
	var miolo: Rect2 = painel.get_global_rect().grow(-MARGEM_PLACA)
	assert_true(miolo.encloses(rolagem.get_global_rect()), "%s: a janela da descricao %s fica dentro da placa %s" % [onde, rolagem.get_global_rect(), miolo])
	var barra: ScrollBar = rolagem.get_v_scroll_bar()
	assert_true(miolo.encloses(barra.get_global_rect()), "%s: a barra %s fica dentro da placa %s" % [onde, barra.get_global_rect(), miolo])
	assert_gt(barra.max_value, rolagem.size.y, "%s: o texto longo rola dentro da janela" % onde)
	assert_lte(texto.size.x, rolagem.size.x, "%s: a descricao nao vaza na horizontal" % onde)


# C2270 (f853 T3): no painel novo (placa 366x194, janela da descricao 336 de largura) a fixture de ~380 caracteres segue
# MAIOR que a janela (so assim a rolagem e provada); `Rolagem` e a barra ficam dentro da placa. Se a janela crescer a ponto
# de a fixture caber, a fixture deve crescer junto (o assert de altura abaixo reprova).
func test_c2270_fixture_longa_segue_maior_que_a_janela_com_rolagem_e_barra_na_placa() -> void:
	for caminho: String in [CENA_SELECAO, CENA_AVIARIO]:
		var cena: Control = await _monta(caminho)
		var painel: Panel = _painel(cena)
		var galo: Galo = _galo("Shamo")
		galo.descricao = "Galo de briga muito antigo, criado para o combate corpo a corpo. ".repeat(6)
		painel.preenche(galo)
		await wait_process_frames(3)
		var rolagem: ScrollContainer = painel.get_node("Rolagem") as ScrollContainer
		var texto: RichTextLabel = painel.get_node("Rolagem/Descricao") as RichTextLabel
		var onde: String = caminho.get_file()
		assert_gt(texto.size.y, rolagem.size.y, "C2270 %s: a fixture (%s) e mais alta que a janela (%s)" % [onde, texto.size.y, rolagem.size.y])
		var barra: ScrollBar = rolagem.get_v_scroll_bar()
		assert_gt(barra.max_value, rolagem.size.y, "C2270 %s: a barra tem o que rolar" % onde)
		var placa: Rect2 = painel.get_global_rect()
		assert_true(placa.encloses(rolagem.get_global_rect()), "C2270 %s: Rolagem %s dentro da placa %s" % [onde, rolagem.get_global_rect(), placa])
		assert_true(placa.encloses(barra.get_global_rect()), "C2270 %s: barra %s dentro da placa %s" % [onde, barra.get_global_rect(), placa])
		cena.queue_free()
		await get_tree().process_frame


func test_descricao_longa_dentro_da_placa_na_selecao() -> void:
	await _confere_descricao_na_placa(await _monta(CENA_SELECAO), "selecao")


func test_descricao_longa_dentro_da_placa_no_aviario() -> void:
	await _confere_descricao_na_placa(await _monta(CENA_AVIARIO), "aviario")


func test_descricao_longa_dentro_da_placa_no_rei() -> void:
	await _confere_descricao_na_placa(await _monta(CENA_REI, 0), "rei")


# 6. Tamanho exibido com virgula; o dado segue com ponto


func test_tamanho_exibido_com_virgula_so_na_exibicao() -> void:
	var cena: Control = await _monta(CENA_SELECAO)
	var painel: Panel = _painel(cena)
	var galo: Galo = _galo("Shamo")
	galo.tamanho = 0.8
	painel.preenche(galo)
	assert_eq((painel.get_node("Tamanho") as Label).text, "0,8", "tamanho 0.8 exibido como 0,8")
	assert_eq(galo.tamanho, 0.8, "o dado do galo segue 0.8")
	painel.preenche(_galo("HellGalo"))
	assert_eq((painel.get_node("Tamanho") as Label).text, "1,6", "tamanho 1.6 do HellGalo exibido como 1,6")


# 7. A constante do quadro e o `idle_e_0` do `.json` da folha


func _quadro_do_json(caminho: String) -> Rect2:
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho))
	assert_eq(typeof(dados), TYPE_DICTIONARY, "%s: e um JSON de objeto" % caminho)
	var frames: Dictionary = (dados as Dictionary)["frames"]
	assert_true(frames.has(RecorteFolha.NOME_QUADRO), "%s: tem o quadro %s" % [caminho, RecorteFolha.NOME_QUADRO])
	var quadro: Dictionary = (frames[RecorteFolha.NOME_QUADRO] as Dictionary)["frame"]
	return Rect2(float(quadro["x"]), float(quadro["y"]), float(quadro["w"]), float(quadro["h"]))


func test_constante_do_quadro_do_retrato_bate_com_o_json_das_folhas() -> void:
	for caminho: String in JSON_RETRATOS:
		assert_eq(_quadro_do_json(caminho), RecorteFolha.QUADRO_RETRATO, "%s: idle_e_0 = QUADRO_RETRATO" % caminho)


func test_constante_do_quadro_do_icone_bate_com_o_json_das_folhas() -> void:
	for caminho: String in JSON_ICONES:
		assert_eq(_quadro_do_json(caminho), RecorteFolha.QUADRO_ICONE, "%s: idle_e_0 = QUADRO_ICONE" % caminho)
