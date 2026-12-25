class_name ControladorTurbo
extends ControladorIA

## O Xogum sob Turbo (truque `turbo`): vai para cima, carrega golpes grandes e avisados, nao esquiva. Quando o Turbo
## estoura, anda para fora do ringue e nao ataca mais.

## Quanto o botao fica apertado em cada golpe carregado (s): o aviso que o jogador le.
const CARGA_APERTADO: float = 0.7
const PERTO: float = 0.85

var turbo: TruqueChefe.Turbo = null
var _descanso: float = 1.0
var _segurando: float = 0.0


func comando(eu: Lutador, outro: Lutador, delta: float) -> Comando:
	var cmd: Comando = Comando.new()
	if parada or outro == null:
		return cmd
	var centro: Vector2 = _centro()
	if turbo != null and turbo.saindo:
		var fora: Vector2 = eu.global_position - centro
		cmd.direcao = fora.normalized() if fora.length() > 1.0 else Vector2.UP
		return cmd
	var ate: Vector2 = outro.global_position - eu.global_position
	var frente: Vector2 = ate.normalized()
	if _segurando > 0.0:
		_segurando -= delta
		cmd.atacar = _segurando > 0.0
		cmd.direcao = frente
		return cmd
	_descanso -= delta
	var alcance: float = RegrasLuta.alcance(eu.tamanho, outro.tamanho, eu.bal)
	if ate.length() > alcance * PERTO:
		cmd.direcao = frente
		return cmd
	if _descanso <= 0.0 and eu.estado == Lutador.Estado.LIVRE:
		_descanso = nivel.intervalo_ataque * fator_intervalo + CARGA_APERTADO
		_segurando = CARGA_APERTADO
		# Sem Conexao e sem freio: o folego nao conta para ele
		eu.folego = eu.folego_teto
		cmd.atacar = true
	return cmd
