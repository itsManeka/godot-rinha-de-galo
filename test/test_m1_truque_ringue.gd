extends GutTest

# M1 (roteiro novo): truques de chefe (`TruqueChefe`: fantasia e fantasma), a integracao deles com `Lutador.receber_golpe`,
# a opacidade da borda de mato (`RegraRingue`) e a arte do ringue (`ArteRingue`). Lutadores fora da arvore, sem visual.

const RACA: String = "Rhode Island Red"
const FANTASIA_CAIU: String = "A FANTASIA CAIU!"

var _visual_antes: bool = false


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _visual_antes


func _lutador() -> Lutador:
	var galo: Galo = GaloManager.get_galo_por_raca(RACA)
	assert_not_null(galo, "raca %s existe" % RACA)
	var lutador: Lutador = autofree(Lutador.new())
	lutador.configurar(galo, Controlador.new())
	return lutador


func test_criar_truque_vazio_ou_desconhecido_nao_cria_nada() -> void:
	assert_null(TruqueChefe.criar(""), "vazio: sem truque")
	assert_null(TruqueChefe.criar("nao_existe"), "id desconhecido: sem truque")
	assert_true(TruqueChefe.criar(TruqueChefe.FANTASIA) is TruqueChefe.Fantasia, "fantasia cria a fantasia")
	assert_true(TruqueChefe.criar(TruqueChefe.FANTASMA) is TruqueChefe.Fantasma, "fantasma cria o fantasma")
	assert_eq(TruqueChefe.criar(TruqueChefe.FANTASIA).id, "fantasia", "id da fantasia")
	assert_eq(TruqueChefe.criar(TruqueChefe.FANTASMA).id, "fantasma", "id do fantasma")


func test_fantasia_golpe_leve_nao_derruba_a_fantasia() -> void:
	var dono: Lutador = _lutador()
	var f: TruqueChefe.Fantasia = TruqueChefe.criar(TruqueChefe.FANTASIA) as TruqueChefe.Fantasia
	watch_signals(f)
	var velocidade_antes: float = dono.velocidade_maxima
	var resistencia_antes: int = dono.resistencia
	for i: int in 3:
		f.ao_levar_golpe(dono, false)
	assert_false(f.caiu, "leve: a fantasia fica")
	assert_eq(dono.velocidade_maxima, velocidade_antes, "velocidade intacta")
	assert_eq(dono.resistencia, resistencia_antes, "resistencia intacta")
	assert_signal_not_emitted(f, "avisou")
	assert_eq(f.modelo(dono), "", "com a fantasia: o modelo da raca (sem troca)")


func test_fantasia_golpe_pesado_derruba_uma_vez_com_aviso_e_efeitos() -> void:
	var dono: Lutador = _lutador()
	var f: TruqueChefe.Fantasia = TruqueChefe.criar(TruqueChefe.FANTASIA) as TruqueChefe.Fantasia
	watch_signals(f)
	var velocidade_antes: float = dono.velocidade_maxima
	var resistencia_antes: int = dono.resistencia
	f.ao_levar_golpe(dono, true)
	assert_true(f.caiu, "pesado: a fantasia cai")
	assert_almost_eq(
		dono.velocidade_maxima, velocidade_antes * TruqueChefe.Fantasia.FATOR_VELOCIDADE, 0.001, "velocidade x1,25"
	)
	assert_eq(
		dono.resistencia,
		int(float(resistencia_antes) * TruqueChefe.Fantasia.FATOR_RESISTENCIA),
		"resistencia x0,5"
	)
	assert_signal_emitted_with_parameters(f, "avisou", [FANTASIA_CAIU])
	var velocidade_depois: float = dono.velocidade_maxima
	var resistencia_depois: int = dono.resistencia
	f.ao_levar_golpe(dono, true)
	assert_eq(dono.velocidade_maxima, velocidade_depois, "o segundo pesado nao acelera de novo")
	assert_eq(dono.resistencia, resistencia_depois, "o segundo pesado nao derruba de novo")
	assert_signal_emit_count(f, "avisou", 1, "o aviso sai uma vez so")


