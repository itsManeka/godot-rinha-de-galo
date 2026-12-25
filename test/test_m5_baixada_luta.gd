extends GutTest

# M5: a regra dos amplificadores, o truque das notas de atualizacao e os Dons das racas da fase 6.

const CENTRO: Vector2 = Vector2(240.0, 135.0)
const PASSO: float = 1.0 / 60.0

var _visual_antes: bool = false


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _visual_antes


func _lutador(raca: String, nivel: int = Conexao.NIVEL_GARRA) -> Lutador:
	var galo: Lutador = autofree(Lutador.new())
	galo.configurar(GaloManager.get_galo_por_raca(raca), Controlador.new(), Balanceamento.padrao())
	galo.aplicar_conexao(nivel, true, false)
	galo.fisica_manual = true
	galo.centro_do_ringue = CENTRO
	galo.position = CENTRO
	return galo


func _par(a: String, b: String) -> Array[Lutador]:
	var um: Lutador = _lutador(a)
	var outro: Lutador = _lutador(b)
	um.oponente = outro
	outro.oponente = um
	return [um, outro]


func test_o_tranco_empurra_para_fora_e_o_pesado_menos() -> void:
	var leve: Vector2 = RegraRingue.impulso_do_tranco(CENTRO + Vector2(30, 0), CENTRO, 18)
	var pesado: Vector2 = RegraRingue.impulso_do_tranco(CENTRO + Vector2(30, 0), CENTRO, 44)
	assert_gt(leve.x, pesado.x)
	assert_gt(pesado.x, 0.0)
	assert_eq(RegraRingue.impulso_do_tranco(CENTRO, CENTRO, 20), Vector2.ZERO)


func test_o_relogio_avisa_antes_e_tranca_aos_6_e_aos_15() -> void:
	var galos: Array[Lutador] = _par("Brahma", "Leghorn")
	var amplificadores: Amplificadores = Amplificadores.new()
	var eventos: Array = []
	for i: int in 16 * 60:
		var evento: Amplificadores.Evento = amplificadores.passo(PASSO, galos, CENTRO)
		if evento != Amplificadores.Evento.NADA:
			eventos.append([evento, amplificadores.relogio])
	assert_eq(eventos.size(), 4)
	assert_eq(eventos[0][0], Amplificadores.Evento.AVISO)
	assert_almost_eq(float(eventos[0][1]), 4.8, 0.05)
	assert_eq(eventos[1][0], Amplificadores.Evento.TRANCO)
	assert_almost_eq(float(eventos[1][1]), 6.0, 0.05)
	assert_almost_eq(float(eventos[3][1]), 15.0, 0.05)


func test_a_ia_alta_sai_da_borda_durante_o_aviso() -> void:
	var galos: Array[Lutador] = _par("Brahma", "Brahma")
	galos[0].position = CENTRO + Vector2(60, 0)
	galos[1].position = CENTRO - Vector2(20, 0)
	galos[0].tranco_em = 1.0
	var sorteio: RandomNumberGenerator = RandomNumberGenerator.new()
	sorteio.seed = 1
	var ia: ControladorIA = ControladorIA.new(null, NivelIA.por_numero(5), sorteio)
	ia.centro_do_ringue = CENTRO
	var andou_para_o_centro: int = 0
	for i: int in 60:
		var comando: Comando = ia.comando(galos[0], galos[1], PASSO)
		if comando.direcao.x < -0.9:
			andou_para_o_centro += 1
	assert_gt(andou_para_o_centro, 20)


func test_as_notas_saem_em_ordem_valem_para_os_dois_e_se_desligam() -> void:
	var galos: Array[Lutador] = _par("Brahma", "HellGalo")
	var truque: TruqueChefe.Notas = TruqueChefe.criar(TruqueChefe.NOTAS) as TruqueChefe.Notas
	truque.semear(7)
	var anuncios: Array[String] = []
	truque.anunciou.connect(func(texto: String, _antes: float, _duracao: float) -> void: anuncios.append(texto))
	var dobrado: bool = false
	var infinito: bool = false
	for i: int in 45 * 60:
		truque.ao_passo(galos[1], PASSO)
		dobrado = dobrado or (galos[0].fator_empurrao_da_regra == 2.0 and galos[1].fator_empurrao_da_regra == 2.0)
		infinito = infinito or (galos[0].folego_infinito and galos[1].folego_infinito)
	assert_true(dobrado)
	assert_true(infinito)
	assert_eq(anuncios.size(), 4)
	assert_true(anuncios[0].begins_with("Versão 1.0.3"))
	assert_true(anuncios[1].begins_with("1.0.4") or anuncios[1].contains("1.0.4"))
	assert_true(anuncios[2].contains("1.0.5"))
	assert_true(anuncios[3].contains("1.0.6"))


func test_a_mesma_semente_repete_a_ordem_das_notas() -> void:
	var um: TruqueChefe.Notas = TruqueChefe.Notas.new()
	var outro: TruqueChefe.Notas = TruqueChefe.Notas.new()
	um.semear(99)
	outro.semear(99)
	for i: int in 9:
		assert_eq(um.nota_de_numero(i)["texto"], outro.nota_de_numero(i)["texto"])


func test_a_luta_contra_o_maneka_se_repete_com_a_mesma_semente() -> void:
	var opcoes: Dictionary = {"regra": RegraRingue.AMPLIFICADORES, "conexao_a": 4, "conexao_b": 4, "dom_b": true}
	var resultados: PackedStringArray = []
	for i: int in 2:
		var resumo: Dictionary = SimuladorLuta.serie(
			GaloManager.get_galo_por_raca("Albany"), GaloManager.get_galo_por_raca("HellGalo"), 3, 3, 4, 11, null,
			TruqueChefe.NOTAS, opcoes
		)
		resultados.append(str(resumo))
	assert_eq(resultados[0], resultados[1])


func test_dons_das_racas_da_fase_6() -> void:
	var suéter: Lutador = _lutador("Sweater")
	assert_eq(suéter._fator_do_dom_na_velocidade(), 1.0, "no meio, sem bonus")
	suéter.position = CENTRO + Vector2(70, 0)
	assert_gt(suéter._fator_do_dom_na_velocidade(), 1.0)
	assert_gt(_lutador("Hatch").valor_do_dom(Dom.EMPURRAO_CARREGADO), 1.0)
	assert_gt(_lutador("Kelso").valor_do_dom(Dom.CONTRA_TARDE), 1.0)
	assert_lt(_lutador("Roundhead").valor_do_dom(Dom.ATORDOAMENTO), 1.0)
	assert_gt(_lutador("Malaio").valor_do_dom(Dom.ALCANCE), 1.0)


func test_o_sorteio_do_albany_melhora_um_atributo() -> void:
	for atributo: int in Dom.ATRIBUTOS_DO_SORTEIO:
		var mods: Dictionary = Dom.modificadores("Albany", true)
		Dom.aplicar_sorteio(mods, atributo)
		var melhorados: int = 0
		for chave: String in [Dom.EMPURRAO_DADO, Dom.VELOCIDADE, Dom.EMPURRAO_RECEBIDO]:
			if not is_equal_approx(float(mods[chave]), 1.0):
				melhorados += 1
		assert_eq(melhorados, 1)
