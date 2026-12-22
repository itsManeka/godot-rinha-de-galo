extends GutTest

# Layout dos controles de toque em dp (f856 T3): metrica `{dpr, fator[, janela]}`, regra margem x inset (c) e tabelas.
# Valores esperados escritos a mao pela regra do ADR 0011: px = ceil(dp * dpr / fator), fator = h_px / 270 (o dpr se cancela:
# px = ceil(dp * 270 / altura_css)). Nenhum esperado sai da funcao sob teste.

const ZERO: Dictionary = {"esq": 0, "topo": 0, "dir": 0, "base": 0}

# altura css 360: alvo 36, stick 60, ataque 48, slot 36, separacao 6, margem lateral 36, base 18, deslocamento do slot 12 (16 dp).
# altura css 430: alvo 31, stick 51, ataque 41, slot 31, separacao 6, margem lateral 31, base 16, deslocamento do slot 11 (16 dp = 10,05).
# Janela 16:9 = area visivel 480x270 (retangulo seguro 0..480); janela mais larga = 585x270 (retangulo seguro 52..532: folga
# de 52 a esquerda e 53 a direita, a origem do seguro arredonda para baixo).
const TABELA: Array = [
	{
		"h": 360, "w": 640, "alvo": 36.0, "sep": 6.0,
		"stick": Rect2(36, 180, 60, 60), "ataque": Rect2(396, 192, 48, 48), "slot": Rect2(384, 150, 36, 36),
	},
	{
		"h": 360, "w": 780, "alvo": 36.0, "sep": 6.0,
		"stick": Rect2(88, 180, 60, 60), "ataque": Rect2(448, 192, 48, 48), "slot": Rect2(436, 150, 36, 36),
	},
	{
		"h": 430, "w": 764, "alvo": 31.0, "sep": 6.0,
		"stick": Rect2(31, 191, 51, 51), "ataque": Rect2(408, 201, 41, 41), "slot": Rect2(397, 164, 31, 31),
	},
	{
		"h": 430, "w": 932, "alvo": 31.0, "sep": 6.0,
		"stick": Rect2(83, 191, 51, 51), "ataque": Rect2(460, 201, 41, 41), "slot": Rect2(449, 164, 31, 31),
	},
]
const DPRS: Array[float] = [2.0, 2.625, 3.0, 3.75]


func _metrica(altura_css: float, largura_css: float, dpr: float) -> Dictionary:
	return {
		"dpr": dpr,
		"fator": altura_css * dpr / 270.0,
		"janela": Vector2(largura_css * dpr, altura_css * dpr),
	}


func test_C2313_metrica_de_referencia_reproduz_24_px_de_hoje() -> void:
	assert_eq(ControlesToqueConfig.alvo_px(), 24.0, "C2313: alvo padrao = 24 px (48 dp, dpr 1, fator 2)")
	assert_eq(ControlesToqueConfig.alvo_px({"dpr": 1.0, "fator": 2.0}), 24.0, "C2313: metrica explicita igual = 24")
	assert_eq(ControlesToqueConfig.stick_px(), 40.0, "C2313: stick de referencia = 40 px (80 dp)")
	assert_eq(ControlesToqueConfig.ataque_px(), 32.0, "C2313: ataque de referencia = 32 px (64 dp)")
	assert_eq(ControlesToqueConfig.slot_px(), 24.0, "C2313: slot de referencia = 24 px (48 dp)")
	assert_eq(ControlesToqueConfig.separacao_px(), 4.0, "C2313: separacao de referencia = 4 px (8 dp)")
	assert_eq(ControlesToqueConfig.tip_px(), 20.0, "C2313: tip de referencia = 20 px")
	assert_eq(ControlesToqueConfig.clamp_px(), 20.0, "C2313: clamp de referencia = 20 px")
	assert_eq(
		ControlesToqueConfig.layout_dp(ZERO),
		ControlesToqueConfig.layout_dp(ZERO, false, {"dpr": 1.0, "fator": 2.0}),
		"C2313: sem argumento = metrica de referencia"
	)
	assert_eq(
		(ControlesToqueConfig.layout_dp(ZERO)["stick"] as Rect2).size, Vector2(40, 40), "C2313: stick sem argumento = 40x40"
	)
	var com_janela: Dictionary = {"dpr": 1.0, "fator": 2.0, "janela": Vector2(960, 540)}
	var l: Dictionary = ControlesToqueConfig.layout_dp(ZERO, false, com_janela)
	assert_eq(l["stick"], Rect2(24, 206, 40, 40), "C2313: stick na janela 960x540 (margem 24, base 258-12-40)")
	assert_eq(l["ataque"], Rect2(424, 214, 32, 32), "C2313: ataque na janela 960x540")
	assert_eq(l["slot"], Rect2(416, 186, 24, 24), "C2313: slot na janela 960x540 (ataque em 424 menos 8)")


