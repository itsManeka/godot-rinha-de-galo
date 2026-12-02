extends GutTest

## Funcao pura `SafeArea` (ADR 0006): insets logicos descontando as barras do letterbox.

const LOGICO: Vector2 = Vector2(320, 180)
## Paisagem 844x390 com fator 2: quadro 640x360 centrado (barra lateral 102 px, vertical 15 px).
const JANELA_PAISAGEM: Vector2 = Vector2(844, 390)


func _zeros() -> Dictionary:
	return {"esq": 0, "topo": 0, "dir": 0, "base": 0}


func test_c176_janela_igual_ao_quadro_e_seguro_igual_a_janela_da_insets_zero() -> void:
	var janela: Vector2 = Vector2(640, 360)
	var r: Dictionary = SafeArea.insets_logicos(janela, Rect2(Vector2.ZERO, janela), LOGICO, 2.0)
	assert_eq(r, _zeros(), "C176 insets devem ser todos 0")


func test_c177_notch_menor_que_a_barra_lateral_da_inset_zero() -> void:
	var seguro: Rect2 = Rect2(47, 0, 844 - 94, 390)
	var r: Dictionary = SafeArea.insets_logicos(JANELA_PAISAGEM, seguro, LOGICO, 2.0)
	assert_eq(r["esq"], 0, "C177 esq: a barra de 102 px cobre o notch de 47 px")
	assert_eq(r["dir"], 0, "C177 dir: a barra de 102 px cobre o notch de 47 px")


func test_c178_notch_maior_que_a_barra_lateral_da_24_logicos_em_esq_e_dir() -> void:
	var seguro: Rect2 = Rect2(150, 0, 844 - 300, 390)
	var r: Dictionary = SafeArea.insets_logicos(JANELA_PAISAGEM, seguro, LOGICO, 2.0)
	assert_eq(r["esq"], 24, "C178 esq: (150-102)/2 = 24 logicos")
	assert_eq(r["dir"], 24, "C178 dir: (150-102)/2 = 24 logicos")
	assert_eq(r["topo"], 0, "C178 topo 0")
	assert_eq(r["base"], 0, "C178 base 0")


func test_c179_inset_so_embaixo_so_base_positiva() -> void:
	var seguro: Rect2 = Rect2(0, 0, 844, 335)
	var r: Dictionary = SafeArea.insets_logicos(JANELA_PAISAGEM, seguro, LOGICO, 2.0)
	assert_eq(r, {"esq": 0, "topo": 0, "dir": 0, "base": 20}, "C179 so base = (375-335)/2 = 20")


func test_c180_inset_so_no_topo_so_topo_positivo() -> void:
	var seguro: Rect2 = Rect2(0, 55, 844, 335)
	var r: Dictionary = SafeArea.insets_logicos(JANELA_PAISAGEM, seguro, LOGICO, 2.0)
	assert_eq(r, {"esq": 0, "topo": 20, "dir": 0, "base": 0}, "C180 so topo = (55-15)/2 = 20")


func test_c181_retrato_360x640_fator_1_da_insets_zero() -> void:
	var janela: Vector2 = Vector2(360, 640)
	var r: Dictionary = SafeArea.insets_logicos(janela, Rect2(Vector2.ZERO, janela), LOGICO, 1.0)
	assert_eq(r, _zeros(), "C181 barras verticais enormes cobrem tudo")


func test_c182_fator_menor_ou_igual_a_zero_da_insets_zero() -> void:
	var seguro: Rect2 = Rect2(0, 0, 100, 100)
	assert_eq(SafeArea.insets_logicos(JANELA_PAISAGEM, seguro, LOGICO, 0.0), _zeros(), "C182 fator 0")
	assert_eq(SafeArea.insets_logicos(JANELA_PAISAGEM, seguro, LOGICO, -2.0), _zeros(), "C182 fator negativo")


func test_c183_janela_vazia_da_insets_zero() -> void:
	var seguro: Rect2 = Rect2(10, 10, 100, 100)
	assert_eq(SafeArea.insets_logicos(Vector2.ZERO, seguro, LOGICO, 2.0), _zeros(), "C183 janela 0x0")
	assert_eq(SafeArea.insets_logicos(Vector2(0, 390), seguro, LOGICO, 2.0), _zeros(), "C183 largura 0")
	assert_eq(SafeArea.insets_logicos(Vector2(844, 0), seguro, LOGICO, 2.0), _zeros(), "C183 altura 0")


