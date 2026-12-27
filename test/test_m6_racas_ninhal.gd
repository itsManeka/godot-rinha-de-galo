extends GutTest

# M6: as sete racas do cofre (catalogo, porte, Dom na regra) e onde elas podem aparecer.

const PASSO: float = 1.0 / 60.0

const RACAS: Dictionary = {
	"Caneludo do Catolé": {"familia": "prata_da_casa", "temperamento": "pesado", "tamanho": 1.1},
	"Cornish": {"familia": "pesos_pesados", "temperamento": "agressivo", "tamanho": 1.15},
	"Bankiva": {"familia": "mestres_do_oriente", "temperamento": "veloz", "tamanho": 0.75},
	"Phoenix": {"familia": "corte_dos_penachos", "temperamento": "veloz", "tamanho": 0.85},
	"Sebright": {"familia": "corte_dos_penachos", "temperamento": "veloz", "tamanho": 0.65},
	"Araucana": {"familia": "ocultas", "temperamento": "contra_atacador", "tamanho": 0.9},
	"Ameraucana": {"familia": "ocultas", "temperamento": "agressivo", "tamanho": 1.0},
}

var _visual_antes: bool = false
var _posjogo_antes: Dictionary = {}


func before_each() -> void:
	_visual_antes = Lutador.sem_visual
	Lutador.sem_visual = true
	_posjogo_antes = Dados.posjogo.duplicate()
	Dados.posjogo = {}


func after_each() -> void:
	Lutador.sem_visual = _visual_antes
	Dados.posjogo = _posjogo_antes


func _lutador(raca: String, nivel: int = 0) -> Lutador:
	var lutador: Lutador = autofree(Lutador.new())
	lutador.configurar(GaloManager.get_galo_por_raca(raca), Controlador.new())
	lutador.fisica_manual = true
	lutador.centro_do_ringue = Vector2.ZERO
	if nivel > 0:
		lutador.aplicar_conexao(nivel, true, true)
	return lutador


func _empurrao_de_um_golpe(alvo: Lutador) -> float:
	var rival: Lutador = _lutador("Asil")
	rival.position = alvo.position - Vector2(10.0, 0.0)
	alvo.receber_golpe(rival, 1.0, 10.0)
	return alvo.velocidade.length()


func test_as_sete_estao_no_catalogo_com_familia_porte_e_dom() -> void:
	for raca: String in RACAS:
		var galo: Galo = GaloManager.get_galo_por_raca(raca)
		assert_not_null(galo, raca)
		assert_eq(galo.familia, str(RACAS[raca]["familia"]), raca)
		assert_eq(galo.temperamento, str(RACAS[raca]["temperamento"]), raca)
		assert_almost_eq(galo.tamanho, float(RACAS[raca]["tamanho"]), 0.001, raca)
		assert_true(galo.so_no_ninhal, raca)
		assert_true(ResourceLoader.exists(galo.modelo), "%s: modelo" % raca)
		assert_not_null(RecorteFolha.retrato_composicao(raca), "%s: retrato" % raca)
		assert_true(Dom.tem(raca), "%s: Dom" % raca)


func test_so_chegam_pelo_ninhal_do_pos_jogo() -> void:
	var ninhal: GDScript = load("res://menus/Ninhal.gd")
	var antes: PackedStringArray = ninhal.racas_oferecidas(false, PackedStringArray())
	var depois: PackedStringArray = ninhal.racas_oferecidas(true, PackedStringArray())
	for raca: String in RACAS:
		assert_false(antes.has(raca), "%s fora do ninhal antes do fim" % raca)
		assert_true(depois.has(raca), "%s no ninhal depois do fim" % raca)
		var familia: String = str(RACAS[raca]["familia"])
		var apresentada: PackedStringArray = [raca]
		assert_eq(
			BancaRegras.raca_da_familia(familia, PackedStringArray(), apresentada, GaloManager.catalogo), "",
			"%s nunca na banca" % raca
		)
	for i: int in 400:
		assert_false(RACAS.has(GaloManager.get_galo_aleatorio_normal().get_raca()), "fora da rua antes do fim")
	assert_false(RACAS.has(Ovos.raca_que_nasce(Ovos.MISTERIOSO, GaloManager.racas_comuns())))
	assert_gt(float(ninhal.preco_da("Bankiva")), float(ninhal.preco_da("Cornish")), "o Bankiva e raro")


func test_passada_anda_inteira_enquanto_carrega() -> void:
	var com: Lutador = _lutador("Caneludo do Catolé", 2)
	var sem: Lutador = _lutador("Caneludo do Catolé")
	for galo: Lutador in [com, sem]:
		galo.estado = Lutador.Estado.CARREGANDO
		var comando: Comando = Comando.new()
		comando.atacar = true
		comando.direcao = Vector2.RIGHT
		for i: int in 40:
			galo.passo(comando, PASSO)
	assert_almost_eq(com.velocidade.length(), com.velocidade_maxima, 0.5)
	assert_lt(sem.velocidade.length(), com.velocidade.length())


