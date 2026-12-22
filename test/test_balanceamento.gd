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
	assert_eq(b.cache_vitoria, 30.0, "cache da vitoria")
	assert_eq(b.cache_empate, 10.0, "cache do empate")
	assert_eq(b.gorjeta_base, 0.1, "gorjeta base (fracao do pote)")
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
	assert_eq(b.aceleracao, 900.0, "aceleracao")
	assert_eq(b.friccao, 900.0, "friccao")
	assert_eq(b.freio_ao_ser_atacado, 400.0, "freio ao ser atacado")
	assert_eq(b.troca_de_estado_min, 0.2, "troca de estado min")
	assert_eq(b.troca_de_estado_max, 0.7, "troca de estado max")
	assert_eq(b.perambular_min, 0.5, "perambular min")
	assert_eq(b.perambular_max, 4.0, "perambular max")
	assert_eq(b.atacar, 0.1, "atacar")
	var retorno: Rect2 = GeometriaRingue.limites_retorno()
	assert_eq(retorno.position.x, 172.0, "centro do ringue x min")
	assert_eq(retorno.end.x, 305.0, "centro do ringue x max")
	assert_eq(retorno.position.y, 95.0, "centro do ringue y min")
	assert_eq(retorno.end.y, 170.0, "centro do ringue y max")


func test_C489_movimento_sem_diff_e_geometria_fora_do_balanceamento() -> void:
	var b: Balanceamento = _bal()
	assert_not_null(b, "padrao() carregou o .tres")
	if b == null:
		return
	assert_eq(b.aceleracao, 900.0, "C489: aceleracao do recurso")
	assert_eq(b.friccao, 900.0, "C489: friccao do recurso")
	assert_eq(b.freio_ao_ser_atacado, 400.0, "C489: freio ao ser atacado do recurso")
	var nomes: Array[String] = []
	for prop: Dictionary in b.get_property_list():
		nomes.append(str(prop["name"]))
	for removido: String in ["perambular_limite_x", "perambular_limite_y", "centro_ringue_x_min", "centro_ringue_x_max", "centro_ringue_y_min", "centro_ringue_y_max"]:
		assert_false(nomes.has(removido), "C489: %s saiu do Balanceamento (mora em GeometriaRingue)" % removido)


# Menor lado do ringue = diametro do CircleShape2D de Ringue.tscn (radius 80.0, SubResource 1 do Ringue/Ringue) = 160 px.
const DIAMETRO_RINGUE := 160.0
const FRACAO_DO_RINGUE := 10.0
const FPS_FISICO := 60.0


# Maior velocidade_maxima do catalogo dados/galos/*.tres (lido do proprio catalogo, nao fixado no teste).
func _maior_velocidade_do_catalogo() -> float:
	var maior: float = 0.0
	var dir: DirAccess = DirAccess.open("res://dados/galos")
	assert_not_null(dir, "catalogo de galos abre")
	if dir == null:
		return maior
	dir.list_dir_begin()
	var nome: String = dir.get_next()
	while nome != "":
		if nome.ends_with(".tres"):
			var galo: Resource = load("res://dados/galos/" + nome) as Resource
			if galo != null:
				maior = maxf(maior, float(galo.get("velocidade_maxima")))
		nome = dir.get_next()
	dir.list_dir_end()
	return maior


func test_C119_limiar_de_chegada_maior_que_passo_maximo_por_quadro() -> void:
	var limiar: float = _bal().perambular_chegada
	var passo_maximo: float = _maior_velocidade_do_catalogo() / FPS_FISICO
	assert_gt(passo_maximo, 0.0, "catalogo de galos lido (passo maximo > 0)")
	assert_gt(limiar, passo_maximo, "limiar de chegada acima do passo maximo por quadro do catalogo")


func test_C120_limiar_de_chegada_menor_que_fracao_do_lado_do_ringue() -> void:
	var limiar: float = _bal().perambular_chegada
	assert_eq(limiar, 3.0, "limiar de chegada afirmado em 3.0 px (acima da oscilacao de 2 px do repro)")
	assert_lt(limiar, DIAMETRO_RINGUE / FRACAO_DO_RINGUE, "limiar de chegada abaixo de 1/10 do menor lado do ringue (16 px)")


func test_perambular_chegada_default_igual_ao_tres() -> void:
	assert_eq(Balanceamento.new().perambular_chegada, 3.0, "default do @export igual ao .tres")
	assert_eq(_bal().perambular_chegada, Balanceamento.new().perambular_chegada, "tres e default com o mesmo valor")


func test_C76_padrao_e_instancia_unica_e_caminho_estavel() -> void:
	assert_eq(Balanceamento.CAMINHO, "res://dados/balanceamento.tres", "caminho estavel")
	var a: Balanceamento = Balanceamento.padrao()
	var b: Balanceamento = Balanceamento.padrao()
	assert_not_null(a, "padrao() devolve recurso")
	assert_same(a, b, "duas chamadas devolvem a mesma instancia")
	var copia: Balanceamento = a.duplicate() as Balanceamento
	copia.dinheiro_inicial = 1.0
	assert_eq(Balanceamento.padrao().dinheiro_inicial, 160.0, "alterar a copia nao muta o recurso")
