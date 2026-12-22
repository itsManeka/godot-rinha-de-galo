extends GutTest

# Guarda de geometria dos controles de toque (stick, ataque, slot E3) numa matriz de janelas, dpr, insets e lado.
# So funcoes puras (`ControlesToqueConfig.layout_dp`, `Ringue.layout_hud`) mais UMA instancia da cena fora da arvore para medir a
# plateia P5/P6. Mesma metrica e mesmos insets do runtime (`Ringue.aplicar_safe_area`: insets do HUD, medidos da borda da janela).
# Valores esperados escritos a mao pelo ADR 0011: px = ceil(dp * dpr / fator); margem lateral 48 dp, base 24 dp, separacao 8 dp.
# Os literais em dp ficam AQUI (nao leem a constante da producao): senao a mutacao da constante mutaria o esperado junto.
#
# Coordenadas: o layout e o HUD saem em coordenadas do RAIZ; o mundo (anel, plateia) tem a origem no retangulo seguro. Antes de
# comparar com o mundo, o rect do controle desconta `seguro.position`.
#
# Limite aceito, fora da matriz: janela com altura CSS < 340 (ex.: 568x320 css, 16:9, com insets esq 21, dir 59 e base 21: o slot
# toca o anel em 9 px, medido com o deslocamento do slot de 16 dp). Nao e incluido nem isentado em silencio: o teste C2349 trava o piso da matriz e o caso vai ao ADR e ao dono.

const CENA_RINGUE := "res://Ringue.tscn"
const MARGEM_LATERAL_DP: float = 48.0
const MARGEM_BASE_DP: float = 24.0
const SEPARACAO_DP: float = 8.0
const ALTURA_CSS_MINIMA: int = 340
# Tamanho da placa de lutador (mesmo literal de `test_ringue_safe_area.gd`)
const PLACA_TAMANHO := Vector2(150, 34)
const CHAVES: Array[String] = ["stick", "ataque", "slot"]

const DPRS_MOBILE: Array[float] = [1.5, 2.0, 2.625, 3.0, 3.75]
const DPRS_PC: Array[float] = [1.0, 1.25, 1.5]

# Paisagem: altura css 360/430 (16:9 e mais largas que 16:9) e janelas de PC (16:9, ultrawide e 4:3 com barras no eixo y)
const JANELAS_PAISAGEM: Array = [
	{"w": 640, "h": 360, "dprs": DPRS_MOBILE},
	{"w": 780, "h": 360, "dprs": DPRS_MOBILE},
	{"w": 800, "h": 360, "dprs": DPRS_MOBILE},
	{"w": 764, "h": 430, "dprs": DPRS_MOBILE},
	{"w": 932, "h": 430, "dprs": DPRS_MOBILE},
	{"w": 960, "h": 540, "dprs": DPRS_PC},
	{"w": 1280, "h": 720, "dprs": DPRS_PC},
	{"w": 1366, "h": 768, "dprs": DPRS_PC},
	{"w": 1920, "h": 1080, "dprs": DPRS_PC},
	{"w": 2560, "h": 1080, "dprs": DPRS_PC},
	{"w": 800, "h": 600, "dprs": DPRS_PC},
]
# Retrato (celular em pe): o encaixe nao se aplica, so rect valido
const JANELAS_RETRATO: Array = [
	{"w": 360, "h": 780, "dprs": DPRS_MOBILE},
	{"w": 430, "h": 932, "dprs": DPRS_MOBILE},
	{"w": 600, "h": 800, "dprs": DPRS_PC},
]
# Insets em px logicos medidos da borda da janela: zero, simetrico, assimetrico (notch), grande e com topo
const INSETS: Array = [
	{"nome": "zero", "insets": {"esq": 0, "topo": 0, "dir": 0, "base": 0}},
	{"nome": "simetrico", "insets": {"esq": 24, "topo": 0, "dir": 24, "base": 12}},
	{"nome": "assimetrico", "insets": {"esq": 44, "topo": 0, "dir": 20, "base": 0}},
	{"nome": "notch-base", "insets": {"esq": 44, "topo": 0, "dir": 44, "base": 21}},
	{"nome": "grande", "insets": {"esq": 21, "topo": 0, "dir": 59, "base": 21}},
	{"nome": "topo", "insets": {"esq": 0, "topo": 12, "dir": 0, "base": 0}},
]
const INSETS_RETRATO: Array = [
	{"nome": "zero", "insets": {"esq": 0, "topo": 0, "dir": 0, "base": 0}},
	{"nome": "retrato", "insets": {"esq": 0, "topo": 47, "dir": 0, "base": 34}},
	{"nome": "assimetrico", "insets": {"esq": 44, "topo": 0, "dir": 20, "base": 0}},
]

