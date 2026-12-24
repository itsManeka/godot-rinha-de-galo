extends GutTest

# M1 (roteiro novo): tela da campanha (`CampanhaTela`): cartaz antes do mapa, mapa depois, estados das marcas, a luta de
# cada fase, o painel da Cidade e o pulo da selecao de galo. Progresso semeado por `TelaDebug._semear_campanha`, como o
# debug faz. Save isolado; estado de Dados e Global restaurado no after_each.

const TELA := preload("res://campanha/CampanhaTela.gd")
const CENA_TELA: String = "res://campanha/CampanhaTela.tscn"
const CAMINHO: String = "user://t_m1_campanha_tela.json"

var _caminho_anterior: String = ""
var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _vencidas: PackedStringArray = []
var _passadas: PackedStringArray = []
var _vistas: PackedStringArray = []
var _ovos: PackedStringArray = []
var _derrotas: Dictionary = {}
var _prologo: bool = false
var _granja: Dictionary = {}
var _luta_campanha_anterior: LutaDef = null
var _tipo_anterior: Variant = null
var _cenas: Array[String] = []


func before_each() -> void:
	_caminho_anterior = Dados.caminho_save
	_dinheiro = Dados.dinheiro
	_galos.clear()
	_galos.append_array(Dados.galos)
	_vencidas = Dados.lutas_vencidas.duplicate()
	_passadas = Dados.lutas_passadas.duplicate()
	_vistas = Dados.introducoes_vistas.duplicate()
	_ovos = Dados.ovos.duplicate()
	_derrotas = Dados.derrotas_seguidas.duplicate(true)
	_prologo = Dados.prologo_visto
	_granja = Dados.granja.duplicate(true)
	_luta_campanha_anterior = Global.luta_campanha
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_cenas.clear()
	Dados.caminho_save = CAMINHO
	_apaga_arquivo()
	Dados.apaga_progresso()


func after_each() -> void:
	Dados.caminho_save = _caminho_anterior
	Dados.dinheiro = _dinheiro
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Dados.lutas_vencidas = _vencidas
	Dados.lutas_passadas = _passadas
	Dados.introducoes_vistas = _vistas
	Dados.ovos = _ovos
	Dados.derrotas_seguidas = _derrotas
	Dados.prologo_visto = _prologo
	Dados.granja = _granja
	Global.luta_campanha = _luta_campanha_anterior
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	_apaga_arquivo()


func _apaga_arquivo() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


func _registra_cena(cena: String) -> void:
	_cenas.append(cena)


## Semeia o progresso como o debug faz e monta a tela (o `trocar_cena` vai para `_cenas`).
func _monta(fase: String, inclusive: bool) -> Control:
	TelaDebug._semear_campanha(fase, inclusive)
	var cena: PackedScene = load(CENA_TELA) as PackedScene
	var tela: Control = cena.instantiate() as Control
	tela.trocar_cena = Callable(self, "_registra_cena")
	add_child_autofree(tela)
	return tela


func _bairro(id_bairro: String) -> BairroDef:
	return Campanha.bairro_por_id(CampanhaDef.padrao(), id_bairro)


func _id_luta(luta: LutaDef) -> String:
	return "" if luta == null else luta.id


func _id_bairro(bairro: BairroDef) -> String:
	return "" if bairro == null else bairro.id


func test_modo_cartaz_antes_do_mapa_mostra_a_fase_em_curso() -> void:
	var tela: Control = _monta("sarjeta", false)
	assert_true(tela.get("modo_cartaz"), "sem a granja: cartaz")
	assert_eq(_id_bairro(tela.get("bairro")), "sarjeta", "o cartao mostra a fase em curso")
	assert_eq(_id_luta(tela.get("luta")), "sarjeta_latinha", "a proxima luta da fase")
	var marcadores: Array = tela.get("marcadores")
	assert_eq(marcadores.size(), 6, "uma marca por luta da Sarjeta")
	assert_eq(marcadores[0]["estado"], TELA.ESTADO_ATUAL, "primeira marca: a atual")
	assert_eq(marcadores[1]["estado"], TELA.ESTADO_TRANCADO, "as seguintes: trancadas")


func test_modo_mapa_depois_de_fechar_a_granja() -> void:
	var tela: Control = _monta("granja_lenora", true)
	assert_false(tela.get("modo_cartaz"), "com a granja: mapa")
	var marcadores: Array = tela.get("marcadores")
	assert_eq(marcadores.size(), 7, "um marcador por ponto do mapa")
	assert_eq(_id_bairro(tela.get("bairro")), "vila_pintinho", "a fase em curso agora e a Vila")
	assert_eq(_id_luta(tela.get("luta")), "vila_seu_ze", "a proxima luta e a primeira da Vila")
	assert_eq(_cenas.size(), 0, "montar a tela nao troca de cena")


