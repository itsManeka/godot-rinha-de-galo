class_name LutaPosJogo
extends LutaDef

## Luta do pos-jogo (Defesa do cinturao, luta secreta ou evento): uma `LutaDef` que traz consigo o ringue, a regra e o
## fundo (fora da campanha nao ha fase para dizer) e o reforco do rival. Nunca entra no progresso da campanha.

const MODO_DEFESA: String = "defesa"
const MODO_SECRETA: String = "secreta"
const MODO_EVENTO: String = "evento"

@export var modo: String = MODO_DEFESA
## Id do chefe (Defesa) ou do evento.
@export var chave: String = ""
## Posicao da luta no evento (0 = a primeira).
@export var indice: int = 0
@export var ringue: String = ""
@export var regra_ringue: String = ""
@export var fundo: String = ""
## Nome curto do truque novo e a faixa que o anuncia no comeco da luta ("" = sem faixa).
@export var truque_nome: String = ""
@export var aviso: String = ""
## Reforco do rival (1.0 = o galo da raca), acertado pela medicao.
@export var fator_forca: float = 1.0
@export var fator_velocidade: float = 1.0
@export var fator_resistencia: float = 1.0


## Copia os campos de `origem` (uma `LutaDef`) para uma luta do pos-jogo.
static func copia_de(origem: LutaDef) -> LutaPosJogo:
	var luta: LutaPosJogo = LutaPosJogo.new()
	for campo: Dictionary in origem.get_property_list():
		if int(campo["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			luta.set(str(campo["name"]), origem.get(str(campo["name"])))
	return luta


## Opcoes do `SimuladorLuta` que repetem o reforco e a regra desta luta.
func opcoes_do_simulador() -> Dictionary:
	return {
		"regra": regra_ringue, "fator_forca_b": fator_forca, "fator_velocidade_b": fator_velocidade,
		"fator_resistencia_b": fator_resistencia,
	}
