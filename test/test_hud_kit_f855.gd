extends GutTest

# Aparencia da HUD da luta: as placas dos lutadores vem da esteira (`assets/hud_luta/manifesto.json`) e o relogio e uma
# pastilha pequena sem cara de botao. Texto sobre o jogo: #fffdf5 com contorno #26100c. Fonte ArkPixel10 nativa 10 px.

const CENA_RINGUE := "res://Ringue.tscn"
const BRANCO := Color("#fffdf5")
const CONTORNO := Color("#26100c")

var _galo_anterior: Galo = null
var _inimigo_anterior: Galo = null
var _tipo_anterior: Variant = null
var _insets_anteriores: Dictionary = {}


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_inimigo_anterior = Global.galo_inimigo
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_insets_anteriores = GameState.safe_insets
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[1])
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	GameState.safe_insets = SafeArea.zerados()
	ControlesToque.esquecer_toque_real()


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_galo_inimigo(_inimigo_anterior)
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	GameState.safe_insets = _insets_anteriores
	ControlesToque.esquecer_toque_real()
	randomize()


func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func _placas(ringue: Ringue) -> Array[PlacaLutador]:
	return [ringue.hud_luta.placa_jogador, ringue.hud_luta.placa_rival]


## Cor da cena (float32 do .tscn) contra o hex do kit: igual a menos de 1/255.
func _cor_igual(lida: Color, esperada: Color, mensagem: String) -> void:
	var proxima: bool = absf(lida.r - esperada.r) < 0.004 and absf(lida.g - esperada.g) < 0.004 and absf(lida.b - esperada.b) < 0.004
	assert_true(proxima, "%s (lido %s)" % [mensagem, lida.to_html(false)])


func test_tempo_e_uma_pastilha_chata_sem_textura_de_botao() -> void:
	var caixa: StyleBoxFlat = _ringue().label_tempo.get_theme_stylebox("normal") as StyleBoxFlat
	assert_not_null(caixa, "Tempo: StyleBoxFlat (nao usa a pastilha de botao)")
	assert_eq(
		[caixa.border_width_left, caixa.border_width_top, caixa.border_width_right, caixa.border_width_bottom],
		[1, 1, 1, 3],
		"Tempo: borda 1 px, base 3 px"
	)
	assert_eq(caixa.expand_margin_left, 0.0, "Tempo: a pastilha nao passa da caixa")


func test_barras_das_placas_usam_as_margens_9slice_do_manifesto() -> void:
	for placa: PlacaLutador in _placas(_ringue()):
		var barras: Dictionary = {"tontura_cheio.png": placa.barra_tontura, "folego_cheio.png": placa.barra_folego}
		for arquivo: String in barras:
			var margens: Dictionary = ManifestoArte.peca(ManifestoArte.HUD, arquivo)["margens_9slice"]
			var barra: NinePatchRect = barras[arquivo]
			assert_eq(
				[barra.patch_margin_left, barra.patch_margin_top, barra.patch_margin_right, barra.patch_margin_bottom],
				[int(margens["esq"]), int(margens["cima"]), int(margens["dir"]), int(margens["baixo"])],
				"%s: margens do manifesto" % arquivo
			)
			assert_eq(barra.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "%s: nearest" % arquivo)


func test_tempo_28x20_no_centro_e_placas_150x34() -> void:
	var ringue: Ringue = _ringue()
	assert_eq(Rect2(ringue.label_tempo.position, ringue.label_tempo.size), Rect2(226, 6, 28, 20), "Tempo 28x20 em (226, 6)")
	for placa: PlacaLutador in _placas(ringue):
		assert_eq(placa.size, Vector2(150, 34), "placa 150x34")


func test_tempo_fonte_10_cor_e_contorno() -> void:
	var tempo: Label = _ringue().label_tempo
	assert_eq(tempo.get_theme_font_size("font_size"), 10, "Tempo: ArkPixel10 nativa")
	_cor_igual(tempo.get_theme_color("font_color"), BRANCO, "Tempo: cor #fffdf5")
	_cor_igual(tempo.get_theme_color("font_outline_color"), CONTORNO, "Tempo: contorno #26100c")
	assert_eq(tempo.get_theme_constant("outline_size"), 1, "Tempo: contorno 1")


func test_textos_das_placas_cor_e_contorno_sobre_o_jogo() -> void:
	for placa: PlacaLutador in _placas(_ringue()):
		_cor_igual(placa.nome.get_theme_color("font_color"), BRANCO, "nome: cor #fffdf5")
		for rotulo: Label in [placa.nome, placa.numero]:
			_cor_igual(rotulo.get_theme_color("font_outline_color"), CONTORNO, "contorno #26100c")
			assert_eq(rotulo.get_theme_constant("outline_size"), 2, "contorno 2 sobre a arte da placa")
		assert_eq(placa.numero.get_theme_color("font_color"), HudLuta.COR_CALMA, "numero na cor do degrau")


func test_texto_das_placas_no_piso_de_glifo_de_10_px_e_cabe() -> void:
	const PISO_GLIFO_PX: int = 10  # ADR 0011: texto de HUD nunca abaixo de 10 px logicos
	var nomes: Array[String] = [HudLuta.ROTULO_JOGADOR, HudLuta.ROTULO_ADVERSARIO]
	for galo: Galo in GaloManager.catalogo:
		nomes.append(HudLuta.nome_do_adversario(null, null, null, galo))
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		for luta: LutaDef in bairro.lutas:
			nomes.append(HudLuta.nome_do_adversario(Global.tipo_luta.CAMPANHA, luta, null, null))
	var placa: PlacaLutador = _placas(_ringue())[0]
	var tamanho: int = placa.nome.get_theme_font_size("font_size")
	assert_gte(tamanho, PISO_GLIFO_PX, "font_size %s" % tamanho)
	var fonte: Font = placa.nome.get_theme_font("font")
	for nome: String in nomes:
		var texto: Vector2 = fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho)
		assert_lte(texto.x, placa.nome.size.x, "'%s' (%s px) cabe no nome da placa (%s px)" % [nome, texto.x, placa.nome.size.x])
	var maior: float = fonte.get_string_size("999%", HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	assert_lte(maior, placa.numero.size.x, "999% cabe no numero da tontura")
	for rotulo: Label in [placa.nome, placa.numero]:
		assert_true(Rect2(Vector2.ZERO, placa.size).encloses(rotulo.get_rect()), "rotulo dentro da placa 150x34")
