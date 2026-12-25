class_name BancaRegras
extends RefCounted

## Banca da Dona Neide (M3): vende ovos das familias e a racao, em dinheiro do jogo. Regra pura: recebe o plantel, as
## racas "apresentadas na historia" e o catalogo, e devolve a vitrine. Nenhuma funcao le save ou relogio.
##
## Ovo de familia: a familia esta a venda quando alguma raca comum dela, apresentada na historia, ainda nao esta no
## plantel. A raca que nasce e a primeira dessas na ordem do catalogo (determinística, sem sorteio); a ficha do ovo mostra
## a silhueta dela. Familia sem raca disponivel: "voce ja tem todas" (tem raca apresentada, mas o plantel ja a tem) ou
## "em breve" (nenhuma raca apresentada na familia ainda).

const PRECO_OVO_FAMILIA: float = 250.0

const SITUACAO_A_VENDA: String = "a_venda"
const SITUACAO_TEM_TODAS: String = "voce_tem_todas"
const SITUACAO_EM_BREVE: String = "em_breve"

const MOTIVO_SEM_OVO: String = "Essa família não tem ovo para você agora."
const MOTIVO_DINHEIRO: String = "Falta dinheiro."


## Fase em que cada raca comum aparece (coluna "onde entra" do roteiro `04-galos.md`): 0 prologo, 1 Sarjeta, 2 Granja da
## Lenora, 3 Vila Pintinho, 4 Centrao. Raca fora da tabela so entra quando enfrentada.
const FASE_DE_ENTRADA: Dictionary = {
	"Índio Combatente": 0, "Rhode Island Red": 0,
	"Plymouth Rock": 1, "Leghorn": 1, "Polonesa": 1, "Brahma": 1, "Asil": 1,
	"Canela-Preta": 2,
	"Índio Gigante": 3, "American Game": 3, "Shamo": 3, "Silkie": 3, "Frizzle": 3,
	# Peloco e "Banca, fase 3" sem luta propria: entra quando a fase 3 comeca (a Granja concluida)
	"Peloco": 2,
	# "Banca, fase 4" (sem luta propria): entram quando a fase 4 comeca (a Vila concluida)
	"Sussex": 3, "Old English Game": 3,
	# Lutam no Centrao: a banca vende depois de enfrentadas ou com a fase concluida
	"Modern Game": 4, "Serama": 4, "Cochin": 4, "Sultan": 4,
	# Lutam na Estrada Velha (os ovos delas tambem saem no ninhal do Wilk)
	"Gigante Negro de Jersey": 5, "Barbuda": 5, "Sumatra": 5, "Onagadori": 5, "Ayam Cemani": 5,
	# "Banca, fase 6" sem luta propria: entra quando a fase 6 comeca (a Estrada Velha concluida)
	"Malaio": 5,
	# Os uniformes do American Game lutam na Baixada do Metal
	"Sweater": 6, "Hatch": 6, "Kelso": 6, "Albany": 6, "Roundhead": 6,
	# O galo de feira da Dona Neide luta no torneio
	"Orpington": 7,
	# Os Galos de aluguel dos andares da Torre
	"New Hampshire": 8, "Australorp": 8, "Wyandotte": 8, "Marans": 8,
}


## Racas apresentadas: as das fases ate `fase_concluida` e as ja enfrentadas.
static func racas_da_historia(fase_concluida: int, enfrentadas: PackedStringArray) -> PackedStringArray:
	var racas: PackedStringArray = []
	for raca: String in FASE_DE_ENTRADA:
		if int(FASE_DE_ENTRADA[raca]) <= fase_concluida:
			racas.append(raca)
	for raca: String in enfrentadas:
		if not racas.has(raca):
			racas.append(raca)
	return racas


## Raca comum (nao especial, no plantel) da familia que ainda nao esta no plantel e ja foi apresentada; "" se nao ha.
static func raca_da_familia(
	familia: String, possuidas: PackedStringArray, apresentadas: PackedStringArray, catalogo: Array
) -> String:
	for galo: Galo in catalogo:
		if _e_comum_da_familia(galo, familia) and apresentadas.has(galo.get_raca()) and not possuidas.has(galo.get_raca()):
			return galo.get_raca()
	return ""


## Situacao da familia na vitrine: a_venda, voce_tem_todas ou em_breve.
static func situacao(
	familia: String, possuidas: PackedStringArray, apresentadas: PackedStringArray, catalogo: Array
) -> String:
	if raca_da_familia(familia, possuidas, apresentadas, catalogo) != "":
		return SITUACAO_A_VENDA
	for galo: Galo in catalogo:
		if _e_comum_da_familia(galo, familia) and apresentadas.has(galo.get_raca()):
			return SITUACAO_TEM_TODAS
	return SITUACAO_EM_BREVE


## Vitrine completa, na ordem de `Familias.TODAS`: [{familia, situacao, raca}]. `raca` so vem preenchida a venda.
static func vitrine(possuidas: PackedStringArray, apresentadas: PackedStringArray, catalogo: Array) -> Array:
	var linhas: Array = []
	for familia: String in Familias.TODAS:
		var raca: String = raca_da_familia(familia, possuidas, apresentadas, catalogo)
		linhas.append({
			"familia": familia,
			"situacao": situacao(familia, possuidas, apresentadas, catalogo),
			"raca": raca,
		})
	return linhas


## Motivo de nao poder comprar o ovo; vazio = pode.
static func motivo_compra_ovo(situacao_atual: String, dinheiro: float, preco: float) -> String:
	if situacao_atual != SITUACAO_A_VENDA:
		return MOTIVO_SEM_OVO
	if dinheiro < preco:
		return MOTIVO_DINHEIRO
	return ""


## Motivo de nao poder comprar a racao; vazio = pode.
static func motivo_compra_racao(dinheiro: float, preco: float) -> String:
	return MOTIVO_DINHEIRO if dinheiro < preco else ""


static func _e_comum_da_familia(galo: Galo, familia: String) -> bool:
	return galo.familia == familia and not galo.especial and not galo.fora_do_plantel and not galo.so_no_ninhal
