extends GutTest

## Entrada direta por parametro de debug (`--tela=`/`?tela=`): decisor puro (TelaDebug.decide), leitor generico
## (DebugArgs.param_de) e a abertura de cada alvo. O save fica sempre no temporario (nunca o real).

var _destino: String = ""
var _caminho_save: String = ""
var _dinheiro: float = 0.0
var _racao: int = 0
var _galos: Array[Galo] = []
var _campeao: int = -1
var _tipo_luta: Variant = null
var _galo_selecionado: Galo = null
var _galo_inimigo: Galo = null
var _fase: String = ""


func before_each() -> void:
	_destino = ""
	_caminho_save = Dados.caminho_save
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	_galos.clear()
	_galos.append_array(Dados.galos)
	_campeao = Global.campeao
	_tipo_luta = Global.tipo_luta_iniciado
	_galo_selecionado = Global.galo_selecionado
	_galo_inimigo = Global.galo_inimigo
	_fase = GameState.fase
	TelaDebug.forcar_ko = false


func after_each() -> void:
	TelaDebug.forcar_ko = false
	if FileAccess.file_exists(TelaDebug.CAMINHO_SAVE_TEMPORARIO):
		DirAccess.remove_absolute(TelaDebug.CAMINHO_SAVE_TEMPORARIO)
	Dados.caminho_save = _caminho_save
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Global.campeao = _campeao
	Global.tipo_luta_iniciado = _tipo_luta
	Global.galo_selecionado = _galo_selecionado
	Global.galo_inimigo = _galo_inimigo
	GameState.fase = _fase


func _trocar(cena: String) -> void:
	_destino = cena


func _abre(valor: String) -> void:
	TelaDebug.aplicar(TelaDebug.decide(valor, true), _trocar)


func test_valor_invalido_vazio_ou_maiuscula_errada_devolve_sem_alvo() -> void:
	for invalido: Variant in [
		"", "xyz", "HUD_KO", "Hud_ko", "hud_ko ", "rei_", "rei_wendel", "rei_LAERTE", "Rei_laerte", "selecao", "selecao_",
		"selecao_0", "selecao_13", "selecao_-1", "selecao_+5", "selecao_x", "selecao_5x", "selecao_005", "aviario_0",
		"aviario_N", "AVIARIO_5", "aviario_100", null, 5
	]:
		assert_true(TelaDebug.decide(invalido, true).is_empty(), "valor %s nao tem alvo" % str(invalido))
	assert_true(TelaDebug.decide("hud_ko", false).is_empty(), "release ignora o alvo valido")


func test_valores_validos_devolvem_o_alvo_certo() -> void:
	assert_eq(TelaDebug.decide("hud_ko", true), {"tipo": "hud_ko", "campeao": -1, "galos": 0}, "hud_ko")
	var esperados: Dictionary = {"viniboy": 1, "wilk": 2, "maneka": 3, "laerte": 4}
	for nome: String in esperados:
		var alvo: Dictionary = TelaDebug.decide("rei_" + nome, true)
		assert_eq(alvo.get("tipo"), "rei", "rei_%s e do tipo rei" % nome)
		assert_eq(alvo.get("campeao"), esperados[nome], "rei_%s aponta o campeao %d" % [nome, esperados[nome]])
	assert_eq(TelaDebug.decide("selecao_5", true), {"tipo": "selecao", "campeao": -1, "galos": 5}, "selecao com 5 galos")
	assert_eq(TelaDebug.decide("aviario_12", true), {"tipo": "aviario", "campeao": -1, "galos": 12}, "aviario com 12 galos")
	assert_eq(TelaDebug.decide("selecao_1", true).get("galos"), 1, "N = 1 e valido")