func test_fantasia_troca_o_modelo_so_depois_de_cair() -> void:
	var dono: Lutador = _lutador()
	var f: TruqueChefe = TruqueChefe.criar(TruqueChefe.FANTASIA)
	assert_eq(f.modelo(dono), "", "antes de cair: modelo da raca")
	f.ao_levar_golpe(dono, true)
	assert_eq(
		f.modelo(dono),
		TruqueChefe.Fantasia.modelo_sem_fantasia(dono.dados_galo.modelo),
		"depois de cair: modelo sem fantasia"
	)
	assert_eq(
		TruqueChefe.Fantasia.modelo_sem_fantasia("res://assets/modelos/galo_esquisito/galo_esquisito.glb"),
		"res://assets/modelos/galo_esquisito_sem/galo_esquisito_sem.glb",
		"pasta e arquivo recebem o sufixo _sem"
	)


func test_fantasma_atravessa_so_quando_nao_esta_atacando() -> void:
	var dono: Lutador = _lutador()
	var f: TruqueChefe = TruqueChefe.criar(TruqueChefe.FANTASMA)
	dono.estado = Lutador.Estado.LIVRE
	assert_true(f.atravessa(dono), "andando: o golpe atravessa")
	dono.estado = Lutador.Estado.ESQUIVANDO
	assert_true(f.atravessa(dono), "esquivando: o golpe atravessa")
	dono.estado = Lutador.Estado.PREPARANDO
	assert_false(f.atravessa(dono), "preparando o golpe: solido")
	dono.estado = Lutador.Estado.CARREGANDO
	assert_false(f.atravessa(dono), "carregando: solido")
	dono.estado = Lutador.Estado.ATIVO
	assert_false(f.atravessa(dono), "no golpe: solido")
	dono.estado = Lutador.Estado.RECUPERANDO
	assert_false(f.atravessa(dono), "recuperando o golpe: solido")
	dono.estado = Lutador.Estado.ATORDOADO
	assert_false(f.atravessa(dono), "atordoado: segue solido ate parar")


func test_fantasma_fica_etereo_fora_do_ataque_e_combina_com_a_regra_do_ringue() -> void:
	var dono: Lutador = _lutador()
	var f: TruqueChefe = TruqueChefe.criar(TruqueChefe.FANTASMA)
	dono.truque = f
	dono.estado = Lutador.Estado.LIVRE
	assert_almost_eq(f.opacidade(dono), TruqueChefe.Fantasma.OPACIDADE_ETEREO, 0.001, "livre: etereo")
	dono.estado = Lutador.Estado.ATIVO
	assert_eq(f.opacidade(dono), 1.0, "atacando: opaco")
	dono.estado = Lutador.Estado.LIVRE
	dono.opacidade_regra = 0.5
	assert_almost_eq(dono.opacidade(), TruqueChefe.Fantasma.OPACIDADE_ETEREO * 0.5, 0.001, "truque x regra do ringue")


func test_golpe_atravessado_devolve_false_emite_sinal_e_nao_soma_tontura() -> void:
	var dono: Lutador = _lutador()
	var de: Lutador = _lutador()
	dono.truque = TruqueChefe.criar(TruqueChefe.FANTASMA)
	dono.estado = Lutador.Estado.LIVRE
	watch_signals(dono)
	var tontura_antes: float = dono.tontura
	var acertou: bool = dono.receber_golpe(de, 1.0, 10.0, false)
	assert_false(acertou, "devolve false: o golpe nao acertou")
	assert_signal_emitted_with_parameters(dono, "golpe_atravessou", [de])
	assert_eq(dono.tontura, tontura_antes, "nao soma tontura")
	assert_eq(dono.estado, Lutador.Estado.LIVRE, "nao vai para atordoado")
	assert_signal_not_emitted(dono, "foi_atacado")


func test_fantasma_solido_no_proprio_golpe_leva_o_golpe_normal() -> void:
	var dono: Lutador = _lutador()
	var de: Lutador = _lutador()
	dono.truque = TruqueChefe.criar(TruqueChefe.FANTASMA)
	dono.estado = Lutador.Estado.ATIVO
	var acertou: bool = dono.receber_golpe(de, 1.0, 10.0, false)
	assert_true(acertou, "solido: o golpe acerta")
	assert_gt(dono.tontura, 0.0, "soma tontura")
	assert_eq(dono.estado, Lutador.Estado.ATORDOADO, "vai para atordoado")


