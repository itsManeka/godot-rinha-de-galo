extends GutTest

# Movimento (f638 T5): Jogador e Inimigo leem aceleracao, friccao e freio de um so Balanceamento (o `Lutador.bal`), e o
# movimento anda no passo desse recurso. O lutador roda fora da arvore (`fisica_manual`), dirigido por `passo`.

const DELTA: float = 0.05

var _sem_visual: bool = false


func before_each() -> void:
	_sem_visual = Lutador.sem_visual
	Lutador.sem_visual = true


func after_each() -> void:
	Lutador.sem_visual = _sem_visual


func _galo() -> Galo:
	return GaloManager.get_galo_por_raca("Rhode Island Red")


func _lutador(classe: GDScript) -> Lutador:
	var lutador: Lutador = autofree(classe.new()) as Lutador
	lutador.configurar(_galo(), Controlador.new())
	lutador.fisica_manual = true
	return lutador


func test_C91_jogador_e_inimigo_usam_o_balanceamento_padrao() -> void:
	for classe: GDScript in [Jogador, Inimigo]:
		var lutador: Lutador = _lutador(classe)
		assert_same(lutador.bal, Balanceamento.padrao(), "lutador le o recurso padrao")


func test_C91_aceleracao_friccao_e_freio_do_recurso_mandam_no_movimento() -> void:
	var bal: Balanceamento = Balanceamento.padrao().duplicate() as Balanceamento
	bal.aceleracao = 200.0
	bal.friccao = 100.0
	bal.freio_ao_ser_atacado = 60.0
	var lutador: Lutador = autofree(Jogador.new()) as Lutador
	lutador.configurar(_galo(), Controlador.new(), bal)
	lutador.fisica_manual = true
	var anda: Comando = Comando.new()
	anda.direcao = Vector2.RIGHT
	lutador.passo(anda, DELTA)
	assert_almost_eq(lutador.velocidade.x, 10.0, 0.001, "aceleracao 200 x 0,05 s")
	lutador.passo(Comando.new(), DELTA)
	assert_almost_eq(lutador.velocidade.x, 5.0, 0.001, "friccao 100 x 0,05 s")
	lutador.estado = Lutador.Estado.ATORDOADO
	lutador.velocidade = Vector2(30.0, 0.0)
	lutador.passo(Comando.new(), DELTA)
	assert_almost_eq(lutador.velocidade.x, 27.0, 0.001, "freio do atordoado 60 x 0,05 s")


## A IA nao anda por destinos sorteados: na borda, o que manda e o centro do ringue (`GeometriaRingue`).
func test_C92_ia_na_borda_anda_para_o_centro_do_ringue() -> void:
	var sorteio: RandomNumberGenerator = RandomNumberGenerator.new()
	sorteio.seed = 1234
	var ia: ControladorIA = ControladorIA.new(Temperamento.por_id("agressivo"), NivelIA.por_numero(3), sorteio)
	var eu: Lutador = _lutador(Inimigo)
	var outro: Lutador = _lutador(Jogador)
	var centro: Vector2 = GeometriaRingue.centro()
	eu.position = centro + Vector2(GeometriaRingue.raio_colisao() * 0.9, 0.0)
	outro.position = centro
	var cmd: Comando = ia.comando(eu, outro, DELTA)
	assert_gt(cmd.direcao.dot((centro - eu.position).normalized()), 0.8, "direcao aponta para o centro: %s" % cmd.direcao)
