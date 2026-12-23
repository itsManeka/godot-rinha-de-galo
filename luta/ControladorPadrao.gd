class_name ControladorPadrao
extends ControladorIA

## Chefe de fliperama (Galo 16 Bits): um padrao fixo que se repete, sem sorteio nenhum e sem esquiva. Avanca, bica,
## bica, recua, carrega. Quem le o ciclo esquiva o golpe carregado e bate na recuperacao. O `NivelIA` da luta so muda
## o ritmo (a pausa entre um passo e outro).

enum Passo { AVANCA, BICA_1, BICA_2, RECUA, CARREGA }

const CICLO: Array[Passo] = [Passo.AVANCA, Passo.BICA_1, Passo.BICA_2, Passo.RECUA, Passo.CARREGA]
## Passo AVANCA: desiste de chegar depois disto (s) e segue o ciclo.
const AVANCA_MAXIMO: float = 1.4
const RECUA_DURACAO: float = 0.55
## Quanto o botao fica apertado no golpe carregado (s).
const CARGA_APERTADO: float = 0.75
## Fracao do `intervalo_ataque` do nivel usada como respiro entre os passos.
const FRACAO_DA_PAUSA: float = 0.4
## Fracao do alcance em que ele para de se aproximar.
const PERTO: float = 0.85

var passo_atual: int = 0
var _t: float = 0.0
var _apertou: bool = false
var _golpes_antes: int = 0


func comando(eu: Lutador, outro: Lutador, delta: float) -> Comando:
	var cmd: Comando = Comando.new()
	if parada or outro == null or eu.sem_mira():
		return cmd
	# Atordoado nao anda no ciclo: retoma do mesmo passo
	if eu.estado == Lutador.Estado.ATORDOADO:
		_apertou = false
		_t = 0.0
		return cmd
	_t += delta
	var ate: Vector2 = outro.global_position - eu.global_position
	var distancia: float = ate.length()
	var frente: Vector2 = ate / distancia if distancia > 0.001 else Vector2.RIGHT
	var alcance: float = RegrasLuta.alcance(eu.tamanho, outro.tamanho, eu.bal)
	var respiro: float = nivel.intervalo_ataque * fator_intervalo * FRACAO_DA_PAUSA
	match CICLO[passo_atual]:
		Passo.AVANCA:
			if distancia <= alcance * PERTO or _t >= AVANCA_MAXIMO:
				_proximo()
			else:
				cmd.direcao = frente
		Passo.RECUA:
			if _t >= RECUA_DURACAO:
				_proximo()
			else:
				var centro: Vector2 = _centro()
				var na_borda: bool = eu.global_position.distance_to(centro) > GeometriaRingue.raio_colisao() * BORDA_PERIGO
				cmd.direcao = (centro - eu.global_position).normalized() if na_borda else -frente
		Passo.BICA_1, Passo.BICA_2:
			if distancia > alcance * PERTO:
				cmd.direcao = frente
			_golpear(eu, cmd, respiro, 0.0, eu.bal.custo_leve)
		Passo.CARREGA:
			cmd.direcao = frente
			_golpear(eu, cmd, respiro, CARGA_APERTADO, eu.bal.custo_pesado)
	return cmd


## Aperta o botao (por `segurar` s), espera o golpe terminar e passa adiante.
func _golpear(eu: Lutador, cmd: Comando, respiro: float, segurar: float, custo: float) -> void:
	if not _apertou:
		if _t >= respiro and eu.estado == Lutador.Estado.LIVRE and eu.pode_pagar(custo):
			_apertou = true
			_t = 0.0
			_golpes_antes = eu.ataques_iniciados
			cmd.atacar = true
		return
	if _t < segurar:
		cmd.atacar = true
		return
	if eu.estado == Lutador.Estado.LIVRE and (eu.ataques_iniciados > _golpes_antes or _t > segurar + respiro):
		_proximo()


func _proximo() -> void:
	passo_atual = (passo_atual + 1) % CICLO.size()
	_t = 0.0
	_apertou = false
