extends GutTest

# Cheats da Loja so em debug (f640 T1). `OS.is_debug_build()` nao e simulavel: a flag e injetada em
# `CheatsLoja.aplica`/`habilitado` e em `Loja.aplica_visibilidade_cheats`. Os literais esperados sao os do jogo.

const CENA_LOJA := "res://menus/Loja.tscn"

var _dinheiro: float = 0.0
var _racao: int = 0
var _galos: Array[Galo] = []


func before_each() -> void:
	_dinheiro = Dados.dinheiro
	_racao = Dados.qtd_racao_especial
	_galos = Dados.galos.duplicate()


func after_each() -> void:
	Dados.dinheiro = _dinheiro
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos)


func _loja() -> Control:
	var cena: PackedScene = load(CENA_LOJA) as PackedScene
	var no: Control = cena.instantiate() as Control
	no.set("parametro_cheats", "1")
	add_child_autofree(no)
	return no


func _confere_galo(codigo: String, raca: String, id: String) -> void:
	var antes: int = Dados.galos.size()
	var dinheiro: float = Dados.dinheiro
	var racao: int = Dados.qtd_racao_especial
	assert_eq(CheatsLoja.aplica(codigo, false), "Código inválido.", "%s: release rejeita" % id)
	assert_eq(Dados.galos.size(), antes, "%s: release nao adiciona galo" % id)
	assert_eq(Dados.dinheiro, dinheiro, "%s: release nao muda dinheiro" % id)
	assert_eq(Dados.qtd_racao_especial, racao, "%s: release nao muda racao" % id)
	assert_eq(CheatsLoja.aplica(codigo, true), "Comprou um %s." % raca, "%s: debug devolve a mensagem" % id)
	assert_eq(Dados.galos.size(), antes + 1, "%s: debug adiciona 1 galo" % id)
	assert_eq(Dados.galos[Dados.galos.size() - 1].get_raca(), raca, "%s: raca do galo adicionado" % id)


func test_C90_macacoagiota_so_soma_dinheiro_em_debug() -> void:
	Dados.dinheiro = 100.0
	assert_eq(CheatsLoja.aplica("macacoagiota", false), "Código inválido.", "C90: release rejeita")
	assert_eq(Dados.dinheiro, 100.0, "C90: release deixa o dinheiro inalterado")
	var msg: String = CheatsLoja.aplica("macacoagiota", true)
	assert_eq(Dados.dinheiro, 100.0 + Balanceamento.padrao().cheat_dinheiro, "C90: debug soma o cheat_dinheiro")
	assert_eq(Balanceamento.padrao().cheat_dinheiro, 500.0, "C90: cheat_dinheiro vale 500")
	assert_eq(msg, "Adicionou R$ 500,00.", "C90: mensagem do debug")


func test_C91_anungunrama_adiciona_hellgalo_so_em_debug() -> void:
	_confere_galo("anungunrama", "HellGalo", "C91")


func test_C92_packdogalinho_adiciona_e_galo_so_em_debug() -> void:
	_confere_galo("packdogalinho", "e-Galo", "C92")


func test_C93_cuidadocomacuca_adiciona_galo_sem_cabeca_so_em_debug() -> void:
	_confere_galo("cuidadocomacuca", "Galo-sem-cabeça", "C93")


func test_C94_ourobouros_adiciona_galo_16_bits_so_em_debug() -> void:
	_confere_galo("ourobouros", "Galo 16 Bits", "C94")


func test_C95_etreal_adiciona_galo_3d_so_em_debug() -> void:
	_confere_galo("etreal", "Galo 3D", "C95")


func test_C96_birl_soma_exatamente_uma_racao_so_em_debug() -> void:
	Dados.qtd_racao_especial = 5
	assert_eq(CheatsLoja.aplica("birl!", false), "Código inválido.", "C96: release rejeita")
	assert_eq(Dados.qtd_racao_especial, 5, "C96: release nao muda a racao")
	CheatsLoja.aplica("birl!", true)
	assert_eq(Dados.qtd_racao_especial, 6, "C96: debug soma exatamente 1")


func test_C105_birl_em_debug_devolve_comprou_racao_especial() -> void:
	assert_eq(CheatsLoja.aplica("birl!", true), "Comprou ração especial.", "C105: mensagem do birl! em debug")


func test_C97_caixa_mista_aplica_em_debug_e_e_rejeitada_em_release() -> void:
	Dados.dinheiro = 100.0
	CheatsLoja.aplica("MacacoAgiota", false)
	assert_eq(Dados.dinheiro, 100.0, "C97: release rejeita caixa mista")
	CheatsLoja.aplica("MacacoAgiota", true)
	assert_eq(Dados.dinheiro, 100.0 + Balanceamento.padrao().cheat_dinheiro, "C97: debug aplica caixa mista")


func test_C98_codigo_invalido_nao_toca_estado() -> void:
	var antes: int = Dados.galos.size()
	Dados.dinheiro = 100.0
	Dados.qtd_racao_especial = 5
	for is_debug: bool in [true, false]:
		assert_eq(CheatsLoja.aplica("naoexiste", is_debug), "Código inválido.", "C98: mensagem (debug=%s)" % is_debug)
		assert_eq(Dados.dinheiro, 100.0, "C98: dinheiro inalterado (debug=%s)" % is_debug)
		assert_eq(Dados.galos.size(), antes, "C98: galos inalterados (debug=%s)" % is_debug)
		assert_eq(Dados.qtd_racao_especial, 5, "C98: racao inalterada (debug=%s)" % is_debug)


func test_C99_habilitado_segue_a_flag() -> void:
	assert_false(CheatsLoja.habilitado(false), "C99: release desabilita")
	assert_true(CheatsLoja.habilitado(true), "C99: debug habilita")


func test_C100_release_remove_os_nos_de_cheat_apos_o_frame() -> void:
	var loja: Control = _loja()
	loja.call("aplica_visibilidade_cheats", false)
	await get_tree().process_frame
	assert_null(loja.get_node_or_null("CheatCodes"), "C100: CheatCodes removido")
	assert_null(loja.get_node_or_null("Cheat"), "C100: Cheat removido")


func test_C101_debug_mantem_os_nos_de_cheat() -> void:
	var loja: Control = _loja()
	loja.call("aplica_visibilidade_cheats", true)
	await get_tree().process_frame
	assert_not_null(loja.get_node_or_null("CheatCodes"), "C101: CheatCodes existe")
	assert_not_null(loja.get_node_or_null("Cheat"), "C101: Cheat existe")


func test_C102_handler_em_release_nao_erra_e_em_debug_delega() -> void:
	var loja: Control = _loja()
	loja.call("aplica_visibilidade_cheats", false)
	await get_tree().process_frame
	Dados.dinheiro = 100.0
	loja.call("_on_Cheat_button_down")
	assert_eq(Dados.dinheiro, 100.0, "C102: release nao altera Dados")
	var debug: Control = _loja()
	debug.call("aplica_visibilidade_cheats", true)
	(debug.get_node("CheatCodes") as LineEdit).text = "macacoagiota"
	debug.call("_on_Cheat_button_down")
	assert_eq(Dados.dinheiro, 100.0 + Balanceamento.padrao().cheat_dinheiro, "C102: debug soma o dinheiro")
	assert_eq((debug.get_node("SeuDinheiro") as Label).text, Formato.dinheiro(Dados.dinheiro), "C102: seu_dinheiro atualizado")