func test_C2314_tabela_altura_dpr_janela_alvo_stick_e_separacao_em_dp() -> void:
	for dpr: float in DPRS:
		for linha: Dictionary in TABELA:
			var m: Dictionary = _metrica(float(linha["h"]), float(linha["w"]), dpr)
			var rotulo: String = "h %s w %s dpr %s" % [linha["h"], linha["w"], dpr]
			assert_eq(ControlesToqueConfig.alvo_px(m), linha["alvo"], "C2314: alvo >= 48 dp convertido (%s)" % rotulo)
			assert_eq(ControlesToqueConfig.separacao_px(m), linha["sep"], "C2314: separacao 8 dp convertida (%s)" % rotulo)
			var l: Dictionary = ControlesToqueConfig.layout_dp(ZERO, false, m)
			assert_eq(l["stick"], linha["stick"], "C2314: stick (%s)" % rotulo)
			assert_eq(l["ataque"], linha["ataque"], "C2314: ataque (%s)" % rotulo)
			assert_eq(l["slot"], linha["slot"], "C2314: slot (%s)" % rotulo)
			var ataque: Rect2 = l["ataque"]
			var slot: Rect2 = l["slot"]
			var stick: Rect2 = l["stick"]
			assert_gte(stick.size.x, linha["alvo"], "C2314: stick >= alvo (%s)" % rotulo)
			assert_gte(ataque.position.y - slot.end.y, linha["sep"], "C2314: slot >= separacao acima do ataque (%s)" % rotulo)
			assert_gte(ControlesToqueConfig.distancia_entre(stick, ataque), linha["sep"], "C2314: stick x ataque (%s)" % rotulo)


func test_C2315_margem_lateral_48_dp_destro_e_canhoto() -> void:
	var m: Dictionary = _metrica(360.0, 640.0, 3.0)
	var destro: Dictionary = ControlesToqueConfig.layout_dp(ZERO, false, m)
	var canhoto: Dictionary = ControlesToqueConfig.layout_dp(ZERO, true, m)
	var ds: Rect2 = destro["stick"]
	var da: Rect2 = destro["ataque"]
	var cs: Rect2 = canhoto["stick"]
	var ca: Rect2 = canhoto["ataque"]
	assert_eq(ds.position.x, 36.0, "C2315: destro: stick a 48 dp (36 px) da borda esquerda")
	assert_eq(480.0 - da.end.x, 36.0, "C2315: destro: ataque a 48 dp (36 px) da borda direita")
	assert_eq(ca.position.x, 36.0, "C2315: canhoto: ataque a 36 px da borda esquerda")
	assert_eq(480.0 - cs.end.x, 36.0, "C2315: canhoto: stick a 36 px da borda direita")


func test_C2316_base_24_dp_somada_a_faixa_do_home() -> void:
	var m: Dictionary = _metrica(360.0, 640.0, 3.0)
	var l: Dictionary = ControlesToqueConfig.layout_dp(ZERO, false, m)
	var stick: Rect2 = l["stick"]
	var ataque: Rect2 = l["ataque"]
	# 270 - 12 (MARGEM_HOME_Y) - 18 (24 dp) = 240 = fim de stick e ataque
	assert_eq(stick.end.y, 240.0, "C2316: base do stick = 270 - 12 - 18")
	assert_eq(ataque.end.y, 240.0, "C2316: base do ataque = 270 - 12 - 18")
	var m2: Dictionary = _metrica(430.0, 764.0, 2.0)
	var l2: Dictionary = ControlesToqueConfig.layout_dp(ZERO, false, m2)
	var stick2: Rect2 = l2["stick"]
	assert_eq(stick2.end.y, 242.0, "C2316: a 430 css: 270 - 12 - 16 (24 dp = 15,07 sobe para 16)")
	var com_base: Dictionary = {"esq": 0, "topo": 0, "dir": 0, "base": 20}
	var l3: Dictionary = ControlesToqueConfig.layout_dp(com_base, false, m)
	var stick3: Rect2 = l3["stick"]
	assert_eq(stick3.end.y, 250.0 - 18.0, "C2316: inset de base 20 encurta a linha: 250 - 18")


