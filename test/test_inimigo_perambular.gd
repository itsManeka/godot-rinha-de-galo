extends GutTest

# Movimento da IA do adversario. Nao ha destino sorteado: a IA anda conforme a intencao e, passada a fracao
# `ControladorIA.BORDA_PERIGO` do raio do ringue, larga tudo e volta para o centro. Junto, a flag de debug `iaparada`.

const CENA_INIMIGO: String = "res://inimigo/Inimigo.tscn"
const CENA_JOGADOR: String = "res://jogador/Jogador.tscn"
const SEMENTE: int = 42
const DELTA: float = 1.0 / 60.0

var _galo_anterior: Galo = null
var _sem_visual: bool = false


func before_each() -> void:
	# O Jogador (usado nos testes da flag iaparada) le o galo selecionado no _ready
	_galo_anterior = Global.get_galo_selecionado()
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _sem_visual
	Global.set_galo_selecionado(_galo_anterior)
	GeometriaRingue.restaurar_centro()
	randomize()


func _lutador() -> Lutador:
	var l: Lutador = autofree(Lutador.new()) as Lutador
	l.configurar(GaloManager.catalogo[0], Controlador.new())
	l.fisica_manual = true
	return l


## IA sem hesitar e sem gosto pelo centro: o que puxar para o centro e so a regra da borda.
func _ia() -> ControladorIA:
	var temperamento: Temperamento = Temperamento.por_id("agressivo").duplicate() as Temperamento
	temperamento.guarda_centro = 0.0
	temperamento.distancia_preferida = 1.0
	var nivel: NivelIA = NivelIA.por_numero(3).duplicate() as NivelIA
	nivel.hesitacao = 0.0
	var sorteio: RandomNumberGenerator = RandomNumberGenerator.new()
	sorteio.seed = SEMENTE
	return ControladorIA.new(temperamento, nivel, sorteio)


## Direcao pedida pela IA parada a `fracao` do raio, com o adversario 60 px mais para fora (no mesmo raio).
func _direcao_a(fracao: float, centro: Vector2, ia: ControladorIA) -> Vector2:
	var eu: Lutador = _lutador()
	var outro: Lutador = _lutador()
	eu.position = centro + Vector2(GeometriaRingue.raio_colisao() * fracao, 0.0)
	outro.position = eu.position + Vector2(60.0, 0.0)
	return ia.comando(eu, outro, DELTA).direcao


func test_C121_acima_da_borda_de_perigo_a_ia_volta_para_o_centro() -> void:
	var d: Vector2 = _direcao_a(ControladorIA.BORDA_PERIGO + 0.02, GeometriaRingue.centro(), _ia())
	assert_lt(d.x, -0.8, "vai para o centro mesmo com o adversario do lado de fora: %s" % d)


func test_C122_abaixo_da_borda_de_perigo_a_ia_segue_o_adversario() -> void:
	var d: Vector2 = _direcao_a(ControladorIA.BORDA_PERIGO - 0.02, GeometriaRingue.centro(), _ia())
	assert_gt(d.x, 0.8, "ainda aproxima do adversario: %s" % d)


func test_C123_na_beira_do_ringue_a_ia_volta_para_o_centro() -> void:
	var d: Vector2 = _direcao_a(0.98, GeometriaRingue.centro(), _ia())
	assert_lt(d.x, -0.8, "volta para o centro: %s" % d)
	assert_almost_eq(d.length(), 1.0, 0.001, "direcao unitaria")


func test_C124_a_ia_na_borda_anda_de_volta_na_cena() -> void:
	var par: Array = _cena_com_jogador(_inimigo_com_flag(true, null))
	var inimigo: Inimigo = par[0]
	var centro: Vector2 = GeometriaRingue.centro()
	inimigo.global_position = centro + Vector2(72.0, 0.0)
	for i: int in range(20):
		inimigo._physics_process(DELTA)
	assert_lt(inimigo.global_position.distance_to(centro), 66.0, "saiu da borda na direcao do centro")


func test_C125_a_ia_que_hesita_no_meio_do_ringue_fica_parada() -> void:
	var ia: ControladorIA = _ia()
	ia.nivel.hesitacao = 1.0
	var d: Vector2 = _direcao_a(0.1, GeometriaRingue.centro(), ia)
	assert_eq(d, Vector2.ZERO, "hesitando, nao anda")


func test_C126_o_centro_vem_do_dado_e_nao_de_literal() -> void:
	var novo: Vector2 = Vector2(400.0, 90.0)
	GeometriaRingue.definir_centro(novo)
	var d: Vector2 = _direcao_a(0.9, novo, _ia())
	assert_lt(d.x, -0.8, "volta para o centro redefinido: %s" % d)
	var injetada: ControladorIA = _ia()
	injetada.centro_do_ringue = novo + Vector2(200.0, 0.0)
	assert_gt(_direcao_a(0.1, novo, injetada).x, 0.8, "centro injetado manda: a borda e medida a partir dele")


