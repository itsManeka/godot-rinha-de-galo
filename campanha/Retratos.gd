class_name Retratos
extends RefCounted

## Retratos das pessoas (`assets/retratos/`): folha 192x96, quadro 0 parado e quadro 1 falando. A tabela espelha os
## nomes de exibicao do `manifesto.json` (conferida por teste): e o mesmo nome do `QUEM:` das falas.

const PASTA: String = "res://assets/retratos/"
const LADO: float = 96.0
const QUEM_JOGADOR: String = "VOCÊ"
const PROTAGONISTA_M: String = "protagonista"
const PROTAGONISTA_F: String = "protagonista_f"
const POR_NOME: Dictionary = {
	"DONA NEIDE": "dona_neide",
	"VOCÊ": "protagonista",
	"SEU ZÉ": "seu_ze",
	"TONHÃO": "tonhao",
	"KELLY": "kelly",
	"TIGRINHO": "tigrinho",
	"WENDEL": "wendel",
	"TIÃO MARMITA": "tiao_marmita",
	"FISCAL GALDINO": "fiscal_galdino",
	"ESTRANHO": "estranho",
	"REI DOS MENDIGOS": "rei_dos_mendigos",
	"DONA LENORA": "dona_lenora",
	"ZÉ LATINHA": "ze_latinha",
	"PROFESSOR JORNAL": "professor_jornal",
	"MADAME SOMBRINHA": "madame_sombrinha",
	"FLANELINHA SUPREMO": "flanelinha_supremo",
	"ESTÁTUA VIVA": "estatua_viva",
	"RUAN BICUDO": "ruan_bicudo",
	"VÓ ZULEIDE": "vo_zuleide",
	"JUNINHO": "juninho",
	"VINIBOY": "viniboy",
	"MANEKA": "maneka_capuz",
	"CAMELÔ LEGÍTIMO": "camelo_legitimo",
	"MOTOTÁXI JATO": "mototaxi_jato",
	"COACH VENCEDOR": "coach_vencedor",
	"PASTELEIRO VENTO": "pasteleiro_vento",
	"COSPLAYER MIRELA": "cosplayer_mirela",
	"CAMINHONEIRO INSONE": "caminhoneiro_insone",
	"DONA ZICA": "dona_zica",
	"VIOLEIRO DO PACTO": "violeiro_pacto",
	"NOIVA DA CURVA": "noiva_curva",
	"VIGIA NOTURNO": "vigia_noturno",
	"FÃ DA PRIMEIRA FILA": "fa_primeira_fila",
	"ROADIE CARREGADOR": "roadie_carregador",
	"BATERISTA DUZENTOS": "baterista_duzentos",
	"O BAIXISTA": "baixista",
	"VOCALISTA GRITÃO": "vocalista_gritao",
	"WILK": "wilk",
	"LAERTE": "laerte",
	"MASCARADO PRATEADO": "mascarado_prateado",
	"SUPORTE NÍVEL 1": "suporte_nivel1",
	"AFILIADO TOP": "afiliado_top",
	"GERENTE DE BÔNUS": "gerente_bonus",
	"DOUTOR CLÁUSULA": "doutor_clausula",
	"O ALGORITMO": "algoritmo",
	"GALO": "galo",
}
## Adversario cujo nome na luta nao comeca pelo nome de quem fala.
const APELIDOS: Dictionary = {
	"BENZEDEIRA DONA ZICA": "DONA ZICA",
	"O TIGRINHO": "TIGRINHO",
}


## Folha de quem fala; null para quem nao tem retrato (narracao, NARRADOR).
static func folha(quem: String) -> Texture2D:
	if not POR_NOME.has(quem):
		return null
	return load(PASTA + arquivo(quem, Dados.protagonista) + ".png") as Texture2D


## Nome do arquivo (sem `.png`) de quem fala. "VOCÊ" segue a escolha do jogador (`Dados.protagonista`).
static func arquivo(quem: String, protagonista: String) -> String:
	if quem == QUEM_JOGADOR and protagonista == "f":
		return PROTAGONISTA_F
	return str(POR_NOME[quem])


## Folha do adversario pelo comeco do nome dele ("Seu Zé do Boteco" -> SEU ZÉ); null sem retrato.
static func folha_do_adversario(adversario: String) -> Texture2D:
	var maiusculo: String = adversario.to_upper()
	if APELIDOS.has(maiusculo):
		return folha(str(APELIDOS[maiusculo]))
	for nome: String in POR_NOME:
		if maiusculo == nome or maiusculo.begins_with(nome + " "):
			return folha(nome)
	return null


static func quadro(da_folha: Texture2D, indice: int) -> AtlasTexture:
	return RecorteFolha.recorte(da_folha, Rect2(LADO * float(indice), 0.0, LADO, LADO))
