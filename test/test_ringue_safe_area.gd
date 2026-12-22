extends GutTest

# HUD da luta (Apostas, Tempo e pausa) nos cantos da AREA VISIVEL somados aos insets (f855 T7b; decisao do dono no G1 e no
# portao do HUD, 2026-12-16; excecao registrada no adendo do ADR 0011). Em janela 16:9 a area visivel e o quadro 480x270:
# Apostas em (4,4) (96x58), pausa 46x46 em (430,4) e Tempo 46x46 em (380,4), 4 px da borda e 4 px de vao entre eles.

const CENA_RINGUE := "res://Ringue.tscn"
const FONTE_RINGUE := "res://Ringue.gd"

var _galo_anterior: Galo = null
var _insets_anteriores: Dictionary = {}


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_insets_anteriores = GameState.safe_insets
	Global.set_galo_selecionado(GaloManager.catalogo[0])


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	GameState.safe_insets = _insets_anteriores
	randomize()


func _insets(esq: int, topo: int, dir: int, base: int) -> Dictionary:
	return {"esq": esq, "topo": topo, "dir": dir, "base": base}


func _ringue(insets: Dictionary) -> Ringue:
	GameState.safe_insets = insets
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func test_C208_insets_zero_deixa_o_hud_nos_cantos_da_area_visivel() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	assert_eq(ringue.aposta.position, Vector2(4, 4), "C208 Apostas no canto sup. esq. (4,4) com insets 0")
	assert_eq(ringue.label_tempo.position, Vector2(380, 4), "C208 Tempo a esquerda da pausa (380,4) com insets 0")


func test_C209_insets_laterais_levam_o_hud_para_dentro_da_area_segura() -> void:
	var ringue: Ringue = _ringue(_insets(24, 0, 24, 12))
	assert_eq(ringue.aposta.position.x, 28.0, "C209 Apostas a 4 px do inset esquerdo (24 + 4)")
	assert_eq(ringue.label_tempo.get_rect().end.x, 402.0, "C209 borda direita do Tempo = 480 - 24 - 4 - 46 - 4")
	assert_eq(ringue.regiao_pausa().end.x, 452.0, "C209 pausa a 4 px do inset direito (480 - 24 - 4)")


func test_C210_inset_de_topo_desloca_so_em_y_e_o_de_base_nao_move_nada() -> void:
	var ringue: Ringue = _ringue(_insets(0, 10, 0, 0))
	assert_eq(ringue.aposta.position, Vector2(4, 14), "C210 Apostas desce 10 so em y")
	assert_eq(ringue.label_tempo.position, Vector2(380, 14), "C210 Tempo desce 10 so em y")
	ringue.aplicar_safe_area(_insets(0, 0, 0, 30))
	assert_eq(ringue.aposta.position, Vector2(4, 4), "C210 inset de base nao move Apostas")
	assert_eq(ringue.label_tempo.position, Vector2(380, 4), "C210 inset de base nao move Tempo")


func _hud_fora(ringue: Ringue, regiao: Rect2) -> bool:
	return not regiao.intersects(ringue.label_tempo.get_rect()) and not regiao.intersects(ringue.aposta.get_rect())


func test_C211_folga_da_pausa_com_insets_zero() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	var regiao: Rect2 = ringue.regiao_pausa()
	assert_eq(regiao, Rect2(430, 4, 46, 46), "C211 regiao x 430-476 (4 px da borda direita) e y 4-50")
	assert_eq(ringue.label_tempo.get_rect().end.x, 426.0, "C211 a placa do Tempo termina em x 426, a 4 px da pausa")
	assert_true(_hud_fora(ringue, regiao), "C211 nenhum no do HUD intersecta a regiao")


