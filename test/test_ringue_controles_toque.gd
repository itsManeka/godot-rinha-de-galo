extends GutTest

# Controles de toque instanciados no Ringue (f681 T5): posicao pelos insets da safe area, sem tocar anel, Apostas,
# Tempo nem a regiao da pausa; escondidos sem toque e sem flag (luta normal e Rei dos Galos).

const CENA_RINGUE := "res://Ringue.tscn"

var _galo_anterior: Galo = null
var _insets_anteriores: Dictionary = {}
var _tipo_luta: Variant = null
var _galo_inimigo_anterior: Galo = null


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_insets_anteriores = GameState.safe_insets
	_tipo_luta = Global.tipo_luta_iniciado
	_galo_inimigo_anterior = Global.galo_inimigo
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	ControlesToque.esquecer_toque_real()


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	GameState.safe_insets = _insets_anteriores
	Global.tipo_luta_iniciado = _tipo_luta
	Global.galo_inimigo = _galo_inimigo_anterior
	ControlesToque.esquecer_toque_real()
	randomize()


func _insets(esq: int, topo: int, dir: int, base: int) -> Dictionary:
	return {"esq": esq, "topo": topo, "dir": dir, "base": base}


func _ringue(insets: Dictionary, tipo: Variant = null) -> Ringue:
	GameState.safe_insets = insets
	if tipo != null:
		Global.set_tipo_luta_iniciado(tipo)
		Global.set_galo_inimigo(GaloManager.catalogo[0])
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func _rects_do_ringue(ringue: Ringue) -> Array[Rect2]:
	var pecas: Dictionary = ringue.controles.rects()
	var rects: Array[Rect2] = []
	for chave: String in ["stick", "ataque", "slot"]:
		rects.append(pecas[chave])
	return rects


func test_C248_insets_laterais_mantem_os_controles_na_area_segura_e_longe_do_hud() -> void:
	var ringue: Ringue = _ringue(_insets(24, 0, 24, 12))
	var seguro: Rect2 = ControlesToqueConfig.area_segura(_insets(24, 0, 24, 12))
	var regiao: Rect2 = ringue.regiao_pausa()
	var rects: Array[Rect2] = _rects_do_ringue(ringue)
	assert_eq(rects.size(), 3, "C248 stick, ataque e slot")
	for r: Rect2 in rects:
		assert_true(seguro.encloses(r), "C248 %s dentro da area segura %s" % [r, seguro])
		assert_false(ControlesToqueConfig.intersecta_anel(r), "C248 %s nao toca o anel" % r)
		assert_false(r.intersects(ringue.aposta.get_rect()), "C248 %s nao toca Apostas" % r)
		assert_false(r.intersects(ringue.label_tempo.get_rect()), "C248 %s nao toca o Tempo" % r)
		assert_false(r.intersects(regiao), "C248 %s nao toca a regiao da pausa" % r)


func test_C249_insets_recalculados_sobre_a_base_sem_acumular() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	ringue.aplicar_safe_area(_insets(24, 0, 24, 12))
	var primeira: Array[Rect2] = _rects_do_ringue(ringue)
	ringue.aplicar_safe_area(_insets(24, 0, 24, 12))
	var segunda: Array[Rect2] = _rects_do_ringue(ringue)
	for i in primeira.size():
		assert_eq(segunda[i], primeira[i], "C249 aplicar 24,0,24,12 duas vezes mantem o rect %d" % i)
	GameState.safe_area_mudou.emit(_insets(24, 0, 24, 12))
	assert_eq(_rects_do_ringue(ringue)[0], primeira[0], "C249 o sinal da safe area com o mesmo inset nao acumula")
	ringue.aplicar_safe_area(_insets(0, 0, 0, 0))
	assert_eq(
		_rects_do_ringue(ringue)[0],
		ControlesToqueConfig.rect_stick(_insets(0, 0, 0, 0)),
		"C249 voltar a 0 devolve o stick a base"
	)


func test_C250_sem_toque_e_sem_flag_os_controles_ficam_escondidos_nos_dois_tipos_de_luta() -> void:
	var normal: Ringue = _ringue(_insets(0, 0, 0, 0), Global.tipo_luta.RINHA)
	assert_false(normal.controles.visible, "C250 luta normal sem toque e sem flag: controles escondidos")
	var rei: Ringue = _ringue(_insets(0, 0, 0, 0), Global.tipo_luta.REI_DOS_GALOS)
	assert_true(rei.is_rei_dos_galos, "C250 a cena abriu como Rei dos Galos")
	assert_false(rei.controles.visible, "C250 Rei dos Galos sem toque e sem flag: controles escondidos")


func test_fim_da_luta_avisa_os_controles() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	ringue.tempo = 1
	ringue._on_timeout()
	assert_true(ringue.terminou, "a luta terminou por tempo")
	assert_false(ringue.controles._ativo, "o fim da luta desativa a camada de toque")
