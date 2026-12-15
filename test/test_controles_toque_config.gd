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
	return ControlesToqueConfig.layout(insets, canhoto)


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


func test_C222_alvo_24x24_no_fator_x2_e_derivado_de_48dp() -> void:
	assert_eq(ControlesToqueConfig.ALVO, 24.0, "ALVO = 24 px logicos no fator x2")
	assert_eq(ControlesToqueConfig.alvo_para_fator(2.0), 24.0, "48 dp / 2 = 24")
	assert_eq(ControlesToqueConfig.alvo_para_fator(3.0), 16.0, "48 dp / 3 = 16 em outro fator")
	assert_eq(ControlesToqueConfig.alvo_para_fator(0.0), 0.0, "fator invalido rende 0")
	for insets: Dictionary in _casos():
		var l: Dictionary = _rects(insets, false)
		for chave: String in ["stick", "ataque", "slot"]:
			var r: Rect2 = l[chave]
			assert_eq(r.size, Vector2(24, 24), "alvo %s e 24x24" % chave)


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


func test_C223_margem_lateral_24_base_12_separacao_entre_alvos_4_e_slot_ataque_6() -> void:
	assert_eq(ControlesToqueConfig.SEPARACAO, 4.0, "separacao entre alvos = 4 px logicos")
	assert_eq(ControlesToqueConfig.DISTANCIA_SLOT_ATAQUE, 6.0, "slot->ataque = 6 px logicos")
	for insets: Dictionary in _casos():
		for canhoto: bool in [false, true]:
			var l: Dictionary = _rects(insets, canhoto)
			var stick: Rect2 = l["stick"]
			var ataque: Rect2 = l["ataque"]
			var slot: Rect2 = l["slot"]
			assert_eq(
				ControlesToqueConfig.distancia_entre(slot, ataque), 6.0, "distancia medida slot->ataque = 6"
			)
			var seguro: Rect2 = ControlesToqueConfig.area_segura(insets)
			var limite: float = minf(seguro.end.y, Quadro.logico().y - 12.0)
			assert_eq(limite - ataque.end.y, 12.0, "folga do ataque ate a borda inferior = 12 (MARGEM_BORDA_BASE)")
			assert_eq(limite - stick.end.y, 12.0, "folga do stick ate a borda inferior = 12 (MARGEM_BORDA_BASE)")
			var esq: float = float(insets.get("esq", 0))
			var dir: float = float(insets.get("dir", 0))
			var folga_x: float = ataque.position.x if canhoto else ControlesToqueConfig.logico().x - ataque.end.x
			var inset_do_lado: float = esq if canhoto else dir
			assert_eq(folga_x, maxf(24.0, inset_do_lado + 4.0), "folga do ataque ate a borda fisica = 24, ou 4 da area segura se o inset obriga (MARGEM_BORDA_LATERAL, canhoto=%s)" % canhoto)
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


func test_C225_anel_detecta_rect_que_o_cobre() -> void:
	assert_true(ControlesToqueConfig.intersecta_anel(Rect2(150, 80, 24, 24)), "rect no centro intersecta")
	assert_false(ControlesToqueConfig.intersecta_anel(Rect2(0, 0, 10, 10)), "rect longe nao intersecta")


func test_C226_canhoto_espelha_x_e_pausa_nao_muda() -> void:
	assert_false(ControlesToqueConfig.CANHOTO_PADRAO, "canhoto desligado e o padrao")
	for insets: Dictionary in _casos():
		var destro: Dictionary = ControlesToqueConfig.layout(insets)
		var padrao: Dictionary = ControlesToqueConfig.layout(insets, ControlesToqueConfig.CANHOTO_PADRAO)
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
		assert_eq(cs.position.x, seguro.end.x - ds.position.x - 24.0 + seguro.position.x, "stick espelhado em x")
		assert_eq(ca.position.x, seguro.end.x - da.position.x - 24.0 + seguro.position.x, "ataque espelhado em x")
		assert_eq(cl.position.x, seguro.end.x - dl.position.x - 24.0 + seguro.position.x, "slot espelhado em x")
		assert_eq(cs.position.y, ds.position.y, "y do stick nao muda")
		assert_eq(ca.position.y, da.position.y, "y do ataque nao muda")
		assert_eq(cl.position.y, dl.position.y, "y do slot nao muda")
		var pausa: Rect2 = _pausa(insets)
		var esperada: Rect2 = Rect2(412, 0, 24, 24) if insets == SafeArea.zerados() else Rect2(388, 0, 24, 24)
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
	assert_eq(ControlesToqueConfig.layout(vazio), ControlesToqueConfig.layout(SafeArea.zerados()), "layout igual")