func test_c184_retangulo_seguro_vazio_da_insets_zero() -> void:
	assert_eq(SafeArea.insets_logicos(JANELA_PAISAGEM, Rect2(), LOGICO, 2.0), _zeros(), "C184 seguro 0x0")
	assert_eq(
		SafeArea.insets_logicos(JANELA_PAISAGEM, Rect2(150, 0, 0, 390), LOGICO, 2.0), _zeros(), "C184 largura 0"
	)
	assert_eq(
		SafeArea.insets_logicos(JANELA_PAISAGEM, Rect2(150, 0, 544, 0), LOGICO, 2.0), _zeros(), "C184 altura 0"
	)


func test_c185_retangulo_seguro_maior_que_a_janela_da_insets_zero() -> void:
	assert_eq(
		SafeArea.insets_logicos(JANELA_PAISAGEM, Rect2(200, 0, 900, 390), LOGICO, 2.0), _zeros(), "C185 mais largo"
	)
	assert_eq(
		SafeArea.insets_logicos(JANELA_PAISAGEM, Rect2(0, 60, 844, 400), LOGICO, 2.0), _zeros(), "C185 mais alto"
	)


func test_c186_arredondamento_ceil_borda_a_0_4_logico_da_inset_1() -> void:
	# Fator 5: quadro 1600x900 igual a janela; borda a 2 px = 0,4 logico (ceil -> 1; floor/round -> 0).
	var janela: Vector2 = Vector2(1600, 900)
	var seguro: Rect2 = Rect2(2, 0, 1598, 900)
	var r: Dictionary = SafeArea.insets_logicos(janela, seguro, LOGICO, 5.0)
	assert_eq(r["esq"], 1, "C186 0,4 logico vira 1 (ceil)")
	assert_eq(r["dir"], 0, "C186 dir 0")


func test_c187_simetria_espelhar_o_seguro_troca_esq_por_dir() -> void:
	var esquerda: Rect2 = Rect2(150, 0, 694, 390)
	var espelhado: Rect2 = Rect2(0, 0, 694, 390)
	var a: Dictionary = SafeArea.insets_logicos(JANELA_PAISAGEM, esquerda, LOGICO, 2.0)
	var b: Dictionary = SafeArea.insets_logicos(JANELA_PAISAGEM, espelhado, LOGICO, 2.0)
	assert_eq(a["esq"], 24, "C187 inset so na esquerda")
	assert_eq(a["dir"], 0, "C187 dir 0 no caso original")
	assert_eq(b["dir"], a["esq"], "C187 espelho: dir igual ao esq anterior")
	assert_eq(b["esq"], a["dir"], "C187 espelho: esq igual ao dir anterior")


func test_c188_css_para_px_multiplica_por_device_pixel_ratio() -> void:
	var css: Dictionary = {"esq": 47.0, "topo": 0.0, "dir": 47.0, "base": 10.0}
	var x3: Dictionary = SafeArea.css_para_px(css, 3.0)
	assert_eq(x3["esq"], 141.0, "C188 47 CSS x dpr 3 = 141 px")
	assert_eq(x3["base"], 30.0, "C188 10 CSS x dpr 3 = 30 px")
	var x1: Dictionary = SafeArea.css_para_px(css, 1.0)
	assert_eq(x1["esq"], 47.0, "C188 dpr 1 deixa igual")


func test_seguro_de_insets_px_monta_o_retangulo_da_janela() -> void:
	var r: Rect2 = SafeArea.seguro_de_insets_px(JANELA_PAISAGEM, {"esq": 150, "topo": 55, "dir": 150, "base": 0})
	assert_eq(r, Rect2(150, 55, 544, 335), "seguro = janela menos os insets")
	assert_eq(SafeArea.seguro_de_insets_px(JANELA_PAISAGEM, {}), Rect2(Vector2.ZERO, JANELA_PAISAGEM), "sem insets = janela")
