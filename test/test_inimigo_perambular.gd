extends GutTest

# PERAMBULAR por distancia minima (f643 T3): o inimigo chegou ao destino quando a distancia e menor que o limiar do
# Balanceamento (perambular_chegada), nao quando a posicao e igual ao destino (float nunca igual com move_and_slide).

const CENA_INIMIGO := "res://inimigo/Inimigo.tscn"
const SEMENTE := 42
const DELTA := 1.0 / 60.0
const EPSILON := 0.01

var _limiar_original: float = Balanceamento.padrao().perambular_chegada


var _galo_anterior: Galo = null


func before_each() -> void:
	# O Jogador (usado nos testes da flag iaparada) le o galo selecionado no _ready
	_galo_anterior = Global.get_galo_selecionado()
	Global.set_galo_selecionado(GaloManager.catalogo[0])


func after_each() -> void:
	Balanceamento.padrao().perambular_chegada = _limiar_original
	Global.set_galo_selecionado(_galo_anterior)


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


## Inimigo montado com a flag `iaparada` injetada como valor cru (o que `DebugArgs.param` devolveria) + `is_debug`;
## o decisor `Inimigo.ia_parada_por_flag` e quem resolve (nada de booleano pronto). Timers e fisica da engine parados.
func _inimigo_com_flag(is_debug: bool, valor_flag: Variant) -> Inimigo:
	var inimigo: Inimigo = (load(CENA_INIMIGO) as PackedScene).instantiate() as Inimigo
	inimigo.configurar_flag_ia_parada(is_debug, valor_flag)
	add_child_autofree(inimigo)
	inimigo.set_physics_process(false)
	inimigo.set_process(false)
	inimigo.timer_atacar.stop()
	inimigo.timer_troca_estado.stop()
	inimigo.timer_perambular.stop()
	return inimigo


func _jogador_para(inimigo: Inimigo) -> Jogador:
	var jogador: Jogador = add_child_autofree((load("res://jogador/Jogador.tscn") as PackedScene).instantiate()) as Jogador
	jogador.set_physics_process(false)
	jogador.terminou = true
	jogador.global_position = Vector2(300.0, 88.0)
	jogador.inimigo = inimigo
	inimigo.jogador = jogador
	return jogador


func test_C433_decisor_iaparada_debug_com_valor_vazio_ou_1_liga() -> void:
	assert_true(Inimigo.ia_parada_por_flag(true, ""), "C433: debug + valor vazio liga")
	assert_true(Inimigo.ia_parada_por_flag(true, "1"), "C433: debug + 1 liga")


func test_C433_decisor_iaparada_debug_sem_flag_desliga() -> void:
	assert_false(Inimigo.ia_parada_por_flag(true, null), "C433: debug + null desliga")


func test_C433_decisor_iaparada_release_com_flag_desliga() -> void:
	assert_false(Inimigo.ia_parada_por_flag(false, "1"), "C433: release + 1 desliga")
	assert_false(Inimigo.ia_parada_por_flag(false, ""), "C433: release + vazio desliga")


func test_C434_com_a_flag_o_inimigo_no_alcance_nao_se_move_nem_ataca() -> void:
	var inimigo: Inimigo = _inimigo_com_flag(true, "1")
	var jogador: Jogador = _jogador_para(inimigo)
	assert_true(inimigo.ia_parada, "C434: o _ready resolveu a flag pelo decisor")
	inimigo.dentro_da_area = true
	inimigo.global_position = Vector2(120.0, 88.0)
	inimigo.estado = Inimigo.PERAMBULAR
	inimigo.destino_perambular = Vector2(300.0, 88.0)
	var inicio: Vector2 = inimigo.global_position
	for i: int in range(30):
		inimigo._physics_process(DELTA)
	assert_eq(inimigo.global_position, inicio, "C434: PERAMBULAR com a flag nao move o inimigo")
	inimigo.estado = Inimigo.BUSCAR
	for i: int in range(30):
		inimigo._physics_process(DELTA)
	assert_eq(inimigo.global_position, inicio, "C434: BUSCAR com a flag nao move o inimigo")
	inimigo._on_area_entered(null)
	assert_true(inimigo.timer_atacar.is_stopped(), "C434: com a flag entrar na area do jogador nao arma o TimerAtacar")
	inimigo.estado = Inimigo.PARADO
	inimigo._on_TimerAtacar_timeout()
	assert_ne(inimigo.estado, Inimigo.ATAQUE, "C434: com a flag o ataque nao comeca")
	assert_eq(jogador.global_position, Vector2(300.0, 88.0), "C434: jogador intocado")


func test_C434_sem_a_flag_o_mesmo_cenario_move_e_ataca() -> void:
	var inimigo: Inimigo = _inimigo_com_flag(true, null)
	_jogador_para(inimigo)
	assert_false(inimigo.ia_parada, "C434: sem a flag a IA segue ligada")
	inimigo.dentro_da_area = true
	inimigo.global_position = Vector2(120.0, 88.0)
	inimigo.estado = Inimigo.PERAMBULAR
	inimigo.destino_perambular = Vector2(300.0, 88.0)
	var inicio: Vector2 = inimigo.global_position
	for i: int in range(30):
		inimigo._physics_process(DELTA)
	assert_ne(inimigo.global_position, inicio, "C434: sem a flag PERAMBULAR move o inimigo")
	inimigo._on_area_entered(null)
	assert_false(inimigo.timer_atacar.is_stopped(), "C434: sem a flag entrar na area arma o TimerAtacar")
	inimigo.estado = Inimigo.PARADO
	inimigo._on_TimerAtacar_timeout()
	assert_eq(inimigo.estado, Inimigo.ATAQUE, "C434: sem a flag o ataque comeca")
	inimigo.timer_atacar.stop()


func test_C434_com_a_flag_troca_de_estado_e_redirecionamento_nao_dao_movimento() -> void:
	var inimigo: Inimigo = _inimigo_com_flag(true, "")
	_jogador_para(inimigo)
	inimigo.troca_estado([Inimigo.BUSCAR, Inimigo.PERAMBULAR])
	assert_eq(inimigo.estado, Inimigo.PARADO, "C434: troca_estado com a flag cai em PARADO")
	inimigo.set_dentro_area_controle(false)
	assert_ne(inimigo.estado, Inimigo.PERAMBULAR, "C434: sair da area de controle nao poe o inimigo a perambular")
	inimigo.timer_troca_estado.stop()


func test_C434_com_a_flag_o_recuo_ao_receber_golpe_segue_igual() -> void:
	var inimigo: Inimigo = _inimigo_com_flag(true, "1")
	_jogador_para(inimigo)
	inimigo.recebeu_ataque()
	assert_eq(inimigo.estado, Inimigo.ATACADO, "C434: o golpe recebido ainda poe o inimigo em ATACADO")


func test_C126_limiar_lido_do_balanceamento_e_nao_de_literal() -> void:
	var bal: Balanceamento = Balanceamento.padrao()
	bal.perambular_chegada = 50.0
	var destino: Vector2 = Vector2(120.0, 100.0)
	var inimigo: Inimigo = _inimigo_perambulando(Vector2(100.0, 100.0), destino)
	seed(SEMENTE)
	inimigo._physics_process(DELTA)
	assert_ne(inimigo.destino_perambular, destino, "a 20 px com limiar 50 do Balanceamento o destino trocou")
