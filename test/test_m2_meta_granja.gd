extends GutTest

## M2 (Frente B): gastar milho da granja (dividir o milho com o Galo) e a regra pura por tras dele.


func _estado(milho: float) -> Dictionary:
	return {"niveis": {}, "milho": milho, "coletado_em": 0, "trabalhando": 0}


func test_g1_gasta_o_custo_e_devolve_estado_novo() -> void:
	var antes: Dictionary = _estado(12.5)
	var depois: Dictionary = GranjaRegras.gasta_milho(antes, 10.0)
	assert_almost_eq(float(depois["milho"]), 2.5, 0.0001, "sobra o que nao foi gasto")
	assert_almost_eq(float(antes["milho"]), 12.5, 0.0001, "o estado recebido nao muda")


func test_g2_sem_milho_bastante_devolve_o_estado_igual() -> void:
	var depois: Dictionary = GranjaRegras.gasta_milho(_estado(9.0), 10.0)
	assert_almost_eq(float(depois["milho"]), 9.0, 0.0001, "nada sai quando falta")


func test_g3_custo_exato_zera_o_milho() -> void:
	var depois: Dictionary = GranjaRegras.gasta_milho(_estado(10.0), 10.0)
	assert_almost_eq(float(depois["milho"]), 0.0, 0.0001, "custo exato zera")


func test_g4_custo_zero_nao_muda_nada() -> void:
	var depois: Dictionary = GranjaRegras.gasta_milho(_estado(4.0), 0.0)
	assert_almost_eq(float(depois["milho"]), 4.0, 0.0001, "custo zero e no-op")