func test_C212_regiao_da_pausa_acompanha_os_insets_direito_e_de_topo() -> void:
	var ringue: Ringue = _ringue(_insets(24, 0, 24, 12))
	var regiao: Rect2 = ringue.regiao_pausa()
	assert_eq(regiao, Rect2(406, 4, 46, 46), "C212 regiao x 406-452 e y 4-50")
	assert_true(_hud_fora(ringue, regiao), "C212 Apostas e Tempo fora da regiao")
	ringue.aplicar_safe_area(_insets(24, 12, 24, 0))
	assert_eq(ringue.regiao_pausa(), Rect2(406, 16, 46, 46), "C212 com topo 12 a regiao vai a y 16-62")


func test_C213_mudanca_de_safe_area_depois_do_ready_reposiciona_sem_acumular() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	GameState.safe_area_mudou.emit(_insets(24, 6, 24, 0))
	assert_eq(ringue.aposta.position, Vector2(28, 10), "C213 Apostas reposicionada pelo sinal")
	assert_eq(ringue.label_tempo.position, Vector2(356, 10), "C213 Tempo reposicionado pelo sinal")
	GameState.safe_area_mudou.emit(_insets(24, 6, 24, 0))
	assert_eq(ringue.aposta.position, Vector2(28, 10), "C213 repetir o mesmo inset nao acumula")
	GameState.safe_area_mudou.emit(_insets(0, 0, 0, 0))
	assert_eq(ringue.aposta.position, Vector2(4, 4), "C213 voltar a 0 devolve Apostas")
	assert_eq(ringue.label_tempo.position, Vector2(380, 4), "C213 voltar a 0 devolve Tempo")


func test_C214_ready_com_o_game_state_do_gut_nao_quebra() -> void:
	var ringue: Ringue = _ringue(SafeArea.zerados())
	assert_true(ringue.is_inside_tree(), "C214 Ringue entrou na arvore com o GameState do GUT")
	assert_eq(ringue.aposta.position, Vector2(4, 4), "C214 insets zerados do GameState nao deslocam")


# Areas visiveis de teste: o quadro e as janelas largas (3202x1442 e 1601x721, a area vem de `Quadro.area_visivel_de`)
func _areas() -> Dictionary:
	var quadro: Vector2 = Quadro.logico()
	return {
		"quadro": Rect2(Vector2.ZERO, quadro),
		"3202x1442": Quadro.area_visivel_de(Vector2(3202, 1442), quadro),
		"1601x721": Quadro.area_visivel_de(Vector2(1601, 721), quadro),
	}


func test_C505_apostas_no_canto_sup_esq_da_area_visivel_somada_ao_inset() -> void:
	for rotulo: String in _areas():
		var visivel: Rect2 = _areas()[rotulo]
		var base: Vector2 = Ringue.layout_hud(visivel, _insets(0, 0, 0, 0))["apostas"]
		assert_eq(base, visivel.position + Vector2(4, 4), "C505 %s: Apostas a 4 px do canto sup. esq. da area visivel" % rotulo)
		var com_inset: Vector2 = Ringue.layout_hud(visivel, _insets(10, 6, 7, 30))["apostas"]
		assert_eq(com_inset - base, Vector2(10, 6), "C505 %s: mover o inset (esq, topo) move Apostas pelo mesmo valor" % rotulo)
		var seguro: Rect2 = Quadro.seguro_em(visivel, Quadro.logico())
		assert_eq(base.x, visivel.position.x + 4.0, "C505 %s: a borda de Apostas e a da area visivel, nao a do retangulo seguro (x %s)" % [rotulo, seguro.position.x + 4.0])


func test_C505_janela_larga_move_pausa_e_tempo_com_a_borda_e_deixa_apostas_na_borda_esquerda() -> void:
	var estreita: Dictionary = Ringue.layout_hud(_areas()["quadro"], _insets(0, 0, 0, 0))
	var larga: Dictionary = Ringue.layout_hud(_areas()["3202x1442"], _insets(0, 0, 0, 0))
	assert_eq(larga["apostas"], estreita["apostas"], "C505 alargar a janela nao move Apostas: segue a borda esquerda")
	var largura_extra: float = (_areas()["3202x1442"] as Rect2).size.x - 480.0
	assert_gt(largura_extra, 0.0, "C505 fixture: a janela larga alarga a area visivel")
	assert_eq((larga["pausa"] as Rect2).position.x - (estreita["pausa"] as Rect2).position.x, largura_extra, "C505 a pausa acompanha a borda direita")


