class_name TutorialGranja
extends RefCounted

## Tutorial curto da granja, na primeira visita depois de ganha-la. Logica pura: a tela (`GuiaGranja`) mostra o passo.
## Sem caixa com OK: o alvo pulsa, o Tiao fala e cada passo sai quando o jogador faz a acao. Pode pular. O save guarda
## `tutorial_visto` no bloco da granja. Colher nao e um gesto da granja (o milho cai sozinho): o passo e mandar um galo ciscar.
## O ovo vem antes de mandar um galo ao milharal (com um galo so, quem nasce e que libera o segundo), e depois o mato:
## roçar o primeiro lote, pôr o Treze para ciscar e recolher o primeiro tesouro. So no tutorial o ovo, a roçada e a
## ciscada levam poucos segundos. Passo ja cumprido ou impossivel no save e saltado (`ja_cumprido`).

enum Passo { MILHARAL, CHOCAR, RECOLHER, MAIS, ROCAR, CISCAR, TESOURO, FIM }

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
## Falas que trocam a do passo quando a tela precisa de outro toque antes.
const TEXTO_ABRIR_MILHARAL: String = "Abra o milharal para mandar um galo ciscar."
const TEXTO_FECHAR: String = "Feche este painel para continuar."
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


## Passo que o save ja cumpriu ou nao deixa cumprir: a tela o salta. `entrada` e o primeiro lote; `base` e o resto da
## granja ({ovos, chocando, chocadeira_aberta, plantel_cheio, trabalhando, teto}), e vazio nao salta os passos dela.
func ja_cumprido(entrada: Dictionary, base: Dictionary = {}) -> bool:
	var estado: String = str(entrada.get("estado", LotesRegras.ESTADO_MATO))
	var achou: bool = int(entrada.get("achados", 0)) > 0
	var chocando: bool = bool(base.get("chocando", false))
	match passo:
		Passo.CHOCAR:
			return not base.is_empty() and (chocando or not bool(base["chocadeira_aberta"]) or int(base["ovos"]) <= 0)
		Passo.RECOLHER:
			return not base.is_empty() and (not chocando or bool(base["plantel_cheio"]))
		Passo.MAIS:
			return not base.is_empty() and (int(base["trabalhando"]) > 0 or int(base["teto"]) <= 0)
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
