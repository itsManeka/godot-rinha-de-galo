extends GutTest

# M4: as nove racas das fases 3 e 4 no catalogo (atributos, familia, temperamento, Dom, arte) e os Dons na regra.

const RACAS: Dictionary = {
	"Silkie": {"slug": "silkie", "familia": "corte_dos_penachos", "temperamento": "contra_atacador", "tamanho": 0.75},
	"Frizzle": {"slug": "frizzle", "familia": "corte_dos_penachos", "temperamento": "agressivo", "tamanho": 0.85},
	"Peloco": {"slug": "peloco", "familia": "prata_da_casa", "temperamento": "agressivo", "tamanho": 0.95},
	"Modern Game": {"slug": "modern_game", "familia": "turma_do_esporte", "temperamento": "veloz", "tamanho": 1.0},
	"Serama": {"slug": "serama", "familia": "corte_dos_penachos", "temperamento": "agressivo", "tamanho": 0.65},
	"Cochin": {"slug": "cochin", "familia": "pesos_pesados", "temperamento": "contra_atacador", "tamanho": 1.1},
	"Sultan": {"slug": "sultan", "familia": "corte_dos_penachos", "temperamento": "pesado", "tamanho": 0.85},
	"Sussex": {"slug": "sussex", "familia": "da_granja", "temperamento": "contra_atacador", "tamanho": 1.05},
	"Old English Game": {
		"slug": "old_english_game", "familia": "turma_do_esporte", "temperamento": "agressivo", "tamanho": 0.8,
	},
}

var _visual_antes: bool = false


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _visual_antes


func _lutador(raca: String, nivel: int = 0, reforcado: bool = true) -> Lutador:
	var lutador: Lutador = autofree(Lutador.new())
	lutador.configurar(GaloManager.get_galo_por_raca(raca), Controlador.new())
	lutador.fisica_manual = true
	lutador.centro_do_ringue = Vector2.ZERO
	if nivel > 0:
		lutador.aplicar_conexao(nivel, reforcado, true)
	return lutador


func test_passarela_a_esquiva_custa_menos_folego() -> void:
	var com: Lutador = _lutador("Modern Game", 2)
	var sem: Lutador = _lutador("Modern Game")
	assert_almost_eq(sem.custo_da_esquiva(), sem.bal.custo_esquiva, 0.001)
	assert_lt(com.custo_da_esquiva(), sem.custo_da_esquiva())
	var folego: float = com.folego
	var comando: Comando = Comando.new()
	comando.esquivar = true
	com.passo(comando, 1.0 / 60.0)
	assert_almost_eq(folego - com.folego, com.custo_da_esquiva(), 0.01)


func test_peito_estufado_o_golpe_do_rival_alcanca_menos() -> void:
	var serama: Lutador = _lutador("Serama", 2)
	var rival: Lutador = _lutador("Asil")
	assert_lt(serama.tamanho_como_alvo(), serama.tamanho)
	var cheio: float = RegrasLuta.alcance(rival.tamanho, serama.tamanho, rival.bal)
	var curto: float = RegrasLuta.alcance(rival.tamanho, serama.tamanho_como_alvo(), rival.bal)
	rival.oponente = serama
	rival.rotation = 0.0
	serama.position = Vector2((cheio + curto) / 2.0, 0.0)
	rival._direcao_golpe = 0.0
	rival._tentar_acertar()
	assert_eq(rival.golpes_acertados, 0, "a essa distancia o Serama nao e alcancado")


func test_pastel_de_vento_empurra_e_e_empurrado_mais() -> void:
	var cochin: Lutador = _lutador("Cochin", 2)
	assert_gt(cochin.valor_do_dom(Dom.EMPURRAO_RECEBIDO), 1.0)
	assert_gt(cochin.fator_do_empurrao_dado(), 1.0)


func test_edicao_limitada_o_rival_perto_recupera_menos_folego() -> void:
	var sultan: Lutador = _lutador("Sultan", 2)
	var perto: Lutador = _lutador("Asil")
	var longe: Lutador = _lutador("Asil")
	perto.oponente = sultan
	longe.oponente = sultan
	perto.position = Vector2(Dom.RAIO_DA_POMPA - 1.0, 0.0)
	longe.position = Vector2(Dom.RAIO_DA_POMPA + 1.0, 0.0)
	perto.folego = 0.0
	longe.folego = 0.0
	perto._recuperar_folego(0.5)
	longe._recuperar_folego(0.5)
	assert_almost_eq(perto.folego, longe.folego * sultan.valor_do_dom(Dom.REGEN_DO_RIVAL), 0.001)


func test_festa_cancelada_so_vale_mais_tonto_que_o_rival() -> void:
	var sussex: Lutador = _lutador("Sussex", 2)
	sussex.oponente = _lutador("Asil")
	assert_eq(sussex.fator_do_empurrao_dado(), 1.0, "empatados em tontura")
	sussex.tontura = 10.0
	assert_almost_eq(sussex.fator_do_empurrao_dado(), sussex.valor_do_dom(Dom.FORCA_PERDENDO), 0.001)
	assert_gt(sussex.fator_do_empurrao_dado(), 1.0)


func test_fidalgo_so_o_primeiro_golpe_que_acerta_e_mais_forte() -> void:
	var galo: Lutador = _lutador("Old English Game", 2)
	assert_almost_eq(galo.fator_do_empurrao_dado(), galo.valor_do_dom(Dom.PRIMEIRO_ATAQUE), 0.001)
	assert_gt(galo.fator_do_empurrao_dado(), 1.0)
	galo.golpes_acertados = 1
	assert_eq(galo.fator_do_empurrao_dado(), 1.0)