# Janela nomeada fora da matriz (abaixo do piso de 340 css): celular em paisagem com a barra de endereco do Chrome, sem insets
# laterais. Fica numa lista propria: o piso da matriz (C2349) vale para os casos com inset lateral.
const JANELAS_BARRA_CHROME: Array = [{"w": 696, "h": 278, "dprs": [3.0]}]
const INSETS_ZERO: Array = [{"nome": "zero", "insets": {"esq": 0, "topo": 0, "dir": 0, "base": 0}}]

var _casos: Array[Dictionary] = []
var _barra_chrome: Array[Dictionary] = []
var _retrato: Array[Dictionary] = []
var _plateia: Array[Dictionary] = []


# Contagem esperada de casos, das tabelas acima: sum(dprs por janela) x insets x 2 lados (um laco vazio nao passa)
func _contagem_esperada(janelas: Array, lista_insets: Array) -> int:
	var combinacoes: int = 0
	for janela: Dictionary in janelas:
		combinacoes += (janela["dprs"] as Array).size()
	return combinacoes * lista_insets.size() * 2


func before_all() -> void:
	_casos = _montar(JANELAS_PAISAGEM, INSETS)
	_retrato = _montar(JANELAS_RETRATO, INSETS_RETRATO)
	_barra_chrome = _montar(JANELAS_BARRA_CHROME, INSETS_ZERO)
	_plateia = _medir_plateia()


func _montar(janelas: Array, lista_insets: Array) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	var quadro: Vector2 = Quadro.logico()
	for janela: Dictionary in janelas:
		for dpr: float in janela["dprs"]:
			var janela_px: Vector2 = Vector2(float(janela["w"]) * dpr, float(janela["h"]) * dpr)
			var fator: float = minf(janela_px.x / quadro.x, janela_px.y / quadro.y)
			var visivel: Rect2 = Quadro.area_visivel_de(janela_px, quadro)
			var seguro: Rect2 = Quadro.seguro_em(visivel, quadro)
			var metrica: Dictionary = {"dpr": dpr, "fator": fator, "janela": janela_px}
			for item: Dictionary in lista_insets:
				var insets: Dictionary = item["insets"]
				for canhoto: bool in [false, true]:
					var rotulo: String = (
						"janela %dx%d css, dpr %s, fator %.3f, insets %s %s, %s"
						% [janela["w"], janela["h"], dpr, fator, item["nome"], str(insets), "canhoto" if canhoto else "destro"]
					)
					saida.append({
						"rotulo": rotulo,
						"altura_css": int(janela["h"]),
						"dpr": dpr,
						"fator": fator,
						"visivel": visivel,
						"seguro": seguro,
						"insets": insets,
						"layout": ControlesToqueConfig.layout_dp(insets, canhoto, metrica),
						"hud": Ringue.layout_hud(visivel, insets, metrica),
					})
	return saida