func test_vocacao_errada_parado_no_centro_quase_nao_sai_do_lugar() -> void:
	var com: Lutador = _lutador("Cornish", 2)
	var sem: Lutador = _lutador("Cornish")
	var parado: float = _empurrao_de_um_golpe(com)
	assert_lt(parado, _empurrao_de_um_golpe(sem) * 0.5)
	var longe: Lutador = _lutador("Cornish", 2)
	var longe_sem: Lutador = _lutador("Cornish")
	var perto_da_borda: Vector2 = Vector2(GeometriaRingue.raio_colisao() * 0.8, 0.0)
	longe.position = perto_da_borda
	longe_sem.position = perto_da_borda
	assert_almost_eq(_empurrao_de_um_golpe(longe), _empurrao_de_um_golpe(longe_sem), 0.01, "fora do centro, nada")


func test_avo_de_todos_luta_com_o_dom_do_rival() -> void:
	var bankiva: Lutador = _lutador("Bankiva", 2)
	assert_eq(bankiva.valor_do_dom(Dom.CUSTO_BICADA), 1.0, "sem rival ainda")
	bankiva.oponente = _lutador("Rhode Island Red")
	assert_lt(bankiva.valor_do_dom(Dom.CUSTO_BICADA), 1.0)
	var sem_vinculo: Lutador = _lutador("Bankiva")
	sem_vinculo.oponente = _lutador("Rhode Island Red")
	assert_eq(sem_vinculo.valor_do_dom(Dom.CUSTO_BICADA), 1.0)
	var espelho: Lutador = _lutador("Bankiva", 2)
	espelho.oponente = _lutador("Bankiva", 2)
	assert_eq(espelho.valor_do_dom(Dom.CUSTO_BICADA), 1.0, "Bankiva contra Bankiva nao copia nada")


func test_avo_de_todos_mantem_o_cansaco() -> void:
	var bankiva: Lutador = _lutador("Bankiva", 2)
	bankiva.cansar(3)
	var teto: float = bankiva.folego_teto
	bankiva.oponente = _lutador("Rhode Island Red")
	assert_almost_eq(bankiva.folego_teto, teto, 0.001)


func test_fenix_volta_da_borda_com_a_tontura_pela_metade_uma_vez() -> void:
	var fenix: Lutador = _lutador("Phoenix", 2)
	var fora: Vector2 = Vector2(GeometriaRingue.raio_colisao() + 2.0, 0.0)
	fenix.tontura = 60.0
	fenix.estado = Lutador.Estado.ATORDOADO
	fenix.position = fora
	fenix.velocidade = Vector2(30.0, 0.0)
	fenix.passo(Comando.new(), PASSO)
	assert_almost_eq(fenix.tontura, 30.0, 0.01)
	assert_lt(fenix.position.length(), GeometriaRingue.raio_colisao())
	fenix.estado = Lutador.Estado.ATORDOADO
	fenix.position = fora
	fenix.velocidade = Vector2(30.0, 0.0)
	fenix.passo(Comando.new(), PASSO)
	assert_gt(fenix.position.length(), GeometriaRingue.raio_colisao(), "a segunda vez sai")


func test_citado_por_darwin_a_esquiva_cresce_a_cada_esquiva_limpa() -> void:
	var com: Lutador = _lutador("Sebright", 2)
	var inicio: float = com.fator_da_esquiva()
	com.esquivas_boas = 2
	var depois: float = com.fator_da_esquiva()
	assert_gt(depois, inicio)
	com.esquivas_boas = 50
	assert_almost_eq(com.fator_da_esquiva(), 1.4, 0.001, "tem teto")
	var sem: Lutador = _lutador("Sebright")
	sem.esquivas_boas = 3
	assert_eq(sem.fator_da_esquiva(), 1.0)


func test_ovo_azul_sorteia_um_efeito_que_vale_na_luta() -> void:
	var chaves: Array[String] = [Dom.EMPURRAO_DADO, Dom.VELOCIDADE, Dom.FOLEGO_MAXIMO]
	for raca: String in ["Araucana", "Ameraucana"]:
		for qual: int in chaves.size():
			var galo: Lutador = _lutador(raca)
			galo.atributo_sorteado = qual
			galo.aplicar_conexao(2, true, true)
			assert_gt(galo.valor_do_dom(chaves[qual]), 1.0, "%s efeito %d" % [raca, qual])
			assert_ne(Dom.texto_da_surpresa(qual), "")
	var barra: Lutador = _lutador("Araucana")
	barra.atributo_sorteado = 2
	barra.aplicar_conexao(2, true, true)
	assert_gt(barra.folego_teto, barra.bal.folego_max)