func test_C506_pausa_no_canto_sup_dir_e_tempo_a_esquerda_com_vao_de_4_px() -> void:
	for rotulo: String in _areas():
		var visivel: Rect2 = _areas()[rotulo]
		for insets: Dictionary in [_insets(0, 0, 0, 0), _insets(10, 6, 7, 30)]:
			var hud: Dictionary = Ringue.layout_hud(visivel, insets)
			var pausa: Rect2 = hud["pausa"]
			var tempo: Rect2 = hud["tempo"]
			var dir: float = float(insets["dir"])
			var topo: float = float(insets["topo"])
			var contexto: String = "%s inset %s" % [rotulo, str(insets)]
			assert_eq(pausa.size, Vector2(46, 46), "C506 %s: pausa 46x46" % contexto)
			assert_eq(tempo.size, Vector2(46, 46), "C506 %s: Tempo 46x46" % contexto)
			assert_eq(pausa.end.x, visivel.end.x - dir - 4.0, "C506 %s: pausa a 4 px da borda direita da area visivel (+ inset)" % contexto)
			assert_eq(pausa.position.y, visivel.position.y + topo + 4.0, "C506 %s: topo da pausa a 4 px (+ inset)" % contexto)
			assert_eq(tempo.position.y, pausa.position.y, "C506 %s: Tempo no mesmo topo da pausa" % contexto)
			assert_eq(pausa.position.x - tempo.end.x, 4.0, "C506 %s: vao de 4 px entre Tempo e pausa" % contexto)
			assert_false(tempo.intersects(pausa), "C506 %s: Tempo nao intersecta a pausa" % contexto)
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	assert_eq(ringue.regiao_pausa(), Ringue.layout_hud(Quadro.area_visivel(), _insets(0, 0, 0, 0))["pausa"], "C506 regiao_pausa() e a pausa do layout")


# f856 T5: regiao de toque da pausa = max(46, alvo 48 dp convertido). Metricas {dpr, fator}: alvo = ceil(48 * dpr / fator).
# CSS 360 (dpr 3, fator 4) -> 36; CSS 430 (dpr 1, fator 430/270) -> 31; CSS 270 (dpr 1, fator 1) -> 48, sep 8; dpr 1,5 / fator 1 -> 72, sep 12.
func test_C2332_regiao_da_pausa_nunca_menor_que_46_e_cresce_para_o_alvo() -> void:
	var visivel: Rect2 = _areas()["quadro"]
	for metrica: Dictionary in [{"dpr": 3.0, "fator": 4.0}, {"dpr": 1.0, "fator": 430.0 / 270.0}, {"dpr": 1.0, "fator": 2.0}]:
		var pausa: Rect2 = Ringue.layout_hud(visivel, _insets(0, 0, 0, 0), metrica)["pausa"]
		assert_eq(pausa.size, Vector2(46, 46), "C2332 alvo < 46 px (%s): a regiao fica em 46, nunca menor" % str(metrica))
	var casos: Array[Dictionary] = [
		{"metrica": {"dpr": 1.0, "fator": 1.0}, "lado": 48.0},
		{"metrica": {"dpr": 1.5, "fator": 1.0}, "lado": 72.0},
	]
	for caso: Dictionary in casos:
		var pausa: Rect2 = Ringue.layout_hud(visivel, _insets(0, 0, 0, 0), caso["metrica"])["pausa"]
		assert_eq(pausa.size, Vector2(caso["lado"], caso["lado"]), "C2332 alvo > 46 px (%s): a regiao cresce para o alvo" % str(caso["metrica"]))
		assert_eq(pausa.end.x, visivel.end.x - 4.0, "C2332 a regiao maior segue a 4 px da borda direita")


