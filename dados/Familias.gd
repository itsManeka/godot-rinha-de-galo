class_name Familias
extends RefCounted

## As sete familias da granja (M3). Cada raca do catalogo tem uma (`Galo.familia`). A familia define o ovo da banca, o
## icone (`assets/granja/ovo_<familia>.png`) e o Dom de granja, que vale desde a Conexao 1 (nao depende de nivel).
## Mestre e Charme ficam declarados e sem efeito: terreiro (M4) e arquibancada (M5) ainda nao existem.

const PRATA_DA_CASA: String = "prata_da_casa"
const DA_GRANJA: String = "da_granja"
const PESOS_PESADOS: String = "pesos_pesados"
const MESTRES_DO_ORIENTE: String = "mestres_do_oriente"
const TURMA_DO_ESPORTE: String = "turma_do_esporte"
const CORTE_DOS_PENACHOS: String = "corte_dos_penachos"
const OCULTAS: String = "ocultas"

const TODAS: PackedStringArray = [
	PRATA_DA_CASA, DA_GRANJA, PESOS_PESADOS, MESTRES_DO_ORIENTE, TURMA_DO_ESPORTE, CORTE_DOS_PENACHOS, OCULTAS,
]

const NOMES: Dictionary = {
	PRATA_DA_CASA: "Prata da Casa",
	DA_GRANJA: "Da Granja",
	PESOS_PESADOS: "Pesos-Pesados",
	MESTRES_DO_ORIENTE: "Mestres do Oriente",
	TURMA_DO_ESPORTE: "Turma do Esporte",
	CORTE_DOS_PENACHOS: "Corte dos Penachos",
	OCULTAS: "Ocultas",
}

## Dom de granja por familia: nome e a linha que a ficha mostra.
const DONS: Dictionary = {
	PRATA_DA_CASA: {"nome": "Faro", "texto": "Pode ciscar os lotes limpos e achar tesouros."},
	DA_GRANJA: {"nome": "Colheita", "texto": "Mais milho por hora quando trabalha no milharal."},
	PESOS_PESADOS: {"nome": "Roçado", "texto": "Roça os lotes mais rápido."},
	MESTRES_DO_ORIENTE: {"nome": "Mestre", "texto": "Quem treina no terreiro ao lado dele termina mais rápido."},
	TURMA_DO_ESPORTE: {"nome": "Fôlego", "texto": "Qualquer trabalho sai 10% mais rápido."},
	CORTE_DOS_PENACHOS: {"nome": "Charme", "texto": "Vale na arquibancada, que ainda vai abrir."},
	OCULTAS: {"nome": "Choco", "texto": "A chocadeira fica mais rápida com ele no plantel."},
}

## Fatores dos Dons (1.0 = sem efeito). Tempo: menor e mais rapido. Producao: maior e mais milho.
const FATOR_ROCAR_ROCADO: float = 0.75
const FATOR_FOLEGO: float = 0.9
const FATOR_COLHEITA: float = 1.25
const FATOR_CHOCO: float = 0.75


static func valida(familia: String) -> bool:
	return TODAS.has(familia)


static func nome(familia: String) -> String:
	return str(NOMES.get(familia, ""))


static func dom_nome(familia: String) -> String:
	return str((DONS.get(familia, {}) as Dictionary).get("nome", ""))


static func dom_texto(familia: String) -> String:
	return str((DONS.get(familia, {}) as Dictionary).get("texto", ""))


## Caminho (res://) do icone de ovo da familia; vazio se a familia nao existe.
static func icone(familia: String) -> String:
	return "res://assets/granja/ovo_%s.png" % familia if valida(familia) else ""


## Pode ciscar (procurar achados nos lotes limpos): so o Faro.
static func pode_ciscar(familia: String) -> bool:
	return familia == PRATA_DA_CASA


## Multiplicador de tempo de roçar para o galo dessa familia (menor = mais rapido).
static func fator_rocar(familia: String) -> float:
	if familia == PESOS_PESADOS:
		return FATOR_ROCAR_ROCADO
	if familia == TURMA_DO_ESPORTE:
		return FATOR_FOLEGO
	return 1.0


## Multiplicador de tempo de qualquer trabalho (ciscar e roçar) para o galo dessa familia.
static func fator_trabalho(familia: String) -> float:
	return FATOR_FOLEGO if familia == TURMA_DO_ESPORTE else 1.0


## Multiplicador de milho por hora no milharal (maior = mais milho).
static func fator_colheita(familia: String) -> float:
	return FATOR_COLHEITA if familia == DA_GRANJA else 1.0


## Multiplicador de tempo da chocadeira com um galo dessa familia no plantel (menor = mais rapido).
static func fator_chocadeira(familia: String) -> float:
	return FATOR_CHOCO if familia == OCULTAS else 1.0