# Margens da f688 (dono, QA no celular, 2026-12-15): lateral 24 px logicos (48 dp) da borda FISICA da tela, com minimo
# 4 px da area segura quando o inset obriga; inferior 12 px logicos (24 dp) da area segura.
func test_margem_lateral_da_borda_fisica_e_base_12_para_stick_e_ataque_destro_e_canhoto() -> void:
	assert_eq(ControlesToqueConfig.MARGEM_BORDA_LATERAL, 24.0, "margem lateral = 24 px logicos (48 dp) da borda fisica")
	assert_eq(ControlesToqueConfig.MARGEM_BORDA_BASE, 12.0, "margem da base = 12 px logicos (24 dp)")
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
			assert_eq(folga_esquerda, maxf(24.0, esq + 4.0), "lado esquerdo a 24 da borda fisica, minimo 4 da area segura (canhoto=%s, insets %s)" % [canhoto, insets])
			assert_eq(folga_direita, maxf(24.0, dir + 4.0), "lado direito a 24 da borda fisica, minimo 4 da area segura (canhoto=%s, insets %s)" % [canhoto, insets])
			assert_gte(esquerdo.position.x - seguro.position.x, 4.0, "lado esquerdo a 4 px ou mais da area segura (canhoto=%s)" % canhoto)
			assert_gte(seguro.end.x - direito.end.x, 4.0, "lado direito a 4 px ou mais da area segura (canhoto=%s)" % canhoto)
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


func test_lateral_com_inset_24_fica_28_da_borda_fisica_e_4_da_area_segura_destro_e_canhoto() -> void:
	var seguro: Rect2 = ControlesToqueConfig.area_segura(INSETS_ILUSTRACAO)
	for canhoto: bool in [false, true]:
		var l: Dictionary = _rects(INSETS_ILUSTRACAO, canhoto)
		var stick: Rect2 = l["stick"]
		var ataque: Rect2 = l["ataque"]
		var esquerdo: Rect2 = ataque if canhoto else stick
		var direito: Rect2 = stick if canhoto else ataque
		assert_eq(esquerdo.position.x, 28.0, "inset 24: lado esquerdo a 28 px da borda fisica (canhoto=%s)" % canhoto)
		assert_eq(esquerdo.position.x - seguro.position.x, 4.0, "inset 24: lado esquerdo a 4 px da area segura (canhoto=%s)" % canhoto)
		assert_eq(ControlesToqueConfig.logico().x - direito.end.x, 28.0, "inset 24: lado direito a 28 px da borda fisica (canhoto=%s)" % canhoto)
		assert_eq(seguro.end.x - direito.end.x, 4.0, "inset 24: lado direito a 4 px da area segura (canhoto=%s)" % canhoto)


func test_com_margens_24_e_12_nenhum_rect_intersecta_o_anel_em_retrato_paisagem_e_canhoto() -> void:
	for insets: Dictionary in [INSETS_ILUSTRACAO, INSETS_RETRATO, SafeArea.zerados()]:
		var seguro: Rect2 = ControlesToqueConfig.area_segura(insets)
		for canhoto: bool in [false, true]:
			var l: Dictionary = _rects(insets, canhoto)
			for chave: String in ["stick", "ataque", "slot"]:
				var r: Rect2 = l[chave]
				assert_false(ControlesToqueConfig.intersecta_anel(r), "%s %s toca o anel (canhoto=%s, insets %s)" % [chave, r, canhoto, insets])
				assert_true(seguro.encloses(r), "%s %s fora da area segura (canhoto=%s)" % [chave, r, canhoto])
