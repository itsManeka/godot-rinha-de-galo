extends GutTest

# PERAMBULAR por distancia minima (f643 T3): o inimigo chegou ao destino quando a distancia e menor que o limiar do
# Balanceamento (perambular_chegada), nao quando a posicao e igual ao destino (float nunca igual com move_and_slide).

const CENA_INIMIGO := "res://inimigo/Inimigo.tscn"
const SEMENTE := 42
const DELTA := 1.0 / 60.0
const EPSILON := 0.01


func _limiar() -> float:
	return Balanceamento.padrao().perambular_chegada


func _inimigo_perambulando(posicao: Vector2, destino: Vector2) -> Inimigo:
	var inimigo: Inimigo = add_child_autofree((load(CENA_INIMIGO) as PackedScene).instantiate()) as Inimigo
	inimigo.estado = Inimigo.PERAMBULAR
	inimigo.global_position = posicao
	inimigo.destino_perambular = destino
	inimigo.timer_perambular.stop()
	return inimigo


func test_C121_chegou_ao_destino_abaixo_do_limiar_e_verdadeiro() -> void:
	var limiar: float = _limiar()
	assert_true(Inimigo.chegou_ao_destino(Vector2.ZERO, Vector2(limiar - EPSILON, 0.0), limiar), "a limiar - epsilon chegou")


func test_C122_chegou_ao_destino_no_limiar_exato_e_falso() -> void:
	var limiar: float = _limiar()
	assert_false(Inimigo.chegou_ao_destino(Vector2.ZERO, Vector2(limiar, 0.0), limiar), "a limiar exato nao chegou (estrito <)")


func test_C123_chegou_ao_destino_acima_do_limiar_e_falso() -> void:
	var limiar: float = _limiar()
	assert_false(Inimigo.chegou_ao_destino(Vector2.ZERO, Vector2(limiar + 5.0, 0.0), limiar), "acima do limiar nao chegou")


func test_C124_chegada_a_menos_do_limiar_troca_destino_e_reinicia_timer() -> void:
	var destino: Vector2 = Vector2(101.0, 100.0)
	var inimigo: Inimigo = _inimigo_perambulando(Vector2(100.0, 100.0), destino)
	seed(SEMENTE)
	inimigo._physics_process(DELTA)
	assert_ne(inimigo.destino_perambular, destino, "destino trocou ao chegar a menos do limiar")
	assert_false(inimigo.timer_perambular.is_stopped(), "TimerPerambular rodando depois da chegada")


func test_C125_longe_do_limiar_mantem_destino_e_timer_parado() -> void:
	var destino: Vector2 = Vector2(100.0 + _limiar() + 50.0, 100.0)
	var inimigo: Inimigo = _inimigo_perambulando(Vector2(100.0, 100.0), destino)
	seed(SEMENTE)
	inimigo._physics_process(DELTA)
	assert_eq(inimigo.destino_perambular, destino, "destino inalterado a mais do limiar")
	assert_true(inimigo.timer_perambular.is_stopped(), "TimerPerambular nao reiniciado sem chegada")


func test_C126_limiar_lido_do_balanceamento_e_nao_de_literal() -> void:
	var bal: Balanceamento = Balanceamento.padrao()
	var original: float = bal.perambular_chegada
	bal.perambular_chegada = 50.0
	var destino: Vector2 = Vector2(120.0, 100.0)
	var inimigo: Inimigo = _inimigo_perambulando(Vector2(100.0, 100.0), destino)
	seed(SEMENTE)
	inimigo._physics_process(DELTA)
	bal.perambular_chegada = original
	assert_ne(inimigo.destino_perambular, destino, "a 20 px com limiar 50 do Balanceamento o destino trocou")
	assert_eq(bal.perambular_chegada, original, "limiar do Balanceamento restaurado")
