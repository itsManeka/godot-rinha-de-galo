extends GutTest

# M1 (roteiro novo): simulacao IA contra IA (`SimuladorLuta.serie`) do desafiante da historia contra o chefe de cada fase
# que tem truque (fantasia: Rei dos Mendigos; fantasma: Dona Lenora), com o truque e o mesmo confronto sem ele (controle).
# So invariantes: toda luta termina, a soma dos resultados e o total, a duracao fica no tempo da rinha. As faixas de
# vitoria nao sao assertadas: saem pelo gut.p para leitura do orchestrator.

const SEMENTE: int = 4242
const LUTAS: int = 200
const NIVEL_DESAFIANTE: int = 3
const MARGEM_DURACAO: float = 1.0


func _serie(luta_id: String, com_truque: bool) -> Dictionary:
	var luta: LutaDef = Campanha.luta_por_id(CampanhaDef.padrao(), luta_id)
	assert_not_null(luta, "luta %s existe" % luta_id)
	var desafiante: Galo = GaloManager.get_galo_por_raca(Dados.RACA_INICIAL)
	var chefe: Galo = GaloManager.get_galo_por_raca(luta.raca)
	assert_not_null(chefe, "raca do chefe %s existe" % luta.raca)
	var truque: String = luta.truque if com_truque else ""
	return SimuladorLuta.serie(desafiante, chefe, NIVEL_DESAFIANTE, luta.nivel_ia, LUTAS, SEMENTE, null, truque)


func _confere_invariantes(resumo: Dictionary, rotulo: String) -> void:
	var bal: Balanceamento = Balanceamento.padrao()
	assert_eq(resumo["lutas"], LUTAS, "%s: numero de lutas" % rotulo)
	var total: int = int(resumo["vitorias_a"]) + int(resumo["vitorias_b"]) + int(resumo["empates"])
	assert_eq(total, LUTAS, "%s: vitorias do desafiante + do chefe + empates = total" % rotulo)
	assert_gt(float(resumo["duracao_media"]), 0.0, "%s: as lutas duram" % rotulo)
	assert_lte(float(resumo["duracao_max"]), float(bal.tempo_rinha) + MARGEM_DURACAO, "%s: nenhuma luta passa do tempo da rinha" % rotulo)
	assert_gte(float(resumo["duracao_min"]), 0.0, "%s: duracao nao negativa" % rotulo)
	assert_lte(int(resumo["saidas_sozinho"]), LUTAS, "%s: saidas sozinhas dentro do total" % rotulo)


func _imprime(rotulo: String, resumo: Dictionary) -> void:
	gut.p(
		"%s: desafiante venceu %d, chefe venceu %d, empates %d, duracao media %.2f s (min %.2f, max %.2f), saidas sozinhas %d"
		% [
			rotulo,
			int(resumo["vitorias_a"]),
			int(resumo["vitorias_b"]),
			int(resumo["empates"]),
			float(resumo["duracao_media"]),
			float(resumo["duracao_min"]),
			float(resumo["duracao_max"]),
			int(resumo["saidas_sozinho"]),
		]
	)


func test_sarjeta_rei_com_fantasia_termina_e_fecha_o_total() -> void:
	var resumo: Dictionary = _serie("sarjeta_rei", true)
	_imprime("sarjeta_rei COM fantasia", resumo)
	_confere_invariantes(resumo, "sarjeta_rei com fantasia")


func test_sarjeta_rei_sem_truque_controle_termina_e_fecha_o_total() -> void:
	var resumo: Dictionary = _serie("sarjeta_rei", false)
	_imprime("sarjeta_rei SEM truque (controle)", resumo)
	_confere_invariantes(resumo, "sarjeta_rei sem truque")


func test_granja_lenora_com_fantasma_termina_e_fecha_o_total() -> void:
	var resumo: Dictionary = _serie("granja_lenora", true)
	_imprime("granja_lenora COM fantasma", resumo)
	_confere_invariantes(resumo, "granja_lenora com fantasma")


func test_granja_lenora_sem_truque_controle_termina_e_fecha_o_total() -> void:
	var resumo: Dictionary = _serie("granja_lenora", false)
	_imprime("granja_lenora SEM truque (controle)", resumo)
	_confere_invariantes(resumo, "granja_lenora sem truque")


func test_a_mesma_semente_repete_a_mesma_serie() -> void:
	var primeira: Dictionary = _serie("sarjeta_rei", true)
	var segunda: Dictionary = _serie("sarjeta_rei", true)
	assert_eq(int(primeira["vitorias_a"]), int(segunda["vitorias_a"]), "mesma semente: mesmas vitorias do desafiante")
	assert_eq(int(primeira["empates"]), int(segunda["empates"]), "mesma semente: mesmos empates")
	assert_eq(float(primeira["duracao_media"]), float(segunda["duracao_media"]), "mesma semente: mesma duracao media")
