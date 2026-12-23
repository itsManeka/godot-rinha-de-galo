class_name TutorialGranja
extends RefCounted

## Tutorial curto da granja, na primeira visita depois de ganha-la. Logica pura: a tela (`GuiaGranja`) mostra o passo.
## Sem caixa com OK: o alvo pulsa, o Tiao fala e cada passo sai quando o jogador faz a acao. Pode pular. O save guarda
## `tutorial_visto` no bloco da granja. Colher nao e um gesto da granja (o milho cai sozinho): o passo e mandar um galo ciscar.
## Depois do ovo vem o mato: roçar o primeiro lote, pôr o Treze para ciscar e recolher o primeiro tesouro. So no
## tutorial o ovo, a roçada e a ciscada levam poucos segundos.

enum Passo { MILHARAL, MAIS, CHOCAR, RECOLHER, ROCAR, CISCAR, TESOURO, FIM }

const CHAVE_VISTO: String = "tutorial_visto"
## Quanto duram, no tutorial, o ovo na chocadeira e cada tarefa no lote.
const SEGUNDOS_DE_TUTORIAL: int = 4
const LOTE: String = "lote_01"
const ALVO_LOTE: String = "lote"
const TEXTOS: Dictionary = {
	Passo.MILHARAL: "Toque no milharal: é ali que os galos ciscam o milho.",
	Passo.MAIS: "Aperte + para mandar um galo ciscar.",
	Passo.CHOCAR: "Na chocadeira, escolha um ovo para chocar.",
	Passo.RECOLHER: "Quando o ovo rachar, recolha o galo.",
	Passo.ROCAR: "Olha o mato alto. Toque no lote e mande o Treze roçar.",
	Passo.CISCAR: "Sem mato, dá para procurar. Ponha o Treze para ciscar.",
	Passo.TESOURO: "Quando aparecer o brilho, recolha o tesouro!",
}
## Alvo de cada passo: id da estrutura (`EstruturaDef`) ou o nome do botao que a tela procura ("Mais", "chocadeira",
## "lote").
const ALVOS: Dictionary = {
	Passo.MILHARAL: "milharal",
	Passo.MAIS: "Mais",
	Passo.CHOCAR: "chocadeira",
	Passo.RECOLHER: "chocadeira",
	Passo.ROCAR: ALVO_LOTE,
	Passo.CISCAR: ALVO_LOTE,
	Passo.TESOURO: ALVO_LOTE,
}

var passo: Passo = Passo.MILHARAL


## Ensina so na granja ja ganha e sem o tutorial visto (`granja` = bloco da granja do save).
static func deve_ensinar(granja: Dictionary, granja_aberta: bool) -> bool:
	return granja_aberta and not bool(granja.get(CHAVE_VISTO, false))


## Passo `feito` foi cumprido: avanca so se for o passo atual. Devolve true quando mudou.
func avanca(feito: Passo) -> bool:
	if passo == Passo.FIM or feito != passo:
		return false
	passo = (passo + 1) as Passo
	return true


## O passo atual e um dos do mato (a camera vai ao primeiro lote).
func no_lote() -> bool:
	return alvo() == ALVO_LOTE


## Passo do mato que o save ja cumpriu (lote roçado antes, tesouro ja recolhido): a tela o salta.
func ja_cumprido(entrada: Dictionary) -> bool:
	var estado: String = str(entrada.get("estado", LotesRegras.ESTADO_MATO))
	var achou: bool = int(entrada.get("achados", 0)) > 0
	match passo:
		Passo.ROCAR:
			return estado != LotesRegras.ESTADO_MATO
		Passo.CISCAR:
			return achou or estado == LotesRegras.ESTADO_CISCANDO or estado == LotesRegras.ESTADO_ACHADO
		Passo.TESOURO:
			return achou
	return false


func pular() -> void:
	passo = Passo.FIM


func concluido() -> bool:
	return passo == Passo.FIM


func texto() -> String:
	return str(TEXTOS.get(passo, ""))


func alvo() -> String:
	return str(ALVOS.get(passo, ""))
