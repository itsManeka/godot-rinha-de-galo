extends GutTest

# M4: Silkie, Frizzle e Peloco no catalogo (atributos, familia, temperamento, Dom, arte) e os tres Dons na regra.

const RACAS: Dictionary = {
	"Silkie": {"slug": "silkie", "familia": "corte_dos_penachos", "temperamento": "contra_atacador", "tamanho": 0.75},
	"Frizzle": {"slug": "frizzle", "familia": "corte_dos_penachos", "temperamento": "agressivo", "tamanho": 0.85},
	"Peloco": {"slug": "peloco", "familia": "prata_da_casa", "temperamento": "agressivo", "tamanho": 0.95},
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


func test_as_tres_racas_estao_no_catalogo_com_familia_temperamento_dom_e_arte() -> void:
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
