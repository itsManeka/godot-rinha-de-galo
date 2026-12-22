class_name TutorialLuta
extends RefCounted

## Passos da primeira luta guiada (lógica pura; a exibição é `CartaoTutorial`). Um cartão por vez: os três primeiros
## saem quando o jogador faz o que pedem, os dois informativos saem sozinhos. A IA fica parada até o passo da esquiva,
## ataca devagar dali em diante e volta ao normal no fim.

signal passo_mudou(novo: Passo)

enum Passo { GOLPE, CARREGADO, ESQUIVA, TONTURA, FOLEGO, FIM }

const TEMPO_INFORMATIVO: float = 4.0
## Multiplica o intervalo entre golpes da IA enquanto o tutorial ensina a esquivar.
const FATOR_INTERVALO_IA: float = 3.0
## Arquivo do cartão (sem `.png`) e texto de cada passo.
const CARTOES: Dictionary = {
	Passo.GOLPE: ["tut_golpe", "Toque:\nbicada!"],
	Passo.CARREGADO: ["tut_carregado", "Segure e solte:\ngolpe forte!"],
	Passo.ESQUIVA: ["tut_esquiva", "Esquiva:\nsai do golpe!"],
	Passo.TONTURA: ["tut_tontura", "Mais tontura,\nvoa mais longe!"],
	Passo.FOLEGO: ["tut_folego", "Golpe e esquiva\ngastam fôlego."],
}

var passo: Passo = Passo.GOLPE
var resta: float = TEMPO_INFORMATIVO


## Só a luta da campanha marcada com `tutorial` e ainda não vencida ensina.
static func deve_ensinar(tipo: Variant, luta: LutaDef, vencidas: PackedStringArray) -> bool:
	return tipo == Global.tipo_luta.CAMPANHA and luta != null and luta.tutorial and not vencidas.has(luta.id)


func golpe_acertado(pesado: bool) -> void:
	if passo == Passo.GOLPE:
		_ir_para(Passo.CARREGADO)
	elif passo == Passo.CARREGADO and pesado:
		_ir_para(Passo.ESQUIVA)


func esquivou() -> void:
	if passo == Passo.ESQUIVA:
		_ir_para(Passo.TONTURA)


func passar(delta: float) -> void:
	if passo != Passo.TONTURA and passo != Passo.FOLEGO:
		return
	resta -= delta
	if resta <= 0.0:
		_ir_para(Passo.FOLEGO if passo == Passo.TONTURA else Passo.FIM)


func concluido() -> bool:
	return passo == Passo.FIM


func ia_parada() -> bool:
	return passo == Passo.GOLPE or passo == Passo.CARREGADO


func fator_intervalo_ia() -> float:
	return 1.0 if concluido() else FATOR_INTERVALO_IA


func _ir_para(novo: Passo) -> void:
	passo = novo
	resta = TEMPO_INFORMATIVO
	passo_mudou.emit(novo)
