extends GutTest

# Regras puras da luta (`RegrasLuta`): alcance, cone, golpe carregado, tontura, empurrao, folego e gorjeta.

const TOL: float = 0.001


func _bal() -> Balanceamento:
	return Balanceamento.padrao()


func test_alcance_soma_o_contato_dos_corpos_e_o_braco_do_atacante() -> void:
	assert_almost_eq(RegrasLuta.alcance(1.0, 1.0, _bal()), 40.0, TOL, "2 x 13 + 14")
	assert_almost_eq(RegrasLuta.alcance(1.3, 0.8, _bal()), 2.1 * 13.0 + 14.0 * 1.3, TOL, "so o atacante estica o braco")
	assert_gt(RegrasLuta.alcance(1.3, 0.8, _bal()), RegrasLuta.alcance(0.8, 1.3, _bal()), "galo grande alcanca mais")


func test_acerta_respeita_a_distancia() -> void:
	assert_true(RegrasLuta.acerta(Vector2.ZERO, 0.0, Vector2(40.0, 0.0), 40.0, _bal()), "no limite acerta")
	assert_false(RegrasLuta.acerta(Vector2.ZERO, 0.0, Vector2(40.1, 0.0), 40.0, _bal()), "alem do limite erra")
	assert_true(RegrasLuta.acerta(Vector2.ZERO, 0.0, Vector2.ZERO, 40.0, _bal()), "sobrepostos acertam")


func test_acerta_respeita_o_cone_da_direcao_travada() -> void:
	var dentro: Vector2 = Vector2.from_angle(deg_to_rad(54.0)) * 20.0
	var fora: Vector2 = Vector2.from_angle(deg_to_rad(56.0)) * 20.0
	assert_true(RegrasLuta.acerta(Vector2.ZERO, 0.0, dentro, 40.0, _bal()), "54 graus dentro do cone de 55")
	assert_false(RegrasLuta.acerta(Vector2.ZERO, 0.0, fora, 40.0, _bal()), "56 graus fora do cone")
	assert_false(RegrasLuta.acerta(Vector2.ZERO, 0.0, Vector2(-20.0, 0.0), 40.0, _bal()), "nas costas erra")
	assert_true(RegrasLuta.acerta(Vector2.ZERO, PI, Vector2(-20.0, 0.0), 40.0, _bal()), "virado para tras acerta")


func test_mult_pesado_vai_do_minimo_ao_maximo_com_a_carga() -> void:
	assert_almost_eq(RegrasLuta.mult_pesado(0.0, _bal()), 1.25, TOL, "sem carga")
	assert_almost_eq(RegrasLuta.mult_pesado(0.45, _bal()), 1.425, TOL, "meia carga")
	assert_almost_eq(RegrasLuta.mult_pesado(0.9, _bal()), 1.6, TOL, "carga cheia")
	assert_almost_eq(RegrasLuta.mult_pesado(5.0, _bal()), 1.6, TOL, "nao passa do teto")
	assert_almost_eq(RegrasLuta.mult_pesado(-1.0, _bal()), 1.25, TOL, "nao passa do piso")
	assert_almost_eq(RegrasLuta.tontura_pesado(0.0, _bal()), 16.0, TOL, "tontura sem carga")
	assert_almost_eq(RegrasLuta.tontura_pesado(0.9, _bal()), 30.0, TOL, "tontura com carga cheia")


func test_ganho_tontura_a_resistencia_segura() -> void:
	assert_almost_eq(RegrasLuta.ganho_tontura(20.0, 0.0, _bal()), 20.0, TOL, "sem resistencia entra inteira")
	assert_almost_eq(RegrasLuta.ganho_tontura(20.0, 50.0, _bal()), 10.0, TOL, "resistencia 50 corta pela metade")
	assert_almost_eq(RegrasLuta.ganho_tontura(20.0, -30.0, _bal()), 20.0, TOL, "resistencia negativa conta como zero")
	assert_lt(RegrasLuta.ganho_tontura(20.0, 90.0, _bal()), RegrasLuta.ganho_tontura(20.0, 40.0, _bal()), "mais resistencia, menos tontura")


func test_empurrao_cresce_com_a_tontura_e_com_o_golpe() -> void:
	assert_almost_eq(RegrasLuta.empurrao(60.0, 20.0, 1.0, 0.0, _bal()), 55.0, TOL, "45 + 0,25 x 40")
	assert_almost_eq(RegrasLuta.empurrao(60.0, 20.0, 1.0, 100.0, _bal()), 110.0, TOL, "tontura 100 dobra")
	assert_almost_eq(RegrasLuta.empurrao(60.0, 20.0, 1.6, 50.0, _bal()), 55.0 * 1.6 * 1.5, TOL, "carregado em galo tonto")


func test_empurrao_tem_piso_de_metade_da_base() -> void:
	assert_almost_eq(RegrasLuta.empurrao(0.0, 1000.0, 1.0, 0.0, _bal()), 22.5, TOL, "piso")


func test_distancia_do_empurrao_e_o_deslize_com_freio_constante() -> void:
	assert_almost_eq(RegrasLuta.distancia_do_empurrao(80.0, _bal()), 8.0, TOL, "80^2 / (2 x 400)")


func test_regen_folego_e_proporcional_a_velocidade_do_galo() -> void:
	assert_almost_eq(RegrasLuta.regen_folego(80.0, _bal()), 22.0, TOL, "velocidade de referencia")
	assert_almost_eq(RegrasLuta.regen_folego(40.0, _bal()), 11.0, TOL, "galo lento recupera menos")


func test_fracao_gorjeta_sem_vitoria_e_zero() -> void:
	var tudo: Dictionary = {"duracao": 1.0, "virada": true, "pesados": 9, "esquivas": 9}
	assert_eq(RegrasLuta.fracao_gorjeta(tudo, _bal()), 0.0, "sem a chave vitoria")
	tudo["vitoria"] = false
	assert_eq(RegrasLuta.fracao_gorjeta(tudo, _bal()), 0.0, "vitoria false")


func test_fracao_gorjeta_cada_feito_soma_a_sua_parte() -> void:
	assert_almost_eq(RegrasLuta.fracao_gorjeta({"vitoria": true}, _bal()), 0.10, TOL, "so a vitoria")
	assert_almost_eq(RegrasLuta.fracao_gorjeta({"vitoria": true, "duracao": 20.0}, _bal()), 0.25, TOL, "rapida (ate 20 s)")
	assert_almost_eq(RegrasLuta.fracao_gorjeta({"vitoria": true, "duracao": 20.5}, _bal()), 0.10, TOL, "lenta")
	assert_almost_eq(RegrasLuta.fracao_gorjeta({"vitoria": true, "virada": true}, _bal()), 0.25, TOL, "virada")
	assert_almost_eq(RegrasLuta.fracao_gorjeta({"vitoria": true, "pesados": 2}, _bal()), 0.16, TOL, "por pesado")
	assert_almost_eq(RegrasLuta.fracao_gorjeta({"vitoria": true, "esquivas": 2}, _bal()), 0.14, TOL, "por esquiva")


func test_fracao_gorjeta_tem_teto_de_pesados_e_de_esquivas() -> void:
	assert_almost_eq(RegrasLuta.fracao_gorjeta({"vitoria": true, "pesados": 50}, _bal()), 0.25, TOL, "no maximo 5 pesados")
	assert_almost_eq(RegrasLuta.fracao_gorjeta({"vitoria": true, "esquivas": 50}, _bal()), 0.20, TOL, "no maximo 5 esquivas")
