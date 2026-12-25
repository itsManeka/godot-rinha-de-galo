extends GutTest

## M2 (Frente B): Conexao por luta e "Dividir o milho" em `Dados`. Relogio injetado; o estado de `Dados` volta ao de antes.

var _instante: int = 0
var _relogio_antes: Callable = Callable()
var _granja_antes: Dictionary = {}
var _galos_antes: Array[Galo] = []


func _agora() -> int:
	return _instante


func _hoje() -> int:
	return Conexao.dia(_instante, Time.get_time_zone_from_system().bias)


func _galo() -> Galo:
	var galo: Galo = Galo.new()
	galo.raca = "Índio Combatente"
	galo.temperamento = "veloz"
	return galo


func before_each() -> void:
	_relogio_antes = Dados.relogio
	_granja_antes = Dados.granja.duplicate(true)
	_galos_antes = Dados.galos.duplicate()
	_instante = 10 * 86400 + 43200
	Dados.relogio = Callable(self, "_agora")
	Dados.granja["milho"] = 0.0


func after_each() -> void:
	Dados.relogio = _relogio_antes
	Dados.granja = _granja_antes
	Dados.galos = _galos_antes
	Dados.salva()


func test_d1_primeira_luta_do_dia_ganha_o_bonus() -> void:
	var galo: Galo = _galo()
	var r: Dictionary = Dados.registra_conexao_da_luta(galo, false, 0)
	assert_eq(int(r["pontos"]), Conexao.PONTOS_LUTAR + Conexao.PONTOS_PRIMEIRA_DO_DIA, "derrota: lutar mais a primeira do dia")
	assert_eq(galo.conexao, 9, "os pontos entram na conexao do galo")
	assert_true(bool(r["primeira_do_dia"]), "primeira do dia marcada")
	assert_eq(galo.dia_da_ultima_luta, _hoje(), "grava o dia da luta")


func test_d2_segunda_luta_do_mesmo_dia_nao_ganha_bonus() -> void:
	var galo: Galo = _galo()
	Dados.registra_conexao_da_luta(galo, false, 0)
	var r: Dictionary = Dados.registra_conexao_da_luta(galo, true, 0)
	assert_eq(int(r["pontos"]), Conexao.PONTOS_LUTAR + Conexao.PONTOS_VENCER, "vitoria sem o bonus do dia")
	assert_false(bool(r["primeira_do_dia"]), "nao e a primeira do dia")
	assert_eq(galo.conexao, 17, "soma as duas lutas")


func test_d3_feitos_do_gosto_contam_no_maximo_tres() -> void:
	var galo: Galo = _galo()
	galo.dia_da_ultima_luta = _hoje()
	var r: Dictionary = Dados.registra_conexao_da_luta(galo, true, 5)
	assert_eq(int(r["pontos"]), 4 + 4 + 2 * 3, "lutar, vencer e tres feitos (o resto nao conta)")
	assert_eq(galo.conexao, 14, "conexao soma os pontos limitados")


func test_d4_subida_de_nivel_e_reportada() -> void:
	var galo: Galo = _galo()
	galo.conexao = 26
	galo.dia_da_ultima_luta = _hoje()
	var r: Dictionary = Dados.registra_conexao_da_luta(galo, false, 0)
	assert_eq(int(r["nivel_antes"]), 1, "antes: Estranhos")
	assert_eq(int(r["nivel_depois"]), 2, "depois: Parceiros")
	assert_eq(galo.nivel_de_conexao(), 2, "o galo ja esta no nivel novo")


func test_d5_dia_novo_volta_a_dar_o_bonus() -> void:
	var galo: Galo = _galo()
	galo.dia_da_ultima_luta = _hoje() - 1
	var r: Dictionary = Dados.registra_conexao_da_luta(galo, false, 0)
	assert_true(bool(r["primeira_do_dia"]), "dia anterior nao conta")


func test_d6_galo_nulo_nao_quebra_e_nao_pontua() -> void:
	var r: Dictionary = Dados.registra_conexao_da_luta(null, true, 2)
	assert_eq(int(r["pontos"]), 0, "sem galo, sem pontos")
	assert_false(bool(r["primeira_do_dia"]), "sem galo, sem primeira do dia")


func test_d7_dividir_o_milho_gasta_e_soma() -> void:
	Dados.granja["milho"] = 25.0
	var galo: Galo = _galo()
	assert_eq(Dados.divide_o_milho(galo), "", "dividiu: sem motivo")
	assert_almost_eq(float(Dados.granja["milho"]), 25.0 - Conexao.CUSTO_MILHO, 0.0001, "gasta o custo em milho")
	assert_eq(galo.conexao, Conexao.PONTOS_MILHO, "soma os pontos do milho")
	assert_eq(galo.dia_do_milho, _hoje(), "grava o dia do milho")


func test_d8_dividir_o_milho_uma_vez_por_dia() -> void:
	Dados.granja["milho"] = 25.0
	var galo: Galo = _galo()
	Dados.divide_o_milho(galo)
	assert_eq(Dados.divide_o_milho(galo), "Hoje ele já comeu com você.", "segunda vez no dia tem motivo")
	assert_almost_eq(float(Dados.granja["milho"]), 15.0, 0.0001, "o milho nao sai de novo")
	assert_eq(galo.conexao, Conexao.PONTOS_MILHO, "a conexao nao sobe de novo")


func test_d9_dividir_o_milho_sem_milho_diz_o_motivo() -> void:
	Dados.granja["milho"] = 9.9
	var galo: Galo = _galo()
	assert_eq(Dados.divide_o_milho(galo), "Falta milho.", "motivo escrito")
	assert_eq(galo.conexao, 0, "nada muda no galo")
	assert_eq(galo.dia_do_milho, -1, "nao conta como dividido")


func test_d10_dividir_o_milho_no_limite_exato_funciona() -> void:
	Dados.granja["milho"] = Conexao.CUSTO_MILHO
	assert_eq(Dados.divide_o_milho(_galo()), "", "custo exato paga")
	assert_almost_eq(float(Dados.granja["milho"]), 0.0, 0.0001, "zera o milho")


func test_d11_cada_galo_tem_seu_dia_do_milho() -> void:
	Dados.granja["milho"] = 25.0
	var um: Galo = _galo()
	var outro: Galo = _galo()
	Dados.divide_o_milho(um)
	assert_eq(Dados.divide_o_milho(outro), "", "o outro galo ainda pode comer hoje")
	assert_eq(outro.conexao, Conexao.PONTOS_MILHO, "e ganha os pontos dele")


func test_d12_galo_nulo_no_milho_diz_o_motivo() -> void:
	Dados.granja["milho"] = 25.0
	assert_eq(Dados.divide_o_milho(null), "Escolha um galo.", "sem galo, motivo escrito")
	assert_almost_eq(float(Dados.granja["milho"]), 25.0, 0.0001, "nada sai do paiol")
