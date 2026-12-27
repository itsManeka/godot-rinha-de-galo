extends GutTest

# Alvos de debug do Canto e do fim de luta (`luta_canto_<temperamento>`, `luta_minuto_final`, `luta_trena`): o decisor
# monta o alvo certo, a raca do Canto bate com o temperamento dela, e `aplicar` deixa o estado prometido (Conexao 4,
# Garra cheia, relogio 5 s antes do minuto final, 3 s do fim com a trena). Estado de `Dados`/`Global` volta no after_each.

var _caminho_save: String = ""
var _galos: Array[Galo] = []
var _tipo_luta: Variant = null
var _galo_selecionado: Galo = null
var _galo_inimigo: Galo = null
var _destino: String = ""


func before_each() -> void:
	_caminho_save = Dados.caminho_save
	_galos.clear()
	_galos.append_array(Dados.galos)
	_tipo_luta = Global.tipo_luta_iniciado
	_galo_selecionado = Global.galo_selecionado
	_galo_inimigo = Global.galo_inimigo
	_destino = ""
	TelaDebug.consome_ajuste_luta()


func after_each() -> void:
	TelaDebug.consome_ajuste_luta()
	if FileAccess.file_exists(TelaDebug.CAMINHO_SAVE_TEMPORARIO):
		DirAccess.remove_absolute(TelaDebug.CAMINHO_SAVE_TEMPORARIO)
	Dados.caminho_save = _caminho_save
	Dados.galos.clear()
	Dados.galos.append_array(_galos)
	Global.tipo_luta_iniciado = _tipo_luta
	Global.galo_selecionado = _galo_selecionado
	Global.galo_inimigo = _galo_inimigo


func _trocar(cena: String) -> void:
	_destino = cena


func _abre(valor: String) -> void:
	TelaDebug.aplicar(TelaDebug.decide(valor, true), _trocar)


func test_canto_de_cada_temperamento_leva_uma_raca_desse_temperamento() -> void:
	var esperado: Dictionary = {"veloz": "leghorn", "pesado": "brahma", "agressivo": "shamo", "contra_atacador": "asil"}
	for temperamento: String in esperado:
		var alvo: Dictionary = TelaDebug.decide("luta_canto_" + temperamento, true)
		assert_eq(alvo.get("tipo"), TelaDebug.TIPO_LUTA_CANTO, "%s monta o alvo do Canto" % temperamento)
		assert_eq(alvo.get("raca"), esperado[temperamento], "raca de rua de %s" % temperamento)
		var galo: Galo = load(TelaDebug.PASTA_RACAS + str(alvo["raca"]) + ".tres") as Galo
		assert_eq(galo.temperamento, temperamento, "a raca escolhida tem o temperamento %s" % temperamento)
		assert_eq(Canto.do_temperamento(galo.temperamento), Canto.do_temperamento(temperamento), "o mesmo Canto")


func test_temperamento_desconhecido_e_release_nao_montam_alvo_de_canto() -> void:
	assert_eq(TelaDebug.decide("luta_canto_xpto", true), {}, "temperamento fora da lista")
	assert_eq(TelaDebug.decide("luta_canto_", true), {}, "sem temperamento")
	assert_eq(TelaDebug.decide("luta_canto_veloz", false), {}, "release nao abre alvo de debug")


func test_alvos_de_fim_de_luta_montam_e_vao_para_a_cena_da_luta() -> void:
	for valor: String in ["luta_minuto_final", "luta_trena"]:
		var alvo: Dictionary = TelaDebug.decide(valor, true)
		assert_eq(alvo.get("tipo"), valor, "%s monta o proprio alvo" % valor)
		assert_eq(TelaDebug.cena_do_alvo(alvo), TelaDebug.CENA_RINGUE, "%s vai para o ringue" % valor)
	assert_eq(TelaDebug.decide("luta_minuto_final", false), {}, "release nao abre")


func test_canto_deixa_o_galo_do_jogador_na_conexao_4_e_pede_garra_cheia() -> void:
	_abre("luta_canto_pesado")
	assert_eq(_destino, TelaDebug.CENA_RINGUE, "troca para o ringue")
	assert_eq(Dados.galos[0].nivel_de_conexao(), 4, "Conexao 4 (o 4o limiar)")
	assert_eq(Dados.galos[0].temperamento, "pesado", "o galo e o do temperamento pedido")
	assert_eq(TelaDebug.ajuste_luta, {"garra_cheia": true}, "pede a Garra cheia no ringue")


