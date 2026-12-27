extends GutTest

# M5: o cansaco do torneio, o corner entre as lutas, o banho de areia e o ringue da arena.

const CORNER: PackedScene = preload("res://campanha/Torneio.tscn")
const RINGUE: PackedScene = preload("res://Ringue.tscn")
const TELA: GDScript = preload("res://campanha/CampanhaTela.gd")

var _estado: Dictionary = {}


func before_each() -> void:
	_estado = {
		"caminho": Dados.caminho_save, "galos": Dados.galos.duplicate(), "vencidas": Dados.lutas_vencidas.duplicate(),
		"granja": Dados.granja.duplicate(true), "torneio": Dados.torneio.duplicate(),
		"tipo": Global.tipo_luta_iniciado, "luta": Global.luta_campanha, "selecionado": Global.galo_selecionado,
		"inimigo": Global.galo_inimigo,
	}
	Dados.caminho_save = "user://test_m5_torneio.json"
	Dados.galos.clear()
	Dados.galos.append(GaloManager.get_galo_por_raca("Brahma"))
	Dados.galos.append(GaloManager.get_galo_por_raca("Leghorn"))
	Dados.lutas_vencidas = PackedStringArray()
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		if bairro.id == "arena_alpha_zero":
			break
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)
	Dados.torneio = {}


func after_each() -> void:
	Dados.galos.clear()
	Dados.galos.append_array(_estado["galos"])
	Dados.lutas_vencidas = _estado["vencidas"]
	Dados.granja = _estado["granja"]
	Dados.torneio = _estado["torneio"]
	Dados.caminho_save = _estado["caminho"]
	Global.tipo_luta_iniciado = _estado["tipo"]
	Global.luta_campanha = _estado["luta"]
	Global.galo_selecionado = _estado["selecionado"]
	Global.galo_inimigo = _estado["inimigo"]


func _vencer_a_primeira() -> void:
	Dados.lutas_vencidas.append("arena_tiao")
	Dados.registra_luta_do_torneio(Dados.galos[0])


func test_quem_luta_cansa_e_quem_fica_descansa() -> void:
	Dados.galos[1].cansaco = 2
	Dados.registra_luta_do_torneio(Dados.galos[0])
	assert_eq(Dados.galos[0].cansaco, Cansaco.POR_LUTA)
	assert_eq(Dados.galos[1].cansaco, 1)
	for i: int in 5:
		Dados.registra_luta_do_torneio(Dados.galos[0])
	assert_eq(Dados.galos[0].cansaco, Cansaco.MAXIMO)


func test_uma_escolha_por_intervalo() -> void:
	assert_false(Dados.descansa_no_caixote(), "fora do intervalo nao ha caixote")
	_vencer_a_primeira()
	assert_true(Dados.descansa_no_caixote())
	assert_eq(Dados.galos[0].cansaco, 1)
	assert_false(Dados.descansa_no_caixote())
	assert_false(Dados.troca_no_torneio(Dados.galos[1]))
	Dados.registra_luta_do_torneio(Dados.galos[0])
	assert_true(Dados.troca_no_torneio(Dados.galos[1]))
	assert_eq(Dados.galo_do_torneio(), Dados.galos[1])
	assert_false(Dados.descansa_no_caixote(), "trocou: nao descansa")
	assert_true(Dados.troca_no_torneio(Dados.galos[0]))
	assert_eq(Dados.escolha_do_torneio(), "", "voltar a quem veio desfaz a troca")


func test_o_cansaco_e_o_intervalo_vao_para_o_save() -> void:
	_vencer_a_primeira()
	var lido: Dictionary = SaveUsuario.le(Dados.caminho_save)
	assert_eq((lido["galos"][0] as Galo).cansaco, 2)
	var bloco: Dictionary = SaveUsuario.bloco(Dados.caminho_save, Dados.BLOCO_TORNEIO)
	assert_eq(Dados.torneio_de_dicionario(bloco), Dados.torneio)
	assert_eq(Dados.torneio_de_dicionario({"veio": 1}), {})


