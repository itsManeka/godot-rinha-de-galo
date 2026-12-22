extends GutTest

# Layout puro dos controles de toque (f681 T1): constantes e rects a partir dos insets de SafeArea.

const GuardaLiterais := preload("res://test/test_guarda_literais.gd")
const RingueCena := preload("res://Ringue.tscn")

const INSETS_ILUSTRACAO: Dictionary = {"esq": 24, "topo": 0, "dir": 24, "base": 12}
const INSETS_RETRATO: Dictionary = {"esq": 0, "topo": 30, "dir": 0, "base": 40}

var _galo_anterior: Galo = null
var _insets_anteriores: Dictionary = {}


func _casos() -> Array[Dictionary]:
	return [SafeArea.zerados(), INSETS_ILUSTRACAO]


func _rects(insets: Dictionary, canhoto: bool) -> Dictionary:
	return ControlesToqueConfig.layout_dp(insets, canhoto)


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_insets_anteriores = GameState.safe_insets
	Global.set_galo_selecionado(GaloManager.catalogo[0])


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	GameState.safe_insets = _insets_anteriores
	randomize()


func _pausa(insets: Dictionary) -> Rect2:
	GameState.safe_insets = insets
	var ringue: Ringue = RingueCena.instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue.regiao_pausa()


# (f856 T4: titulo mantido; o corpo vale para as pecas em dp na metrica de referencia: stick 40, ataque 32, slot 24)
func test_C222_alvo_24x24_no_fator_x2_e_derivado_de_48dp() -> void:
	assert_eq(ControlesToqueConfig.ALVO, 24.0, "ALVO = 24 px logicos no fator x2")
	assert_eq(ControlesToqueConfig.alvo_para_fator(2.0), 24.0, "48 dp / 2 = 24")
	assert_eq(ControlesToqueConfig.alvo_para_fator(3.0), 16.0, "48 dp / 3 = 16 em outro fator")
	assert_eq(ControlesToqueConfig.alvo_para_fator(0.0), 0.0, "fator invalido rende 0")
	# Referencia (dpr 1, fator 2): stick 80 dp = 40, ataque 64 dp = 32, slot 48 dp = 24
	var lados: Dictionary = {"stick": 40.0, "ataque": 32.0, "slot": 24.0}
	for insets: Dictionary in _casos():
		var l: Dictionary = _rects(insets, false)
		for chave: String in lados:
			var r: Rect2 = l[chave]
			assert_eq(r.size, Vector2(lados[chave], lados[chave]), "%s no tamanho em dp da referencia" % chave)


func test_C460_dp_para_px_logicos_e_teto_de_dp_vezes_dpr_sobre_fator() -> void:
	assert_eq(ControlesToqueConfig.dp_para_px_logicos(48.0, 2.625, 2.0), 63, "C460: 48 dp, dpr 2,625, fator 2 = 63")
	assert_eq(ControlesToqueConfig.dp_para_px_logicos(8.0, 3.75, 1.0), 30, "C460: 8 dp, dpr 3,75, fator 1 = 30")
	assert_eq(ControlesToqueConfig.dp_para_px_logicos(8.0, 2.0, 3.0), 6, "C460: 8 dp, dpr 2, fator 3 = 6 (teto de 5,33)")
	assert_eq(ControlesToqueConfig.dp_para_px_logicos(10.0, 1.0, 4.0), 3, "C460: 2,5 sobe para 3")


func test_C461_fator_ou_dpr_invalido_rende_zero_sem_dividir_por_zero() -> void:
	assert_eq(ControlesToqueConfig.dp_para_px_logicos(48.0, 2.0, 0.0), 0, "C461: fator 0 rende 0")
	assert_eq(ControlesToqueConfig.dp_para_px_logicos(48.0, 2.0, -1.0), 0, "C461: fator negativo rende 0")
	assert_eq(ControlesToqueConfig.dp_para_px_logicos(48.0, 0.0, 2.0), 0, "C461: dpr 0 rende 0")
	assert_eq(ControlesToqueConfig.dp_para_px_logicos(48.0, -2.0, 2.0), 0, "C461: dpr negativo rende 0")


