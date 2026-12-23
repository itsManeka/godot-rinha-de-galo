class_name Treino
extends RefCounted

## Treino do terreiro (game design, secao 5): tres atributos com graus de 0 a 8, cada grau soma 3% na luta. Custa milho
## e tempo real; o teto vem da Classe (`Classe.GRAU_DE_TREINO`). Regra pura: quem chama passa `agora`.

const FORCA: String = "forca"
const VELOCIDADE: String = "velocidade"
const RESISTENCIA: String = "resistencia"
const ATRIBUTOS: PackedStringArray = [FORCA, VELOCIDADE, RESISTENCIA]
const NOMES: Dictionary = {FORCA: "Força", VELOCIDADE: "Velocidade", RESISTENCIA: "Resistência"}
const GRAU_MAXIMO: int = 8
const BONUS_POR_GRAU: float = 0.03
## Segundos e milho do grau 1 ao 8 (indice = grau atual).
const SEGUNDOS: PackedInt32Array = [600, 1200, 2400, 3600, 7200, 10800, 18000, 28800]
const MILHO: PackedInt32Array = [10, 15, 25, 35, 60, 90, 120, 160]
## Dom Mestre: treinar com um Mestre do Oriente treinando ao lado.
const FATOR_MESTRE: float = 0.75

const MOTIVO_SEM_GALO: String = "Escolha um galo."
const MOTIVO_JA_TREINA: String = "Ele já está treinando."
const MOTIVO_OCUPADO: String = "Ele está trabalhando num lote."
const MOTIVO_TETO: String = "Sua Classe só treina até o grau %d."
const MOTIVO_MAXIMO: String = "Grau máximo."
const MOTIVO_MILHO: String = "Falta milho."


static func grau(galo: Galo, atributo: String) -> int:
	match atributo:
		FORCA:
			return galo.treino_forca
		VELOCIDADE:
			return galo.treino_velocidade
		RESISTENCIA:
			return galo.treino_resistencia
	return 0


static func definir_grau(galo: Galo, atributo: String, valor: int) -> void:
	var novo: int = clampi(valor, 0, GRAU_MAXIMO)
	match atributo:
		FORCA:
			galo.treino_forca = novo
		VELOCIDADE:
			galo.treino_velocidade = novo
		RESISTENCIA:
			galo.treino_resistencia = novo


## Atributo com o bonus do grau.
static func aplica(base: int, do_grau: int) -> int:
	return roundi(float(base) * (1.0 + BONUS_POR_GRAU * float(clampi(do_grau, 0, GRAU_MAXIMO))))


static func segundos(grau_atual: int) -> int:
	return SEGUNDOS[clampi(grau_atual, 0, GRAU_MAXIMO - 1)]


static func custo(grau_atual: int) -> int:
	return MILHO[clampi(grau_atual, 0, GRAU_MAXIMO - 1)]


static func treinando(galo: Galo, agora: int) -> bool:
	return galo.treinando != "" and galo.treino_fim > agora


static func restam(galo: Galo, agora: int) -> int:
	return maxi(galo.treino_fim - agora, 0) if galo.treinando != "" else 0


## Por que o galo nao pode treinar `atributo` agora; vazio = pode.
static func motivo(galo: Galo, atributo: String, teto: int, milho: float, no_lote: bool, agora: int) -> String:
	if galo == null or not ATRIBUTOS.has(atributo):
		return MOTIVO_SEM_GALO
	if treinando(galo, agora):
		return MOTIVO_JA_TREINA
	if no_lote:
		return MOTIVO_OCUPADO
	var atual: int = grau(galo, atributo)
	if atual >= GRAU_MAXIMO:
		return MOTIVO_MAXIMO
	if atual >= teto:
		return MOTIVO_TETO % teto
	if milho < float(custo(atual)):
		return MOTIVO_MILHO
	return ""


## Da o grau do treino que terminou. Devolve o atributo concluido ("" = nada terminou). Relogio adulterado nao prende o
## galo: o fim nunca fica mais longe que a duracao do grau.
static func concluir(galo: Galo, agora: int) -> String:
	if galo.treinando == "":
		return ""
	if not ATRIBUTOS.has(galo.treinando):
		galo.treinando = ""
		galo.treino_fim = 0
		return ""
	galo.treino_fim = mini(galo.treino_fim, agora + segundos(grau(galo, galo.treinando)))
	if galo.treino_fim > agora:
		return ""
	var feito: String = galo.treinando
	definir_grau(galo, feito, grau(galo, feito) + 1)
	galo.treinando = ""
	galo.treino_fim = 0
	return feito