## Inimigo montado com a flag `iaparada` injetada como valor cru (o que `DebugArgs.param` devolveria) + `is_debug`;
## o decisor `Inimigo.ia_parada_por_flag` e quem resolve (nada de booleano pronto). Fisica da engine parada.
func _inimigo_com_flag(is_debug: bool, valor_flag: Variant) -> Inimigo:
	var inimigo: Inimigo = (load(CENA_INIMIGO) as PackedScene).instantiate() as Inimigo
	inimigo.configurar_flag_ia_parada(is_debug, valor_flag)
	seed(SEMENTE)
	add_child_autofree(inimigo)
	inimigo.set_physics_process(false)
	inimigo.fisica_manual = true
	return inimigo


func _cena_com_jogador(inimigo: Inimigo) -> Array:
	var jogador: Jogador = add_child_autofree((load(CENA_JOGADOR) as PackedScene).instantiate()) as Jogador
	jogador.set_physics_process(false)
	jogador.fisica_manual = true
	jogador.global_position = GeometriaRingue.centro()
	jogador.oponente = inimigo
	inimigo.oponente = jogador
	return [inimigo, jogador]


func test_C433_decisor_iaparada_debug_com_valor_vazio_ou_1_liga() -> void:
	assert_true(Inimigo.ia_parada_por_flag(true, ""), "C433: debug + valor vazio liga")
	assert_true(Inimigo.ia_parada_por_flag(true, "1"), "C433: debug + 1 liga")


func test_C433_decisor_iaparada_debug_sem_flag_desliga() -> void:
	assert_false(Inimigo.ia_parada_por_flag(true, null), "C433: debug + null desliga")


func test_C433_decisor_iaparada_release_com_flag_desliga() -> void:
	assert_false(Inimigo.ia_parada_por_flag(false, "1"), "C433: release + 1 desliga")
	assert_false(Inimigo.ia_parada_por_flag(false, ""), "C433: release + vazio desliga")


func test_C434_com_a_flag_o_inimigo_no_alcance_nao_se_move_nem_ataca() -> void:
	var par: Array = _cena_com_jogador(_inimigo_com_flag(true, "1"))
	var inimigo: Inimigo = par[0]
	var jogador: Jogador = par[1]
	assert_true(inimigo.ia_parada(), "C434: o _ready resolveu a flag pelo decisor")
	var inicio: Vector2 = jogador.global_position + Vector2(25.0, 0.0)
	inimigo.global_position = inicio
	for i: int in range(600):
		inimigo._physics_process(DELTA)
	assert_eq(inimigo.global_position, inicio, "C434: com a flag o inimigo nao se move")
	assert_eq(inimigo.ataques_iniciados, 0, "C434: com a flag o ataque nao comeca")
	assert_eq(jogador.global_position, GeometriaRingue.centro(), "C434: jogador intocado")


func test_C434_sem_a_flag_o_mesmo_cenario_move_e_ataca() -> void:
	var par: Array = _cena_com_jogador(_inimigo_com_flag(true, null))
	var inimigo: Inimigo = par[0]
	var jogador: Jogador = par[1]
	assert_false(inimigo.ia_parada(), "C434: sem a flag a IA segue ligada")
	var inicio: Vector2 = jogador.global_position + Vector2(25.0, 0.0)
	inimigo.global_position = inicio
	var moveu: bool = false
	for i: int in range(600):
		inimigo._physics_process(DELTA)
		moveu = moveu or inimigo.global_position != inicio
	assert_true(moveu, "C434: sem a flag o inimigo se move")
	assert_gt(inimigo.ataques_iniciados, 0, "C434: sem a flag o ataque comeca")


func test_C434_com_a_flag_o_recuo_ao_receber_golpe_segue_igual() -> void:
	var par: Array = _cena_com_jogador(_inimigo_com_flag(true, "1"))
	var inimigo: Inimigo = par[0]
	var jogador: Jogador = par[1]
	var inicio: Vector2 = jogador.global_position + Vector2(25.0, 0.0)
	inimigo.global_position = inicio
	assert_true(inimigo.receber_golpe(jogador, 1.0, 11.0), "C434: o golpe entra")
	assert_eq(inimigo.estado, Lutador.Estado.ATORDOADO, "C434: o golpe recebido ainda atordoa o inimigo")
	inimigo._physics_process(DELTA)
	assert_gt(inimigo.global_position.x, inicio.x, "C434: e empurra para longe do jogador")
