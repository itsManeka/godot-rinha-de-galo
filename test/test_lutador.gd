extends GutTest

# Maquina de estados do `Lutador`, dirigida por `passo(Comando, delta)` sem arvore, sem visual e sem motor de fisica.

const DELTA: float = 1.0 / 60.0
const RACA: String = "Rhode Island Red"
## Alcance Rhode x Rhode = 32 px (mais o passo a frente do golpe).
const DISTANCIA: float = 28.0

var _sem_visual: bool = false


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _sem_visual


func _lutador(posicao: Vector2) -> Lutador:
	var l: Lutador = autofree(Lutador.new()) as Lutador
	l.configurar(GaloManager.get_galo_por_raca(RACA), Controlador.new())
	l.fisica_manual = true
	l.position = posicao
	return l


## [atacante, alvo] frente a frente a `distancia` px.
func _par(distancia: float = DISTANCIA) -> Array[Lutador]:
	var a: Lutador = _lutador(Vector2.ZERO)
	var b: Lutador = _lutador(Vector2(distancia, 0.0))
	a.oponente = b
	b.oponente = a
	b.rotation = PI
	return [a, b]


func _cmd(atacar: bool = false, esquivar: bool = false, direcao: Vector2 = Vector2.ZERO) -> Comando:
	var cmd: Comando = Comando.new()
	cmd.atacar = atacar
	cmd.esquivar = esquivar
	cmd.direcao = direcao
	return cmd


func _passos(l: Lutador, quantos: int, atacar: bool = false) -> void:
	for i: int in range(quantos):
		l.passo(_cmd(atacar), DELTA)


## Aperto curto e o golpe inteiro.
func _golpe_leve(a: Lutador) -> void:
	a.passo(_cmd(true), DELTA)
	_passos(a, 45)


func test_golpe_leve_acerta_uma_vez_so_por_golpe() -> void:
	var par: Array[Lutador] = _par()
	watch_signals(par[0])
	_golpe_leve(par[0])
	assert_eq(par[0].golpes_acertados, 1, "o alvo ficou no alcance a janela ativa toda e levou 1 golpe")
	assert_eq(par[0].golpes_errados, 0, "nenhum erro")
	assert_signal_emit_count(par[0], "golpe_acertou", 1)
	assert_almost_eq(par[1].tontura, RegrasLuta.ganho_tontura(11.0, float(par[1].resistencia), par[0].bal), 0.001, "tontura de um golpe leve")
	assert_eq(par[1].estado, Lutador.Estado.ATORDOADO, "alvo atordoado")
	assert_eq(par[0].estado, Lutador.Estado.LIVRE, "atacante termina livre")


func test_golpe_fora_do_alcance_erra_e_conta() -> void:
	var par: Array[Lutador] = _par(60.0)
	watch_signals(par[0])
	_golpe_leve(par[0])
	assert_eq(par[0].golpes_acertados, 0, "longe demais")
	assert_eq(par[0].golpes_errados, 1, "conta o erro")
	assert_signal_emit_count(par[0], "golpe_errou", 1)
	assert_eq(par[1].tontura, 0.0, "alvo intocado")


func test_golpe_fora_do_cone_erra_e_conta() -> void:
	var par: Array[Lutador] = _par()
	var a: Lutador = par[0]
	a.passo(_cmd(true), DELTA)
	# A direcao trava no comeco do golpe: o alvo anda para o lado e sai do cone
	par[1].position = Vector2(0.0, DISTANCIA)
	_passos(a, 45)
	assert_eq(a.golpes_acertados, 0, "fora do cone")
	assert_eq(a.golpes_errados, 1, "conta o erro")


func test_segurar_alem_do_preparo_carrega_e_soltar_dispara_o_pesado() -> void:
	var leve: Array[Lutador] = _par()
	_golpe_leve(leve[0])
	var par: Array[Lutador] = _par()
	var a: Lutador = par[0]
	_passos(a, 40, true)
	assert_eq(a.estado, Lutador.Estado.CARREGANDO, "segurando vira carga")
	assert_gt(a.fracao_carga(), 0.3, "carga acumulando")
	assert_eq(par[1].tontura, 0.0, "carregando nao acerta")
	_passos(a, 50)
	assert_eq(a.pesados_acertados, 1, "soltar dispara o golpe pesado")
	assert_eq(a.golpes_acertados, 1, "um golpe")
	assert_gt(par[1].tontura, leve[1].tontura, "o pesado atordoa mais que o leve")


func test_carga_solta_sozinha_se_segurar_para_sempre() -> void:
	var par: Array[Lutador] = _par()
	_passos(par[0], 130, true)
	assert_eq(par[0].pesados_acertados, 1, "disparou com o botao ainda apertado")