# Mede o conteudo visivel de P5/P6 na cena: instancia o Ringue fora da arvore (so propriedades de cena), le textura, regiao,
# posicao e offset do `Sprite2D`, e acha o retangulo de pixels nao transparentes da regiao (`Image.get_used_rect`). O pe e a
# posicao do no (y 300); o centro e o centro desse retangulo. Coordenadas do mundo (a cena vive na origem do retangulo seguro).
# Medido na cena (f857 T1: pes em y 264, atlas careca e bone; a tinta termina ~5 px abaixo do pe, dentro do quadro de 270): o
# teste le tudo em runtime (textura, regiao, posicao, offset); nao ha coordenada fixa aqui.
func _medir_plateia() -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	for nome: String in ["Torcedor5", "Torcedor6"]:
		var sprite: Sprite2D = ringue.get_node("Pessoas/" + nome) as Sprite2D
		var imagem: Image = sprite.texture.get_image()
		if imagem.is_compressed():
			imagem.decompress()
		var usado: Rect2i = imagem.get_region(Rect2i(sprite.region_rect)).get_used_rect()
		var origem: Vector2 = sprite.position + sprite.offset + Vector2(usado.position)
		var conteudo: Rect2 = Rect2(origem, Vector2(usado.size))
		saida.append({
			"nome": nome,
			"pe": sprite.position,
			"centro": conteudo.get_center(),
			"conteudo": conteudo,
			"espelhado": sprite.flip_h,
		})
	ringue.free()
	return saida


func _px(dp: float, caso: Dictionary) -> float:
	return float(ceili(dp * float(caso["dpr"]) / float(caso["fator"])))


func _mundo(rect: Rect2, caso: Dictionary) -> Rect2:
	return Rect2(rect.position - (caso["seguro"] as Rect2).position, rect.size)


func _folga_anel(rect: Rect2) -> float:
	var centro: Vector2 = GeometriaRingue.anel_centro()
	var perto: Vector2 = Vector2(clampf(centro.x, rect.position.x, rect.end.x), clampf(centro.y, rect.position.y, rect.end.y))
	return perto.distance_to(centro) - GeometriaRingue.anel_raio()


func _distancia(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dy).length()


# Area segura menos insets, escrita a mao (folga entre area visivel e retangulo seguro absorve o inset; so o excesso desloca)
func _area_esperada(caso: Dictionary) -> Rect2:
	var insets: Dictionary = caso["insets"]
	var visivel: Rect2 = caso["visivel"]
	var seguro: Rect2 = caso["seguro"]
	var esq: float = maxf(0.0, float(insets["esq"]) - (seguro.position.x - visivel.position.x))
	var topo: float = maxf(0.0, float(insets["topo"]) - (seguro.position.y - visivel.position.y))
	var dir: float = maxf(0.0, float(insets["dir"]) - (visivel.end.x - seguro.end.x))
	var base: float = maxf(0.0, float(insets["base"]) - (visivel.end.y - seguro.end.y))
	return Rect2(seguro.position + Vector2(esq, topo), seguro.size - Vector2(esq + dir, topo + base))


func test_C2344_stick_ataque_e_slot_nao_tocam_o_anel_em_toda_a_matriz() -> void:
	assert_eq(GeometriaRingue.anel_centro(), Vector2(240, 133), "C2344 fixture: centro do anel")
	assert_eq(GeometriaRingue.anel_raio(), 80.0, "C2344 fixture: raio do anel")
	assert_eq(_casos.size(), _contagem_esperada(JANELAS_PAISAGEM, INSETS), "C2344 a matriz gerou os casos esperados (janelas x dpr x insets x lado)")
	# O slot fica `DESLOCAMENTO_SLOT_DP` (16 dp) para dentro do ataque; deslocamento maior o leva ao anel nas janelas estreitas.
	_confere_anel(CHAVES)


func _confere_anel(chaves: Array[String]) -> void:
	var contados: int = 0
	for caso: Dictionary in _casos:
		var layout: Dictionary = caso["layout"]
		for chave: String in chaves:
			var rect: Rect2 = _mundo(layout[chave] as Rect2, caso)
			var folga: float = _folga_anel(rect)
			assert_gte(folga, 0.0, "C2344 %s toca o anel (folga %.1f px): %s" % [chave, folga, caso["rotulo"]])
		contados += 1
	assert_eq(contados, _casos.size(), "C2344 todos os casos foram percorridos")