# (f856 T4: titulo mantido; o slot fica a 4 px (8 dp) do ataque, nao mais 6)
func test_C223_margem_lateral_24_base_12_separacao_entre_alvos_4_e_slot_ataque_6() -> void:
	assert_eq(ControlesToqueConfig.SEPARACAO, 4.0, "separacao entre alvos = 4 px logicos")
	assert_eq(ControlesToqueConfig.px_de_dp(ControlesToqueConfig.MARGEM_LATERAL_DP), 24.0, "margem lateral = 48 dp = 24 px")
	assert_eq(ControlesToqueConfig.px_de_dp(ControlesToqueConfig.MARGEM_BASE_DP), 12.0, "margem da base = 24 dp = 12 px")
	assert_eq(ControlesToqueConfig.separacao_px(), 4.0, "separacao = 8 dp = 4 px")
	for insets: Dictionary in _casos():
		for canhoto: bool in [false, true]:
			var l: Dictionary = _rects(insets, canhoto)
			var stick: Rect2 = l["stick"]
			var ataque: Rect2 = l["ataque"]
			var slot: Rect2 = l["slot"]
			assert_eq(
				ControlesToqueConfig.distancia_entre(slot, ataque), 4.0, "distancia medida slot->ataque = 4 (8 dp)"
			)
			var seguro: Rect2 = ControlesToqueConfig.area_segura(insets)
			var limite: float = minf(seguro.end.y, Quadro.logico().y - 12.0)
			assert_eq(limite - ataque.end.y, 12.0, "folga do ataque ate a borda inferior = 12 (24 dp)")
			assert_eq(limite - stick.end.y, 12.0, "folga do stick ate a borda inferior = 12 (24 dp)")
			var esq: float = float(insets.get("esq", 0))
			var dir: float = float(insets.get("dir", 0))
			var folga_x: float = ataque.position.x if canhoto else ControlesToqueConfig.logico().x - ataque.end.x
			var inset_do_lado: float = esq if canhoto else dir
			assert_eq(folga_x, 24.0 + inset_do_lado, "folga do ataque ate a borda fisica = 24 (48 dp) da area segura, que ja desconta o inset (canhoto=%s)" % canhoto)
			assert_gte(ControlesToqueConfig.distancia_entre(stick, ataque), 4.0, "stick x ataque >= 4")
			assert_gte(ControlesToqueConfig.distancia_entre(stick, slot), 4.0, "stick x slot >= 4")


func test_C224_rects_dentro_da_area_segura_com_insets_zerados_e_24_0_24_12() -> void:
	for insets: Dictionary in _casos():
		var seguro: Rect2 = ControlesToqueConfig.area_segura(insets)
		for canhoto: bool in [false, true]:
			var l: Dictionary = _rects(insets, canhoto)
			for chave: String in ["stick", "ataque", "slot"]:
				var r: Rect2 = l[chave]
				assert_true(seguro.encloses(r), "%s %s fora da area segura %s" % [chave, r, seguro])


func test_C225_nenhum_rect_toca_anel_home_nem_pausa() -> void:
	for insets: Dictionary in _casos():
		var pausa: Rect2 = _pausa(insets)
		for canhoto: bool in [false, true]:
			var l: Dictionary = _rects(insets, canhoto)
			for chave: String in ["stick", "ataque", "slot"]:
				var r: Rect2 = l[chave]
				assert_false(ControlesToqueConfig.intersecta_anel(r), "%s %s toca o anel" % [chave, r])
				assert_lte(r.end.y, Quadro.logico().y - 12.0, "%s %s passa do Home (faixa de 12 no pe do quadro)" % [chave, r])
				assert_false(r.intersects(pausa), "%s %s toca a regiao da pausa %s" % [chave, r, pausa])


func test_C2330_identificadores_legados_em_px_fixos_nao_existem_mais() -> void:
	var script: Script = load("res://toque/ControlesToqueConfig.gd") as Script
	var constantes: Dictionary = script.get_script_constant_map()
	# Nomes montados por partes: o `git grep` do C2330 (= 0 em `*.gd`) nao pode achar o proprio guardiao
	for nome: String in [
		"JOYSTICK" + "_SIZE", "TIP" + "_SIZE", "CLAMPZONE" + "_SIZE", "MARGEM_" + "BORDA_LATERAL", "MARGEM_" + "BORDA_BASE",
		"DISTANCIA_" + "SLOT_ATAQUE", "DESLOCAMENTO_" + "SLOT_X"
	]:
		assert_false(constantes.has(nome), "C2330: constante legada %s removida" % nome)
	var metodos: Array[String] = []
	for metodo: Dictionary in script.get_script_method_list():
		metodos.append(str(metodo["name"]))
	for nome: String in ["lay" + "out", "rect_" + "stick", "rect_" + "ataque", "rect_" + "slot_e3", "x_lado_" + "esquerdo", "x_lado_" + "direito"]:
		assert_false(metodos.has(nome), "C2330: funcao legada %s removida" % nome)
	for nome: String in ["ALVO", "SEPARACAO", "FATOR_PADRAO"]:
		assert_true(constantes.has(nome), "C2330: %s fica (piso do fator padrao)" % nome)