func test_C2333_vao_do_hud_e_4_px_sem_crescer_e_a_separacao_quando_cresce() -> void:
	var visivel: Rect2 = _areas()["quadro"]
	for metrica: Dictionary in [{"dpr": 3.0, "fator": 4.0}, {"dpr": 1.0, "fator": 430.0 / 270.0}]:
		var hud: Dictionary = Ringue.layout_hud(visivel, _insets(0, 0, 0, 0), metrica)
		assert_eq((hud["pausa"] as Rect2).position.x - (hud["tempo"] as Rect2).end.x, 4.0, "C2333 regiao nao cresce (%s): vao HUD_VAO = 4 px" % str(metrica))
	var hud_a: Dictionary = Ringue.layout_hud(visivel, _insets(0, 0, 0, 0), {"dpr": 1.0, "fator": 1.0})
	assert_eq((hud_a["pausa"] as Rect2).position.x - (hud_a["tempo"] as Rect2).end.x, 8.0, "C2333 regiao cresce (alvo 48): vao = separacao 8")
	var hud_b: Dictionary = Ringue.layout_hud(visivel, _insets(0, 0, 0, 0), {"dpr": 1.5, "fator": 1.0})
	assert_eq((hud_b["pausa"] as Rect2).position.x - (hud_b["tempo"] as Rect2).end.x, 12.0, "C2333 regiao cresce (alvo 72): vao = separacao 12")


func test_C2334_placa_do_tempo_fica_46_e_nenhum_retangulo_do_hud_cobre_outro_nas_bordas() -> void:
	var metricas: Array[Dictionary] = [
		{"dpr": 3.0, "fator": 4.0}, {"dpr": 1.0, "fator": 430.0 / 270.0}, {"dpr": 1.0, "fator": 1.0}, {"dpr": 1.5, "fator": 1.0}
	]
	for rotulo: String in _areas():
		var visivel: Rect2 = _areas()[rotulo]
		for metrica: Dictionary in metricas:
			var hud: Dictionary = Ringue.layout_hud(visivel, _insets(10, 6, 7, 30), metrica)
			var tempo: Rect2 = hud["tempo"]
			var pausa: Rect2 = hud["pausa"]
			var apostas: Rect2 = Rect2(hud["apostas"], Vector2(96, 58))
			var contexto: String = "%s %s" % [rotulo, str(metrica)]
			assert_eq(tempo.size, Vector2(46, 46), "C2334 %s: a placa do Tempo segue 46x46" % contexto)
			assert_false(pausa.intersects(tempo), "C2334 %s: pausa nao cobre o Tempo" % contexto)
			assert_false(pausa.intersects(apostas), "C2334 %s: pausa nao cobre Apostas" % contexto)
			assert_false(tempo.intersects(apostas), "C2334 %s: Tempo nao cobre Apostas" % contexto)
			assert_eq(visivel.end.x - 7.0 - pausa.end.x, 4.0, "C2334 %s: a pausa fica a 4 px da borda (excecao do HUD)" % contexto)


func test_C2336_regiao_da_pausa_da_luta_montada_na_referencia_segue_46x46_e_nao_abaixo_do_alvo() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	assert_gte(ringue.regiao_pausa().size.x, ControlesToqueConfig.ALVO, "C2336 regiao >= ALVO na metrica de referencia")
	assert_eq(ringue.regiao_pausa(), Rect2(430, 4, 46, 46), "C2336 na referencia a regiao segue 46x46 em (430,4)")


func test_C517_area_visivel_fracionaria_encosta_nas_bordas_sem_folga_de_arredondamento() -> void:
	var fracionarias: Array[Rect2] = [Rect2(0, 0, 599.5, 270), Rect2(0, 0, 599.5, 270.5), _areas()["1601x721"]]
	for visivel: Rect2 in fracionarias:
		var hud: Dictionary = Ringue.layout_hud(visivel, _insets(0, 0, 0, 0))
		var pausa: Rect2 = hud["pausa"]
		var tempo: Rect2 = hud["tempo"]
		var apostas: Vector2 = hud["apostas"]
		var rotulo: String = str(visivel)
		assert_eq(visivel.end.x - pausa.end.x, 4.0, "C517 %s: pausa a exatos 4 px da borda direita (sem vao de 1 px)" % rotulo)
		assert_eq(apostas.x - visivel.position.x, 4.0, "C517 %s: Apostas a exatos 4 px da borda esquerda" % rotulo)
		assert_eq(apostas.y - visivel.position.y, 4.0, "C517 %s: Apostas a exatos 4 px do topo" % rotulo)
		assert_eq(pausa.position.x - tempo.end.x, 4.0, "C517 %s: vao exato de 4 px entre Tempo e pausa" % rotulo)
		var apostas_rect: Rect2 = Rect2(apostas, Vector2(96, 58))
		for caixa: Rect2 in [apostas_rect, tempo, pausa]:
			assert_true(visivel.encloses(caixa), "C517 %s: %s inteira dentro da area visivel" % [rotulo, caixa])