func test_C2345_controles_nao_cobrem_o_pe_nem_o_centro_dos_torcedores_p5_e_p6() -> void:
	assert_eq(_plateia.size(), 2, "C2345 fixture: P5 e P6 medidos na cena")
	for torcedor: Dictionary in _plateia:
		var conteudo: Rect2 = torcedor["conteudo"]
		assert_gt(conteudo.size.x, 0.0, "C2345 %s: conteudo medido nao e vazio" % torcedor["nome"])
		assert_false(torcedor["espelhado"], "C2345 %s: a medida supoe sprite sem flip" % torcedor["nome"])
		assert_true(
			conteudo.position.x <= (torcedor["pe"] as Vector2).x and (torcedor["pe"] as Vector2).x <= conteudo.end.x,
			"C2345 %s: o pe fica dentro da largura medida %s" % [torcedor["nome"], conteudo]
		)
	assert_eq(_casos.size(), _contagem_esperada(JANELAS_PAISAGEM, INSETS), "C2345 a matriz gerou os casos esperados")
	var contados: int = 0
	for caso: Dictionary in _casos:
		var layout: Dictionary = caso["layout"]
		for chave: String in CHAVES:
			var rect: Rect2 = _mundo(layout[chave] as Rect2, caso)
			for torcedor: Dictionary in _plateia:
				assert_false(
					rect.has_point(torcedor["pe"] as Vector2),
					"C2345 %s cobre o pe de %s %s (rect %s): %s" % [chave, torcedor["nome"], torcedor["pe"], rect, caso["rotulo"]]
				)
				assert_false(
					rect.has_point(torcedor["centro"] as Vector2),
					"C2345 %s cobre o centro de %s %s (rect %s): %s" % [chave, torcedor["nome"], torcedor["centro"], rect, caso["rotulo"]]
				)
		contados += 1
	assert_eq(contados, _casos.size(), "C2345 todos os casos foram percorridos")


func test_C2346_controles_nao_se_sobrepoem_entre_si_nem_ao_hud_e_ficam_a_8_dp() -> void:
	assert_eq(_casos.size(), _contagem_esperada(JANELAS_PAISAGEM, INSETS), "C2346 a matriz gerou os casos esperados")
	var pares: Array = [["stick", "ataque"], ["stick", "slot"], ["ataque", "slot"]]
	var contados: int = 0
	for caso: Dictionary in _casos:
		var layout: Dictionary = caso["layout"]
		var minimo: float = _px(SEPARACAO_DP, caso)
		for par: Array in pares:
			var a: Rect2 = layout[par[0]]
			var b: Rect2 = layout[par[1]]
			var distancia: float = _distancia(a, b)
			assert_gte(
				distancia,
				minimo,
				"C2346 %s x %s a %.1f px, minimo %.0f px (8 dp), folga %.1f px: %s" % [par[0], par[1], distancia, minimo, distancia - minimo, caso["rotulo"]]
			)
		var hud: Dictionary = caso["hud"]
		var caixas: Dictionary = {
			"pausa": hud["pausa"] as Rect2,
			"tempo": hud["tempo"] as Rect2,
			"placa_jogador": Rect2(hud["placa_jogador"] as Vector2, PLACA_TAMANHO),
		"placa_rival": Rect2(hud["placa_rival"] as Vector2, PLACA_TAMANHO),
		}
		for chave: String in CHAVES:
			var rect: Rect2 = layout[chave]
			for nome: String in caixas:
				var caixa: Rect2 = caixas[nome]
				assert_false(
					rect.intersects(caixa),
					"C2346 %s invade o HUD %s %s em %s px (rect %s): %s" % [chave, nome, caixa, rect.intersection(caixa).size, rect, caso["rotulo"]]
				)
		contados += 1
	assert_eq(contados, _casos.size(), "C2346 todos os casos foram percorridos")