func test_estados_das_lutas_marcam_vencida_atual_e_trancada() -> void:
	var sarjeta: BairroDef = _bairro("sarjeta")
	assert_eq(
		TELA.estados_das_lutas(sarjeta, PackedStringArray(["sarjeta_latinha"])),
		PackedStringArray([TELA.ESTADO_VENCIDO, TELA.ESTADO_ATUAL, TELA.ESTADO_TRANCADO, TELA.ESTADO_TRANCADO, TELA.ESTADO_TRANCADO, TELA.ESTADO_TRANCADO]),
		"uma vencida, a proxima atual, as demais trancadas"
	)
	assert_eq(
		TELA.estados_das_lutas(sarjeta, PackedStringArray()),
		PackedStringArray([TELA.ESTADO_ATUAL, TELA.ESTADO_TRANCADO, TELA.ESTADO_TRANCADO, TELA.ESTADO_TRANCADO, TELA.ESTADO_TRANCADO, TELA.ESTADO_TRANCADO]),
		"nada feito: so a primeira e atual"
	)
	var todas: PackedStringArray = []
	for luta: LutaDef in sarjeta.lutas:
		todas.append(luta.id)
	var estados: PackedStringArray = TELA.estados_das_lutas(sarjeta, todas)
	assert_eq(estados.count(TELA.ESTADO_VENCIDO), 6, "todas feitas: todas vencidas, nenhuma atual")


func test_luta_da_fase_e_a_proxima_da_historia_ou_a_revanche() -> void:
	var c: CampanhaDef = CampanhaDef.padrao()
	var beco: BairroDef = _bairro("beco")
	var sarjeta: BairroDef = _bairro("sarjeta")
	assert_eq(
		_id_luta(TELA.luta_da_fase(c, sarjeta, PackedStringArray(["beco_tiao"]), PackedStringArray(["beco_tiao"]))),
		"sarjeta_latinha",
		"a proxima da historia, se e da fase"
	)
	assert_eq(
		_id_luta(TELA.luta_da_fase(c, beco, PackedStringArray(), PackedStringArray(["beco_tiao"]))),
		"beco_tiao",
		"luta passada da fase: revanche (a primeira ainda nao vencida)"
	)
	assert_eq(
		_id_luta(TELA.luta_da_fase(c, beco, PackedStringArray(["beco_tiao"]), PackedStringArray(["beco_tiao"]))),
		"",
		"fase toda vencida e a historia em outra fase: nenhuma luta"
	)


func test_bairro_do_ponto_e_estado_do_marcador_seguem_o_mapa() -> void:
	var c: CampanhaDef = CampanhaDef.padrao()
	assert_eq(_id_bairro(TELA.bairro_do_ponto(c, 0)), "sarjeta", "ponto 0: a Sarjeta")
	assert_eq(_id_bairro(TELA.bairro_do_ponto(c, 2)), "vila_pintinho", "ponto 2: a Vila")
	assert_eq(_id_bairro(TELA.bairro_do_ponto(c, 3)), "centrao", "ponto 3: o Centrao")
	assert_eq(_id_bairro(TELA.bairro_do_ponto(c, 4)), "estrada_velha", "ponto 4: a Estrada Velha")
	assert_eq(_id_bairro(TELA.bairro_do_ponto(c, 5)), "baixada_metal", "ponto 5: a Baixada do Metal")
	assert_eq(_id_bairro(TELA.bairro_do_ponto(c, 6)), "arena_alpha_zero", "ponto 6: a Arena")
	assert_null(TELA.bairro_do_ponto(c, 99), "indice fora do mapa: nenhuma fase")
	assert_eq(TELA.estado_do_marcador(c, 0, PackedStringArray()), TELA.ESTADO_TRANCADO, "Sarjeta sem a Copa Beco: trancada")
	assert_eq(TELA.estado_do_marcador(c, 0, PackedStringArray(["beco_tiao"])), TELA.ESTADO_ATUAL, "beco vencido: Sarjeta atual")
	assert_eq(TELA.estado_do_marcador(c, 3, PackedStringArray()), TELA.ESTADO_TRANCADO, "ponto sem fase: trancado")


func test_cidade_tem_loja_e_luta_de_rua_e_fliperama_so_depois_do_wendel() -> void:
	var tela: Control = _monta("granja_lenora", true)
	var painel: Control = tela.get("painel_cidade") as Control
	assert_not_null(painel.get_node_or_null("Loja"), "a Cidade tem a Loja")
	assert_not_null(painel.get_node_or_null("LutaDeRua"), "a Cidade tem a luta de rua")
	assert_null(painel.get_node_or_null("Fliperama"), "sem o Wendel: sem fliperama")
	var com_wendel: Control = _monta("vila_pintinho", true)
	var painel_wendel: Control = com_wendel.get("painel_cidade") as Control
	assert_not_null(painel_wendel.get_node_or_null("Fliperama"), "com o Wendel vencido: fliperama aparece")


func test_ao_lutar_com_galo_unico_pula_a_selecao() -> void:
	var tela: Control = _monta("sarjeta", false)
	assert_eq(Dados.galos.size(), 1, "premissa: um galo so")
	tela.call("_ao_lutar")
	assert_eq(_cenas.size(), 1, "uma troca de cena")
	assert_ne(_cenas[0], Global.CENA_SELECAO, "galo unico: nao vai para a selecao")
	assert_eq(_id_luta(Global.luta_campanha), "sarjeta_latinha", "a luta da fase foi preparada")


func test_ao_lutar_com_plantel_abre_a_selecao() -> void:
	Dados.galos.append(GaloManager.get_galo_por_raca("Rhode Island Red"))
	var tela: Control = _monta("sarjeta", false)
	assert_eq(Dados.galos.size(), 2, "premissa: dois galos")
	tela.call("_ao_lutar")
	assert_eq(_cenas.size(), 1, "uma troca de cena")
	assert_eq(_cenas[0], Global.CENA_SELECAO, "dois galos e nenhum obrigatorio: escolhe na selecao")
