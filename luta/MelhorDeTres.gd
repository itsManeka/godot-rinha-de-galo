class_name MelhorDeTres
extends RefCounted

## Placar da luta em rounds (so o Laerte): quem vence dois leva. Round sem vencedor nao conta; depois de `MAXIMO` rounds
## decide quem tem mais. Regra pura: o `Ringue` e o `SimuladorLuta` usam a mesma.

const PARA_VENCER: int = 2
const MAXIMO: int = 5

var jogador: int = 0
var rival: int = 0
var jogados: int = 0


## `vencedor`: 1 o jogador, -1 o rival, 0 ninguem. Devolve true quando a luta acabou.
func registrar(vencedor_do_round: int) -> bool:
	jogados += 1
	if vencedor_do_round > 0:
		jogador += 1
	elif vencedor_do_round < 0:
		rival += 1
	return acabou()


func acabou() -> bool:
	return jogador >= PARA_VENCER or rival >= PARA_VENCER or jogados >= MAXIMO


## Vencedor da luta inteira: 1, -1 ou 0.
func vencedor() -> int:
	return signi(jogador - rival)


## Numero do round em jogo (1 no comeco).
func round_atual() -> int:
	return jogados + 1