func test_release_e_web_nao_debug_ignoram_tela_e_fps() -> void:
	var args: PackedStringArray = PackedStringArray(["--tela=hud_ko", "--fps=1"])
	for nome: String in ["tela", "fps"]:
		assert_null(DebugArgs.param_de(false, false, args, null, nome), "release nativo ignora %s" % nome)
		assert_null(DebugArgs.param_de(true, false, args, "hud_ko", nome), "web nao-debug ignora %s" % nome)
	assert_eq(DebugArgs.param_de(false, true, args, null, "tela"), "hud_ko", "nativo debug le --tela=")
	assert_eq(DebugArgs.param_de(false, true, args, null, "fps"), "1", "nativo debug le --fps=")
	assert_eq(DebugArgs.param_de(true, true, PackedStringArray(), "hud_ko", "tela"), "hud_ko", "web debug le a query")
	assert_null(DebugArgs.param_de(true, true, args, null, "tela"), "web debug sem a query: vazio (args nativos nao valem)")
	assert_null(DebugArgs.param_de(false, true, args, null, "tela;x"), "nome que nao e identificador e recusado")


func test_rei_laerte_abre_rei_dos_galos_com_campeao_laerte_e_fase_rei() -> void:
	_abre("rei_laerte")
	assert_eq(_destino, "res://menus/ReiDosGalos.tscn", "rei_laerte abre ReiDosGalos")
	assert_eq(Global.get_campeao(), 4, "campeao = laerte")
	var cena: Node = add_child_autofree(load(_destino).instantiate())
	assert_not_null(cena, "a cena do Rei instancia")
	assert_eq(GameState.ultimo_estado["fase"], "rei", "fase rei publicada na ponte")
	assert_eq(GameState.ultimo_estado["campeao"], 4, "ponte publica o campeao 4")
	assert_eq(GameState.ultimo_estado["campeao_nome"], "Laerte", "ponte publica o nome do campeao")


func test_rei_maneka_viniboy_wilk_abrem_com_o_campeao_correspondente() -> void:
	var esperados: Dictionary = {"maneka": [3, "Maneka"], "viniboy": [1, "Viniboy"], "wilk": [2, "Wilk"]}
	for nome: String in esperados:
		_destino = ""
		_abre("rei_" + nome)
		assert_eq(_destino, "res://menus/ReiDosGalos.tscn", "rei_%s abre ReiDosGalos" % nome)
		assert_eq(Global.get_campeao(), esperados[nome][0], "rei_%s = campeao %d" % [nome, esperados[nome][0]])
		var cena: Node = add_child_autofree(load(_destino).instantiate())
		assert_not_null(cena, "a cena do Rei instancia (%s)" % nome)
		assert_eq(GameState.ultimo_estado["fase"], "rei", "fase rei publicada (%s)" % nome)
		assert_eq(GameState.ultimo_estado["campeao_nome"], esperados[nome][1], "campeao publicado (%s)" % nome)


func test_hud_ko_abre_a_luta_ja_terminada_por_ko_e_publica_luta() -> void:
	_abre("hud_ko")
	assert_eq(_destino, "res://Ringue.tscn", "hud_ko abre o Ringue")
	var ringue: Ringue = add_child_autofree(load(_destino).instantiate()) as Ringue
	await wait_process_frames(3)
	assert_true(ringue.terminou, "a luta abre terminada")
	assert_eq(ringue.resultado_luta, Global.resultado.PERDEU, "K.O.: o jogador saiu do ringue")
	assert_true(ringue.faixa_fim.visible, "o letreiro de fim aparece")
	assert_true(ringue.timer_terminou.is_stopped(), "o timer de fim para: a tela nao troca sozinha")
	assert_eq(GameState.ultimo_estado["fase"], "luta", "fase luta publicada na ponte")
	assert_false(TelaDebug.forcar_ko, "o gancho consome a flag")


func test_racas_de_filtra_nome_desconhecido_release_e_valor_invalido() -> void:
	assert_eq(TelaDebug.racas_de("e_galo, asil ,xyz,../x", true), ["e_galo", "asil"] as Array[String], "so nomes da lista, com trim")
	assert_eq(TelaDebug.racas_de("", true), [] as Array[String], "vazio")
	assert_eq(TelaDebug.racas_de(null, true), [] as Array[String], "null")
	assert_eq(TelaDebug.racas_de("e_galo", false), [] as Array[String], "release ignora")
	assert_eq(TelaDebug.racas_de("asil,".repeat(20), true).size(), TelaDebug.MAX_GALOS, "limite MAX_GALOS")
	for nome: String in TelaDebug.NOMES_RACAS:
		assert_not_null(load(TelaDebug.PASTA_RACAS + nome + ".tres"), "%s existe em dados/galos" % nome)