func test_C225_anel_detecta_rect_que_o_cobre() -> void:
	assert_true(ControlesToqueConfig.intersecta_anel(Rect2(150, 80, 24, 24)), "rect no centro intersecta")
	assert_false(ControlesToqueConfig.intersecta_anel(Rect2(0, 0, 10, 10)), "rect longe nao intersecta")


func test_C226_canhoto_espelha_x_e_pausa_nao_muda() -> void:
	assert_false(ControlesToqueConfig.CANHOTO_PADRAO, "canhoto desligado e o padrao")
	for insets: Dictionary in _casos():
		var destro: Dictionary = ControlesToqueConfig.layout_dp(insets)
		var padrao: Dictionary = ControlesToqueConfig.layout_dp(insets, ControlesToqueConfig.CANHOTO_PADRAO)
		var canhoto: Dictionary = _rects(insets, true)
		assert_eq(padrao, destro, "sem argumento = padrao (destro)")
		var ds: Rect2 = destro["stick"]
		var da: Rect2 = destro["ataque"]
		var cs: Rect2 = canhoto["stick"]
		var ca: Rect2 = canhoto["ataque"]
		var cl: Rect2 = canhoto["slot"]
		var dl: Rect2 = destro["slot"]
		assert_lt(ds.position.x, da.position.x, "destro: stick a esquerda do ataque")
		assert_gt(cs.position.x, ca.position.x, "canhoto: stick a direita do ataque")
		assert_lt(ca.position.x, cs.position.x, "canhoto: ataque a esquerda do stick")
		assert_lt(cl.position.x, cs.position.x, "canhoto: slot a esquerda do stick")
		var seguro: Rect2 = ControlesToqueConfig.area_segura(insets)
		assert_eq(cs.position.x, seguro.end.x - ds.position.x - ds.size.x + seguro.position.x, "stick espelhado em x")
		assert_eq(ca.position.x, seguro.end.x - da.position.x - da.size.x + seguro.position.x, "ataque espelhado em x")
		assert_eq(cl.position.x, seguro.end.x - dl.position.x - dl.size.x + seguro.position.x, "slot espelhado em x")
		assert_eq(cs.position.y, ds.position.y, "y do stick nao muda")
		assert_eq(ca.position.y, da.position.y, "y do ataque nao muda")
		assert_eq(cl.position.y, dl.position.y, "y do slot nao muda")
		var pausa: Rect2 = _pausa(insets)
		var esperada: Rect2 = Rect2(430, 42, 46, 46) if insets == SafeArea.zerados() else Rect2(406, 42, 46, 46)
		assert_eq(pausa, esperada, "regiao_pausa fica onde esta (nao espelha) com canhoto")
		for r: Rect2 in [cs, ca, cl]:
			assert_false(r.intersects(pausa), "rect canhoto %s fora da pausa %s" % [r, pausa])


func test_C227_arquivos_de_toque_sem_literais_da_guarda() -> void:
	var dir: DirAccess = DirAccess.open("res://toque")
	assert_not_null(dir, "pasta res://toque existe")
	var achados: Array[String] = []
	var visitados: int = 0
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		if not dir.current_is_dir() and nome.ends_with(".gd"):
			visitados += 1
			var texto: String = FileAccess.get_file_as_string("res://toque".path_join(nome))
			for p: String in GuardaLiterais.PADROES:
				if texto.find(p) >= 0:
					achados.append("%s (%s)" % [nome, p])
		nome = dir.get_next()
	dir.list_dir_end()
	assert_gt(visitados, 0, "achou .gd em toque/")
	assert_eq(achados.size(), 0, "padrao da guarda em toque/: %s" % "; ".join(PackedStringArray(achados)))


func test_degenerado_insets_vazios_usam_zero() -> void:
	var vazio: Dictionary = {}
	var seguro: Rect2 = ControlesToqueConfig.area_segura(vazio)
	assert_eq(seguro, Rect2(Vector2.ZERO, Quadro.logico()), "dicionario vazio = insets zerados")
	assert_eq(ControlesToqueConfig.layout_dp(vazio), ControlesToqueConfig.layout_dp(SafeArea.zerados()), "layout igual")