func test_esquiva_na_janela_invulneravel_evita_o_golpe() -> void:
	var par: Array[Lutador] = _par()
	var a: Lutador = par[0]
	var b: Lutador = par[1]
	watch_signals(b)
	a.passo(_cmd(true), DELTA)
	for i: int in range(45):
		a.passo(_cmd(), DELTA)
		# Esquiva para dentro, pouco antes de o golpe ficar ativo: segue no alcance e no cone
		b.passo(_cmd(false, i == 7, Vector2.LEFT if i == 7 else Vector2.ZERO), DELTA)
	assert_eq(b.esquivas_boas, 1, "conta a esquiva boa")
	assert_signal_emit_count(b, "esquivou_de_golpe", 1)
	assert_eq(b.tontura, 0.0, "nada entrou")
	assert_eq(a.golpes_acertados, 0, "o atacante nao acertou")
	assert_eq(a.golpes_errados, 1, "e conta como erro dele")


func test_depois_da_janela_invulneravel_a_esquiva_nao_protege() -> void:
	var par: Array[Lutador] = _par()
	par[1].passo(_cmd(false, true), DELTA)
	_passos(par[1], 12)
	assert_eq(par[1].estado, Lutador.Estado.ESQUIVANDO, "fixture: ainda na recuperacao")
	assert_false(par[1].invulneravel(), "passou de 0,18 s")
	assert_true(par[1].receber_golpe(par[0], 1.0, 11.0), "o golpe entra")


func test_sem_folego_o_golpe_nao_sai() -> void:
	var par: Array[Lutador] = _par()
	par[0].folego = 0.0
	par[0].passo(_cmd(true), DELTA)
	assert_eq(par[0].ataques_iniciados, 0, "nenhum golpe iniciado")
	assert_eq(par[0].estado, Lutador.Estado.LIVRE, "segue livre")


func test_sem_folego_para_carregar_o_golpe_sai_leve() -> void:
	var par: Array[Lutador] = _par()
	par[0].folego = 16.0
	_passos(par[0], 45, true)
	assert_eq(par[0].golpes_acertados, 1, "o golpe leve saiu")
	assert_eq(par[0].pesados_acertados, 0, "sem folego nao carrega")


func test_folego_recupera_depois_da_pausa() -> void:
	var par: Array[Lutador] = _par(60.0)
	var a: Lutador = par[0]
	a.passo(_cmd(true), DELTA)
	var gasto: float = a.bal.folego_max - a.bal.custo_leve
	assert_almost_eq(a.folego, gasto, 0.001, "o golpe custa folego")
	_passos(a, 24)
	assert_almost_eq(a.folego, gasto, 0.001, "parado durante a pausa de 0,5 s")
	_passos(a, 30)
	assert_gt(a.folego, gasto, "volta a recuperar")
	_passos(a, 300)
	assert_eq(a.folego, a.bal.folego_max, "enche ate o teto")


func test_levar_golpe_cancela_a_carga() -> void:
	var par: Array[Lutador] = _par()
	var a: Lutador = par[0]
	_passos(a, 30, true)
	assert_eq(a.estado, Lutador.Estado.CARREGANDO, "fixture: carregando")
	a.receber_golpe(par[1], 1.0, 11.0)
	assert_eq(a.estado, Lutador.Estado.ATORDOADO, "interrompido")
	assert_eq(a.fracao_carga(), 0.0, "carga perdida")
	_passos(a, 90)
	assert_eq(a.golpes_acertados + a.golpes_errados, 0, "o golpe carregado nunca saiu")


func test_tontura_acumulada_aumenta_o_empurrao_do_mesmo_golpe() -> void:
	var par: Array[Lutador] = _par()
	par[1].receber_golpe(par[0], 1.0, 11.0)
	var primeiro: float = par[1].velocidade.length()
	par[1].receber_golpe(par[0], 1.0, 11.0)
	var segundo: float = par[1].velocidade.length()
	assert_gt(segundo, primeiro, "o mesmo golpe empurra mais um galo tonto")
	assert_gt(par[1].velocidade.x, 0.0, "para longe do atacante")
	assert_almost_eq(par[1].maior_tontura, par[1].tontura, 0.001, "guarda o pico de tontura")


func test_luta_encerrada_ignora_golpes() -> void:
	var par: Array[Lutador] = _par()
	par[1].set_terminou(true)
	assert_false(par[1].receber_golpe(par[0], 1.0, 11.0), "nada entra")
	_golpe_leve(par[0])
	assert_eq(par[0].golpes_acertados, 0, "nem pelo golpe")