func test_minuto_final_comeca_5_s_antes_dele() -> void:
	_abre("luta_minuto_final")
	var bal: Balanceamento = Balanceamento.padrao()
	var esperado: float = float(bal.tempo_rinha) - bal.minuto_final_segundos - TelaDebug.SEGUNDOS_ANTES_DO_MINUTO_FINAL
	assert_almost_eq(float(TelaDebug.ajuste_luta["decorrido"]), esperado, 0.0001, "relogio 5 s antes do minuto final")
	assert_almost_eq(esperado, 40.0, 0.0001, "com o balanceamento padrao, 40 s decorridos")


func test_trena_comeca_3_s_do_fim_com_rival_parado_e_jogador_no_centro() -> void:
	_abre("luta_trena")
	var bal: Balanceamento = Balanceamento.padrao()
	assert_almost_eq(float(TelaDebug.ajuste_luta["decorrido"]), float(bal.tempo_rinha) - 3.0, 0.0001, "3 s do fim")
	assert_true(bool(TelaDebug.ajuste_luta["ia_parada"]), "o rival fica parado: a trena decide pela posicao")
	assert_almost_eq(float(TelaDebug.ajuste_luta["jogador_no_centro"]), TelaDebug.DESLOCAMENTO_JOGADOR_TRENA, 0.0001, "jogador mais perto")


func test_grito_do_jogador_por_temperamento_marca_cartao_seguro_e_congela() -> void:
	_abre("luta_canto_grito_pesado")
	assert_eq(str(TelaDebug.ajuste_luta["grito"]), "jogador", "o grito e do jogador")
	assert_eq(str(TelaDebug.ajuste_luta["canto_id"]), Canto.PISAO, "o Canto e o do temperamento")
	assert_true(bool(TelaDebug.ajuste_luta["congela"]), "a luta congela para o print")


func test_grito_do_rival_marca_o_adversario_como_quem_canta() -> void:
	_abre("luta_canto_grito_rival")
	assert_eq(str(TelaDebug.ajuste_luta["grito"]), "rival", "quem canta e o rival")
	assert_true(bool(TelaDebug.ajuste_luta["congela"]), "a luta congela para o print")


func test_efeito_do_canto_segura_o_canto_no_meio_da_execucao() -> void:
	_abre("luta_canto_efeito_agressivo")
	assert_true(bool(TelaDebug.ajuste_luta["segura_canto"]), "o Canto para no meio")
	assert_true(bool(TelaDebug.ajuste_luta["garra_cheia"]), "com a Garra cheia")
	assert_eq(str(TelaDebug.ajuste_luta.get("canto_id", "")), "", "o canto e o do temperamento, nao fixo")


func test_cartao_da_trena_marca_o_fiscal_seguro_com_rival_parado() -> void:
	_abre("luta_trena_cartao")
	assert_true(bool(TelaDebug.ajuste_luta["mostra_trena"]), "o cartao da trena aparece")
	assert_true(bool(TelaDebug.ajuste_luta["ia_parada"]), "o rival parado")
	assert_true(bool(TelaDebug.ajuste_luta["congela"]), "e a luta congela")


func test_resultado_subiu_deixa_o_galo_abaixo_do_marco_2() -> void:
	_abre("resultado_conexao_subiu")
	assert_eq(_destino, TelaDebug.CENA_RESULTADO, "vai para a tela de resultado")
	assert_eq(Global.get_galo_selecionado().conexao, TelaDebug.CONEXAO_ANTES_DA_SUBIDA, "Conexao 20: a luta de +17 sobe ao nivel 2")


func test_temperamento_invalido_nao_monta_alvo_de_grito_nem_efeito() -> void:
	_abre("luta_canto_grito_xyz")
	assert_eq(_destino, "", "nenhuma cena para temperamento desconhecido")
	assert_true(TelaDebug.ajuste_luta.is_empty(), "sem ajuste")


func test_ajuste_e_consumido_uma_vez_e_zerado_pelo_alvo_seguinte() -> void:
	_abre("luta_canto_veloz")
	assert_false(TelaDebug.consome_ajuste_luta().is_empty(), "o ringue consome o ajuste")
	assert_true(TelaDebug.consome_ajuste_luta().is_empty(), "e ele nao fica para a luta seguinte")
	_abre("luta_trena")
	_abre("campanha")
	assert_true(TelaDebug.ajuste_luta.is_empty(), "alvo sem luta nao herda o ajuste da trena")
