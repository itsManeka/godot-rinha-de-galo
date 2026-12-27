extends GutTest

# f975 T3: o ovo ganho numa vitoria de campanha nao cruza nada da tela de resultado. Luta real do catalogo da campanha
# com `premio_ovo` (o fluxo de `_conclui_campanha` monta o rotulo), retangulos reais dos nos depois de um quadro e
# vizinhos colhidos da arvore da cena. Relogio e save proprios; `Dados` e `Global` voltam ao estado de antes.

const LUTA_CONCLUIDA := preload("res://menus/LutaConcluida.gd")
const CENA_RESULTADO: String = "res://menus/LutaConcluida.tscn"
const CAMINHO: String = "user://t_f975_faixa_ovo.json"
const QUADRO: Rect2 = Rect2(0.0, 0.0, 480.0, 270.0)
const APOSTA: float = 80.0
## Nos de decoracao da cena inteira: fundo e cenario cobrem o quadro, nao sao vizinhos de layout.
const FUNDOS: Array[String] = ["Fundo", "Cenario"]
## Nos que o layout do ovo precisa achar na cena (faixa de vitoria, placa central, resumo, saldo, detalhe, botao).
const PRINCIPAIS: Array[String] = ["Faixa", "Placa", "Saldo", "Detalhe", "Ganhos", "GanhosValor", "VoltarMenu"]
const FEITOS: Dictionary = {"duracao": 42.0, "pesados": 2, "esquivas": 3, "virada": true}

var _caminho_anterior: String = ""
var _tipo_anterior: Variant = null
var _luta_anterior: Variant = null
var _feitos_anteriores: Dictionary = {}
var _galo_anterior: Variant = null
var _cena: Control = null
var _vp: SubViewport = null
var _destinos: Array[String] = []


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	if FileAccess.file_exists(CAMINHO):
		DirAccess.remove_absolute(CAMINHO)
	Dados.caminho_save = CAMINHO
	Dados.relogio = func() -> int: return 2_000_000
	Dados._estado_inicial()
	_tipo_anterior = Global.tipo_luta_iniciado
	_luta_anterior = Global.luta_campanha
	_feitos_anteriores = Global.feitos_luta
	_galo_anterior = Global.galo_selecionado
	_destinos = []
	_vp = SubViewport.new()
	_vp.size = Quadro.tamanho()
	add_child_autofree(_vp)


func after_each() -> void:
	Dados.relogio = Callable()
	Dados._estado_inicial()
	Dados.caminho_save = _caminho_anterior
	Global.tipo_luta_iniciado = _tipo_anterior
	Global.luta_campanha = _luta_anterior as LutaDef
	Global.feitos_luta = _feitos_anteriores
	Global.galo_selecionado = _galo_anterior as Galo
	if FileAccess.file_exists(CAMINHO):
		DirAccess.remove_absolute(CAMINHO)


func _galo() -> Galo:
	var galo: Galo = Galo.new()
	galo.raca = "Índio Combatente"
	galo.temperamento = "veloz"
	return galo


func _lutas_do_catalogo() -> Array[LutaDef]:
	var lutas: Array[LutaDef] = []
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		lutas.append_array(bairro.lutas)
	return lutas


## Vitoria de campanha com `luta`: a tela de resultado real, com o save de teste e a troca de cena espiada.
func _abre_vitoria(luta: LutaDef) -> void:
	if _cena != null:
		_vp.remove_child(_cena)
		_cena.free()
		_cena = null
	# Cada luta vence de novo: a vitoria so entrega o premio na primeira vez (`lutas_vencidas`)
	Dados._estado_inicial()
	Global.luta_campanha = luta
	Global.set_tipo_luta_iniciado(Global.tipo_luta.CAMPANHA)
	Global.set_dados_luta(Global.resultado.GANHOU, APOSTA)
	Global.feitos_luta = FEITOS.duplicate()
	Global.set_galo_selecionado(_galo())
	_cena = (load(CENA_RESULTADO) as PackedScene).instantiate() as Control
	_cena.set("trocar_cena", func(destino: String) -> void: _destinos.append(destino))
	_vp.add_child(_cena)
	await wait_process_frames(2)