func test_selecao_com_racas_semeia_exatamente_essas_racas_na_ordem() -> void:
	var racas: Array[String] = ["e_galo", "hell_galo", "galo_sem_cabeca"]
	TelaDebug.aplicar(TelaDebug.decide("selecao_3", true), _trocar, racas)
	assert_eq(_destino, "res://menus/SelecionarGalo.tscn", "abre a selecao")
	assert_eq(Dados.get_galos().size(), 3, "3 galos semeados")
	assert_eq(Dados.get_galos()[0].get_raca(), "e-Galo", "1a raca")
	assert_eq(Dados.get_galos()[1].get_raca(), "HellGalo", "2a raca")
	assert_eq(Dados.get_galos()[2].get_raca(), "Galo-sem-cabeça", "3a raca")
	assert_eq(Dados.caminho_save, TelaDebug.CAMINHO_SAVE_TEMPORARIO, "save temporario")
	var vazio: Array[String] = []
	TelaDebug.aplicar(TelaDebug.decide("selecao_2", true), _trocar, vazio)
	assert_eq(Dados.get_galos().size(), 2, "sem racas o comportamento antigo (N galos da raca inicial)")


func test_resultado_vitoria_derrota_e_empate_abrem_a_tela_de_resultado_com_o_desfecho_semeado() -> void:
	var feitos_antes: Dictionary = Global.feitos_luta
	var casos: Dictionary = {
		"resultado_vitoria": Global.resultado.GANHOU,
		"resultado_derrota": Global.resultado.PERDEU,
		"resultado_empate": Global.resultado.EMPATE,
	}
	for alvo: String in casos:
		_destino = ""
		_abre(alvo)
		assert_eq(_destino, "res://menus/LutaConcluida.tscn", "%s abre o resultado" % alvo)
		assert_eq(Global.get_resultado_luta(), casos[alvo], "%s: desfecho" % alvo)
		assert_eq(Global.get_tipo_luta_iniciado(), Global.tipo_luta.RINHA, "%s: luta de rua" % alvo)
		assert_eq(Global.feitos_luta, TelaDebug.RESULTADO_FEITOS, "%s: feitos semeados" % alvo)
		assert_true(TelaDebug.decide(alvo, false).is_empty(), "release ignora %s" % alvo)
	Global.feitos_luta = feitos_antes


func test_selecao_n_e_aviario_n_com_5_semeiam_5_galos_e_abrem_a_cena_certa() -> void:
	_abre("selecao_5")
	assert_eq(_destino, "res://menus/SelecionarGalo.tscn", "selecao_5 abre SelecionarGalo")
	assert_eq(Dados.get_galos().size(), 5, "selecao_5 semeia 5 galos")
	assert_eq(Dados.caminho_save, TelaDebug.CAMINHO_SAVE_TEMPORARIO, "o save semeado e o temporario")
	assert_not_null(add_child_autofree(load(_destino).instantiate()), "a selecao instancia")
	assert_eq(GameState.ultimo_estado["fase"], "selecao", "fase selecao publicada na ponte")
	_destino = ""
	_abre("aviario_5")
	assert_eq(_destino, "res://menus/Aviario.tscn", "aviario_5 abre Aviario")
	assert_eq(Dados.get_galos().size(), 5, "aviario_5 recomeca e semeia 5 galos (nao soma 10)")
	assert_not_null(add_child_autofree(load(_destino).instantiate()), "o aviario instancia")
	assert_eq(GameState.ultimo_estado["fase"], "aviario", "fase aviario publicada na ponte")
	_abre("selecao_1")
	assert_eq(Dados.get_galos().size(), 1, "N = 1 deixa so o galo inicial")
