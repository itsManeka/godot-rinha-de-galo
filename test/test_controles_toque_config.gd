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


func test_C223_margem_da_borda_12_separacao_entre_alvos_4_e_slot_ataque_6() -> void:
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
			var limite: float = minf(seguro.end.y, 168.0)
			assert_eq(limite - ataque.end.y, 12.0, "folga do ataque ate a borda inferior = 12 (MARGEM_BORDA)")
			assert_eq(limite - stick.end.y, 12.0, "folga do stick ate a borda inferior = 12 (MARGEM_BORDA)")
			var folga_x: float = minf(ataque.position.x - seguro.position.x, seguro.end.x - ataque.end.x)
			assert_eq(folga_x, 12.0, "folga do ataque ate a borda lateral segura = 12 (MARGEM_BORDA)")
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
				assert_lte(r.end.y, 168.0, "%s %s passa do Home (y > 168)" % [chave, r])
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
		var esperada: Rect2 = Rect2(252, 0, 24, 24) if insets == SafeArea.zerados() else Rect2(228, 0, 24, 24)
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
	assert_eq(seguro, Rect2(0, 0, 320, 180), "dicionario vazio = insets zerados")
	assert_eq(ControlesToqueConfig.layout(vazio), ControlesToqueConfig.layout(SafeArea.zerados()), "layout igual")


# M1 da f688 (QA no celular, dono 2026-12-15): a distancia da borda da area segura passa de 4 px para 12 px logicos
# (24 dp). Insets nao nulos: ilustracao (paisagem com notch) e retrato (topo e base).
func test_margem_da_borda_12_px_para_stick_e_ataque_destro_e_canhoto() -> void:
	assert_eq(ControlesToqueConfig.MARGEM_BORDA, 12.0, "margem da borda = 12 px logicos (24 dp)")
	for insets: Dictionary in [INSETS_ILUSTRACAO, INSETS_RETRATO]:
		var seguro: Rect2 = ControlesToqueConfig.area_segura(insets)
		var limite: float = ControlesToqueConfig.limite_inferior(insets)
		for canhoto: bool in [false, true]:
			var l: Dictionary = _rects(insets, canhoto)
			var stick: Rect2 = l["stick"]
			var ataque: Rect2 = l["ataque"]
			var folga_stick_x: float = seguro.end.x - stick.end.x if canhoto else stick.position.x - seguro.position.x
			var folga_ataque_x: float = ataque.position.x - seguro.position.x if canhoto else seguro.end.x - ataque.end.x
			assert_eq(folga_stick_x, 12.0, "stick a 12 px da borda lateral (canhoto=%s, insets %s)" % [canhoto, insets])
			assert_eq(folga_ataque_x, 12.0, "ataque a 12 px da borda lateral (canhoto=%s, insets %s)" % [canhoto, insets])
			assert_eq(limite - stick.end.y, 12.0, "stick a 12 px da borda inferior (canhoto=%s)" % canhoto)
			assert_eq(limite - ataque.end.y, 12.0, "ataque a 12 px da borda inferior (canhoto=%s)" % canhoto)


func test_com_margem_12_nenhum_rect_intersecta_o_anel_em_retrato_paisagem_e_canhoto() -> void:
	for insets: Dictionary in [INSETS_ILUSTRACAO, INSETS_RETRATO, SafeArea.zerados()]:
		var seguro: Rect2 = ControlesToqueConfig.area_segura(insets)
		for canhoto: bool in [false, true]:
			var l: Dictionary = _rects(insets, canhoto)
			for chave: String in ["stick", "ataque", "slot"]:
				var r: Rect2 = l[chave]
				assert_false(ControlesToqueConfig.intersecta_anel(r), "%s %s toca o anel (canhoto=%s, insets %s)" % [chave, r, canhoto, insets])
				assert_true(seguro.encloses(r), "%s %s fora da area segura (canhoto=%s)" % [chave, r, canhoto])
