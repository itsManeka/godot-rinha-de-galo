extends GutTest

# HUD da luta (Apostas e Tempo) dentro da safe area (f683 T4). Valores esperados literais, vindos do .tscn (f855 T5: o HUD
# segue no mesmo lugar da tela, agora na posicao da cena e nao deslocado pela camera = posicao de antes + (80,45)):
# Apostas em (104,49) (placa 92x46, hud.yaml f770), Tempo em (276,49) (placa 44x40); a pausa 24x24 fica na base fixa x 412,
# sem depender do Tempo.

const CENA_RINGUE := "res://Ringue.tscn"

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


func test_C208_insets_zero_deixa_o_hud_onde_o_tscn_o_poe() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	assert_eq(ringue.aposta.position, Vector2(104, 49), "C208 Apostas na posicao do .tscn com insets 0")
	assert_eq(ringue.label_tempo.position, Vector2(276, 49), "C208 Tempo na posicao do .tscn com insets 0")


func test_C209_insets_laterais_levam_o_hud_para_dentro_da_area_segura() -> void:
	var ringue: Ringue = _ringue(_insets(24, 0, 24, 12))
	assert_gte(ringue.aposta.position.x, 104.0, "C209 Apostas com x >= 104 (24 + 80)")
	assert_lte(ringue.label_tempo.position.x + ringue.label_tempo.size.x, 376.0, "C209 borda direita do Tempo <= 376 (296 + 80)")


func test_C210_inset_de_topo_desloca_so_em_y_e_o_de_base_nao_move_nada() -> void:
	var ringue: Ringue = _ringue(_insets(0, 10, 0, 0))
	assert_eq(ringue.aposta.position, Vector2(104, 59), "C210 Apostas desce 10 so em y")
	assert_eq(ringue.label_tempo.position, Vector2(276, 59), "C210 Tempo desce 10 so em y")
	ringue.aplicar_safe_area(_insets(0, 0, 0, 30))
	assert_eq(ringue.aposta.position, Vector2(104, 49), "C210 inset de base nao move Apostas")
	assert_eq(ringue.label_tempo.position, Vector2(276, 49), "C210 inset de base nao move Tempo")


func _hud_fora(ringue: Ringue, regiao: Rect2) -> bool:
	return not regiao.intersects(ringue.label_tempo.get_rect()) and not regiao.intersects(ringue.aposta.get_rect())


func test_C211_folga_da_pausa_com_insets_zero() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	var regiao: Rect2 = ringue.regiao_pausa()
	assert_eq(regiao, Rect2(412, 0, 24, 24), "C211 regiao x 412-436 (68 px da borda direita do quadro) e y 0-24")
	assert_eq(ringue.label_tempo.get_rect().end.x, 320.0, "C211 a placa do Tempo termina em x 320, a esquerda da pausa")
	assert_true(_hud_fora(ringue, regiao), "C211 nenhum no do HUD intersecta a regiao")


func test_C212_regiao_da_pausa_acompanha_so_o_inset_direito() -> void:
	var ringue: Ringue = _ringue(_insets(24, 0, 24, 12))
	var regiao: Rect2 = ringue.regiao_pausa()
	assert_eq(regiao, Rect2(388, 0, 24, 24), "C212 regiao x 388-412 e y 0-24")
	assert_true(_hud_fora(ringue, regiao), "C212 Apostas (borda direita 140) e Tempo (172-216) fora da regiao")
	ringue.aplicar_safe_area(_insets(24, 12, 24, 0))
	assert_eq(ringue.regiao_pausa(), Rect2(388, 12, 24, 24), "C212 com topo 12 a regiao vai a y 12-36")


func test_C213_mudanca_de_safe_area_depois_do_ready_reposiciona_sem_acumular() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	GameState.safe_area_mudou.emit(_insets(24, 6, 24, 0))
	assert_eq(ringue.aposta.position, Vector2(128, 55), "C213 Apostas reposicionada pelo sinal")
	assert_eq(ringue.label_tempo.position, Vector2(252, 55), "C213 Tempo reposicionado pelo sinal")
	GameState.safe_area_mudou.emit(_insets(24, 6, 24, 0))
	assert_eq(ringue.aposta.position, Vector2(128, 55), "C213 repetir o mesmo inset nao acumula")
	GameState.safe_area_mudou.emit(_insets(0, 0, 0, 0))
	assert_eq(ringue.aposta.position, Vector2(104, 49), "C213 voltar a 0 devolve Apostas")
	assert_eq(ringue.label_tempo.position, Vector2(276, 49), "C213 voltar a 0 devolve Tempo")


func test_C214_ready_com_o_game_state_do_gut_nao_quebra() -> void:
	var ringue: Ringue = _ringue(SafeArea.zerados())
	assert_true(ringue.is_inside_tree(), "C214 Ringue entrou na arvore com o GameState do GUT")
	assert_eq(ringue.aposta.position, Vector2(104, 49), "C214 insets zerados do GameState nao deslocam")
