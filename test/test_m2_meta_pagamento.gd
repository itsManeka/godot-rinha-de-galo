extends GutTest

## M2 (Frente B): vitoria por saida do ringue paga mais gorjeta e +fama na primeira vitoria de campanha; textos dos feitos.

const LUTA_CONCLUIDA := preload("res://menus/LutaConcluida.gd")

var _bal: Balanceamento = null
var _fama_antes: int = 0
var _vencidas_antes: PackedStringArray = []
var _passadas_antes: PackedStringArray = []
var _derrotas_antes: Dictionary = {}


func before_each() -> void:
	_bal = Balanceamento.padrao()
	_fama_antes = Dados.fama
	_vencidas_antes = Dados.lutas_vencidas.duplicate()
	_passadas_antes = Dados.lutas_passadas.duplicate()
	_derrotas_antes = Dados.derrotas_seguidas.duplicate()


func after_each() -> void:
	Dados.fama = _fama_antes
	Dados.lutas_vencidas = _vencidas_antes
	Dados.lutas_passadas = _passadas_antes
	Dados.derrotas_seguidas = _derrotas_antes
	Dados.salva()


func _luta(id: String, fama: int) -> LutaDef:
	var luta: LutaDef = LutaDef.new()
	luta.id = id
	luta.fama = fama
	return luta


func test_p1_vitoria_comum_paga_so_a_base() -> void:
	var fracao: float = RegrasLuta.fracao_gorjeta({"vitoria": true, "duracao": 100.0}, _bal)
	assert_almost_eq(fracao, _bal.gorjeta_base, 0.0001, "sem feito extra, so a base")


func test_p2_saida_do_ringue_soma_a_fracao_nova() -> void:
	var fracao: float = RegrasLuta.fracao_gorjeta({"vitoria": true, "duracao": 100.0, "saiu_do_ringue": true}, _bal)
	assert_almost_eq(fracao, _bal.gorjeta_base + _bal.gorjeta_saida_do_ringue, 0.0001, "base mais a saida do ringue")
	assert_gt(fracao, _bal.gorjeta_base, "paga mais que a vitoria comum")


func test_p3_saida_do_ringue_na_gorjeta_da_campanha() -> void:
	var luta: LutaDef = _luta("m2_gorjeta", 0)
	luta.cache = 50.0
	var feitos: Dictionary = {"duracao": 100.0, "saiu_do_ringue": true}
	var pagamento: Dictionary = LUTA_CONCLUIDA.pagamento_da_campanha(luta, 100.0, feitos, _bal)
	var esperada: float = 100.0 * (_bal.gorjeta_base + _bal.gorjeta_saida_do_ringue)
	assert_almost_eq(float(pagamento["gorjeta"]), esperada, 0.0001, "gorjeta = pote vezes a fracao com a saida")
	assert_almost_eq(float(pagamento["total"]), 50.0 + esperada, 0.0001, "total = cache mais gorjeta")


func test_p4_derrota_com_saida_nao_paga_gorjeta() -> void:
	var fracao: float = RegrasLuta.fracao_gorjeta({"vitoria": false, "saiu_do_ringue": true}, _bal)
	assert_almost_eq(fracao, 0.0, 0.0001, "sem vitoria, sem gorjeta")


func test_p5_pela_trena_paga_a_base_e_diz_no_texto() -> void:
	var feitos: Dictionary = {"vitoria": true, "duracao": 100.0, "pela_trena": true}
	assert_almost_eq(RegrasLuta.fracao_gorjeta(feitos, _bal), _bal.gorjeta_base, 0.0001, "trena nao soma gorjeta")
	assert_true(PagamentoLuta.feitos_em_texto(feitos, _bal).has("pela trena"), "o texto diz pela trena")


func test_p6_textos_dos_feitos_com_saida_e_trena() -> void:
	var feitos: Dictionary = {"vitoria": true, "duracao": 100.0, "saiu_do_ringue": true, "pela_trena": true}
	var lista: PackedStringArray = PagamentoLuta.feitos_em_texto(feitos, _bal)
	assert_eq(lista.size(), 2, "dois textos novos")
	assert_true(lista.has("saída do ringue"), "saida do ringue listada")
	assert_true(lista.has("pela trena"), "trena listada")


func test_p7_sem_feitos_e_sem_vitoria_nao_ha_texto() -> void:
	assert_true(PagamentoLuta.feitos_em_texto({}, _bal).is_empty(), "feitos vazios: nada")
	var derrota: PackedStringArray = PagamentoLuta.feitos_em_texto({"vitoria": false, "saiu_do_ringue": true}, _bal)
	assert_true(derrota.is_empty(), "derrota: nenhum feito premiado aparece")


func test_p8_primeira_vitoria_por_saida_soma_fama_extra() -> void:
	Dados.fama = 0
	var luta: LutaDef = _luta("m2_teste_saida_primeira", 2)
	assert_true(Dados.registra_vitoria_campanha(luta, true), "primeira vitoria")
	assert_eq(Dados.fama, 2 + _bal.fama_saida_do_ringue, "fama da luta mais o extra da saida")


func test_p9_segunda_vitoria_nao_soma_fama_de_novo() -> void:
	Dados.fama = 0
	var luta: LutaDef = _luta("m2_teste_saida_repetida", 2)
	Dados.registra_vitoria_campanha(luta, true)
	var fama_depois_da_primeira: int = Dados.fama
	assert_false(Dados.registra_vitoria_campanha(luta, true), "ja vencida: nao conta de novo")
	assert_eq(Dados.fama, fama_depois_da_primeira, "fama intacta")


func test_p10_vitoria_por_tempo_nao_soma_o_extra() -> void:
	Dados.fama = 0
	var luta: LutaDef = _luta("m2_teste_sem_saida", 2)
	Dados.registra_vitoria_campanha(luta)
	assert_eq(Dados.fama, 2, "so a fama da luta")


func test_p11_luta_nula_nao_registra() -> void:
	Dados.fama = 0
	assert_false(Dados.registra_vitoria_campanha(null, true), "sem luta, nada")
	assert_eq(Dados.fama, 0, "fama intacta")