## Nos Control visiveis da cena do resultado, exceto o fundo, o proprio ovo e os nos sem area.
func _vizinhos() -> Array[Control]:
	var achados: Array[Control] = []
	_coleta(_cena, achados)
	var vizinhos: Array[Control] = []
	for no: Control in achados:
		if no.name in FUNDOS or no.name == "Ovo" or no.name == "OvoIcone":
			continue
		if not no.is_visible_in_tree() or no.size.x <= 0.0 or no.size.y <= 0.0:
			continue
		vizinhos.append(no)
	return vizinhos


func _coleta(no: Node, achados: Array[Control]) -> void:
	for filho: Node in no.get_children():
		if filho is Control:
			achados.append(filho as Control)
		_coleta(filho, achados)


func _nomes(vizinhos: Array[Control]) -> PackedStringArray:
	var nomes: PackedStringArray = []
	for no: Control in vizinhos:
		nomes.append(str(no.name))
	return nomes


func test_C2431_ovo_de_cada_luta_com_premio_nao_cruza_nada_e_cabe_no_quadro() -> void:
	var com_ovo: Array[LutaDef] = []
	for luta: LutaDef in _lutas_do_catalogo():
		if luta.premio_ovo != "":
			com_ovo.append(luta)
	assert_gt(com_ovo.size(), 0, "fixture: o catalogo tem lutas com premio_ovo")
	for luta: LutaDef in com_ovo:
		await _abre_vitoria(luta)
		var id: String = luta.premio_ovo
		var rotulo: Label = _cena.get_node_or_null("Ovo") as Label
		var icone: TextureRect = _cena.get_node_or_null("OvoIcone") as TextureRect
		assert_not_null(rotulo, "%s: o rotulo do ovo existe" % id)
		assert_not_null(icone, "%s: o icone do ovo existe" % id)
		if rotulo == null or icone == null:
			continue
		var vizinhos: Array[Control] = _vizinhos()
		var nomes: PackedStringArray = _nomes(vizinhos)
		for principal: String in PRINCIPAIS:
			assert_true(nomes.has(principal), "%s: o vizinho principal %s foi achado na cena" % [id, principal])
		var r_rotulo: Rect2 = rotulo.get_global_rect()
		var r_icone: Rect2 = icone.get_global_rect()
		assert_true(QUADRO.encloses(r_rotulo), "%s: o rotulo %s cabe no quadro" % [id, r_rotulo])
		assert_true(QUADRO.encloses(r_icone), "%s: o icone %s cabe no quadro" % [id, r_icone])
		assert_false(r_rotulo.intersects(r_icone), "%s: rotulo e icone nao se cruzam" % id)
		for no: Control in vizinhos:
			var r_no: Rect2 = no.get_global_rect()
			assert_false(r_rotulo.intersects(r_no), "%s: o rotulo %s nao cruza %s" % [id, r_rotulo, no.name])
			assert_false(r_icone.intersects(r_no), "%s: o icone %s nao cruza %s" % [id, r_icone, no.name])
		assert_true(rotulo.get_line_count() <= 2, "%s: o rotulo tem no maximo 2 linhas" % id)
		assert_true(rotulo.size.x <= LUTA_CONCLUIDA.AREA_OVO.size.x, "%s: o rotulo nao passa da largura de AREA_OVO" % id)
		assert_true(rotulo.size.y <= LUTA_CONCLUIDA.AREA_OVO.size.y, "%s: o rotulo nao passa da altura de AREA_OVO" % id)


func test_vitoria_sem_ovo_nao_cria_rotulo_nem_icone() -> void:
	var sem_ovo: Array[LutaDef] = []
	for luta: LutaDef in _lutas_do_catalogo():
		if luta.premio_ovo == "":
			sem_ovo.append(luta)
	assert_gt(sem_ovo.size(), 0, "fixture: o catalogo tem lutas sem premio_ovo")
	await _abre_vitoria(sem_ovo[0])
	assert_null(_cena.get_node_or_null("Ovo"), "sem premio_ovo, nao ha rotulo do ovo")
	assert_null(_cena.get_node_or_null("OvoIcone"), "sem premio_ovo, nao ha icone do ovo")