# T7b.corr1 (06-review Critico #1): o HUD mede o inset da borda da area visivel; os controles seguem com o do quadro.
const JANELA_LARGA: Vector2 = Vector2(3202, 1442)


# GameState real com as duas fontes calculadas pela conversao REAL (seguro fisico -> insets), como em producao
func _estado_com_seguro(variante: MundoSubViewport.Variante, seguro: Rect2) -> Node:
	var estado: Node = load("res://GameState.gd").new()
	add_child_autofree(estado)
	var quadro: Vector2 = Quadro.logico()
	estado.fonte_safe_insets = func() -> Dictionary: return SafeAreaFonte.insets_para(variante, JANELA_LARGA, seguro, quadro)
	estado.fonte_safe_insets_hud = func() -> Dictionary: return SafeAreaFonte.insets_hud_para(variante, JANELA_LARGA, seguro, quadro)
	estado.recalcular_safe_area()
	return estado


# x fisico (px da janela) de uma coordenada logica da area visivel sob A: a area (599 de largura) fica centrada na janela
func _x_fisico_sob_a(x_logico: float) -> float:
	var quadro: Vector2 = Quadro.logico()
	var fator: float = SafeAreaFonte.fator_efetivo(MundoSubViewport.Variante.A, JANELA_LARGA, quadro)
	var visivel: Rect2 = Quadro.area_visivel_de(JANELA_LARGA, quadro)
	return (JANELA_LARGA.x - visivel.size.x * fator) / 2.0 + x_logico * fator


func _visivel_larga() -> Rect2:
	return Quadro.area_visivel_de(JANELA_LARGA, Quadro.logico())


func test_T7b_corr1_apostas_fica_fora_da_zona_insegura_esquerda_em_3202x1442() -> void:
	var estado: Node = _estado_com_seguro(MundoSubViewport.Variante.A, Rect2(400, 0, 3202 - 400, 1442))
	var hud: Dictionary = Ringue.layout_hud(_visivel_larga(), Ringue.insets_do_hud(estado.safe_insets))
	var fator: float = SafeAreaFonte.fator_efetivo(MundoSubViewport.Variante.A, JANELA_LARGA, Quadro.logico())
	assert_gte((hud["apostas"] as Vector2).x * fator, 400.0, "T7b.corr1 Apostas (x logico x fator) nao entra nos 400 px inseguros")
	assert_gte(_x_fisico_sob_a((hud["apostas"] as Vector2).x), 400.0, "T7b.corr1 Apostas x fisico >= borda do seguro (400)")


func test_T7b_corr1_pausa_fica_fora_da_zona_insegura_direita_em_3202x1442() -> void:
	var estado: Node = _estado_com_seguro(MundoSubViewport.Variante.A, Rect2(0, 0, 3202 - 400, 1442))
	var hud: Dictionary = Ringue.layout_hud(_visivel_larga(), Ringue.insets_do_hud(estado.safe_insets))
	assert_lte(_x_fisico_sob_a((hud["pausa"] as Rect2).end.x), 3202.0 - 400.0, "T7b.corr1 borda direita da pausa x fisico <= 3202 - 400")


