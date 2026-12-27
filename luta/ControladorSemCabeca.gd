class_name ControladorSemCabeca
extends ControladorIA

## IA do Galo-sem-cabeca (Wilk): "nao tem padrao, nao tem cabeca para isso". A cada poucos segundos troca de jeito de
## lutar, sorteado entre os quatro temperamentos.

const JEITOS: PackedStringArray = ["agressivo", "contra_atacador", "pesado", "veloz"]
const TROCA_MINIMA: float = 1.4
const TROCA_MAXIMA: float = 3.0

var _troca_em: float = 0.0


func comando(eu: Lutador, outro: Lutador, delta: float) -> Comando:
	_troca_em -= delta
	if _troca_em <= 0.0:
		_troca_em = rng.randf_range(TROCA_MINIMA, TROCA_MAXIMA)
		temperamento = Temperamento.por_id(JEITOS[rng.randi_range(0, JEITOS.size() - 1)])
	return super.comando(eu, outro, delta)
