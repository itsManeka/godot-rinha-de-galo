extends GutTest

# `ControladorIA` com RNG de semente fixa: parada, borda, alcance do golpe e o que o nivel muda.

const DELTA: float = 1.0 / 60.0
const SEMENTE: int = 4242
const RACA: String = "Rhode Island Red"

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


func _ia(nivel: int, semente: int = SEMENTE) -> ControladorIA:
	var sorteio: RandomNumberGenerator = RandomNumberGenerator.new()
	sorteio.seed = semente
	var ia: ControladorIA = ControladorIA.new(Temperamento.por_id("agressivo"), NivelIA.por_numero(nivel), sorteio)
	ia.centro_do_ringue = Vector2.ZERO
	return ia


func _vazio(cmd: Comando) -> bool:
	return cmd.direcao == Vector2.ZERO and not cmd.atacar and not cmd.esquivar


func test_parada_devolve_comando_vazio() -> void:
	var ia: ControladorIA = _ia(5)
	ia.parada = true
	var eu: Lutador = _lutador(Vector2.ZERO)
	var outro: Lutador = _lutador(Vector2(25.0, 0.0))
	var vazios: int = 0
	for i: int in range(600):
		vazios += 1 if _vazio(ia.comando(eu, outro, DELTA)) else 0
	assert_eq(vazios, 600, "parada nao anda, nao ataca e nao esquiva")


func test_sem_adversario_devolve_comando_vazio() -> void:
	assert_true(_vazio(_ia(3).comando(_lutador(Vector2.ZERO), null, DELTA)), "antes do inicio da luta")


func test_na_borda_o_comando_aponta_para_o_centro() -> void:
	var raio: float = GeometriaRingue.raio_colisao()
	for passo: int in range(8):
		var fora: Vector2 = Vector2.from_angle(TAU * passo / 8.0)
		var eu: Lutador = _lutador(fora * raio * 0.85)
		var outro: Lutador = _lutador(fora * raio * 0.2)
		var direcao: Vector2 = _ia(3).comando(eu, outro, DELTA).direcao
		assert_gt(direcao.dot(-fora), 0.8, "angulo %d: volta para o centro (%s)" % [passo * 45, direcao])


func test_nunca_ataca_fora_do_alcance() -> void:
	var eu: Lutador = _lutador(Vector2.ZERO)
	var alcance: float = RegrasLuta.alcance(eu.tamanho, eu.tamanho, eu.bal)
	var outro: Lutador = _lutador(Vector2(alcance * 0.93, 0.0))
	for nivel: int in [1, 5]:
		var ia: ControladorIA = _ia(nivel)
		var ataques: int = 0
		for i: int in range(1800):
			ataques += 1 if ia.comando(eu, outro, DELTA).atacar else 0
		assert_eq(ataques, 0, "nivel %d: a 93%% do alcance nao ataca" % nivel)


func test_no_alcance_ataca() -> void:
	var eu: Lutador = _lutador(Vector2.ZERO)
	var outro: Lutador = _lutador(Vector2(20.0, 0.0))
	var ia: ControladorIA = _ia(5)
	var ataques: int = 0
	for i: int in range(600):
		ataques += 1 if ia.comando(eu, outro, DELTA).atacar else 0
	assert_gt(ataques, 0, "fixture da guarda anterior: no alcance ela ataca")


## Quantas vezes a IA do nivel esquiva ao ver `golpes` golpes sairem.
func _esquivas(nivel: int, golpes: int) -> int:
	var ia: ControladorIA = _ia(nivel)
	var eu: Lutador = _lutador(Vector2.ZERO)
	var outro: Lutador = _lutador(Vector2(20.0, 0.0))
	var total: int = 0
	for g: int in range(golpes):
		outro.ataques_iniciados = g + 1
		outro.estado = Lutador.Estado.PREPARANDO
		for i: int in range(40):
			if ia.comando(eu, outro, DELTA).esquivar:
				total += 1
	return total


func test_nivel_5_esquiva_mais_que_nivel_1() -> void:
	var fraca: int = _esquivas(1, 100)
	var forte: int = _esquivas(5, 100)
	assert_gt(forte, fraca, "nivel 5 (%d) esquiva mais que nivel 1 (%d)" % [forte, fraca])
	assert_between(forte, 1, 100, "no maximo uma esquiva por golpe visto")


func test_mesma_semente_da_os_mesmos_comandos() -> void:
	var registros: Array = []
	for volta: int in range(2):
		var ia: ControladorIA = _ia(3)
		var eu: Lutador = _lutador(Vector2.ZERO)
		var outro: Lutador = _lutador(Vector2(50.0, 10.0))
		var registro: Array = []
		for i: int in range(300):
			var cmd: Comando = ia.comando(eu, outro, DELTA)
			registro.append([cmd.direcao, cmd.atacar, cmd.esquivar])
		registros.append(registro)
	assert_eq(registros[0], registros[1], "deterministico")