func test_C2317_separacao_8_dp_slot_acima_do_ataque_e_deslocado_16_dp_para_dentro() -> void:
	var m: Dictionary = _metrica(360.0, 640.0, 3.0)
	var destro: Dictionary = ControlesToqueConfig.layout_dp(ZERO, false, m)
	var da: Rect2 = destro["ataque"]
	var ds: Rect2 = destro["slot"]
	assert_eq(da.position.y - ds.end.y, 6.0, "C2317: slot 8 dp (6 px) acima do ataque")
	assert_eq(da.position.x - ds.position.x, 12.0, "C2317: destro: slot 16 dp (12 px) para a esquerda do ataque")
	var canhoto: Dictionary = ControlesToqueConfig.layout_dp(ZERO, true, m)
	var ca: Rect2 = canhoto["ataque"]
	var cl: Rect2 = canhoto["slot"]
	assert_eq(ca.position.y - cl.end.y, 6.0, "C2317: canhoto: slot 6 px acima do ataque")
	assert_eq(cl.end.x - ca.end.x, 12.0, "C2317: canhoto: slot 12 px para a direita do fim do ataque")


# Regra (c): soma so o que sobra do inset depois da folga entre a area visivel e o retangulo seguro (decisao PA1 do dono).
func test_C2318_regra_c_margem_x_inset_com_e_sem_entalhe_insets_diferentes() -> void:
	var larga: Dictionary = _metrica(360.0, 780.0, 3.0)
	var estreita: Dictionary = _metrica(360.0, 640.0, 3.0)
	# Sem entalhe
	var l0: Dictionary = ControlesToqueConfig.layout_dp(ZERO, false, estreita)
	assert_eq((l0["stick"] as Rect2).position.x, 36.0, "C2318: sem entalhe: stick em 36")
	assert_eq((l0["ataque"] as Rect2).position.x, 396.0, "C2318: sem entalhe: ataque em 396")
	# Entalhe em janela 16:9 (folga 0): esq 44, dir 20 -> area 44..460
	var l1: Dictionary = ControlesToqueConfig.layout_dp({"esq": 44, "topo": 0, "dir": 20, "base": 0}, false, estreita)
	assert_eq((l1["stick"] as Rect2).position.x, 80.0, "C2318: 16:9 esq 44: stick = 44 + 36")
	assert_eq((l1["ataque"] as Rect2).position.x, 376.0, "C2318: 16:9 dir 20: ataque = 460 - 36 - 48")
	# Janela larga (folga 52): inset menor ou igual a folga = sem inset
	var l2: Dictionary = ControlesToqueConfig.layout_dp({"esq": 30, "topo": 0, "dir": 52, "base": 0}, false, larga)
	assert_eq((l2["stick"] as Rect2).position.x, 88.0, "C2318: inset 30 < folga 52: sem efeito (52 + 36)")
	assert_eq((l2["ataque"] as Rect2).position.x, 448.0, "C2318: inset 52 = folga: sem efeito (532 - 36 - 48)")
	# Inset maior que a folga: soma so o excesso (esq 100 - 52 = 48; dir 70 - 53 = 17)
	var l3: Dictionary = ControlesToqueConfig.layout_dp({"esq": 100, "topo": 0, "dir": 70, "base": 0}, false, larga)
	assert_eq((l3["stick"] as Rect2).position.x, 136.0, "C2318: esq 100: so o excesso de 48 soma (100 + 36)")
	assert_eq((l3["ataque"] as Rect2).position.x, 431.0, "C2318: dir 70: so o excesso de 17 soma (515 - 36 - 48)")
	# Canhoto: o lado esquerdo e do ataque e o direito e do stick, cada um com o proprio inset
	var c1: Dictionary = ControlesToqueConfig.layout_dp({"esq": 44, "topo": 0, "dir": 20, "base": 0}, true, estreita)
	assert_eq((c1["ataque"] as Rect2).position.x, 80.0, "C2318: canhoto 16:9 esq 44: ataque = 44 + 36")
	assert_eq((c1["stick"] as Rect2).position.x, 364.0, "C2318: canhoto 16:9 dir 20: stick = 460 - 36 - 60")
	var c3: Dictionary = ControlesToqueConfig.layout_dp({"esq": 100, "topo": 0, "dir": 70, "base": 0}, true, larga)
	assert_eq((c3["ataque"] as Rect2).position.x, 136.0, "C2318: canhoto larga esq 100: so o excesso de 48 soma")
	assert_eq((c3["stick"] as Rect2).position.x, 419.0, "C2318: canhoto larga dir 70: so o excesso de 17 soma")
	# Dentro da area segura menos os insets (escrita a mao: 44..460 e 100..515)
	var area1: Rect2 = Rect2(44, 0, 416, 270)
	var area3: Rect2 = Rect2(100, 0, 415, 270)
	for chave: String in ["stick", "ataque", "slot"]:
		assert_true(area1.encloses(l1[chave] as Rect2), "C2318: %s destro dentro da area 44..460" % chave)
		assert_true(area1.encloses(c1[chave] as Rect2), "C2318: %s canhoto dentro da area 44..460" % chave)
		assert_true(area3.encloses(l3[chave] as Rect2), "C2318: %s destro dentro da area 100..515" % chave)
		assert_true(area3.encloses(c3[chave] as Rect2), "C2318: %s canhoto dentro da area 100..515" % chave)


