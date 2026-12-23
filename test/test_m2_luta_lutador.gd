extends GutTest

## Lutador da Frente A (M2): contadores de gosto, Garra, Canto e Dom aplicados. Lutadores fora da arvore, dirigidos a mao
## (`passo`), sem visual. O `_registrar_acerto` e chamado direto onde o teste quer o acerto sem montar a luta inteira.

var _bal: Balanceamento = null
var _vivos: Array[Lutador] = []


func before_each() -> void:
	Lutador.sem_visual = true
	_bal = Balanceamento.padrao()


func after_each() -> void:
	Lutador.sem_visual = false
	GeometriaRingue.definir_fator_raio(1.0)
	for vivo: Lutador in _vivos:
		vivo.free()
	_vivos.clear()


func _galo(raca: String, temperamento: String) -> Galo:
	var galo: Galo = Galo.new()
	galo.raca = raca
	galo.temperamento = temperamento
	galo.forca = 100
	galo.resistencia = 20
	return galo


func _lutador(raca: String = "Teste", temperamento: String = "") -> Lutador:
	var lutador: Lutador = Lutador.new()
	_vivos.append(lutador)
	lutador.configurar(_galo(raca, temperamento), Controlador.new(), _bal)
	lutador.fisica_manual = true
	lutador.centro_do_ringue = Vector2.ZERO
	return lutador


func _comando(canto: bool = false, esquivar: bool = false) -> Comando:
	var cmd: Comando = Comando.new()
	cmd.canto = canto
	cmd.esquivar = esquivar
	cmd.direcao = Vector2.RIGHT
	return cmd


func test_sem_vinculo_o_galo_segue_neutro() -> void:
	var galo: Lutador = _lutador("Brahma", "")
	assert_eq(galo.conexao_nivel, Conexao.NIVEL_MINIMO, "sem vinculo: nivel 1")
	assert_false(galo.garra_ativa, "sem vinculo: sem Garra")
	assert_false(galo.pode_cantar(), "sem Garra nao canta")
	assert_eq(galo.valor_do_dom(Dom.EMPURRAO_RECEBIDO), 1.0, "sem Dom: empurrao neutro")


func test_gosto_sequencia_conta_tres_bicadas_limpas_e_enche_garra() -> void:
	var galo: Lutador = _lutador("Teste", "agressivo")
	galo.aplicar_conexao(3, true, true)
	watch_signals(galo)
	assert_true(galo.garra_ativa, "Conexao 3 libera Garra")
	for i: int in 3:
		galo._registrar_acerto(false)
	assert_eq(galo.sequencias, 1, "tres bicadas limpas: uma sequencia")
	assert_eq(galo.feitos_do_gosto(), 1, "o feito do gosto (agressivo: sequencia) conta 1")
	assert_eq(galo.garra, Canto.GARRA_POR_FEITO + 3.0 * Canto.GARRA_POR_ACERTO, "feito + 3 acertos na Garra")
	assert_signal_emitted(galo, "fez_do_gosto")


func test_garra_nao_existe_abaixo_da_conexao_3() -> void:
	var galo: Lutador = _lutador("Teste", "agressivo")
	galo.aplicar_conexao(2, true, true)
	galo._registrar_acerto(false)
	assert_false(galo.garra_ativa, "Conexao 2: sem Garra")
	assert_eq(galo.garra, 0.0, "sem Garra a barra fica em zero")


func test_pode_cantar_so_com_garra_cheia_e_uma_vez() -> void:
	var galo: Lutador = _lutador("Teste", "pesado")
	galo.aplicar_conexao(4, true, true)
	galo.garra = 50.0
	assert_false(galo.pode_cantar(), "garra pela metade nao canta")
	galo.garra = Canto.GARRA_MAXIMA
	assert_true(galo.pode_cantar(), "garra cheia, livre: canta")
	galo.canto_usado = true
	assert_false(galo.pode_cantar(), "uma vez por luta")


func test_canto_espelho_devolve_o_golpe_ao_atacante() -> void:
	var espelho: Lutador = _lutador("Teste", "")
	var atacante: Lutador = _lutador("Teste", "pesado")
	espelho.aplicar_conexao(4, true, true)
	espelho.garra = Canto.GARRA_MAXIMA
	espelho.oponente = atacante
	atacante.oponente = espelho
	espelho.passo(_comando(true), 0.01)
	assert_eq(espelho.estado, Lutador.Estado.CANTANDO, "o Canto comeca: CANTANDO")
	espelho.passo(_comando(), 0.1)
	var recebeu: bool = espelho.receber_golpe(atacante, 1.0, 11.0, false)
	assert_false(recebeu, "o espelho nao deixa o golpe acertar")
	assert_gt(atacante.tontura, 0.0, "o golpe volta ao atacante e tonteia")
	assert_eq(espelho.golpes_acertados, 1, "a devolucao conta como acerto do espelho")


func test_canto_que_erra_fica_exposto_sem_agir() -> void:
	var galo: Lutador = _lutador("Teste", "veloz")
	galo.aplicar_conexao(4, true, true)
	galo.garra = Canto.GARRA_MAXIMA
	galo.passo(_comando(true), 0.01)
	for i: int in 14:
		galo.passo(_comando(), 0.05)
	assert_eq(galo.estado, Lutador.Estado.RECUPERANDO, "sem ninguem no corredor: exposto (0,7 s)")
	for i: int in 26:
		galo.passo(_comando(), 0.05)
	assert_eq(galo.estado, Lutador.Estado.LIVRE, "a exposicao acaba em cerca de 1 s")


func test_esquiva_limpa_conta_para_o_gosto_esquiva() -> void:
	var galo: Lutador = _lutador("Teste", "veloz")
	galo.aplicar_conexao(3, true, true)
	var rival: Lutador = _lutador("Teste", "")
	galo.passo(_comando(false, true), 0.01)
	assert_eq(galo.estado, Lutador.Estado.ESQUIVANDO, "esquiva comeca")
	var recebeu: bool = galo.receber_golpe(rival, 1.0, 11.0, false)
	assert_false(recebeu, "esquiva limpa: o golpe passa")
	assert_eq(galo.esquivas_boas, 1, "a esquiva conta")
	assert_eq(galo.feitos_do_gosto(), 1, "gosto veloz = esquiva limpa")
	assert_eq(galo.garra, Canto.GARRA_POR_FEITO, "o feito enche a Garra")


func test_revide_conta_acerto_logo_depois_da_esquiva() -> void:
	var galo: Lutador = _lutador("Teste", "contra_atacador")
	galo.aplicar_conexao(2, true, false)
	galo.passo(_comando(false, true), 0.01)
	galo._ultima_esquiva = galo._tempo_total
	galo._registrar_acerto(false)
	assert_eq(galo.revides, 1, "acerto dentro da janela do revide conta")
	galo._registrar_acerto(false)
	assert_eq(galo.revides, 1, "o revide so vale uma vez por esquiva")


func test_dom_brahma_reduz_o_empurrao_recebido() -> void:
	var neutro: Lutador = _lutador("Brahma", "")
	var com_dom: Lutador = _lutador("Brahma", "")
	com_dom.aplicar_conexao(2, true, false)
	var atacante: Lutador = _lutador("Teste", "")
	neutro.receber_golpe(atacante, 1.0, 11.0, false)
	com_dom.receber_golpe(atacante, 1.0, 11.0, false)
	assert_almost_eq(com_dom.velocidade.length() / neutro.velocidade.length(), 0.88, 0.001, "Brahma: empurrao x0.88")
