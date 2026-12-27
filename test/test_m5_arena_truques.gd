extends GutTest

# M5: os truques da fase 7 (manjado, mascarado, turbo e quina) e a melhor de tres.

const CENTRO: Vector2 = Vector2.ZERO
const PASSO: float = 1.0 / 60.0

var _visual_antes: bool = false


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _visual_antes


func _lutador(raca: String) -> Lutador:
	var galo: Lutador = autofree(Lutador.new())
	galo.configurar(GaloManager.get_galo_por_raca(raca), Controlador.new(), Balanceamento.padrao())
	galo.fisica_manual = true
	galo.centro_do_ringue = CENTRO
	galo.position = CENTRO
	return galo


func _passos(truque: TruqueChefe, dono: Lutador, segundos: float) -> void:
	for i: int in ceili(segundos / PASSO):
		truque.ao_passo(dono, PASSO)


func test_o_tiao_manja_o_golpe_mais_usado() -> void:
	assert_false(ControladorIA.manjou(2, 0, false), "cedo demais para ter um preferido")
	assert_true(ControladorIA.manjou(4, 1, false), "so bicada")
	assert_false(ControladorIA.manjou(4, 1, true))
	assert_true(ControladorIA.manjou(4, 3, true), "so golpe carregado")
	var ia: ControladorIA = TruqueChefe.criar(TruqueChefe.MANJADO).criar_controlador(
		Temperamento.por_id("veloz"), NivelIA.por_numero(3)
	)
	assert_true(ia.estuda_o_rival)


func test_o_mascarado_fica_solido_por_menos_tempo_que_o_prata() -> void:
	var prata: TruqueChefe.Fantasma = TruqueChefe.criar(TruqueChefe.FANTASMA) as TruqueChefe.Fantasma
	var mascarado: TruqueChefe.Fantasma = TruqueChefe.criar(TruqueChefe.MASCARADO) as TruqueChefe.Fantasma
	assert_lt(mascarado.duracao_do_cansaco, prata.duracao_do_cansaco)


func test_o_turbo_nao_se_empurra_e_sai_sozinho() -> void:
	var dono: Lutador = _lutador("Shamo")
	var rival: Lutador = _lutador("Índio Combatente")
	var forca: int = dono.forca
	var porte: float = dono.tamanho
	var truque: TruqueChefe.Turbo = TruqueChefe.criar(TruqueChefe.TURBO) as TruqueChefe.Turbo
	dono.truque = truque
	truque.preparar(dono)
	assert_gt(dono.forca, forca)
	assert_gt(dono.tamanho, porte)
	rival.position = CENTRO - Vector2(20.0, 0.0)
	assert_false(dono.receber_golpe(rival, 1.0, 20.0, true))
	assert_eq(dono.tontura, 0.0)
	assert_eq(dono.position, CENTRO)
	_passos(truque, dono, TruqueChefe.Turbo.SAI_EM + 0.1)
	assert_true(truque.saindo and dono.sem_borda)
	var ia: ControladorIA = truque.criar_controlador(Temperamento.por_id("agressivo"), NivelIA.por_numero(4))
	ia.centro_do_ringue = CENTRO
	dono.position = CENTRO + Vector2(30.0, 0.0)
	var comando: Comando = ia.comando(dono, rival, PASSO)
	assert_gt(comando.direcao.x, 0.9, "anda para fora")
	assert_false(comando.atacar)


func test_a_luta_do_turbo_se_ganha_so_aguentando() -> void:
	var parado: Controlador = Controlador.new()
	var r: Dictionary = SimuladorLuta.lutar(
		GaloManager.get_galo_por_raca("Brahma"), GaloManager.get_galo_por_raca("Shamo"), 3, 1, 7,
		null, parado, TruqueChefe.TURBO
	)
	assert_eq(int(r["golpes_a"]), 0, "o jogador nao bate")
	assert_true(int(r["fim"]) == SimuladorLuta.Fim.A_VENCEU or int(r["fim"]) == SimuladorLuta.Fim.B_VENCEU)


func test_melhor_de_tres() -> void:
	var placar: MelhorDeTres = MelhorDeTres.new()
	assert_false(placar.registrar(1))
	assert_false(placar.registrar(-1))
	assert_eq(placar.round_atual(), 3)
	assert_true(placar.registrar(1))
	assert_eq(placar.vencedor(), 1)
	var empatado: MelhorDeTres = MelhorDeTres.new()
	for i: int in MelhorDeTres.MAXIMO - 1:
		assert_false(empatado.registrar(0))
	assert_true(empatado.registrar(-1))
	assert_eq(empatado.vencedor(), -1)


func test_a_quina_troca_o_temperamento_a_cada_round() -> void:
	var dono: Lutador = _lutador("Galo 3D")
	var truque: TruqueChefe.Quina = TruqueChefe.criar(TruqueChefe.QUINA) as TruqueChefe.Quina
	assert_true(truque.em_rounds())
	truque.preparar(dono)
	var ids: PackedStringArray = []
	var forcas: Array[int] = []
	for indice: int in 4:
		truque.comecar_round(dono, indice)
		ids.append(dono.temperamento_id)
		forcas.append(dono.forca)
	assert_eq(ids, PackedStringArray(["veloz", "pesado", "contra_atacador", "veloz"]))
	assert_eq(forcas[3], forcas[0], "os fatores nao se acumulam")
	assert_eq(truque.texto_do_round(1), "VIROU A QUINA: PESADO")


func test_o_novo_round_devolve_o_galo_inteiro() -> void:
	var galo: Lutador = _lutador("Brahma")
	galo.tontura = 40.0
	galo.folego = 1.0
	galo.set_terminou(true)
	galo.novo_round(Vector2(10.0, 0.0))
	assert_eq(galo.tontura, 0.0)
	assert_eq(galo.folego, galo.folego_teto)
	assert_false(galo.terminou)
	assert_eq(galo.position, Vector2(10.0, 0.0))


func test_a_luta_contra_o_laerte_tem_pelo_menos_dois_rounds_e_se_repete() -> void:
	var a: Galo = GaloManager.get_galo_por_raca("Índio Combatente")
	var b: Galo = GaloManager.get_galo_por_raca("Galo 3D")
	var um: Dictionary = SimuladorLuta.lutar(a, b, 3, 3, 99, null, null, TruqueChefe.QUINA)
	var dois: Dictionary = SimuladorLuta.lutar(a, b, 3, 3, 99, null, null, TruqueChefe.QUINA)
	assert_gte(int(um["rounds"]), 2)
	assert_eq(int(um["fim"]), int(dois["fim"]))
	assert_eq(float(um["duracao"]), float(dois["duracao"]))