func test_C2319_canhoto_preserva_a_margem_de_cada_lado_com_insets_assimetricos() -> void:
	var larga: Dictionary = _metrica(360.0, 780.0, 3.0)
	var estreita: Dictionary = _metrica(360.0, 640.0, 3.0)
	var a: Dictionary = {"esq": 44, "topo": 0, "dir": 20, "base": 0}
	var da: Dictionary = ControlesToqueConfig.layout_dp(a, false, estreita)
	var ca: Dictionary = ControlesToqueConfig.layout_dp(a, true, estreita)
	assert_eq((da["slot"] as Rect2).position.x, 364.0, "C2319: destro 16:9: slot = 376 - 12")
	assert_eq((ca["ataque"] as Rect2).position.x, 80.0, "C2319: canhoto 16:9: ataque na margem esquerda (44 + 36)")
	assert_eq((ca["stick"] as Rect2).position.x, 364.0, "C2319: canhoto 16:9: stick na margem direita (460 - 36 - 60)")
	assert_eq((ca["slot"] as Rect2).position.x, 104.0, "C2319: canhoto 16:9: slot = 80 + 48 + 12 - 36")
	var b: Dictionary = {"esq": 100, "topo": 0, "dir": 70, "base": 0}
	var db: Dictionary = ControlesToqueConfig.layout_dp(b, false, larga)
	var cb: Dictionary = ControlesToqueConfig.layout_dp(b, true, larga)
	assert_eq((db["slot"] as Rect2).position.x, 419.0, "C2319: destro larga: slot = 431 - 12")
	assert_eq((cb["ataque"] as Rect2).position.x, 136.0, "C2319: canhoto larga: ataque = 100 + 36")
	assert_eq((cb["stick"] as Rect2).position.x, 419.0, "C2319: canhoto larga: stick = 515 - 36 - 60")
	assert_eq((cb["slot"] as Rect2).position.x, 160.0, "C2319: canhoto larga: slot = 136 + 48 + 12 - 36")
	assert_eq((cb["slot"] as Rect2).position.y, (db["slot"] as Rect2).position.y, "C2319: y do slot nao muda no canhoto")


func test_C2320_fator_ou_dpr_invalido_cai_na_referencia_sem_rect_degenerado() -> void:
	var invalidas: Array[Dictionary] = [
		{"dpr": 0.0, "fator": 2.0},
		{"dpr": -2.0, "fator": 2.0},
		{"dpr": NAN, "fator": 2.0},
		{"dpr": 1.0, "fator": 0.0},
		{"dpr": 1.0, "fator": -1.0},
		{"dpr": 1.0, "fator": NAN},
		{"dpr": 0.0, "fator": 0.0},
	]
	for invalida: Dictionary in invalidas:
		var com_janela: Dictionary = invalida.duplicate()
		com_janela["janela"] = Vector2(960, 540)
		assert_eq(ControlesToqueConfig.alvo_px(invalida), 24.0, "C2320: alvo cai no piso de 24 px (%s)" % invalida)
		for canhoto: bool in [false, true]:
			var l: Dictionary = ControlesToqueConfig.layout_dp(ZERO, canhoto, com_janela)
			var seguro: Rect2 = Rect2(0, 0, 480, 270)
			for chave: String in ["stick", "ataque", "slot"]:
				var r: Rect2 = l[chave]
				assert_gt(r.size.x, 0.0, "C2320: %s com tamanho > 0 (%s)" % [chave, invalida])
				assert_true(seguro.encloses(r), "C2320: %s dentro do retangulo seguro (%s)" % [chave, invalida])
		var s: Rect2 = ControlesToqueConfig.layout_dp(ZERO, false, com_janela)["stick"]
		assert_eq(s, Rect2(24, 206, 40, 40), "C2320: stick igual ao da referencia (%s)" % invalida)


