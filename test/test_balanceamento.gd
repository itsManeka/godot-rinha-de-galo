extends GutTest

# Balanceamento (dados/balanceamento.tres). Os literais abaixo sao a tabela do 01-requirements (f638), copiados do
# codigo original, independentes do .tres (o SUT). Intervalos: pares float `<nome>_min`/`<nome>_max` (escolha em vez de
# Vector2: Vector2 e float32 e 0.2 sairia 0.20000000298); o centro do ringue tem um par por eixo.


func _bal() -> Balanceamento:
	return Balanceamento.padrao()


func test_C74_economia_exata_do_tres() -> void:
	var b: Balanceamento = _bal()
	assert_not_null(b, "padrao() carregou o .tres")
	if b == null:
		return
	assert_eq(b.dinheiro_inicial, 160.0, "dinheiro inicial")
	assert_eq(b.entrada_rinha, 20.0, "entrada da rinha")
	assert_eq(b.pote_inicial_esquerda, 20.0, "pote inicial esquerda")
	assert_eq(b.pote_inicial_direita, 20.0, "pote inicial direita")
	assert_eq(b.preco_galo, 200.0, "preco do galo")
	assert_eq(b.preco_galo_especial, 500.0, "preco do galo especial")
	assert_eq(b.preco_racao, 100.0, "preco da racao")
	assert_eq(b.fator_vitoria, 0.25, "fator de vitoria")
	assert_eq(b.fator_empate, 0.1, "fator de empate")
	assert_eq(b.premio_rei_dos_galos, 5000.0, "premio do Rei dos Galos")
	assert_eq(b.fator_racao, 0.1, "fator da racao")


func test_C88_cheat_dinheiro_500_no_tres_e_no_default() -> void:
	assert_eq(Balanceamento.padrao().cheat_dinheiro, 500.0, "cheat_dinheiro do .tres (handoff)")
	assert_eq(Balanceamento.new().cheat_dinheiro, 500.0, "default do @export")


func test_C75_luta_movimento_e_ia_exatos_do_tres() -> void:
	var b: Balanceamento = _bal()
	assert_not_null(b, "padrao() carregou o .tres")
	if b == null:
		return
	assert_eq(b.aposta_plateia_min, 2.0, "plateia min")
	assert_eq(b.aposta_plateia_max, 20.0, "plateia max")
	assert_eq(b.intervalo_aposta_min, 1.5, "intervalo de aposta min")
	assert_eq(b.intervalo_aposta_max, 3.5, "intervalo de aposta max")
	assert_eq(b.tempo_rinha, 60, "tempo de rinha")
	assert_eq(b.tempo_ko, 1.5, "tempo do K.O.")
	assert_eq(b.aceleracao, 500.0, "aceleracao")
	assert_eq(b.friccao, 500.0, "friccao")
	assert_eq(b.freio_ao_ser_atacado, 200.0, "freio ao ser atacado")
	assert_eq(b.troca_de_estado_min, 0.2, "troca de estado min")
	assert_eq(b.troca_de_estado_max, 0.7, "troca de estado max")
	assert_eq(b.perambular_min, 0.5, "perambular min")
	assert_eq(b.perambular_max, 4.0, "perambular max")
	assert_eq(b.atacar, 0.1, "atacar")
	assert_eq(b.centro_ringue_x_min, 92.0, "centro do ringue x min")
	assert_eq(b.centro_ringue_x_max, 225.0, "centro do ringue x max")
	assert_eq(b.centro_ringue_y_min, 50.0, "centro do ringue y min")
	assert_eq(b.centro_ringue_y_max, 125.0, "centro do ringue y max")


func test_C76_padrao_e_instancia_unica_e_caminho_estavel() -> void:
	assert_eq(Balanceamento.CAMINHO, "res://dados/balanceamento.tres", "caminho estavel")
	var a: Balanceamento = Balanceamento.padrao()
	var b: Balanceamento = Balanceamento.padrao()
	assert_not_null(a, "padrao() devolve recurso")
	assert_same(a, b, "duas chamadas devolvem a mesma instancia")
	var copia: Balanceamento = a.duplicate() as Balanceamento
	copia.dinheiro_inicial = 1.0
	assert_eq(Balanceamento.padrao().dinheiro_inicial, 160.0, "alterar a copia nao muta o recurso")
