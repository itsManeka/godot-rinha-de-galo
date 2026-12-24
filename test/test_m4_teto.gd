extends GutTest

# M4: o teto de estrutura segue a fase alcancada (design 7.2); o treino e por galo, nao por raca.

const CAMINHO: String = "user://t_m4_teto.json"
const AGORA: int = 100000
const INDIO: String = "Índio Combatente"

var _antes: Dictionary = {}


func before_each() -> void:
	_antes = {
		"caminho": Dados.caminho_save, "relogio": Dados.relogio, "galos": Dados.galos.duplicate(),
		"granja": Dados.granja.duplicate(true), "vencidas": Dados.lutas_vencidas.duplicate(),
		"passadas": Dados.lutas_passadas.duplicate(), "vistas": Dados.introducoes_vistas.duplicate(),
		"dinheiro": Dados.dinheiro, "fama": Dados.fama,
		"tipo": Global.get_tipo_luta_iniciado(), "luta": Global.luta_campanha,
		"sel": Global.get_galo_selecionado(), "inimigo": Global.get_galo_inimigo(), "nivel": Global.nivel_ia,
	}
	Dados.relogio = func() -> int: return AGORA
	Dados.caminho_save = CAMINHO
	_apaga()
	Dados.apaga_progresso()


func after_each() -> void:
	Dados.caminho_save = _antes["caminho"]
	Dados.relogio = _antes["relogio"]
	Dados.galos.clear()
	Dados.galos.append_array(_antes["galos"] as Array)
	Dados.granja = _antes["granja"]
	Dados.lutas_vencidas = _antes["vencidas"]
	Dados.lutas_passadas = _antes["passadas"]
	Dados.introducoes_vistas = _antes["vistas"]
	Dados.dinheiro = _antes["dinheiro"]
	Dados.fama = _antes["fama"]
	Global.set_tipo_luta_iniciado(_antes["tipo"])
	Global.luta_campanha = _antes["luta"]
	Global.set_galo_selecionado(_antes["sel"])
	Global.set_galo_inimigo(_antes["inimigo"])
	Global.nivel_ia = _antes["nivel"]
	_apaga()


func _apaga() -> void:
	for c: String in [CAMINHO, CAMINHO + ".tmp"]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(c)


# Progresso de quem chegou na fase `id`: as anteriores vencidas e a introducao dela vista
func _chega_em(id: String) -> void:
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		if bairro.id == id:
			break
		Dados.introducoes_vistas.append(bairro.id)
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)
	Dados.introducoes_vistas.append(id)


func _paiol() -> EstruturaDef:
	for def: EstruturaDef in EstruturaDef.catalogo():
		if def.id == EstruturaDef.PAIOL:
			return def
	return null


func test_teto_do_design_por_fase() -> void:
	for par: Array in [[2, 1], [3, 2], [5, 3], [6, 4], [7, 5]]:
		assert_eq(GranjaRegras.teto_da_fase(par[0]), par[1], "fase %d" % par[0])


func test_teto_acompanha_a_fase_alcancada() -> void:
	_chega_em("granja_lenora")
	assert_eq(Dados.teto_de_estrutura(), 1, "fase 2")
	Dados.lutas_vencidas.clear()
	Dados.introducoes_vistas.clear()
	_chega_em("vila_pintinho")
	assert_eq(Dados.teto_de_estrutura(), 2, "fase 3")


func test_na_fase_2_o_nivel_2_espera_a_fase_3() -> void:
	_chega_em("granja_lenora")
	Dados.granja["niveis"][EstruturaDef.PAIOL] = 1
	Dados.granja["milho"] = 999.0
	Dados.dinheiro = 9999.0
	Dados.fama = 99
	assert_eq(Dados.melhora_estrutura(_paiol()), GranjaRegras.MOTIVO_CLASSE % 2)
	assert_eq(GranjaRegras.nivel(Dados.granja, EstruturaDef.PAIOL), 1)


func test_save_antigo_acima_do_teto_nao_rebaixa_nem_sobe() -> void:
	_chega_em("granja_lenora")
	Dados.granja["niveis"][EstruturaDef.PAIOL] = 3
	Dados.granja["milho"] = 999.0
	Dados.dinheiro = 9999.0
	Dados.fama = 99
	Dados.salva()
	var lido: Dictionary = SaveUsuario.bloco(CAMINHO, Dados.BLOCO_GRANJA)
	var reaberta: Dictionary = GranjaRegras.de_dicionario(lido, EstruturaDef.catalogo(), AGORA)
	assert_eq(GranjaRegras.nivel(reaberta, EstruturaDef.PAIOL), 3, "o save antigo fica como estava")
	assert_eq(Dados.melhora_estrutura(_paiol()), GranjaRegras.MOTIVO_CLASSE % 4, "so nao sobe")
	assert_eq(GranjaRegras.nivel(Dados.granja, EstruturaDef.PAIOL), 3)


func test_treino_e_do_galo_nao_da_raca_e_quem_treina_luta() -> void:
	_chega_em("vila_pintinho")
	Dados.galos.clear()
	Dados.galos.append(GaloManager.get_galo_por_raca(INDIO))
	Dados.galos.append(GaloManager.get_galo_por_raca(INDIO))
	Dados.granja["niveis"][EstruturaDef.PAIOL] = 2
	Dados.granja["milho"] = 300.0
	Dados.dinheiro = 9999.0
	var segundo: Galo = Dados.galos[1]
	assert_eq(Dados.treina(segundo, Treino.FORCA), "")
	assert_true(Treino.treinando(segundo, AGORA))
	assert_false(Treino.treinando(Dados.galos[0], AGORA), "o primeiro da mesma raca segue livre")
	assert_eq(TerreiroCena.em_treino(Dados.galos, AGORA), PackedStringArray([INDIO + "#2"]))
	var estado: Dictionary = SaveUsuario.le(CAMINHO)
	var lidos: Array = estado["galos"]
	assert_eq((lidos[0] as Galo).treinando, Dados.galos[0].treinando)
	assert_eq((lidos[1] as Galo).treinando, Treino.FORCA)

	# Rua: o galo em treino entra no ringue
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_galo_inimigo(GaloManager.get_galo_por_raca("Rhode Island Red"))
	var selecao: Control = (load("res://menus/SelecionarGalo.tscn") as PackedScene).instantiate() as Control
	add_child_autofree(selecao)
	selecao.galo_selecionado = segundo
	assert_eq(selecao.prepara_batalha(), "res://Ringue.tscn")
	assert_eq(Global.get_galo_selecionado(), segundo)

	# Campanha: idem
	var luta: LutaDef = CampanhaDef.padrao().bairros[0].lutas[0]
	Global.prepara_luta_campanha(luta)
	selecao.galo_selecionado = segundo
	assert_ne(selecao.prepara_batalha(), null)
	assert_eq(Global.get_galo_selecionado(), segundo)
