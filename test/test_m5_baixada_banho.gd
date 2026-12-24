extends GutTest

# M5: o banho de areia abre com o Maneka, rende Conexao por dia e tira o galo do trabalho.

var _estado: Dictionary = {}


func before_each() -> void:
	_estado = {
		"caminho": Dados.caminho_save, "galos": Dados.galos.duplicate(), "vencidas": Dados.lutas_vencidas.duplicate(),
		"granja": Dados.granja.duplicate(true),
	}
	Dados.caminho_save = "user://test_m5_banho.json"
	Dados.galos.clear()
	Dados.galos.append(GaloManager.get_galo_por_raca("Brahma"))
	Dados.galos.append(GaloManager.get_galo_por_raca("Leghorn"))
	Dados.lutas_vencidas = PackedStringArray()
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)


func after_each() -> void:
	Dados.galos.clear()
	Dados.galos.append_array(_estado["galos"])
	Dados.lutas_vencidas = _estado["vencidas"]
	Dados.granja = _estado["granja"]
	Dados.caminho_save = _estado["caminho"]


func test_so_abre_depois_do_maneka() -> void:
	assert_true(Dados.banho_aberto())
	Dados.lutas_vencidas = PackedStringArray(["beco_tiao"])
	assert_false(Dados.banho_aberto())


func test_descansar_rende_um_ponto_por_dia() -> void:
	var galo: Galo = Dados.galos[0]
	var antes: int = galo.conexao
	assert_eq(Dados.descansa(galo), "")
	assert_true(galo.no_banho())
	assert_eq(Dados.conclui_banho().size(), 0, "no mesmo dia nada muda")
	galo.banho_dia -= 3
	assert_eq(Dados.conclui_banho().size(), 1)
	assert_eq(galo.conexao, antes + 3)
	galo.banho_dia -= 100
	Dados.conclui_banho()
	assert_eq(galo.conexao, antes + 3 + Dados.DIAS_DE_BANHO_ACUMULADOS, "o acumulo tem teto")


func test_so_cabe_um_e_ele_nao_trabalha() -> void:
	assert_eq(Dados.descansa(Dados.galos[0]), "")
	assert_eq(Dados.descansa(Dados.galos[1]), Dados.MOTIVO_BANHO_CHEIO)
	assert_eq(Dados.galos_nos_lotes(), 1)
	assert_eq(Dados.motivo_para_nao_treinar(Dados.galos[0], Treino.FORCA), Dados.MOTIVO_NO_BANHO)
	Dados.levanta(Dados.galos[0])
	assert_false(Dados.galos[0].no_banho())


func test_o_descanso_vai_e_volta_no_save() -> void:
	Dados.galos[0].banho_dia = 20000
	var salvo: Dictionary = SaveUsuario.para_dicionario(0.0, Dados.galos, 0)
	var lido: Dictionary = SaveUsuario.de_dicionario(salvo)
	assert_eq((lido["galos"][0] as Galo).banho_dia, 20000)
	assert_eq((lido["galos"][1] as Galo).banho_dia, -1)