func test_banca_vende_sussex_e_old_english_na_fase_4_e_as_de_luta_depois() -> void:
	var fase_4: PackedStringArray = BancaRegras.racas_da_historia(3, PackedStringArray())
	assert_true(fase_4.has("Sussex") and fase_4.has("Old English Game"))
	assert_false(fase_4.has("Cochin"), "so depois de enfrentada")
	assert_false(BancaRegras.racas_da_historia(2, PackedStringArray()).has("Sussex"))
	var depois: PackedStringArray = BancaRegras.racas_da_historia(4, PackedStringArray())
	for raca: String in ["Modern Game", "Serama", "Cochin", "Sultan"]:
		assert_true(depois.has(raca), raca)


func test_as_nove_racas_estao_no_catalogo_com_familia_temperamento_dom_e_arte() -> void:
	for raca: String in RACAS:
		var esperado: Dictionary = RACAS[raca]
		var galo: Galo = GaloManager.get_galo_por_raca(raca)
		assert_not_null(galo, "%s no catalogo" % raca)
		assert_eq(galo.familia, esperado["familia"], "%s: familia" % raca)
		assert_eq(galo.temperamento, esperado["temperamento"], "%s: temperamento" % raca)
		assert_almost_eq(galo.tamanho, float(esperado["tamanho"]), 0.001, "%s: porte" % raca)
		assert_false(galo.especial, "%s e comum" % raca)
		assert_true(Dom.tem(raca), "%s tem Dom" % raca)
		assert_true(GaloManager.racas_comuns().has(raca), "%s entra no sorteio das comuns" % raca)
		var slug: String = esperado["slug"]
		assert_eq(galo.modelo, "res://assets/modelos/%s/%s.glb" % [slug, slug])
		assert_true(ResourceLoader.exists(galo.modelo), "%s: modelo importado" % raca)
		assert_true(FileAccess.file_exists("res://assets/modelos/%s/%s.materiais.json" % [slug, slug]), "%s: materiais" % raca)
		assert_not_null(RecorteFolha.retrato_composicao(raca), "%s: retrato" % raca)
		assert_not_null(RecorteFolha.icone_composicao(raca), "%s: icone" % raca)


func test_pelucia_o_primeiro_golpe_quase_nao_soma_tontura_e_o_segundo_soma_inteiro() -> void:
	var com: Lutador = _lutador("Silkie", 2)
	var sem: Lutador = _lutador("Silkie")
	var rival: Lutador = _lutador("Asil")
	rival.position = Vector2(-20.0, 0.0)
	com.receber_golpe(rival, 1.0, 20.0)
	sem.receber_golpe(rival, 1.0, 20.0)
	assert_almost_eq(com.tontura, sem.tontura * float(Dom.modificadores("Silkie", true)[Dom.PRIMEIRO_GOLPE]), 0.01)
	var antes: float = com.tontura
	var antes_sem: float = sem.tontura
	com.receber_golpe(rival, 1.0, 20.0)
	sem.receber_golpe(rival, 1.0, 20.0)
	assert_almost_eq(com.tontura - antes, sem.tontura - antes_sem, 0.01, "do segundo em diante, igual")


func test_arrepio_quem_bate_tambem_e_empurrado_um_pouco() -> void:
	var frizzle: Lutador = _lutador("Frizzle", 2)
	var rival: Lutador = _lutador("Asil")
	rival.position = Vector2(-20.0, 0.0)
	frizzle.receber_golpe(rival, 1.0, 10.0)
	var x_antes: float = rival.position.x
	rival.passo(Comando.new(), 1.0 / 60.0)
	assert_lt(rival.position.x, x_antes, "o atacante recua, para longe do Frizzle")
	assert_lt(x_antes - rival.position.x, frizzle.velocidade.length() / 60.0, "um pouco, menos que o golpeado")


func test_orgulho_apanhar_enche_mais_a_garra() -> void:
	var com: Lutador = _lutador("Peloco", 3)
	var rival: Lutador = _lutador("Asil")
	rival.position = Vector2(-20.0, 0.0)
	com.receber_golpe(rival, 1.0, 5.0)
	assert_almost_eq(com.garra, Canto.GARRA_POR_APANHAR * float(Dom.modificadores("Peloco", true)[Dom.GARRA_AO_APANHAR]), 0.01)
	assert_gt(com.garra, Canto.GARRA_POR_APANHAR)


func test_banca_oferece_o_peloco_na_fase_3_e_nao_antes() -> void:
	assert_false(BancaRegras.racas_da_historia(1, PackedStringArray()).has("Peloco"), "fase 2 ainda em curso")
	assert_true(BancaRegras.racas_da_historia(2, PackedStringArray()).has("Peloco"), "Granja feita: a fase 3 comeca")
	assert_false(BancaRegras.racas_da_historia(2, PackedStringArray()).has("Silkie"), "Silkie so depois de enfrentada")
	assert_true(BancaRegras.racas_da_historia(2, PackedStringArray(["Silkie"])).has("Silkie"))
	var possuidas: PackedStringArray = ["Índio Combatente", "Canela-Preta"]
	assert_eq(
		BancaRegras.raca_da_familia("prata_da_casa", possuidas, BancaRegras.racas_da_historia(2, PackedStringArray()), GaloManager.catalogo),
		"Peloco"
	)