func test_C2347_controles_dentro_do_retangulo_seguro_menos_insets_com_a_margem_lateral() -> void:
	assert_eq(_casos.size(), _contagem_esperada(JANELAS_PAISAGEM, INSETS), "C2347 a matriz gerou os casos esperados")
	var contados: int = 0
	for caso: Dictionary in _casos:
		var layout: Dictionary = caso["layout"]
		var area: Rect2 = _area_esperada(caso)
		var margem: float = _px(MARGEM_LATERAL_DP, caso)
		var margem_base: float = _px(MARGEM_BASE_DP, caso)
		var limite_inferior: float = minf(area.end.y, (caso["seguro"] as Rect2).end.y - ControlesToqueConfig.MARGEM_HOME_Y)
		for chave: String in CHAVES:
			var rect: Rect2 = layout[chave]
			assert_true(area.encloses(rect), "C2347 %s %s fora da area segura %s: %s" % [chave, rect, area, caso["rotulo"]])
		for chave: String in ["stick", "ataque"]:
			var rect: Rect2 = layout[chave]
			var lateral: float = minf(rect.position.x - area.position.x, area.end.x - rect.end.x)
			assert_gte(
				lateral,
				margem,
				"C2347 %s a %.1f px da borda lateral, minimo %.0f px (48 dp), folga %.1f px: %s" % [chave, lateral, margem, lateral - margem, caso["rotulo"]]
			)
			var base: float = limite_inferior - rect.end.y
			assert_gte(
				base,
				margem_base,
				"C2347 %s a %.1f px da linha inferior, minimo %.0f px (24 dp), folga %.1f px: %s" % [chave, base, margem_base, base - margem_base, caso["rotulo"]]
			)
		contados += 1
	assert_eq(contados, _casos.size(), "C2347 todos os casos foram percorridos")


func test_C2348_retrato_sem_rect_de_tamanho_zero_ou_negativo() -> void:
	assert_eq(_retrato.size(), _contagem_esperada(JANELAS_RETRATO, INSETS_RETRATO), "C2348 a matriz de retrato gerou os casos esperados")
	var contados: int = 0
	for caso: Dictionary in _retrato:
		var layout: Dictionary = caso["layout"]
		for chave: String in CHAVES:
			var rect: Rect2 = layout[chave]
			assert_true(rect.size.x > 0.0 and rect.size.y > 0.0, "C2348 %s com tamanho %s: %s" % [chave, rect.size, caso["rotulo"]])
		contados += 1
	assert_eq(contados, _retrato.size(), "C2348 todos os casos de retrato foram percorridos")


# C2349: o piso da matriz e explicito. Altura CSS < 340 (ex.: 568x320 css, insets esq 21, dir 59, base 21: slot toca o anel em 9 px) e inviavel
# e fica registrado como limite aceito no ADR; nao entra na matriz nem e isentado em silencio.
func test_C2349_a_matriz_nao_inclui_altura_css_abaixo_de_340_limite_aceito_no_adr() -> void:
	assert_eq(_casos.size(), _contagem_esperada(JANELAS_PAISAGEM, INSETS), "C2349 a matriz gerou os casos esperados")
	var menor: int = 100000
	for caso: Dictionary in _casos:
		menor = mini(menor, int(caso["altura_css"]))
	assert_gte(menor, ALTURA_CSS_MINIMA, "C2349 menor altura css da matriz %d: abaixo de %d e limite aceito fora dela" % [menor, ALTURA_CSS_MINIMA])
	var alturas: Dictionary = {}
	for janela: Dictionary in JANELAS_PAISAGEM:
		alturas[int(janela["h"])] = true
	assert_true(alturas.has(360) and alturas.has(430), "C2349 a matriz cobre as alturas css 360 e 430")


