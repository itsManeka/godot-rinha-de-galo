class_name Canto
extends RefCounted

## Garra e Canto (game design, secao 3.3). A Garra e uma barra de 0 a 100 que so existe para Galo com Conexao 3 ou
## mais; cheia, libera um Canto por luta: o golpe especial do temperamento. Aqui moram a tabela e os numeros; quem
## executa o Canto e o `Lutador`, e quem congela a luta e mostra o nome gritado e o `Ringue`.

const RASANTE: String = "rasante"
const PISAO: String = "pisao"
const RAJADA: String = "rajada"
const ESPELHO: String = "espelho"

const DO_TEMPERAMENTO: Dictionary = {
	"veloz": RASANTE,
	"pesado": PISAO,
	"agressivo": RAJADA,
	"contra_atacador": ESPELHO,
}
const PADRAO: String = ESPELHO
const NOMES: Dictionary = {RASANTE: "Rasante", PISAO: "Pisão", RAJADA: "Rajada", ESPELHO: "Espelho"}
const DESCRICOES: Dictionary = {
	RASANTE: "Cruza o ringue em linha reta. Quem está no caminho é empurrado. Ninguém o acerta durante.",
	PISAO: "Onda em volta do Galo: empurra para longe quem estiver perto.",
	RAJADA: "Cinco bicadas seguidas que somam tontura. A última empurra.",
	ESPELHO: "Postura de 1,5 s. Se for atingido, devolve o golpe com mais empurrão.",
}

# --- Garra ---
const GARRA_MAXIMA: float = 100.0
## Feito do gosto do temperamento.
const GARRA_POR_FEITO: float = 25.0
## Qualquer acerto.
const GARRA_POR_ACERTO: float = 5.0
## Apanhar: quem esta perdendo chega ao Canto antes.
const GARRA_POR_APANHAR: float = 8.0

# --- Canto ---
## A luta congela enquanto o nome do golpe aparece.
const CONGELA: float = 0.5
## Errou o Canto: o Galo fica exposto, sem poder agir.
const EXPOSTO: float = 1.0
## Conexao 4: o Canto bate mais forte.
const REFORCO: float = 1.15

const RASANTE_VELOCIDADE: float = 420.0
const RASANTE_DURACAO: float = 0.35
const RASANTE_EMPURRAO: float = 1.2
const RASANTE_TONTURA: float = 9.0
## Largura do corredor do rasante, em raios de alcance.
const RASANTE_LARGURA: float = 1.0

const PISAO_PREPARO: float = 0.25
const PISAO_RAIO: float = 46.0
const PISAO_EMPURRAO: float = 1.5
const PISAO_TONTURA: float = 10.0

const RAJADA_BICADAS: int = 5
const RAJADA_INTERVALO: float = 0.12
const RAJADA_TONTURA: float = 4.0
const RAJADA_EMPURRAO: float = 0.35
const RAJADA_EMPURRAO_FINAL: float = 1.2

const ESPELHO_DURACAO: float = 1.5
const ESPELHO_EMPURRAO: float = 1.6
const ESPELHO_TONTURA: float = 10.0

## Quem grita o nome e o Tiao Marmita, do canto do ringue, e ele inventa na hora: sempre com comida.
const GRITOS_DO_TIAO: Dictionary = {
	RASANTE: [
		"RASANTE DO PASTEL DE VENTO!", "VOO RASANTE DA COXINHA QUENTE!", "RAIO DO CALDO DE CANA!",
		"DISPARADA DO PÃO NA CHAPA!",
	],
	PISAO: [
		"PISÃO SUPREMO DA FEIJOADA!", "TERREMOTO DO MOCOTÓ!", "PATADA DA RABADA COM AGRIÃO!",
		"ESTRONDO DO BAIÃO DE DOIS!",
	],
	RAJADA: [
		"BICADA SUPREMA DO FEIJÃO TROPEIRO!", "METRALHADORA DE TORRESMO!", "RAJADA DO BOLINHO DE CHUVA!",
		"CHUVA DE PIPOCA DOCE!",
	],
	ESPELHO: [
		"ESPELHO DO OVO FRITO!", "REFLEXO DA MARMITA DE ALUMÍNIO!", "TROCO DO CAFÉ REQUENTADO!",
		"DEVOLUÇÃO DO CUSCUZ!",
	],
}
## Sem o Tiao no canto, grita a Dona Lenora, contrariada, com nome de remedio caseiro.
const GRITOS_DA_LENORA: Dictionary = {
	RASANTE: ["Rasante do chá de boldo. Pronto, falei."],
	PISAO: ["Pisão do emplastro de arnica. Que vergonha."],
	RAJADA: ["Rajada do xarope de guaco. Satisfeito?"],
	ESPELHO: ["Espelho da compressa de água morna. Anda logo."],
}
const QUEM_GRITA: String = "TIÃO MARMITA"
const QUEM_GRITA_SEM_TIAO: String = "DONA LENORA"


static func do_temperamento(temperamento: String) -> String:
	return str(DO_TEMPERAMENTO.get(temperamento, PADRAO))


static func nome(id: String) -> String:
	return str(NOMES.get(id, ""))


static func descricao(id: String) -> String:
	return str(DESCRICOES.get(id, ""))


## Nome gritado do Canto: sorteado por `sorteio` (qualquer inteiro) na lista de quem esta no canto do ringue.
static func grito(id: String, sorteio: int, com_tiao: bool = true) -> String:
	var tabela: Dictionary = GRITOS_DO_TIAO if com_tiao else GRITOS_DA_LENORA
	var lista: Array = tabela.get(id, [])
	if lista.is_empty():
		return nome(id).to_upper() + "!"
	return str(lista[absi(sorteio) % lista.size()])


static func quem_grita(com_tiao: bool = true) -> String:
	return QUEM_GRITA if com_tiao else QUEM_GRITA_SEM_TIAO


## Garra depois de somar `ganho`, presa em 0..`GARRA_MAXIMA`.
static func soma_garra(garra: float, ganho: float) -> float:
	return clampf(garra + ganho, 0.0, GARRA_MAXIMA)


static func garra_cheia(garra: float) -> bool:
	return garra >= GARRA_MAXIMA


## Multiplicador de forca do Canto pela Conexao.
static func fator(reforcado: bool) -> float:
	return REFORCO if reforcado else 1.0


## Alcance (em multiplos do alcance normal da bicada) em que a IA decide dar o Canto. O espelho so vale quando o rival
## esta golpeando (a IA reage ao golpe, nao o provoca).
const ALCANCE_DA_IA: Dictionary = {RASANTE: 3.0, PISAO: 1.0, RAJADA: 1.2, ESPELHO: 1.5}


static func alcance_da_ia(id: String) -> float:
	return float(ALCANCE_DA_IA.get(id, 1.0))
