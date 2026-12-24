class_name ApoioDaTorcida
extends RefCounted

## O medidor da regra `torcida` (Centrao): de -PEDACOS (a praca toda com o rival) a +PEDACOS (toda com o jogador).
## Golpe carregado que acerta e esquiva limpa puxam um pedaco para quem fez. Quem tem a maioria recupera folego mais
## rapido. Puro: serve a luta real e ao simulador.

## Lado: tambem o passo que um feito dele da no medidor.
const JOGADOR: int = 1
const RIVAL: int = -1
const NINGUEM: int = 0
const PEDACOS: int = 3
## +25% de recuperacao de folego para o lado apoiado.
const BONUS_DE_FOLEGO: float = 1.25

## Emitido quando o apoio passa de um lado para o outro (nao no primeiro apoio de uma praca dividida).
signal virou(lado: int)

var valor: int = 0
var _ultimo_lado: int = NINGUEM


func _init(inicial: int = 0) -> void:
	valor = clampi(inicial, -PEDACOS, PEDACOS)
	_ultimo_lado = signi(valor)


## Lado apoiado agora (`NINGUEM` com a praca dividida).
func apoiado() -> int:
	return signi(valor)


## Um feito (golpe forte ou esquiva limpa) do `lado`. Devolve true se a torcida virou.
func feito(lado: int) -> bool:
	valor = clampi(valor + lado, -PEDACOS, PEDACOS)
	var agora: int = apoiado()
	if agora == NINGUEM:
		return false
	var virada: bool = _ultimo_lado != NINGUEM and agora != _ultimo_lado
	_ultimo_lado = agora
	if virada:
		virou.emit(agora)
	return virada


## Multiplicador da recuperacao de folego do `lado`.
func fator_de_folego(lado: int) -> float:
	return BONUS_DE_FOLEGO if apoiado() == lado else 1.0


## Liga os dois galos: os feitos de cada um mexem no medidor, e o folego de cada um segue o apoio.
func ligar(jogador: Lutador, rival: Lutador) -> void:
	for par: Array in [[jogador, JOGADOR], [rival, RIVAL]]:
		var galo: Lutador = par[0]
		var lado: int = par[1]
		galo.golpe_acertou.connect(_ao_acertar.bind(lado, jogador, rival))
		galo.esquivou_de_golpe.connect(_ao_esquivar.bind(lado, jogador, rival))
	aplicar(jogador, rival)


func aplicar(jogador: Lutador, rival: Lutador) -> void:
	jogador.fator_folego_torcida = fator_de_folego(JOGADOR)
	rival.fator_folego_torcida = fator_de_folego(RIVAL)


func _ao_acertar(_alvo: Lutador, pesado: bool, _empurrao: float, lado: int, jogador: Lutador, rival: Lutador) -> void:
	if not pesado:
		return
	_puxar(lado, jogador, rival)


func _ao_esquivar(lado: int, jogador: Lutador, rival: Lutador) -> void:
	_puxar(lado, jogador, rival)


## Um feito de um dos galos: quem ganha a torcida mais facil (Dom Abaixo-assinado) puxa mais de um pedaco.
func _puxar(lado: int, jogador: Lutador, rival: Lutador) -> void:
	var galo: Lutador = jogador if lado == JOGADOR else rival
	for i: int in maxi(roundi(galo.valor_do_dom(Dom.FEITO_TORCIDA)), 1):
		feito(lado)
	aplicar(jogador, rival)
