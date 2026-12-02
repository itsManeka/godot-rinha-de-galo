extends GutTest

# Quantizacao do stick em parado ou 8 setores de 45 graus com histerese (f681 T3, ADR 0007 d2).


func _vetor(graus: float, comprimento: float = 1.0) -> Vector2:
	return Vector2.from_angle(deg_to_rad(graus)) * comprimento


func test_vetor_nulo_ou_curto_fica_parado() -> void:
	assert_eq(StickDirecao.setor(Vector2.ZERO, StickDirecao.PARADO), StickDirecao.PARADO, "vetor nulo")
	assert_eq(StickDirecao.setor(_vetor(0.0, StickDirecao.LIMIAR_LIGA * 0.5), StickDirecao.PARADO), StickDirecao.PARADO, "abaixo do limiar")
	assert_eq(StickDirecao.direcao(StickDirecao.PARADO), Vector2i.ZERO, "parado nao tem direcao")


func test_os_oito_setores_do_centro_e_suas_direcoes() -> void:
	var esperado: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
		Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	]
	for i: int in StickDirecao.SETORES:
		var s: int = StickDirecao.setor(_vetor(i * 45.0), StickDirecao.PARADO)
		assert_eq(s, i, "centro do setor %d" % i)
		assert_eq(StickDirecao.direcao(s), esperado[i], "direcao do setor %d" % i)


func test_fronteira_entre_setores_tem_histerese() -> void:
	# 22,5 graus e a fronteira entre direita (0) e baixo-direita (1)
	assert_eq(StickDirecao.setor(_vetor(23.0), StickDirecao.PARADO), 1, "sem anterior: 23 graus e diagonal")
	assert_eq(StickDirecao.setor(_vetor(21.0), 1), 1, "vinda da diagonal, 21 graus segue na diagonal")
	assert_eq(StickDirecao.setor(_vetor(21.0), StickDirecao.PARADO), 0, "sem anterior, 21 graus e direita")
	assert_eq(StickDirecao.setor(_vetor(24.0), 0), 0, "vinda da direita, 24 graus segue na direita")
	assert_eq(StickDirecao.setor(_vetor(40.0), 0), 1, "passada a histerese, troca de setor")
	assert_eq(StickDirecao.setor(_vetor(359.0), 0), 0, "volta pelo zero: 359 graus segue na direita")
	assert_eq(StickDirecao.setor(_vetor(-10.0), StickDirecao.PARADO), 0, "angulo negativo normaliza")


func test_zona_morta_radial_tem_histerese() -> void:
	var meio: float = (StickDirecao.LIMIAR_LIGA + StickDirecao.LIMIAR_DESLIGA) / 2.0
	assert_eq(StickDirecao.setor(_vetor(0.0, meio), StickDirecao.PARADO), StickDirecao.PARADO, "parado so sai da zona morta ao passar do limiar de ligar")
	assert_eq(StickDirecao.setor(_vetor(0.0, meio), 0), 0, "em movimento so volta a parado abaixo do limiar de desligar")
	assert_eq(StickDirecao.setor(_vetor(0.0, StickDirecao.LIMIAR_DESLIGA * 0.5), 0), StickDirecao.PARADO, "abaixo do limiar de desligar: parado")