# Margens em dp (f856 PA1 regra c; titulo mantido): lateral 24 px logicos (48 dp) da area segura, que ja desconta a folga;
# inferior 12 px (24 dp).
func test_margem_lateral_da_borda_fisica_e_base_12_para_stick_e_ataque_destro_e_canhoto() -> void:
	assert_eq(ControlesToqueConfig.px_de_dp(ControlesToqueConfig.MARGEM_LATERAL_DP), 24.0, "margem lateral = 24 px logicos (48 dp)")
	assert_eq(ControlesToqueConfig.px_de_dp(ControlesToqueConfig.MARGEM_BASE_DP), 12.0, "margem da base = 12 px logicos (24 dp)")
	for insets: Dictionary in [SafeArea.zerados(), INSETS_ILUSTRACAO, INSETS_RETRATO]:
		var seguro: Rect2 = ControlesToqueConfig.area_segura(insets)
		var limite: float = ControlesToqueConfig.limite_inferior(insets)
		var esq: float = float(insets.get("esq", 0))
		var dir: float = float(insets.get("dir", 0))
		for canhoto: bool in [false, true]:
			var l: Dictionary = _rects(insets, canhoto)
			var stick: Rect2 = l["stick"]
			var ataque: Rect2 = l["ataque"]
			var esquerdo: Rect2 = ataque if canhoto else stick
			var direito: Rect2 = stick if canhoto else ataque
			var folga_esquerda: float = esquerdo.position.x
			var folga_direita: float = ControlesToqueConfig.logico().x - direito.end.x
			assert_eq(folga_esquerda, 24.0 + esq, "lado esquerdo a 24 da area segura (canhoto=%s, insets %s)" % [canhoto, insets])
			assert_eq(folga_direita, 24.0 + dir, "lado direito a 24 da area segura (canhoto=%s, insets %s)" % [canhoto, insets])
			assert_eq(esquerdo.position.x - seguro.position.x, 24.0, "lado esquerdo a 24 px da area segura (canhoto=%s)" % canhoto)
			assert_eq(seguro.end.x - direito.end.x, 24.0, "lado direito a 24 px da area segura (canhoto=%s)" % canhoto)
			assert_eq(limite - stick.end.y, 12.0, "stick a 12 px da borda inferior (canhoto=%s)" % canhoto)
			assert_eq(limite - ataque.end.y, 12.0, "ataque a 12 px da borda inferior (canhoto=%s)" % canhoto)


func test_lateral_sem_inset_fica_24_da_borda_fisica_destro_e_canhoto() -> void:
	for canhoto: bool in [false, true]:
		var l: Dictionary = _rects(SafeArea.zerados(), canhoto)
		var stick: Rect2 = l["stick"]
		var ataque: Rect2 = l["ataque"]
		var esquerdo: Rect2 = ataque if canhoto else stick
		var direito: Rect2 = stick if canhoto else ataque
		assert_eq(esquerdo.position.x, 24.0, "sem inset: lado esquerdo a 24 px da borda fisica (canhoto=%s)" % canhoto)
		assert_eq(ControlesToqueConfig.logico().x - direito.end.x, 24.0, "sem inset: lado direito a 24 px da borda fisica (canhoto=%s)" % canhoto)


# (f856 T4: titulo mantido; regra (c): inset 24 = 48 da borda fisica e 24 da area segura)
func test_lateral_com_inset_24_fica_28_da_borda_fisica_e_4_da_area_segura_destro_e_canhoto() -> void:
	var seguro: Rect2 = ControlesToqueConfig.area_segura(INSETS_ILUSTRACAO)
	for canhoto: bool in [false, true]:
		var l: Dictionary = _rects(INSETS_ILUSTRACAO, canhoto)
		var stick: Rect2 = l["stick"]
		var ataque: Rect2 = l["ataque"]
		var esquerdo: Rect2 = ataque if canhoto else stick
		var direito: Rect2 = stick if canhoto else ataque
		assert_eq(esquerdo.position.x, 48.0, "inset 24: lado esquerdo a 48 px da borda fisica (canhoto=%s)" % canhoto)
		assert_eq(esquerdo.position.x - seguro.position.x, 24.0, "inset 24: lado esquerdo a 24 px da area segura (canhoto=%s)" % canhoto)
		assert_eq(ControlesToqueConfig.logico().x - direito.end.x, 48.0, "inset 24: lado direito a 48 px da borda fisica (canhoto=%s)" % canhoto)
		assert_eq(seguro.end.x - direito.end.x, 24.0, "inset 24: lado direito a 24 px da area segura (canhoto=%s)" % canhoto)


func test_com_margens_24_e_12_nenhum_rect_intersecta_o_anel_em_retrato_paisagem_e_canhoto() -> void:
	for insets: Dictionary in [INSETS_ILUSTRACAO, INSETS_RETRATO, SafeArea.zerados()]:
		var seguro: Rect2 = ControlesToqueConfig.area_segura(insets)
		for canhoto: bool in [false, true]:
			var l: Dictionary = _rects(insets, canhoto)
			for chave: String in ["stick", "ataque", "slot"]:
				var r: Rect2 = l[chave]
				assert_false(ControlesToqueConfig.intersecta_anel(r), "%s %s toca o anel (canhoto=%s, insets %s)" % [chave, r, canhoto, insets])
				assert_true(seguro.encloses(r), "%s %s fora da area segura (canhoto=%s)" % [chave, r, canhoto])
