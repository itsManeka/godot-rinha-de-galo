class_name TutorialGranja
extends RefCounted

## Tutorial curto da granja, na primeira visita depois de ganha-la. Logica pura: a tela (`GuiaGranja`) mostra o passo.
## Sem caixa com OK: o alvo pulsa, o Tiao fala e cada passo sai quando o jogador faz a acao. Pode pular. O save guarda
## `tutorial_visto` no bloco da granja. Colher nao e um gesto da granja (o milho cai sozinho): o passo e mandar um galo ciscar.

enum Passo { MILHARAL, MAIS, CHOCAR, RECOLHER, FIM }

const CHAVE_VISTO: String = "tutorial_visto"
const TEXTOS: Dictionary = {
	Passo.MILHARAL: "Toque no milharal: é ali que os galos ciscam o milho.",
	Passo.MAIS: "Aperte + para mandar um galo ciscar.",
	Passo.CHOCAR: "Na chocadeira, escolha um ovo para chocar.",
	Passo.RECOLHER: "Quando o ovo rachar, recolha o galo.",
}
## Alvo de cada passo: id da estrutura (`EstruturaDef`) ou o nome do botao que a tela procura ("Mais", "chocadeira").
const ALVOS: Dictionary = {
	Passo.MILHARAL: "milharal",
	Passo.MAIS: "Mais",
	Passo.CHOCAR: "chocadeira",
	Passo.RECOLHER: "chocadeira",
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


func pular() -> void:
	passo = Passo.FIM


func concluido() -> bool:
	return passo == Passo.FIM


func texto() -> String:
	return str(TEXTOS.get(passo, ""))


func alvo() -> String:
	return str(ALVOS.get(passo, ""))