func test_C2321_ataque_64_slot_48_e_o_slot_nao_muda_com_o_ataque() -> void:
	assert_eq(ControlesToqueConfig.ATAQUE_DP, 64.0, "C2321: ataque 64 dp (opcao b do dono)")
	assert_eq(ControlesToqueConfig.SLOT_DP, 48.0, "C2321: slot 48 dp")
	assert_eq(ControlesToqueConfig.STICK_DP, 80.0, "C2321: stick parte de 80 dp")
	for dpr: float in DPRS:
		for linha: Dictionary in TABELA:
			var m: Dictionary = _metrica(float(linha["h"]), float(linha["w"]), dpr)
			var rotulo: String = "h %s w %s dpr %s" % [linha["h"], linha["w"], dpr]
			assert_gte(ControlesToqueConfig.ataque_px(m), linha["alvo"], "C2321: ataque >= alvo (%s)" % rotulo)
			assert_eq(ControlesToqueConfig.slot_px(m), linha["alvo"], "C2321: slot = alvo de 48 dp (%s)" % rotulo)
			assert_gt(ControlesToqueConfig.ataque_px(m), ControlesToqueConfig.slot_px(m), "C2321: ataque maior que o slot (%s)" % rotulo)


func test_C2322_dpr_fora_da_web_e_1_e_metrica_atual_usa_o_dpr_lido() -> void:
	assert_false(OS.has_feature("web"), "C2322: a suite roda fora da web")
	assert_eq(SafeAreaFonte.dpr_atual(), 1.0, "C2322: fora da web o dpr e 1,0")
	var m: Dictionary = ControlesToqueConfig.metrica_atual()
	assert_eq(m["dpr"], SafeAreaFonte.dpr_atual(), "C2322: metrica_atual usa o dpr real lido")
	assert_eq(m["fator"], SafeAreaFonte.fator_efetivo_atual(), "C2322: metrica_atual usa o fator efetivo")
	assert_eq(SafeAreaFonte.dpr_de(false, func() -> Variant: return 3.0), 1.0, "C2322: nativo ignora o leitor")
	assert_eq(SafeAreaFonte.dpr_de(true, func() -> Variant: return 3.0), 3.0, "C2322: web usa o leitor")


func test_C2323_legadas_seguem_existindo_com_os_mesmos_valores() -> void:
	# Titulo mantido (travado pelo relatorio da T3). As legadas em px fixos saem na T4 (C2330 prova a ausencia); `ALVO`,
	# `SEPARACAO` e `FATOR_PADRAO` ficam (piso do fator padrao) e seus equivalentes em dp valem na referencia
	assert_eq(ControlesToqueConfig.ALVO, 24.0, "C2323: ALVO")
	assert_eq(ControlesToqueConfig.SEPARACAO, 4.0, "C2323: SEPARACAO")
	assert_eq(ControlesToqueConfig.FATOR_PADRAO, 2.0, "C2323: FATOR_PADRAO")
	assert_eq(ControlesToqueConfig.px_de_dp(ControlesToqueConfig.MARGEM_LATERAL_DP), 24.0, "C2323: margem lateral 48 dp = 24 px (era MARGEM_BORDA_LATERAL)")
	assert_eq(ControlesToqueConfig.px_de_dp(ControlesToqueConfig.MARGEM_BASE_DP), 12.0, "C2323: margem de base 24 dp = 12 px (era MARGEM_BORDA_BASE)")
	assert_eq(ControlesToqueConfig.px_de_dp(ControlesToqueConfig.DESLOCAMENTO_SLOT_DP), 8.0, "C2323: deslocamento do slot 16 dp = 8 px")
	assert_eq(ControlesToqueConfig.separacao_px(), 4.0, "C2323: slot a 8 dp = 4 px do ataque (era DISTANCIA_SLOT_ATAQUE = 6)")
	assert_eq(ControlesToqueConfig.stick_px(), 40.0, "C2323: stick 80 dp = 40 px (era JOYSTICK_SIZE = 24)")
	assert_eq(ControlesToqueConfig.tip_px(), 20.0, "C2323: ponta 40 dp = 20 px (era TIP_SIZE = 12)")
	assert_eq(ControlesToqueConfig.clamp_px(), 20.0, "C2323: clamp 40 dp = 20 px (era CLAMPZONE_SIZE = 12)")