func test_o_cansaco_tira_folego_e_o_banho_tira_o_cansaco() -> void:
	var visual_antes: bool = Lutador.sem_visual
	Lutador.sem_visual = true
	var lutador: Lutador = autofree(Lutador.new())
	lutador.configurar(Dados.galos[0], Controlador.new(), Balanceamento.padrao())
	lutador.cansar(3)
	assert_almost_eq(lutador.folego_teto, lutador.bal.folego_max * 0.82, 0.001)
	assert_eq(lutador.folego, lutador.folego_teto)
	Lutador.sem_visual = visual_antes
	Dados.galos[0].cansaco = 4
	assert_eq(Dados.descansa(Dados.galos[0]), "")
	assert_eq(Dados.galos[0].cansaco, 0)


func test_o_torneio_encerrado_descansa_todo_mundo() -> void:
	_vencer_a_primeira()
	Dados.encerra_torneio()
	assert_eq(Dados.galos[0].cansaco, 0)
	assert_true(Dados.torneio.is_empty())


func test_lutar_no_meio_do_torneio_passa_pelo_corner() -> void:
	var arena: BairroDef = Campanha.bairro_por_id(CampanhaDef.padrao(), "arena_alpha_zero")
	assert_false(TELA.no_intervalo_do_torneio(arena, Dados.torneio))
	_vencer_a_primeira()
	assert_true(TELA.no_intervalo_do_torneio(arena, Dados.torneio))


func test_o_corner_mostra_o_galo_as_lampadas_e_as_escolhas() -> void:
	_vencer_a_primeira()
	var corner: Control = CORNER.instantiate()
	add_child_autofree(corner)
	assert_eq(corner.lampadas.acesas, 1)
	assert_eq(corner.rotulo_nome.text, "Brahma")
	assert_true(corner.rotulo_cansaco.text.begins_with("Cansaço 2 de 5"))
	assert_false(corner.botao_descansar.disabled)
	corner.descansar()
	assert_true(corner.botao_descansar.disabled and corner.botao_trocar.disabled)
	assert_eq(Dados.galos[0].cansaco, 1)
	var idas: Array[String] = []
	corner.trocar_cena = func(destino: String) -> void: idas.append(destino)
	corner.lutar()
	assert_eq(Global.luta_campanha.id, "arena_rei")
	assert_eq(Global.galo_selecionado, Dados.galos[0])
	assert_eq(idas.size(), 1)


func test_trocar_de_galo_no_corner() -> void:
	_vencer_a_primeira()
	var corner: Control = CORNER.instantiate()
	add_child_autofree(corner)
	corner.trocar()
	assert_eq(corner.rotulo_nome.text, "Leghorn")


func _ringue(id_luta: String) -> Ringue:
	Global.prepara_luta_campanha(Campanha.luta_por_id(CampanhaDef.padrao(), id_luta))
	Global.galo_selecionado = Dados.galos[0]
	var ringue: Ringue = RINGUE.instantiate()
	ringue.variante_mundo = MundoSubViewport.Variante.OFF
	add_child_autofree(ringue)
	return ringue


func test_o_ringue_da_arena_acende_as_lampadas_e_pesa_o_cansaco() -> void:
	_vencer_a_primeira()
	var ringue: Ringue = _ringue("arena_rei")
	assert_eq(ringue.lampadas.acesas, 1)
	assert_lt(ringue.jogador.folego_teto, ringue.jogador.bal.folego_max)
	assert_false((ringue.pessoas.get_node("Torcedor5") as Node2D).visible)
	assert_null(ringue.rounds)


func test_a_final_e_em_rounds() -> void:
	var ringue: Ringue = _ringue("arena_laerte")
	assert_not_null(ringue.rounds)
	assert_eq(ringue.inimigo.temperamento_id, "veloz")
	ringue._on_saiu_do_ringue(ringue.inimigo.area_limite)
	assert_false(ringue.terminou, "um round nao acaba a luta")
	assert_eq(ringue.rounds.jogador, 1)
	assert_eq(ringue.inimigo.temperamento_id, "pesado")
	assert_eq(ringue.placar_dos_rounds.text, "VOCÊ 1 x 0 LAERTE")
	ringue._on_saiu_do_ringue(ringue.inimigo.area_limite)
	assert_eq(ringue.rounds.jogador, 1, "no intervalo ninguem perde outro round")
	ringue._continue_resto = 0.0
	ringue._on_saiu_do_ringue(ringue.inimigo.area_limite)
	assert_true(ringue.terminou)
	assert_eq(ringue.resultado_luta, Global.resultado.GANHOU)