func test_T7b_corr1_sob_b_e_off_o_hud_usa_o_inset_quadro_relativo_de_sempre() -> void:
	var seguro: Rect2 = Rect2(400, 30, 3202 - 800, 1442 - 50)
	for variante: MundoSubViewport.Variante in [MundoSubViewport.Variante.B, MundoSubViewport.Variante.OFF]:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		var estado: Node = _estado_com_seguro(variante, seguro)
		assert_false(estado.safe_insets.has("hud"), "T7b.corr1 %s: sem chave hud, o HUD usa o inset de sempre" % rotulo)
		assert_eq(Ringue.insets_do_hud(estado.safe_insets), estado.safe_insets, "T7b.corr1 %s: HUD = inset quadro-relativo" % rotulo)
		assert_eq(estado.safe_insets, SafeAreaFonte.insets_para(variante, JANELA_LARGA, seguro, Quadro.logico()), "T7b.corr1 %s: igual ao de hoje" % rotulo)


func test_T7b_corr1_override_entrega_o_mesmo_dicionario_ao_hud_e_aos_controles() -> void:
	var override: Dictionary = {"esq": 24, "topo": 6, "dir": 24, "base": 12}
	var estado: Node = load("res://GameState.gd").new()
	add_child_autofree(estado)
	estado.fonte_safe_insets = func() -> Dictionary: return override.duplicate()
	estado.recalcular_safe_area()
	assert_eq(estado.safe_insets, override, "T7b.corr1 override: um dicionario so (sem chave hud)")
	assert_eq(Ringue.insets_do_hud(estado.safe_insets), override, "T7b.corr1 override: o HUD recebe o mesmo dicionario dos controles")
	var base: Dictionary = Ringue.layout_hud(_visivel_larga(), SafeArea.zerados())
	var movido: Dictionary = Ringue.layout_hud(_visivel_larga(), Ringue.insets_do_hud(estado.safe_insets))
	assert_eq((movido["apostas"] as Vector2) - (base["apostas"] as Vector2), Vector2(24, 6), "T7b.corr1 override: mover o inset move Apostas pelo mesmo valor")


func test_T7b_corr1_controles_seguem_com_o_inset_quadro_relativo_em_3202x1442() -> void:
	var seguro: Rect2 = Rect2(400, 30, 3202 - 800, 1442 - 50)
	var estado: Node = _estado_com_seguro(MundoSubViewport.Variante.A, seguro)
	assert_eq(estado.safe_insets["esq"], 16, "T7b.corr1 controles: esq quadro-relativo (C510) segue 16")
	assert_eq(estado.safe_insets["topo"], 6, "T7b.corr1 controles: topo quadro-relativo segue 6")
	assert_gt(int((estado.safe_insets["hud"] as Dictionary)["esq"]), 16, "T7b.corr1 o HUD tem um inset proprio, maior (area visivel)")
	var ringue: Ringue = _ringue(estado.safe_insets)
	# f856 T4 (C2350): `area_segura_em` espera inset medido da borda da janela; os do quadro (folga ja descontada) descontariam 2x
	assert_eq(ringue.controles._insets, estado.safe_insets["hud"], "T7b.corr1 ControlesToque recebe o inset da janela (chave hud), sem desconto duplo da folga")


func test_C508_ringue_sem_base_do_tscn_e_sem_literal_de_px_legado() -> void:
	var fonte: String = FileAccess.get_file_as_string(FONTE_RINGUE)
	assert_ne(fonte, "", "C508 fixture: Ringue.gd lido")
	for proibido: String in ["_base_tempo", "_base_apostas", "Vector2(24, 4", "Vector2(196, 4", "Vector2(172, 10", "24, 4)", "196, 4)", "172, 10)"]:
		assert_false(fonte.contains(proibido), "C508 Ringue.gd nao tem '%s'" % proibido)
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	var nomes: Array[String] = []
	for propriedade: Dictionary in ringue.get_property_list():
		nomes.append(str(propriedade["name"]))
	assert_false(nomes.has("_base_tempo"), "C508 Ringue nao tem _base_tempo")
	assert_false(nomes.has("_base_apostas"), "C508 Ringue nao tem _base_apostas")
