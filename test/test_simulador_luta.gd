extends GutTest

# `SimuladorLuta`: determinismo e uma guarda larga de balanceamento (lutas decidem, e nao se arrastam).

const SEMENTE: int = 777


func _galo(raca: String) -> Galo:
	return GaloManager.get_galo_por_raca(raca)


func test_mesma_semente_da_o_mesmo_resultado() -> void:
	var sem_visual: bool = Lutador.sem_visual
	var a: Dictionary = SimuladorLuta.lutar(_galo("Rhode Island Red"), _galo("Plymouth Rock"), 3, 3, SEMENTE)
	var b: Dictionary = SimuladorLuta.lutar(_galo("Rhode Island Red"), _galo("Plymouth Rock"), 3, 3, SEMENTE)
	assert_eq(a, b, "mesma semente, mesma luta")
	assert_gt(float(a["duracao"]), 0.0, "a luta durou")
	assert_eq(Lutador.sem_visual, sem_visual, "o simulador devolve a chave do visual como achou")


func test_series_curtas_decidem_a_maioria_e_nao_se_arrastam() -> void:
	var confrontos: Array = [["Rhode Island Red", "Plymouth Rock"], ["Asil", "Shamo"]]
	for par: Array in confrontos:
		var resumo: Dictionary = SimuladorLuta.serie(_galo(par[0]), _galo(par[1]), 3, 3, 6, SEMENTE)
		assert_eq(int(resumo["vitorias_a"]) + int(resumo["vitorias_b"]) + int(resumo["empates"]), 6, "%s: 6 lutas contadas" % str(par))
		assert_lt(int(resumo["empates"]), 3, "%s: empates abaixo de 50%%" % str(par))
		assert_lt(float(resumo["duracao_media"]), 60.0, "%s: duracao media abaixo do tempo de rinha" % str(par))