# C2365: janela 696x278 css (dpr 3, sem inset, destro e canhoto), abaixo do piso de 340 css, entra como caso nomeado fora da
# matriz (o piso C2349 dos insets laterais nao muda): anel, plateia, separacao, HUD e retangulo seguro valem.
func test_C2365_janela_696x278_css_dpr3_sem_inset_encaixa_destro_e_canhoto() -> void:
	assert_eq(_barra_chrome.size(), 2, "C2365 o caso nomeado gerou destro e canhoto")
	var pares: Array = [["stick", "ataque"], ["stick", "slot"], ["ataque", "slot"]]
	for caso: Dictionary in _barra_chrome:
		assert_eq(int(caso["altura_css"]), 278, "C2365 fixture: janela de 278 css de altura: %s" % caso["rotulo"])
		var layout: Dictionary = caso["layout"]
		var area: Rect2 = _area_esperada(caso)
		var margem: float = _px(MARGEM_LATERAL_DP, caso)
		var margem_base: float = _px(MARGEM_BASE_DP, caso)
		var limite_inferior: float = minf(area.end.y, (caso["seguro"] as Rect2).end.y - ControlesToqueConfig.MARGEM_HOME_Y)
		for chave: String in CHAVES:
			var rect: Rect2 = layout[chave]
			var mundo: Rect2 = _mundo(rect, caso)
			var folga: float = _folga_anel(mundo)
			assert_gte(folga, 0.0, "C2365 %s invade o anel em %.1f px: %s" % [chave, -folga, caso["rotulo"]])
			assert_true(area.encloses(rect), "C2365 %s %s fora do retangulo seguro %s: %s" % [chave, rect, area, caso["rotulo"]])
			for torcedor: Dictionary in _plateia:
				assert_false(mundo.has_point(torcedor["pe"] as Vector2), "C2365 %s cobre o pe de %s: %s" % [chave, torcedor["nome"], caso["rotulo"]])
				assert_false(mundo.has_point(torcedor["centro"] as Vector2), "C2365 %s cobre o centro de %s: %s" % [chave, torcedor["nome"], caso["rotulo"]])
		for chave: String in ["stick", "ataque"]:
			var rect: Rect2 = layout[chave]
			var lateral: float = minf(rect.position.x - area.position.x, area.end.x - rect.end.x)
			assert_gte(lateral, margem, "C2365 %s a %.1f px da lateral, minimo %.0f px: %s" % [chave, lateral, margem, caso["rotulo"]])
			var base: float = limite_inferior - rect.end.y
			assert_gte(base, margem_base, "C2365 %s a %.1f px da base, minimo %.0f px: %s" % [chave, base, margem_base, caso["rotulo"]])
		var minimo: float = _px(SEPARACAO_DP, caso)
		for par: Array in pares:
			var distancia: float = _distancia(layout[par[0]] as Rect2, layout[par[1]] as Rect2)
			assert_gte(distancia, minimo, "C2365 %s x %s a %.1f px, minimo %.0f px: %s" % [par[0], par[1], distancia, minimo, caso["rotulo"]])
		var hud: Dictionary = caso["hud"]
		var caixas: Dictionary = {
			"pausa": hud["pausa"] as Rect2,
			"tempo": hud["tempo"] as Rect2,
			"placa_jogador": Rect2(hud["placa_jogador"] as Vector2, PLACA_TAMANHO),
		"placa_rival": Rect2(hud["placa_rival"] as Vector2, PLACA_TAMANHO),
		}
		for chave: String in CHAVES:
			for nome: String in caixas:
				var invasao: Vector2 = (layout[chave] as Rect2).intersection(caixas[nome] as Rect2).size
				assert_false((layout[chave] as Rect2).intersects(caixas[nome] as Rect2), "C2365 %s invade o HUD %s em %s px: %s" % [chave, nome, invasao, caso["rotulo"]])