func test_fantasia_pesado_pelo_golpe_real_derruba_e_leve_nao() -> void:
	var dono: Lutador = _lutador()
	var de: Lutador = _lutador()
	var f: TruqueChefe.Fantasia = TruqueChefe.criar(TruqueChefe.FANTASIA) as TruqueChefe.Fantasia
	dono.truque = f
	assert_true(dono.receber_golpe(de, 1.0, 10.0, false), "leve acerta")
	assert_false(f.caiu, "leve pelo golpe real: fantasia fica")
	assert_true(dono.receber_golpe(de, 1.0, 10.0, true), "pesado acerta")
	assert_true(f.caiu, "pesado pelo golpe real: fantasia cai")
	assert_eq(dono.estado, Lutador.Estado.ATORDOADO, "o golpe ainda empurra")


func test_luta_comum_sem_truque_recebe_golpe_normal() -> void:
	var dono: Lutador = _lutador()
	var de: Lutador = _lutador()
	assert_null(dono.truque, "premissa: sem truque")
	assert_true(dono.receber_golpe(de, 1.0, 10.0, true), "sem truque: o golpe acerta")
	assert_eq(dono.estado, Lutador.Estado.ATORDOADO, "sem truque: atordoado")


func test_mato_centro_e_borda() -> void:
	assert_eq(RegraRingue.opacidade_no_mato(0.0, 100.0), 1.0, "centro: inteiro")
	assert_eq(
		RegraRingue.opacidade_no_mato(100.0 - RegraRingue.MATO_LARGURA, 100.0),
		1.0,
		"inicio da faixa de mato: ainda inteiro"
	)
	assert_almost_eq(
		RegraRingue.opacidade_no_mato(100.0, 100.0), RegraRingue.MATO_OPACIDADE, 0.0001, "na borda: quase invisivel"
	)
	assert_almost_eq(
		RegraRingue.opacidade_no_mato(150.0, 100.0), RegraRingue.MATO_OPACIDADE, 0.0001, "fora da borda: segue no minimo"
	)
	var meio: float = RegraRingue.opacidade_no_mato(100.0 - RegraRingue.MATO_LARGURA + RegraRingue.MATO_TRANSICAO / 2.0, 100.0)
	assert_between(meio, RegraRingue.MATO_OPACIDADE, 1.0, "no meio da transicao: entre os dois")


func test_regra_vazia_ou_desconhecida_e_sempre_opaca() -> void:
	assert_eq(RegraRingue.opacidade("", 99.0, 100.0), 1.0, "regra vazia: sempre 1")
	assert_eq(RegraRingue.opacidade("nao_existe", 100.0, 100.0), 1.0, "regra desconhecida: 1")
	assert_eq(RegraRingue.opacidade(RegraRingue.MATO, 0.0, 100.0), 1.0, "regra mato no centro: 1")


func test_transicao_do_mato_e_monotonica_ao_se_afastar() -> void:
	var anterior: float = 2.0
	for i: int in range(0, 121):
		var atual: float = RegraRingue.opacidade_no_mato(float(i), 100.0)
		assert_lte(atual, anterior + 0.000001, "nao sobe ao se afastar do centro: %d" % i)
		anterior = atual
	assert_almost_eq(anterior, RegraRingue.MATO_OPACIDADE, 0.0001, "no fim: o minimo do mato")


func test_arte_de_ringue_conhece_os_ids_e_cai_no_padrao() -> void:
	assert_true(ArteRingue.e_padrao(""), "vazio: padrao")
	assert_true(ArteRingue.e_padrao("padrao"), "id padrao")
	assert_true(ArteRingue.e_padrao("nao_existe"), "id desconhecido: padrao")
	assert_false(ArteRingue.e_padrao("giz"), "giz existe")
	assert_false(ArteRingue.e_padrao("terreiro"), "terreiro existe")


func test_arte_de_ringue_entrega_os_arquivos_certos() -> void:
	assert_eq(ArteRingue.chao("giz").resource_path, ArteRingue.CHAO % "giz", "chao do giz")
	assert_eq(ArteRingue.circulo("giz").resource_path, ArteRingue.CIRCULO % "giz", "circulo do giz")
	assert_eq(ArteRingue.chao("terreiro").resource_path, ArteRingue.CHAO % "terreiro", "chao do terreiro")
	assert_eq(ArteRingue.circulo("terreiro").resource_path, ArteRingue.CIRCULO % "terreiro", "circulo do terreiro")
	assert_eq(ArteRingue.chao("nao_existe").resource_path, ArteRingue.CHAO_PADRAO, "chao desconhecido: padrao")
	assert_eq(ArteRingue.circulo("").resource_path, ArteRingue.CIRCULO_PADRAO, "circulo vazio: padrao")
