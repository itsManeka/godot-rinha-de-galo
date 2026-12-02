class_name FpsMedidor
extends RefCounted

# Medidor puro de quadros por segundo. Acumula o `delta` de cada quadro; ao fechar uma janela de 1 s, `atual` passa a
# ser os quadros por segundo daquela janela e `minimo` guarda o menor `atual` desde o inicio da medicao (ou do
# `reiniciar`). Sem arvore de cena, sem log: quem mede (`GameState`) chama `registrar` por quadro.

# Duracao da janela de medicao (s); a tolerancia absorve o erro de soma de float (60 x 1/60 ~ 1.0)
const JANELA := 1.0
const TOLERANCIA := 0.0001

# Quadros por segundo da ultima janela fechada (0 antes da 1a)
var atual: int = 0
# Menor `atual` desde o inicio da medicao (0 antes da 1a janela)
var minimo: int = 0

var _acumulado: float = 0.0
var _quadros: int = 0
var _tem_janela: bool = false


# Registra um quadro de duracao `delta` (s). Delta <= 0 e ignorado (nao conta quadro nem tempo). Devolve true quando
# este quadro fechou uma janela (o `atual` mudou).
func registrar(delta: float) -> bool:
	if delta <= 0.0:
		return false
	_acumulado += delta
	_quadros += 1
	if _acumulado + TOLERANCIA < JANELA:
		return false
	atual = roundi(float(_quadros) / _acumulado)
	if not _tem_janela or atual < minimo:
		minimo = atual
	_tem_janela = true
	_acumulado = 0.0
	_quadros = 0
	return true


# Zera `atual`, `minimo` e a janela em andamento; a proxima janela fechada volta a definir o `minimo`
func reiniciar() -> void:
	atual = 0
	minimo = 0
	_acumulado = 0.0
	_quadros = 0
	_tem_janela = false
