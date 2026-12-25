class_name Amplificadores
extends RefCounted

## Relogio da regra `amplificadores` (Baixada do Metal): de tempos em tempos o som da um tranco que empurra os dois
## galos para fora, a partir do centro; o chao avisa antes. Regra pura: o `Ringue` e o `SimuladorLuta` chamam `passo`
## no mesmo ritmo, e cada galo sabe quanto falta (`Lutador.tranco_em`) para a IA sair da borda.

enum Evento { NADA, AVISO, TRANCO }

## Segundos ate o primeiro tranco, entre um e outro, e de aviso antes de cada um.
const PRIMEIRO_TRANCO: float = 6.0
const PERIODO: float = 9.0
const AVISO: float = 1.2

var relogio: float = 0.0
var proximo: float = PRIMEIRO_TRANCO
var avisando: bool = false
var trancos: int = 0


## Segundos que faltam para o tranco anunciado; INF sem aviso em curso.
func falta() -> float:
	return maxf(proximo - relogio, 0.0) if avisando else INF


## Quanto do aviso ja passou (0 a 1); 0 sem aviso.
func fracao_do_aviso() -> float:
	return clampf(1.0 - falta() / AVISO, 0.0, 1.0) if avisando else 0.0


## Um tick: atualiza o aviso nos galos e, na hora, empurra os dois. Devolve o que aconteceu neste tick.
func passo(delta: float, galos: Array[Lutador], centro: Vector2) -> Evento:
	relogio += delta
	var evento: Evento = Evento.NADA
	if not avisando and relogio >= proximo - AVISO:
		avisando = true
		evento = Evento.AVISO
	if avisando and relogio >= proximo:
		avisando = false
		trancos += 1
		proximo += PERIODO
		evento = Evento.TRANCO
		for galo: Lutador in galos:
			galo.tranco(centro)
	for galo: Lutador in galos:
		galo.tranco_em = falta()
	return evento
