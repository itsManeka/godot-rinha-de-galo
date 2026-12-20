extends GutTest

# HUD da luta reproduz a proposta aprovada (f855 T7b correcao 2, item 14). Valores do kit da esteira:
# `esteira-sprites/jogos/rinha-de-galo/ui.yaml` (estilos `titulo`: escala 3, #fffdf5, contorno 2 #26100c;
# `sobre_jogo`: escala 1, #fffdf5, contorno 1 #26100c; `dinheiro`: escala 1, #77f339, contorno 1 #26100c) e
# `export/ui/ui.json` (peca `botao_hud`: PNG 46x50, arte 40x44 com folga 3; margens 17/17/17/19 = `texture_margin` do kit, expand 3 cobre a folga do PNG).
# Fonte ArkPixel10 nativa 10 px: escala 3 = font_size 30. `contorno N` = `outline_size` N.

const CENA_RINGUE := "res://Ringue.tscn"
const BRANCO := Color("#fffdf5")
const CONTORNO := Color("#26100c")
const DINHEIRO := Color("#77f339")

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


func _rotulo(ringue: Ringue, caminho: String) -> Label:
	return ringue.get_node("Apostas/Panel/" + caminho) as Label


## Cor da cena (float32 do .tscn) contra o hex do kit: igual a menos de 1/255.
func _cor_igual(lida: Color, esperada: Color, mensagem: String) -> void:
	var proxima: bool = absf(lida.r - esperada.r) < 0.004 and absf(lida.g - esperada.g) < 0.004 and absf(lida.b - esperada.b) < 0.004
	assert_true(proxima, "%s (lido %s)" % [mensagem, lida.to_html(false)])


func _margens(caixa: StyleBoxTexture) -> Array:
	return [caixa.texture_margin_left, caixa.texture_margin_top, caixa.texture_margin_right, caixa.texture_margin_bottom]


func _expand(caixa: StyleBoxTexture) -> Array:
	return [caixa.expand_margin_left, caixa.expand_margin_top, caixa.expand_margin_right, caixa.expand_margin_bottom]


func test_T7b_corr2_tempo_margens_do_botao_hud_na_arte() -> void:
	var caixa: StyleBoxTexture = _ringue().label_tempo.get_theme_stylebox("normal") as StyleBoxTexture
	assert_eq(_margens(caixa), [17.0, 17.0, 17.0, 19.0], "Tempo: texture_margin = 17/17/17/19 (ui.json botao_hud) + expand 3 da folga do PNG")


func test_T7b_corr2_tempo_expand_cobre_a_folga_do_png() -> void:
	var caixa: StyleBoxTexture = _ringue().label_tempo.get_theme_stylebox("normal") as StyleBoxTexture
	assert_eq(_expand(caixa), [3.0, 3.0, 3.0, 3.0], "Tempo: expand_margin = folga 3 do PNG (arte cai no retangulo da proposta)")


func test_T7b_corr2_placa_de_apostas_margens_do_botao_hud_na_arte() -> void:
	var placa: Panel = _ringue().get_node("Apostas/Placa") as Panel
	var caixa: StyleBoxTexture = placa.get_theme_stylebox("panel") as StyleBoxTexture
	assert_eq(_margens(caixa), [17.0, 17.0, 17.0, 19.0], "Apostas: texture_margin = 17/17/17/19 (ui.json botao_hud)")


func test_T7b_corr2_placa_de_apostas_expand_cobre_a_folga_do_png() -> void:
	var placa: Panel = _ringue().get_node("Apostas/Placa") as Panel
	var caixa: StyleBoxTexture = placa.get_theme_stylebox("panel") as StyleBoxTexture
	assert_eq(_expand(caixa), [3.0, 3.0, 3.0, 3.0], "Apostas: expand_margin = folga 3 do PNG")


func test_T7b_corr2_tempo_continua_46x46_e_apostas_96x58() -> void:
	var ringue: Ringue = _ringue()
	assert_eq(Rect2(ringue.label_tempo.position, ringue.label_tempo.size), Rect2(380, 4, 46, 46), "Tempo segue 46x46 em (380, 4)")
	var apostas: Control = ringue.get_node("Apostas") as Control
	assert_eq(apostas.size, Vector2(96, 58), "Apostas segue 96x58")


func test_T7b_corr2_tempo_fonte_30_estilo_titulo() -> void:
	var tempo: Label = _ringue().label_tempo
	assert_eq(tempo.get_theme_font_size("font_size"), 20, "Tempo: escala 2 da ArkPixel10 = font_size 20 (cabe no interior da placa, f857 T1)")


func test_T7b_corr2_tempo_cor_e_contorno_do_titulo() -> void:
	var tempo: Label = _ringue().label_tempo
	_cor_igual(tempo.get_theme_color("font_color"), BRANCO, "Tempo: cor #fffdf5 (titulo)")
	_cor_igual(tempo.get_theme_color("font_outline_color"), CONTORNO, "Tempo: contorno #26100c (titulo)")
	assert_eq(tempo.get_theme_constant("outline_size"), 2, "Tempo: contorno 2 (titulo)")


func test_T7b_corr2_valores_das_apostas_cor_e_contorno_do_dinheiro() -> void:
	var ringue: Ringue = _ringue()
	for caminho: String in ["ApostaSeuGalo", "ApostaGaloAdv"]:
		var rotulo: Label = _rotulo(ringue, caminho)
		_cor_igual(rotulo.get_theme_color("font_color"), DINHEIRO, "%s: cor #77f339 (dinheiro)" % caminho)
		_cor_igual(rotulo.get_theme_color("font_outline_color"), CONTORNO, "%s: contorno #26100c" % caminho)
		assert_eq(rotulo.get_theme_constant("outline_size"), 1, "%s: contorno 1 (dinheiro)" % caminho)


func test_T7b_corr2_rotulos_das_apostas_cor_e_contorno_sobre_jogo() -> void:
	var ringue: Ringue = _ringue()
	for caminho: String in ["Apostas", "SeuGalo", "GaloAdv"]:
		var rotulo: Label = _rotulo(ringue, caminho)
		_cor_igual(rotulo.get_theme_color("font_color"), BRANCO, "%s: cor #fffdf5 (sobre_jogo)" % caminho)
		_cor_igual(rotulo.get_theme_color("font_outline_color"), CONTORNO, "%s: contorno #26100c" % caminho)
		assert_eq(rotulo.get_theme_constant("outline_size"), 1, "%s: contorno 1 (sobre_jogo)" % caminho)
