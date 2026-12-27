class_name TelaDebug
extends RefCounted

## Entrada direta por parametro de debug (`-- --tela=<alvo>` nativo, `?tela=<alvo>` web; so build debug).
## `decide` e puro: recebe o valor bruto e a flag de build e devolve o alvo; `aplicar` monta o estado e troca a cena.
##
## Alvos (exatos, minusculos): `hud_ko` (luta ja terminada por K.O.), `rei_wendel|laerte|maneka|viniboy|wilk`,
## `selecao_<N>` e `aviario_<N>` (N galos semeados, 1..MAX_GALOS). Qualquer outro valor, vazio, null ou release
## devolve `{}` (sem alvo: nao abre cena nem toca o save).
## `granja` (granja aberta, com dinheiro e fama para melhorar e dois ovos guardados), `granja_chocando` e
## `granja_pronta` (o mesmo, com um ovo na chocadeira a meio caminho ou ja rachado), `campanha` (tela da campanha na
## primeira luta), `dialogo` (prologo) e `luta_campanha` (primeira luta da campanha, direto no ringue).
## `campanha_<fase>` (cartaz ou mapa com as fases anteriores vencidas), `campanha_mapa` (o mapa recem-aberto),
## `campanha_fim` (mapa com todas as fases vencidas: o Fliperama ja aparece na Cidade), `dialogo_<fase>` (introducao da
## fase), `luta_campanha_<luta>` (essa luta direto no ringue) e `notificacao` (a oferta do tigrinho). `<fase>` e `<luta>`
## sao ids da campanha padrao; id desconhecido devolve `{}`.
## `granja_lotes`, `granja_lote_ficha` e `granja_achado`: os lotes de mato (M3). `banca` e `banca_ovo_ficha` (a Banca com
## os tres estados de familia e a ficha de um ovo), `galo_ficha_familia` (Aviario com o Vinculo aberto),
## `granja_reliquias` (album com 3 achadas), `granja_tutorial_lote` (passo de roçar do tutorial) e
## `luta_fantasia_balanca` (chefe da Sarjeta, congelado no aviso da fantasia).
## `resultado_vitoria|derrota|empate` (tela de resultado de uma luta de rua, com feitos semeados).
## `resultado_ovo` (vitoria de campanha no chefe da Estrada Velha com o ovo de nome mais longo), `granja_tutorial_mais`
## (3 galos, tutorial no passo do "+", painel fechado) e `luta_marca_texto` (galos colados no porte maximo, IA parada,
## texto de golpe e marca "VOCE" reemitidos em ciclo).
## Parametro extra `racas=<arquivo>,<arquivo>` (ver `racas_de`): semeia essas racas na selecao/aviario/granja.
## Alvo = `{"tipo": String, "campeao": int, "galos": int}` (campeao -1 e galos 0 quando nao se aplicam).

const TIPO_HUD_KO: String = "hud_ko"
const TIPO_REI: String = "rei"
const TIPO_SELECAO: String = "selecao"
const TIPO_AVIARIO: String = "aviario"
const TIPO_GRANJA: String = "granja"
const TIPO_CAMPANHA: String = "campanha"
const TIPO_DIALOGO: String = "dialogo"
const TIPO_LUTA_CAMPANHA: String = "luta_campanha"
const TIPO_GRANJA_CHOCANDO: String = "granja_chocando"
const TIPO_GRANJA_PRONTA: String = "granja_pronta"
const TIPO_NOTIFICACAO: String = "notificacao"
## Lotes de mato (M3): a camera no mato com os cinco estados, a ficha de um lote limpo e o tesouro subindo.
const TIPO_GRANJA_LOTES: String = "granja_lotes"
const TIPO_GRANJA_LOTE_FICHA: String = "granja_lote_ficha"
const TIPO_GRANJA_ACHADO: String = "granja_achado"
const TIPOS_DE_LOTE: Array[String] = [TIPO_GRANJA_LOTES, TIPO_GRANJA_LOTE_FICHA, TIPO_GRANJA_ACHADO]
const LOTES_FAMA: int = 5
const LOTES_GALOS: Array[String] = ["indio_combatente", "brahma", "canela_preta", "leghorn"]
## Segundos que faltam ao lote roçando (2h 10min) e ao ciscando.
const LOTES_FALTA_ROCAR: int = 7800
const LOTES_FALTA_CISCAR: int = 2700
## Banca, ficha do galo com familia, album, tutorial no lote e o aviso da fantasia (M3).
const TIPO_BANCA: String = "banca"
const TIPO_BANCA_OVO_FICHA: String = "banca_ovo_ficha"
const TIPO_GALO_FICHA_FAMILIA: String = "galo_ficha_familia"
const TIPO_GRANJA_RELIQUIAS: String = "granja_reliquias"
const TIPO_GRANJA_TUTORIAL_LOTE: String = "granja_tutorial_lote"
const TIPO_LUTA_FANTASIA: String = "luta_fantasia_balanca"
const BANCA_DINHEIRO: float = 400.0
const TERREIRO_GALOS: Array[String] = ["indio_combatente", "peloco", "silkie", "frizzle"]
const TERREIRO_MILHO: float = 62.0
const BANCA_GALOS: Array[String] = ["indio_combatente", "polonesa"]
const FAMILIA_GALOS: Array[String] = ["indio_combatente", "brahma", "leghorn"]
## Reliquias achadas no alvo do album (indices) e a que abre.
const RELIQUIAS_ACHADAS: Array[int] = [0, 2, 6]
const RELIQUIA_ABERTA: int = 2
const LUTA_DA_FANTASIA: String = "sarjeta_rei"
const TIPO_CAMPANHA_MAPA: String = "campanha_mapa"
## M4: luta parada de perto contra uma raca nova, o continue do Wendel congelado, a ficha do Sindicato, o mapa com o
## cracha de Classe, o terreiro (cena e ficha) e a introducao da Vila.
const TIPO_LUTA_RACA: String = "luta_raca"
const PREFIXO_LUTA_RACA: String = "luta_raca_"
const RACAS_DE_PROVA: Array[String] = [
	"silkie", "frizzle", "peloco", "modern_game", "serama", "cochin", "sultan", "sussex", "old_english_game",
	"gigante_negro", "barbuda", "sumatra", "onagadori", "ayam_cemani",
	"sweater", "hatch", "kelso", "albany", "roundhead", "malaio", "orpington",
	"new_hampshire", "australorp", "wyandotte", "marans",
	"caneludo_catole", "cornish", "bankiva", "phoenix", "sebright", "araucana", "ameraucana", "ganso",
]
## Fase 7: o ringue da arena com lampadas acesas, o corner entre as lutas, o truque do Laerte, as falas na arena e no
## camarote e a ficha do galo cansado. `campanha_arena` aponta a fase `arena_alpha_zero`.
const TIPO_LUTA_ARENA: String = "luta_ringue_arena"
const TIPO_TORNEIO: String = "torneio_entre_lutas"
const TIPO_LUTA_TRUQUE_LAERTE: String = "luta_truque_laerte"
const TIPO_DIALOGO_ARENA: String = "dialogo_arena"
const TIPO_DIALOGO_CAMAROTE: String = "dialogo_camarote"
const TIPO_FICHA_CANSADO: String = "ficha_galo_cansado"
const TIPOS_DA_ARENA: Array[String] = [
	TIPO_LUTA_ARENA, TIPO_TORNEIO, TIPO_LUTA_TRUQUE_LAERTE, TIPO_DIALOGO_ARENA, TIPO_DIALOGO_CAMAROTE,
	TIPO_FICHA_CANSADO,
]
## Fase 8: o ringue da Torre, uma trapaca por andar, o Tigrinho nas duas formas e no Despertar, as falas da Torre e do
## Cofre, o epilogo, os creditos, o mapa depois do final e os bustos novos nas falas e no cartao.
const TIPO_LUTA_TORRE: String = "luta_ringue_torre"
const TIPO_LUTA_TIGRINHO: String = "luta_tigrinho"
const TIPO_LUTA_TIGRINHO_ERRO: String = "luta_tigrinho_erro"
const TIPO_LUTA_DESPERTAR: String = "luta_despertar"
## A cena da PRORROGACAO por cima da luta pausada.
const TIPO_LUTA_PRORROGACAO: String = "luta_prorrogacao"
const TIPO_DIALOGO_TORRE: String = "dialogo_torre"
const TIPO_DIALOGO_COFRE: String = "dialogo_cofre"
const TIPO_EPILOGO: String = "epilogo_amanhecer"
const TIPO_CREDITOS: String = "creditos"
const TIPO_CAMPANHA_FINAL: String = "campanha_final"
const TIPO_CARTAO_BUSTO: String = "campanha_cartao_busto"
const PREFIXO_TRAPACA: String = "luta_trapaca_"
const PREFIXO_BUSTO: String = "dialogo_busto_"
## Trapaca -> o andar em que ela aparece.
const ANDAR_DA_TRAPACA: Dictionary = {
	"relogio": "torre_suporte", "cupom": "torre_afiliado", "bonus": "torre_gerente", "clausula": "torre_clausula",
	"previsao": "torre_algoritmo",
}
## Busto de prova -> a luta em cujas falas ele aparece.
const LUTA_DO_BUSTO: Dictionary = {
	"viniboy": "centrao_viniboy", "wilk": "estrada_wilk", "laerte": "arena_laerte", "galo": "torre_tigrinho_chefe",
}
const TIPOS_DA_TORRE: Array[String] = [
	TIPO_LUTA_TORRE, TIPO_LUTA_TIGRINHO, TIPO_LUTA_TIGRINHO_ERRO, TIPO_LUTA_DESPERTAR, TIPO_LUTA_PRORROGACAO,
	TIPO_DIALOGO_TORRE,
	TIPO_DIALOGO_COFRE, TIPO_EPILOGO, TIPO_CREDITOS, TIPO_CAMPANHA_FINAL, TIPO_CARTAO_BUSTO,
	PREFIXO_TRAPACA + "relogio", PREFIXO_TRAPACA + "cupom", PREFIXO_TRAPACA + "bonus", PREFIXO_TRAPACA + "clausula",
	PREFIXO_TRAPACA + "previsao", PREFIXO_BUSTO + "viniboy", PREFIXO_BUSTO + "wilk", PREFIXO_BUSTO + "laerte",
	PREFIXO_BUSTO + "galo",
]
const FASE_DA_TORRE: String = "torre_tigrinho"
const CHEFE_DA_TORRE: String = "torre_tigrinho_chefe"
const APELIDO_DA_ARENA: String = "arena"
const FASE_DA_ARENA: String = "arena_alpha_zero"
## Lutas ja vencidas no print do ringue e do corner (tres lampadas) e o cansaco do protagonista ali.
const VENCIDAS_DA_ARENA: Array[String] = ["arena_tiao", "arena_rei", "arena_neide"]
const CANSACO_DE_PROVA: int = 4
## Fase 6: o aviso e o tranco dos amplificadores, a nota de atualizacao do Maneka, as falas no estudio e o banho de
## areia (cena e ficha). `dialogo_baixada` e `campanha_baixada` apontam a fase `baixada_metal`.
const TIPO_LUTA_PALCO: String = "luta_ringue_palco"
const TIPO_LUTA_TRANCO: String = "luta_tranco"
const TIPO_LUTA_TRUQUE_MANEKA: String = "luta_truque_maneka"
const TIPO_DIALOGO_ESTUDIO: String = "dialogo_estudio"
const TIPO_GRANJA_BANHO: String = "granja_banho_areia"
const TIPO_FICHA_BANHO: String = "ficha_banho_areia"
const TIPOS_DA_BAIXADA: Array[String] = [
	TIPO_LUTA_PALCO, TIPO_LUTA_TRANCO, TIPO_LUTA_TRUQUE_MANEKA, TIPO_DIALOGO_ESTUDIO, TIPO_GRANJA_BANHO,
	TIPO_FICHA_BANHO,
]
const APELIDO_DA_BAIXADA: String = "baixada"
const FASE_DA_BAIXADA: String = "baixada_metal"
const PRIMEIRA_DA_BAIXADA: String = "baixada_fa"
const DISTANCIA_DO_TRANCO: float = 62.0
## Fase 5: o ringue no escuro (um galo branco na luz, o preto fora), o truque do Wilk, a ficha do reparo (cartao e
## marco do Vinculo), o dialogo no cemiterio e o ninhal.
const TIPO_LUTA_ENCRUZILHADA: String = "luta_ringue_encruzilhada"
const TIPO_LUTA_TRUQUE_WILK: String = "luta_truque_wilk"
const TIPO_VINCULO_CONSERTADO: String = "vinculo_consertado"
const TIPO_FICHA_VINCULO: String = "ficha_vinculo"
const TIPO_DIALOGO_CEMITERIO: String = "dialogo_cemiterio"
const TIPO_NINHAL: String = "ninhal"
const TIPOS_DA_ESTRADA: Array[String] = [
	TIPO_LUTA_ENCRUZILHADA, TIPO_LUTA_TRUQUE_WILK, TIPO_VINCULO_CONSERTADO, TIPO_FICHA_VINCULO, TIPO_DIALOGO_CEMITERIO,
	TIPO_NINHAL,
]
const FASE_DA_ESTRADA: String = "estrada_velha"
const LUTA_DO_VIGIA: String = "estrada_vigia"
const LUTA_DO_WILK: String = "estrada_wilk"
const GALO_BRANCO: Array[String] = ["leghorn"]
const DISTANCIA_NA_LUZ: float = 30.0
const DISTANCIA_NO_ESCURO: float = 64.0
const NINHAL_DINHEIRO: float = 800.0
const CENA_NINHAL: String = "res://menus/Ninhal.tscn"
## Banca com o Centrao feito e as racas antigas no plantel: cada familia oferece uma raca da fase 4.
const TIPO_BANCA_CENTRAO: String = "banca_centrao"
const BANCA_CENTRAO_GALOS: Array[String] = [
	"indio_combatente", "rhode_island_red", "plymouth_rock", "leghorn", "brahma", "indio_gigante", "american_game",
	"polonesa", "silkie", "frizzle",
]
const FASE_DO_CENTRAO: String = "centrao"
const TIPO_LUTA_CONTINUE: String = "luta_continue"
const TIPO_FICHA_SINDICATO: String = "campanha_ficha_sindicato"
const TIPO_MAPA_CLASSE: String = "campanha_mapa_classe"
const TIPO_GRANJA_TERREIRO: String = "granja_terreiro"
const TIPO_GRANJA_TERREIRO_FICHA: String = "granja_terreiro_ficha"
const APELIDO_DIALOGO_VILA: String = "dialogo_vila"
## `dialogo_estrada` e `campanha_estrada` apontam a fase `estrada_velha`.
const APELIDO_DA_ESTRADA: String = "estrada"
## Falas de antes da luta, pelo id dela (`falas_vila_zuleide` -> luta `vila_zuleide`).
const PREFIXO_FALAS: String = "falas_"
const TIPOS_DE_FALAS: Array[String] = ["falas_vila_zuleide", "falas_vila_juninho"]
const TIPOS_M4: Array[String] = [
	TIPO_LUTA_CONTINUE, TIPO_FICHA_SINDICATO, TIPO_MAPA_CLASSE, TIPO_GRANJA_TERREIRO, TIPO_GRANJA_TERREIRO_FICHA,
	"falas_vila_zuleide", "falas_vila_juninho",
]
## Centrao e a Conexao rachada: a torcida pendendo e no aviso da virada, a ficha do Vinculo e a Garra
## rachadas, a selecao com o Galo obrigatorio e o lag do Viniboy.
const TIPO_LUTA_TORCIDA: String = "luta_torcida"
const TIPO_LUTA_TORCIDA_VIROU: String = "luta_torcida_virou"
const TIPO_LUTA_TRUQUE_VINIBOY: String = "luta_truque_viniboy"
const TIPO_LUTA_RACHADA: String = "luta_rachada"
const TIPO_VINCULO_RACHADO: String = "vinculo_rachado"
const TIPO_SELECAO_OBRIGATORIO: String = "selecao_galo_obrigatorio"
## O ringue da praca com os dois galos quase saindo (a borda desenhada e o limite de saida), com o medidor da torcida.
const TIPO_LUTA_RINGUE_PRACA: String = "luta_ringue_praca"
const DISTANCIA_NA_BORDA: float = GeometriaRingue.RAIO_COLISAO - 4.0
const TIPOS_DO_CENTRAO: Array[String] = [
	TIPO_LUTA_TORCIDA, TIPO_LUTA_TORCIDA_VIROU, TIPO_LUTA_TRUQUE_VINIBOY, TIPO_LUTA_RACHADA, TIPO_VINCULO_RACHADO,
	TIPO_SELECAO_OBRIGATORIO, TIPO_LUTA_RINGUE_PRACA,
]
const LUTA_DA_TORCIDA: String = "centrao_mototaxi"
const LUTA_DO_VINIBOY: String = "centrao_viniboy"
const LUTA_DO_RUAN: String = "centrao_ruan"
const GALOS_DO_CENTRAO: Array[String] = ["indio_combatente", "brahma", "leghorn", "shamo"]
const FASE_DA_VILA: String = "vila_pintinho"
const CHEFE_DA_VILA: String = "vila_wendel"
const DISTANCIA_DE_PERTO: float = 34.0
const TIPO_CAMPANHA_FIM: String = "campanha_fim"
## Alvos com id da campanha (`"id"` no alvo): cartaz/mapa na fase, introducao da fase, luta direto no ringue.
const TIPO_CAMPANHA_FASE: String = "campanha_fase"
const TIPO_DIALOGO_FASE: String = "dialogo_fase"
const TIPO_LUTA_CAMPANHA_ID: String = "luta_campanha_id"
## Alvos do Canto e do fim de luta (so visual; o ajuste de estado vai em `ajuste_luta`, lido pelo `Ringue`):
## `luta_canto_<temperamento>` (rua, Conexao 4, Garra cheia), `luta_minuto_final` (5 s antes do minuto final) e
## `luta_trena` (3 s do fim, tontura empatada, o jogador mais perto do centro: a trena decide).
const TIPO_LUTA_CANTO: String = "luta_canto"
const TIPO_LUTA_MINUTO_FINAL: String = "luta_minuto_final"
const TIPO_LUTA_TRENA: String = "luta_trena"
const PREFIXO_LUTA_CANTO: String = "luta_canto_"
## Cartao do grito seguro (`luta_canto_grito_<temperamento>`, do jogador; `luta_canto_grito_rival`, do adversario), efeito do
## Canto parado no meio (`luta_canto_efeito_<temperamento>`) e cartao da trena seguro (`luta_trena_cartao`).
const TIPO_LUTA_CANTO_GRITO: String = "luta_canto_grito"
const TIPO_LUTA_CANTO_GRITO_RIVAL: String = "luta_canto_grito_rival"
const TIPO_LUTA_CANTO_EFEITO: String = "luta_canto_efeito"
const TIPO_LUTA_TRENA_CARTAO: String = "luta_trena_cartao"
const PREFIXO_LUTA_CANTO_GRITO: String = "luta_canto_grito_"
const PREFIXO_LUTA_CANTO_EFEITO: String = "luta_canto_efeito_"
## Raca de rua de cada temperamento do Canto (o galo do jogador nesse alvo).
const RACA_DO_TEMPERAMENTO: Dictionary = {
	"veloz": "leghorn", "pesado": "brahma", "agressivo": "shamo", "contra_atacador": "asil",
}
## Conexao 4 (o 4o limiar de `Conexao.LIMIARES`): Garra e Canto liberados.
const INDICE_CONEXAO_DEBUG: int = 3
const SEGUNDOS_ANTES_DO_MINUTO_FINAL: float = 5.0
const SEGUNDOS_ANTES_DO_FIM_DA_TRENA: float = 3.0
const DESLOCAMENTO_JOGADOR_TRENA: float = 20.0
const PREFIXO_CAMPANHA: String = "campanha_"
const PREFIXO_DIALOGO: String = "dialogo_"
const PREFIXO_LUTA_CAMPANHA: String = "luta_campanha_"
## Fase que entrega a granja (e a chocadeira): os alvos de granja semeiam a campanha ate ela, inclusive.
const FASE_DA_GRANJA: String = "granja_lenora"
const OFERTA_DE_PROVA: PackedStringArray = [
	"PARABÉNS PELA VITÓRIA, CAMPEÃO! QUE TAL DOBRAR ESSE PRÊMIO?", "O Galo dá uma bicada na tela. A oferta some."
]
## Tela de resultado de uma luta de rua ja terminada.
const TIPO_RESULTADO_VITORIA: String = "resultado_vitoria"
const TIPO_RESULTADO_DERROTA: String = "resultado_derrota"
const TIPO_RESULTADO_EMPATE: String = "resultado_empate"
## Vitoria com um galo de gosto por esquiva (veloz, leghorn) e Conexao 4: a linha "Ele gostou" e o "Conexao +N" aparecem.
const TIPO_RESULTADO_CONEXAO: String = "resultado_conexao"
const RACA_RESULTADO_CONEXAO: String = "leghorn"
## Mesmo resultado, com o galo logo abaixo do marco 2 (Conexao 20): a luta de +17 sobe de nivel (destaque dourado).
const TIPO_RESULTADO_CONEXAO_SUBIU: String = "resultado_conexao_subiu"
const CONEXAO_ANTES_DA_SUBIDA: int = 20
const TIPOS_DE_RESULTADO: Array[String] = [TIPO_RESULTADO_VITORIA, TIPO_RESULTADO_DERROTA, TIPO_RESULTADO_EMPATE]
const CENA_RESULTADO: String = "res://menus/LutaConcluida.tscn"
## Vitoria contra o chefe da Estrada Velha com o ovo de nome mais longo entre os que a campanha premia.
const TIPO_RESULTADO_OVO: String = "resultado_ovo"
## Tutorial da granja parado no passo do "+", com o painel fechado.
const TIPO_GRANJA_TUTORIAL_MAIS: String = "granja_tutorial_mais"
## Os dois galos colados no porte maximo, com o texto de golpe e a marca "VOCE" em ciclo (`Ringue`).
const TIPO_LUTA_MARCA_TEXTO: String = "luta_marca_texto"
const PORTE_MAXIMO: float = 1.6
## Distancia de cada galo ao centro antes de encostarem: longe o bastante para os corpos nao nascerem sobrepostos.
const DISTANCIA_ANTES_DE_ENCOSTAR: float = 40.0
## Feitos e pote semeados pelas telas de resultado.
const RESULTADO_FEITOS: Dictionary = {"duracao": 17.0, "virada": true, "pesados": 3, "esquivas": 2}
const RESULTADO_POTE: float = 80.0
## Alvos sem parametro, alem do `hud_ko`.
const TIPOS_SIMPLES: Array[String] = [
	TIPO_GRANJA, TIPO_CAMPANHA, TIPO_DIALOGO, TIPO_LUTA_CAMPANHA,
	TIPO_GRANJA_CHOCANDO, TIPO_GRANJA_PRONTA, TIPO_NOTIFICACAO, TIPO_CAMPANHA_MAPA, TIPO_CAMPANHA_FIM,
	TIPO_RESULTADO_VITORIA, TIPO_RESULTADO_DERROTA, TIPO_RESULTADO_EMPATE, TIPO_RESULTADO_CONEXAO, TIPO_RESULTADO_CONEXAO_SUBIU,
	TIPO_LUTA_MINUTO_FINAL, TIPO_LUTA_TRENA, TIPO_GRANJA_LOTES, TIPO_GRANJA_LOTE_FICHA, TIPO_GRANJA_ACHADO,
	TIPO_BANCA, TIPO_BANCA_OVO_FICHA, TIPO_GALO_FICHA_FAMILIA, TIPO_GRANJA_RELIQUIAS, TIPO_GRANJA_TUTORIAL_LOTE,
	TIPO_LUTA_FANTASIA, TIPO_BANCA_CENTRAO,
	TIPO_RESULTADO_OVO, TIPO_GRANJA_TUTORIAL_MAIS, TIPO_LUTA_MARCA_TEXTO,
]
## Ajuste de estado da luta que o `Ringue` le no `_ready` (e zera): relogio, Garra, IA parada, posicao do jogador.
## Vazio = luta normal. Quem monta o alvo preenche; `aplicar` zera antes de cada alvo.
static var ajuste_luta: Dictionary = {}
## O que a `Granja` faz ao abrir (le no `_ready` e zera): {} = nada; {"rolagem": "mato", "ficha"/"achado": id}.
static var ajuste_granja: Dictionary = {}
## Pagina em que o album abre: {"pagina": n}.
static var ajuste_album: Dictionary = {}
## O mesmo para a `Loja` e o `Aviario`.
static var ajuste_loja: Dictionary = {}
static var ajuste_aviario: Dictionary = {}
## Estado semeado pelo alvo `granja`: o bastante para subir estruturas ao nivel 2.
const GRANJA_DINHEIRO: float = 600.0
const GRANJA_FAMA: int = 12

const CENA_RINGUE: String = "res://Ringue.tscn"
const CENA_REI: String = "res://menus/ReiDosGalos.tscn"
const CENA_SELECAO: String = "res://menus/SelecionarGalo.tscn"
const CENA_AVIARIO: String = "res://menus/Aviario.tscn"
const CENA_LOJA: String = "res://menus/Loja.tscn"

# Indice do campeao em `Global` (0 Wendel, 1 Viniboy, 2 Wilk, 3 Maneka, 4 Laerte)
const CAMPEOES: Dictionary = {"wendel": 0, "viniboy": 1, "wilk": 2, "maneka": 3, "laerte": 4}
const MAX_GALOS: int = 12
const MAX_DIGITOS: int = 2
const PREFIXO_REI: String = "rei_"
## `luta_rei_<nome>`: a luta do Rei direto no ringue, contra o campeao (mestre na beira)
const TIPO_LUTA_REI: String = "luta_rei"
const PREFIXO_LUTA_REI: String = "luta_rei_"
const PREFIXO_SELECAO: String = "selecao_"
const PREFIXO_AVIARIO: String = "aviario_"
const RACA_INIMIGO: String = "Galo 16 Bits"
# Racas semeaveis por nome de arquivo de `dados/galos/` (lista fechada: o nome entra num caminho `res://`)
const PASTA_RACAS: String = "res://dados/galos/"
const NOMES_RACAS: Array[String] = [
	"american_game", "asil", "brahma", "canela_preta", "e_galo", "galo_16_bits", "galo_3d", "galo_sem_cabeca",
	"hell_galo", "indio_combatente", "indio_gigante", "leghorn", "plymouth_rock", "polonesa", "rhode_island_red", "shamo",
	"silkie", "frizzle", "peloco", "modern_game", "serama", "cochin", "sultan", "sussex", "old_english_game",
	"gigante_negro", "barbuda", "sumatra", "onagadori", "ayam_cemani",
	"sweater", "hatch", "kelso", "albany", "roundhead", "malaio", "orpington",
	"new_hampshire", "australorp", "wyandotte", "marans",
	"caneludo_catole", "cornish", "bankiva", "phoenix", "sebright", "araucana", "ameraucana", "ganso",
]

# Save temporario do debug: o save real (`user://save.json`) nunca e tocado
const CAMINHO_SAVE_TEMPORARIO: String = "user://tela_debug_tmp.json"

# Lido pelo `Ringue` no fim do `_ready`: abre a luta ja terminada por K.O. (so o `hud_ko` liga)
static var forcar_ko: bool = false


static func decide(raw: Variant, is_debug: bool) -> Dictionary:
	if not is_debug or not (raw is String):
		return {}
	var texto: String = raw
	if texto == TIPO_HUD_KO:
		return _alvo(TIPO_HUD_KO, -1, 0)
	if TIPOS_SIMPLES.has(texto) or TIPOS_M4.has(texto) or TIPOS_DO_CENTRAO.has(texto) or TIPOS_DA_ESTRADA.has(texto):
		return _alvo(texto, -1, 0)
	if TIPOS_DA_BAIXADA.has(texto) or TIPOS_DA_ARENA.has(texto) or TIPOS_DA_TORRE.has(texto):
		return _alvo(texto, -1, 0)
	if TelaDebugPosJogo.reconhece(texto):
		return _alvo(texto, -1, 0)
	if texto == PREFIXO_CAMPANHA + APELIDO_DA_ARENA:
		return _alvo_com_id(TIPO_CAMPANHA_FASE, FASE_DA_ARENA, true)
	if texto == PREFIXO_DIALOGO + APELIDO_DA_BAIXADA:
		return _alvo_com_id(TIPO_DIALOGO_FASE, FASE_DA_BAIXADA, true)
	if texto == PREFIXO_CAMPANHA + APELIDO_DA_BAIXADA:
		return _alvo_com_id(TIPO_CAMPANHA_FASE, FASE_DA_BAIXADA, true)
	if texto == APELIDO_DIALOGO_VILA:
		return _alvo_com_id(TIPO_DIALOGO_FASE, FASE_DA_VILA, true)
	if texto == PREFIXO_DIALOGO + APELIDO_DA_ESTRADA:
		return _alvo_com_id(TIPO_DIALOGO_FASE, FASE_DA_ESTRADA, true)
	if texto == PREFIXO_CAMPANHA + APELIDO_DA_ESTRADA:
		return _alvo_com_id(TIPO_CAMPANHA_FASE, FASE_DA_ESTRADA, true)
	if texto.begins_with(PREFIXO_LUTA_RACA):
		var nome_raca: String = texto.substr(PREFIXO_LUTA_RACA.length())
		if not RACAS_DE_PROVA.has(nome_raca):
			return {}
		var alvo_raca: Dictionary = _alvo(TIPO_LUTA_RACA, -1, 0)
		alvo_raca["raca"] = nome_raca
		return alvo_raca
	if texto == TIPO_LUTA_CANTO_GRITO_RIVAL or texto == TIPO_LUTA_TRENA_CARTAO:
		return _alvo(texto, -1, 0)
	if texto.begins_with(PREFIXO_LUTA_CANTO_GRITO) or texto.begins_with(PREFIXO_LUTA_CANTO_EFEITO):
		var sufixo: String = texto.substr(PREFIXO_LUTA_CANTO_GRITO.length() if texto.begins_with(PREFIXO_LUTA_CANTO_GRITO) else PREFIXO_LUTA_CANTO_EFEITO.length())
		if not RACA_DO_TEMPERAMENTO.has(sufixo):
			return {}
		var tipo_canto: String = TIPO_LUTA_CANTO_GRITO if texto.begins_with(PREFIXO_LUTA_CANTO_GRITO) else TIPO_LUTA_CANTO_EFEITO
		var alvo_debug: Dictionary = _alvo(tipo_canto, -1, 0)
		alvo_debug["raca"] = RACA_DO_TEMPERAMENTO[sufixo]
		alvo_debug["canto"] = Canto.do_temperamento(sufixo)
		return alvo_debug
	if texto.begins_with(PREFIXO_LUTA_CANTO):
		var temperamento: String = texto.substr(PREFIXO_LUTA_CANTO.length())
		if RACA_DO_TEMPERAMENTO.has(temperamento):
			var alvo_canto: Dictionary = _alvo(TIPO_LUTA_CANTO, -1, 0)
			alvo_canto["raca"] = RACA_DO_TEMPERAMENTO[temperamento]
			return alvo_canto
		return {}
	if texto.begins_with(PREFIXO_LUTA_CAMPANHA):
		return _alvo_com_id(TIPO_LUTA_CAMPANHA_ID, texto.substr(PREFIXO_LUTA_CAMPANHA.length()), false)
	if texto.begins_with(PREFIXO_CAMPANHA):
		return _alvo_com_id(TIPO_CAMPANHA_FASE, texto.substr(PREFIXO_CAMPANHA.length()), true)
	if texto.begins_with(PREFIXO_DIALOGO):
		return _alvo_com_id(TIPO_DIALOGO_FASE, texto.substr(PREFIXO_DIALOGO.length()), true)
	if texto.begins_with(PREFIXO_LUTA_REI):
		var campeao_luta: String = texto.substr(PREFIXO_LUTA_REI.length())
		if CAMPEOES.has(campeao_luta):
			return _alvo(TIPO_LUTA_REI, CAMPEOES[campeao_luta], 0)
		return {}
	if texto.begins_with(PREFIXO_REI):
		var nome: String = texto.substr(PREFIXO_REI.length())
		if CAMPEOES.has(nome):
			return _alvo(TIPO_REI, CAMPEOES[nome], 0)
		return {}
	if texto.begins_with(PREFIXO_SELECAO):
		return _alvo_galos(TIPO_SELECAO, texto.substr(PREFIXO_SELECAO.length()))
	if texto.begins_with(PREFIXO_AVIARIO):
		return _alvo_galos(TIPO_AVIARIO, texto.substr(PREFIXO_AVIARIO.length()))
	return {}


static func _alvo(tipo: String, campeao: int, galos: int) -> Dictionary:
	return {"tipo": tipo, "campeao": campeao, "galos": galos}


# Alvo com id de fase (`de_fase`) ou de luta da campanha padrao; id fora dela devolve `{}`.
static func _alvo_com_id(tipo: String, id: String, de_fase: bool) -> Dictionary:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var existe: bool = Campanha.bairro_por_id(campanha, id) != null if de_fase else _luta_por_id(campanha, id) != null
	if not existe:
		return {}
	var alvo: Dictionary = _alvo(tipo, -1, 0)
	alvo["id"] = id
	return alvo


static func _luta_por_id(campanha: CampanhaDef, id: String) -> LutaDef:
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			if luta.id == id:
				return luta
	return null


# Vence todas as lutas das fases antes de `fase_id` (e as dela, com `inclusive`) e marca as introducoes como vistas
# (a de `fase_id` tambem, com `com_introducao`): o progresso de quem chegou ali jogando.
static func _semear_campanha(fase_id: String, inclusive: bool, com_introducao: bool = true) -> void:
	Dados.prologo_visto = true
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		var alvo: bool = bairro.id == fase_id
		if alvo and not inclusive:
			if com_introducao:
				Dados.introducoes_vistas.append(bairro.id)
			return
		Dados.introducoes_vistas.append(bairro.id)
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)
		if alvo:
			return


# Vence todas as lutas de todas as fases e marca todas as introducoes (o fim da campanha de quem jogou tudo). Nao depende
# da ordem dos bairros no `CampanhaDef`.
static func _semear_tudo() -> void:
	Dados.prologo_visto = true
	for bairro: BairroDef in CampanhaDef.padrao().bairros:
		Dados.introducoes_vistas.append(bairro.id)
		for luta: LutaDef in bairro.lutas:
			Dados.lutas_vencidas.append(luta.id)


static func _alvo_galos(tipo: String, digitos: String) -> Dictionary:
	if digitos.is_empty() or digitos.length() > MAX_DIGITOS or not digitos.is_valid_int():
		return {}
	for i: int in digitos.length():
		var codigo: int = digitos.unicode_at(i)
		if codigo < 48 or codigo > 57:
			return {}
	var quantidade: int = digitos.to_int()
	if quantidade < 1 or quantidade > MAX_GALOS:
		return {}
	return _alvo(tipo, -1, quantidade)


## Cena de destino do alvo (vazio para alvo vazio).
static func cena_do_alvo(alvo: Dictionary) -> String:
	if TelaDebugPosJogo.reconhece(str(alvo.get("tipo", ""))):
		return TelaDebugPosJogo.cena(str(alvo["tipo"]))
	match alvo.get("tipo", ""):
		TIPO_HUD_KO:
			return CENA_RINGUE
		TIPO_REI:
			return CENA_REI
		TIPO_LUTA_REI:
			return CENA_RINGUE
		TIPO_SELECAO:
			return CENA_SELECAO
		TIPO_AVIARIO:
			return CENA_AVIARIO
		TIPO_GRANJA, TIPO_GRANJA_CHOCANDO, TIPO_GRANJA_PRONTA, TIPO_GRANJA_LOTES, TIPO_GRANJA_LOTE_FICHA, TIPO_GRANJA_ACHADO:
			return Global.CENA_GRANJA
		TIPO_GRANJA_RELIQUIAS, TIPO_GRANJA_TUTORIAL_LOTE, TIPO_GRANJA_TUTORIAL_MAIS:
			return Global.CENA_GRANJA
		TIPO_LUTA_MARCA_TEXTO:
			return CENA_RINGUE
		TIPO_RESULTADO_OVO:
			return CENA_RESULTADO
		TIPO_BANCA, TIPO_BANCA_OVO_FICHA, TIPO_BANCA_CENTRAO:
			return CENA_LOJA
		TIPO_GALO_FICHA_FAMILIA:
			return CENA_AVIARIO
		TIPO_LUTA_FANTASIA:
			return CENA_RINGUE
		TIPO_CAMPANHA, TIPO_CAMPANHA_MAPA, TIPO_CAMPANHA_FASE, TIPO_CAMPANHA_FIM:
			return Global.CENA_CAMPANHA
		TIPO_DIALOGO, TIPO_DIALOGO_FASE:
			return Global.CENA_DIALOGO
		TIPO_LUTA_CAMPANHA, TIPO_LUTA_CAMPANHA_ID, TIPO_LUTA_CANTO, TIPO_LUTA_MINUTO_FINAL, TIPO_LUTA_TRENA, TIPO_LUTA_CANTO_GRITO, TIPO_LUTA_CANTO_GRITO_RIVAL, TIPO_LUTA_CANTO_EFEITO, TIPO_LUTA_TRENA_CARTAO:
			return CENA_RINGUE
		TIPO_LUTA_RACA, TIPO_LUTA_CONTINUE:
			return CENA_RINGUE
		TIPO_FICHA_SINDICATO, "falas_vila_zuleide", "falas_vila_juninho":
			return Global.CENA_DIALOGO
		TIPO_MAPA_CLASSE:
			return Global.CENA_CAMPANHA
		TIPO_GRANJA_TERREIRO, TIPO_GRANJA_TERREIRO_FICHA:
			return Global.CENA_GRANJA
		TIPO_LUTA_TORCIDA, TIPO_LUTA_TORCIDA_VIROU, TIPO_LUTA_TRUQUE_VINIBOY, TIPO_LUTA_RACHADA, TIPO_LUTA_RINGUE_PRACA:
			return CENA_RINGUE
		TIPO_VINCULO_RACHADO:
			return CENA_AVIARIO
		TIPO_SELECAO_OBRIGATORIO:
			return CENA_SELECAO
		TIPO_NOTIFICACAO:
			return Global.CENA_NOTIFICACAO
		TIPO_LUTA_ENCRUZILHADA, TIPO_LUTA_TRUQUE_WILK:
			return CENA_RINGUE
		TIPO_VINCULO_CONSERTADO:
			return CENA_AVIARIO
		TIPO_FICHA_VINCULO, TIPO_DIALOGO_CEMITERIO:
			return Global.CENA_DIALOGO
		TIPO_NINHAL:
			return CENA_NINHAL
		TIPO_LUTA_PALCO, TIPO_LUTA_TRANCO, TIPO_LUTA_TRUQUE_MANEKA:
			return CENA_RINGUE
		TIPO_DIALOGO_ESTUDIO:
			return Global.CENA_DIALOGO
		TIPO_GRANJA_BANHO, TIPO_FICHA_BANHO:
			return Global.CENA_GRANJA
		TIPO_RESULTADO_VITORIA, TIPO_RESULTADO_DERROTA, TIPO_RESULTADO_EMPATE, TIPO_RESULTADO_CONEXAO, TIPO_RESULTADO_CONEXAO_SUBIU:
			return CENA_RESULTADO
		TIPO_LUTA_ARENA, TIPO_LUTA_TRUQUE_LAERTE:
			return CENA_RINGUE
		TIPO_TORNEIO:
			return Global.CENA_TORNEIO
		TIPO_DIALOGO_ARENA, TIPO_DIALOGO_CAMAROTE:
			return Global.CENA_DIALOGO
		TIPO_FICHA_CANSADO:
			return CENA_SELECAO
	if TIPOS_DA_TORRE.has(str(alvo.get("tipo", ""))):
		return _cena_da_torre(str(alvo["tipo"]))
	return ""


static func _cena_da_torre(tipo: String) -> String:
	if tipo == TIPO_CREDITOS:
		return Global.CENA_CREDITOS
	if tipo == TIPO_CAMPANHA_FINAL or tipo == TIPO_CARTAO_BUSTO:
		return Global.CENA_CAMPANHA
	if tipo.begins_with("dialogo_") or tipo == TIPO_EPILOGO:
		return Global.CENA_DIALOGO
	return CENA_RINGUE


## Le o parametro `tela` do ambiente e decide o alvo (`{}` = sem alvo).
static func alvo_do_ambiente() -> Dictionary:
	return decide(DebugArgs.param("tela"), OS.is_debug_build())


## Racas pedidas por nome de arquivo (`racas=e_galo,asil`, so build debug): lista separada por virgula; nome fora de
## `NOMES_RACAS` e descartado, repetido vale, limite `MAX_GALOS`. Nao String, vazio ou release devolvem `[]`.
static func racas_de(raw: Variant, is_debug: bool) -> Array[String]:
	var nomes: Array[String] = []
	if not is_debug or not (raw is String):
		return nomes
	var texto: String = raw
	for parte: String in texto.split(","):
		var nome: String = parte.strip_edges()
		if NOMES_RACAS.has(nome) and nomes.size() < MAX_GALOS:
			nomes.append(nome)
	return nomes


static func racas_do_ambiente() -> Array[String]:
	return racas_de(DebugArgs.param("racas"), OS.is_debug_build())


## Monta o estado do alvo e chama `trocar` com a cena. O save vai para o temporario ANTES de qualquer mutacao
## de `Dados`; alvo vazio nao faz nada. `racas` (Array[String]; null = le `racas` do ambiente) so vale em selecao e
## aviario: com nomes validos os galos semeados sao exatamente essas racas, na ordem (o N do alvo e ignorado).
static func aplicar(alvo: Dictionary, trocar: Callable, racas: Variant = null) -> void:
	var cena: String = cena_do_alvo(alvo)
	if cena.is_empty():
		return
	_isolar_save()
	ajuste_luta = {}
	ajuste_granja = {}
	ajuste_loja = {}
	ajuste_aviario = {}
	var quantidade: int = int(alvo.get("galos", 0))
	var tipo: String = alvo["tipo"]
	var de_granja: bool = tipo == TIPO_GRANJA or tipo == TIPO_GRANJA_CHOCANDO or tipo == TIPO_GRANJA_PRONTA
	if tipo == TIPO_SELECAO or tipo == TIPO_AVIARIO or de_granja:
		var pedidas: Array[String] = []
		if racas == null:
			pedidas = racas_do_ambiente()
		else:
			pedidas.assign(racas)
		var semeados: Array[Galo] = _galos_por_nome(pedidas)
		if semeados.is_empty():
			for i: int in quantidade - 1:
				Dados.adiciona_galo(GaloManager.get_galo_por_raca(Dados.RACA_INICIAL))
		else:
			Dados.galos.clear()
			for galo: Galo in semeados:
				Dados.adiciona_galo(galo)
	forcar_ko = false
	ajuste_album = {}
	if TelaDebugPosJogo.reconhece(tipo):
		TelaDebugPosJogo.aplicar(tipo, _galos_por_nome(TelaDebugPosJogo.GALOS_DO_ALBUM))
		trocar.call(cena)
		return
	if TIPOS_M4.has(tipo) or tipo == TIPO_LUTA_RACA:
		_aplicar_m4(tipo, str(alvo.get("raca", "")))
		trocar.call(cena)
		return
	if TIPOS_DO_CENTRAO.has(tipo):
		_aplicar_centrao(tipo)
		trocar.call(cena)
		return
	if TIPOS_DA_ESTRADA.has(tipo):
		_aplicar_estrada(tipo)
		trocar.call(cena)
		return
	if TIPOS_DA_BAIXADA.has(tipo):
		_aplicar_baixada(tipo)
		trocar.call(cena)
		return
	if TIPOS_DA_ARENA.has(tipo):
		_aplicar_arena(tipo)
		trocar.call(cena)
		return
	if TIPOS_DA_TORRE.has(tipo):
		_aplicar_torre(tipo)
		trocar.call(cena)
		return
	if TIPOS_DE_LOTE.has(tipo):
		_semear_lotes(tipo)
	elif tipo == TIPO_SELECAO:
		Global.prepara_luta_de_rua()
	if TIPOS_DE_LOTE.has(tipo):
		pass
	elif tipo == TIPO_BANCA or tipo == TIPO_BANCA_OVO_FICHA:
		_semear_campanha(FASE_DA_GRANJA, true)
		_por_galos(BANCA_GALOS)
		Dados.dinheiro = BANCA_DINHEIRO
		ajuste_loja = {"sem_cheats": true}
		if tipo == TIPO_BANCA_OVO_FICHA:
			ajuste_loja["ficha"] = Familias.MESTRES_DO_ORIENTE
	elif tipo == TIPO_BANCA_CENTRAO:
		_semear_campanha(FASE_DO_CENTRAO, true)
		_por_galos(BANCA_CENTRAO_GALOS)
		Dados.dinheiro = BANCA_DINHEIRO
		ajuste_loja = {"sem_cheats": true}
	elif tipo == TIPO_GALO_FICHA_FAMILIA:
		_semear_campanha(FASE_DA_GRANJA, true)
		_por_galos(FAMILIA_GALOS)
		ajuste_aviario = {"vinculo": true}
	elif tipo == TIPO_GRANJA_RELIQUIAS:
		_semear_campanha(FASE_DA_GRANJA, true)
		Dados.fama = GRANJA_FAMA
		Dados.dinheiro = GRANJA_DINHEIRO
		Dados.marca_tutorial_granja_visto()
		for indice: int in RELIQUIAS_ACHADAS:
			(Dados.granja["reliquias"] as Array).append(LotesRegras.RELIQUIAS[indice])
		ajuste_granja = {"album": RELIQUIA_ABERTA}
	elif tipo == TIPO_GRANJA_TUTORIAL_LOTE:
		_semear_campanha(FASE_DA_GRANJA, true)
		_por_galos(FAMILIA_GALOS)
		Dados.fama = LOTES_FAMA
		Dados.dinheiro = GRANJA_DINHEIRO
		ajuste_granja = {"tutorial": true}
	elif tipo == TIPO_GRANJA_TUTORIAL_MAIS:
		_semear_campanha(FASE_DA_GRANJA, true)
		_por_galos(FAMILIA_GALOS)
		ajuste_granja = {"tutorial": true, "passo": TutorialGranja.Passo.MAIS}
	elif tipo == TIPO_LUTA_MARCA_TEXTO:
		_prepara_luta(Global.tipo_luta.RINHA)
		# O porte vem do recurso, lido quando o lutador entra: e o que escala o corpo e o desenho
		Global.set_galo_selecionado(_no_porte_maximo(Global.galo_selecionado))
		Global.set_galo_inimigo(_no_porte_maximo(Global.galo_inimigo))
		ajuste_luta = {
			"ia_parada": true, "marca_texto": true, "rival_no_centro": true,
			"jogador_no_centro": DISTANCIA_ANTES_DE_ENCOSTAR, "encostar": true,
		}
	elif tipo == TIPO_RESULTADO_OVO:
		_prepara_resultado_com_ovo()
	elif tipo == TIPO_LUTA_FANTASIA:
		var chefe: LutaDef = _luta_por_id(CampanhaDef.padrao(), LUTA_DA_FANTASIA)
		_semear_campanha(Campanha.bairro_da_luta(CampanhaDef.padrao(), chefe).id, false)
		Global.prepara_luta_campanha(chefe)
		var da_luta: Galo = Global.galo_da_luta_campanha(chefe)
		Global.set_galo_selecionado(da_luta if da_luta != null else Dados.galos[0])
		ajuste_luta = {"fantasia_balanca": true, "ia_parada": true, "congela": true}
	elif tipo == TIPO_HUD_KO:
		forcar_ko = true
		_prepara_luta(Global.tipo_luta.RINHA)
	elif tipo == TIPO_REI:
		Global.campeao = int(alvo["campeao"])
		_prepara_luta(Global.tipo_luta.REI_DOS_GALOS)
	elif tipo == TIPO_LUTA_REI:
		Global.campeao = int(alvo["campeao"])
		_prepara_luta(Global.tipo_luta.REI_DOS_GALOS)
	elif de_granja:
		_semear_campanha(FASE_DA_GRANJA, true)
		Dados.fama = GRANJA_FAMA
		Dados.dinheiro = GRANJA_DINHEIRO
		Dados.ovos = PackedStringArray([Ovos.MISTERIOSO, Ovos.PREFIXO_CHEFE + "Galo Esquisito"])
		if tipo != TIPO_GRANJA:
			var falta: int = 0 if tipo == TIPO_GRANJA_PRONTA else Ovos.SEGUNDOS_MISTERIOSO / 2
			Dados.granja = GranjaRegras.por_para_chocar(Dados.granja, Ovos.MISTERIOSO, falta, Dados.agora())
			Dados.ovos.remove_at(0)
	elif tipo == TIPO_CAMPANHA_MAPA:
		_semear_campanha(FASE_DA_GRANJA, true)
	elif tipo == TIPO_CAMPANHA_FIM:
		_semear_tudo()
	elif tipo == TIPO_CAMPANHA_FASE:
		_semear_campanha(str(alvo["id"]), false)
	elif tipo == TIPO_DIALOGO_FASE:
		var fase: BairroDef = Campanha.bairro_por_id(CampanhaDef.padrao(), str(alvo["id"]))
		_semear_campanha(fase.id, false, false)
		Global.introducao_a_marcar = fase.id
		Global.falas_pendentes = Campanha.falas_da_introducao(fase)
		Global.cena_apos_falas = Global.CENA_CAMPANHA
		Global.fundo_falas = fase.fundo
	elif tipo == TIPO_LUTA_CAMPANHA_ID:
		var luta: LutaDef = _luta_por_id(CampanhaDef.padrao(), str(alvo["id"]))
		_semear_campanha(Campanha.bairro_da_luta(CampanhaDef.padrao(), luta).id, false)
		Global.prepara_luta_campanha(luta)
		var escalado: Galo = Global.galo_da_luta_campanha(luta)
		Global.set_galo_selecionado(escalado if escalado != null else Dados.galos[0])
	elif tipo == TIPO_LUTA_CANTO:
		_prepara_luta_canto(str(alvo["raca"]))
		ajuste_luta = {"garra_cheia": true}
	elif tipo == TIPO_LUTA_CANTO_GRITO:
		_prepara_luta_canto(str(alvo["raca"]))
		ajuste_luta = {"grito": "jogador", "canto_id": str(alvo["canto"]), "congela": true}
	elif tipo == TIPO_LUTA_CANTO_GRITO_RIVAL:
		_prepara_luta(Global.tipo_luta.RINHA)
		ajuste_luta = {"grito": "rival", "canto_id": Canto.ESPELHO, "congela": true}
	elif tipo == TIPO_LUTA_CANTO_EFEITO:
		_prepara_luta_canto(str(alvo["raca"]))
		ajuste_luta = {"garra_cheia": true, "segura_canto": true, "congela": true}
	elif tipo == TIPO_LUTA_TRENA_CARTAO:
		_prepara_luta(Global.tipo_luta.RINHA)
		ajuste_luta = {"mostra_trena": true, "ia_parada": true, "congela": true}
	elif tipo == TIPO_LUTA_MINUTO_FINAL:
		_prepara_luta(Global.tipo_luta.RINHA)
		var bal: Balanceamento = Balanceamento.padrao()
		ajuste_luta = {"decorrido": float(bal.tempo_rinha) - bal.minuto_final_segundos - SEGUNDOS_ANTES_DO_MINUTO_FINAL}
	elif tipo == TIPO_LUTA_TRENA:
		_prepara_luta(Global.tipo_luta.RINHA)
		var bal_trena: Balanceamento = Balanceamento.padrao()
		ajuste_luta = {
			"decorrido": float(bal_trena.tempo_rinha) - SEGUNDOS_ANTES_DO_FIM_DA_TRENA,
			"ia_parada": true,
			"jogador_no_centro": DESLOCAMENTO_JOGADOR_TRENA,
		}
	elif tipo == TIPO_NOTIFICACAO:
		Global.oferta_unico_botao = ""
		Global.oferta_pendente = OFERTA_DE_PROVA
		Global.cena_apos_oferta = Global.CENA_CAMPANHA
	elif tipo == TIPO_DIALOGO:
		Global.falas_pendentes = CampanhaDef.padrao().prologo
		Global.cena_apos_falas = Global.CENA_CAMPANHA
		Global.fundo_falas = CampanhaDef.padrao().fundo_prologo
	elif tipo == TIPO_LUTA_CAMPANHA:
		Global.prepara_luta_campanha(CampanhaDef.padrao().bairros[0].lutas[0])
		Global.set_galo_selecionado(Dados.galos[0])
	elif tipo == TIPO_RESULTADO_CONEXAO or tipo == TIPO_RESULTADO_CONEXAO_SUBIU:
		_prepara_luta_canto(RACA_RESULTADO_CONEXAO)
		if tipo == TIPO_RESULTADO_CONEXAO_SUBIU and Global.get_galo_selecionado() != null:
			Global.get_galo_selecionado().conexao = CONEXAO_ANTES_DA_SUBIDA
		Global.set_dados_luta(Global.resultado.GANHOU, RESULTADO_POTE)
		Global.feitos_luta = RESULTADO_FEITOS.duplicate()
		Global.conexao_da_luta = {}
	elif TIPOS_DE_RESULTADO.has(tipo):
		_prepara_luta(Global.tipo_luta.RINHA)
		var resultados: Dictionary = {
			TIPO_RESULTADO_VITORIA: Global.resultado.GANHOU,
			TIPO_RESULTADO_DERROTA: Global.resultado.PERDEU,
			TIPO_RESULTADO_EMPATE: Global.resultado.EMPATE,
		}
		Global.set_dados_luta(resultados[tipo], RESULTADO_POTE)
		Global.feitos_luta = RESULTADO_FEITOS.duplicate()
		Global.conexao_da_luta = {}
	trocar.call(cena)


# Vitoria de campanha no chefe da Estrada Velha (as lutas anteriores vencidas, a dele nao). O premio e trocado numa
# copia da luta: a campanha padrao nao muda.
static func _prepara_resultado_com_ovo() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	_semear_campanha(FASE_DA_ESTRADA, false)
	for da_vez: LutaDef in Campanha.bairro_por_id(campanha, FASE_DA_ESTRADA).lutas:
		if da_vez.id == LUTA_DO_WILK:
			break
		Dados.lutas_vencidas.append(da_vez.id)
	_por_galos(GALOS_DO_CENTRAO)
	var chefe: LutaDef = _luta_por_id(campanha, LUTA_DO_WILK).duplicate() as LutaDef
	chefe.premio_ovo = _ovo_de_nome_mais_longo(campanha)
	Global.prepara_luta_campanha(chefe)
	Global.set_galo_selecionado(Dados.galos[0])
	Global.set_dados_luta(Global.resultado.GANHOU, RESULTADO_POTE)
	Global.feitos_luta = RESULTADO_FEITOS.duplicate()
	Global.conexao_da_luta = {}


static func _no_porte_maximo(galo: Galo) -> Galo:
	var copia: Galo = galo.duplicate() as Galo
	copia.tamanho = PORTE_MAXIMO
	return copia


static func _ovo_de_nome_mais_longo(campanha: CampanhaDef) -> String:
	var escolhido: String = ""
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			var ovo: String = luta.premio_ovo
			if ovo != "" and (escolhido == "" or Ovos.nome(ovo).length() > Ovos.nome(escolhido).length()):
				escolhido = ovo
	return escolhido


# Estados dos alvos do M4.
static func _aplicar_m4(tipo: String, raca: String) -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	if tipo == TIPO_LUTA_RACA:
		_prepara_luta(Global.tipo_luta.RINHA)
		var nomes: Array[String] = [raca]
		Global.set_galo_inimigo(_galos_por_nome(nomes)[0])
		ajuste_luta = {"ia_parada": true, "jogador_no_centro": DISTANCIA_DE_PERTO, "rival_no_centro": true, "congela": true}
	elif tipo == TIPO_LUTA_CONTINUE:
		var chefe: LutaDef = _luta_por_id(campanha, CHEFE_DA_VILA)
		_semear_campanha(FASE_DA_VILA, false)
		Global.prepara_luta_campanha(chefe)
		Global.set_galo_selecionado(Dados.galos[0])
		ajuste_luta = {"continue": true, "ia_parada": true, "congela": true}
	elif tipo == TIPO_FICHA_SINDICATO:
		_semear_campanha(FASE_DA_VILA, false, false)
		Global.introducao_a_marcar = FASE_DA_VILA
		Global.falas_pendentes = PackedStringArray([Campanha.DIRETIVA_FICHA + "delta", "GALO: ..."])
		Global.cena_apos_falas = Global.CENA_CAMPANHA
		Global.fundo_falas = Campanha.bairro_por_id(campanha, FASE_DA_VILA).fundo
	elif tipo == TIPO_MAPA_CLASSE:
		_semear_campanha(FASE_DA_VILA, false)
	elif TIPOS_DE_FALAS.has(tipo):
		_semear_campanha(FASE_DA_VILA, false)
		Global.falas_pendentes = _luta_por_id(campanha, tipo.trim_prefix(PREFIXO_FALAS)).falas_antes
		Global.cena_apos_falas = Global.CENA_CAMPANHA
		Global.fundo_falas = Campanha.bairro_por_id(campanha, FASE_DA_VILA).fundo
	else:
		_semear_campanha(FASE_DA_VILA, false)
		_por_galos(TERREIRO_GALOS)
		Dados.fama = GRANJA_FAMA
		Dados.dinheiro = GRANJA_DINHEIRO
		Dados.granja["niveis"][EstruturaDef.POLEIRO] = 2
		Dados.granja["niveis"][EstruturaDef.PAIOL] = 2
		Dados.granja["milho"] = TERREIRO_MILHO
		Dados.marca_tutorial_granja_visto()
		var galos: Array[Galo] = Dados.get_galos()
		galos[0].treino_forca = 1
		galos[1].treinando = Treino.VELOCIDADE
		galos[1].treino_fim = Dados.agora() + Treino.segundos(0)
		if tipo == TIPO_GRANJA_TERREIRO_FICHA:
			ajuste_granja = {"terreiro": true}


# A campanha ate a Vila vencida, quatro galos (o protagonista com a Conexao no 3o nivel) e a luta do Centrao pedida.
# Nos alvos da rachadura, o Viniboy ja vencido.
static func _aplicar_centrao(tipo: String) -> void:
	_semear_campanha(FASE_DA_VILA, true)
	_por_galos(GALOS_DO_CENTRAO)
	var protagonista: Galo = Dados.galos[0]
	protagonista.conexao = Conexao.LIMIARES[Conexao.NIVEL_GARRA - 1]
	protagonista.nome = Dados.NOME_INICIAL
	if tipo == TIPO_VINCULO_RACHADO or tipo == TIPO_LUTA_RACHADA:
		Dados.lutas_vencidas.append(LUTA_DO_VINIBOY)
	if tipo == TIPO_VINCULO_RACHADO:
		ajuste_aviario = {"vinculo": true}
		return
	var id: String = LUTA_DA_TORCIDA
	if tipo == TIPO_LUTA_TRUQUE_VINIBOY or tipo == TIPO_SELECAO_OBRIGATORIO:
		id = LUTA_DO_VINIBOY
	elif tipo == TIPO_LUTA_RACHADA:
		id = LUTA_DO_RUAN
	Global.prepara_luta_campanha(_luta_por_id(CampanhaDef.padrao(), id))
	if tipo == TIPO_SELECAO_OBRIGATORIO:
		return
	Global.set_galo_selecionado(protagonista)
	match tipo:
		TIPO_LUTA_TORCIDA:
			ajuste_luta = {"torcida": 2, "ia_parada": true, "congela": true}
		TIPO_LUTA_RINGUE_PRACA:
			ajuste_luta = {
				"torcida": -1, "ia_parada": true, "congela": true,
				"jogador_no_centro": DISTANCIA_NA_BORDA, "rival_no_centro": true,
			}
		TIPO_LUTA_TORCIDA_VIROU:
			ajuste_luta = {"torcida_virou": true, "ia_parada": true, "congela": true}
		TIPO_LUTA_TRUQUE_VINIBOY:
			ajuste_luta = {"lag": true, "ia_parada": true, "congela": true}
		TIPO_LUTA_RACHADA:
			ajuste_luta = {"ia_parada": true, "congela": true}


# Alvos da fase 5: a campanha ate o Centrao vencida (Conexao rachada) ou a Estrada Velha inteira (reparada).
static func _aplicar_estrada(tipo: String) -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var fase: BairroDef = Campanha.bairro_por_id(campanha, FASE_DA_ESTRADA)
	if tipo == TIPO_VINCULO_CONSERTADO or tipo == TIPO_NINHAL:
		_semear_campanha(FASE_DA_ESTRADA, true)
	else:
		_semear_campanha(FASE_DA_ESTRADA, false)
	_por_galos(GALOS_DO_CENTRAO)
	var protagonista: Galo = Dados.galos[0]
	protagonista.conexao = Conexao.LIMIARES[Conexao.NIVEL_GARRA - 1]
	protagonista.nome = Dados.NOME_INICIAL
	match tipo:
		TIPO_LUTA_ENCRUZILHADA:
			_por_galos(GALO_BRANCO)
			Global.prepara_luta_campanha(_luta_por_id(campanha, LUTA_DO_VIGIA))
			Global.set_galo_selecionado(Dados.galos[0])
			ajuste_luta = {
				"ia_parada": true, "congela": true, "rival_no_centro": true,
				"jogador_no_centro": DISTANCIA_NA_LUZ, "rival_x": DISTANCIA_NO_ESCURO,
			}
		TIPO_LUTA_TRUQUE_WILK:
			Global.prepara_luta_campanha(_luta_por_id(campanha, LUTA_DO_WILK))
			Global.set_galo_selecionado(protagonista)
			ajuste_luta = {
				"sem_cabeca": true, "ia_parada": true, "congela": true, "rival_no_centro": true,
				"jogador_no_centro": DISTANCIA_DE_PERTO,
			}
		TIPO_VINCULO_CONSERTADO:
			ajuste_aviario = {"vinculo": true}
		TIPO_FICHA_VINCULO, TIPO_DIALOGO_CEMITERIO:
			var falas: PackedStringArray = PackedStringArray([Campanha.DIRETIVA_FICHA + "vinculo", "GALO: ..."])
			if tipo == TIPO_DIALOGO_CEMITERIO:
				falas = _luta_por_id(campanha, LUTA_DO_WILK).falas_antes
			Global.falas_pendentes = falas
			Global.cena_apos_falas = Global.CENA_CAMPANHA
			Global.fundo_falas = fase.fundo
		TIPO_NINHAL:
			Dados.dinheiro = NINHAL_DINHEIRO


# Fama 5 (lotes 8 a 12 trancados), poleiro de 4 e um lote em cada estado; Índio e Canela-Preta tem Faro.
static func _semear_lotes(tipo: String) -> void:
	_semear_campanha(FASE_DA_GRANJA, true)
	Dados.fama = LOTES_FAMA
	Dados.dinheiro = GRANJA_DINHEIRO
	Dados.granja["niveis"][EstruturaDef.POLEIRO] = 2
	Dados.galos.clear()
	for galo: Galo in _galos_por_nome(LOTES_GALOS):
		Dados.galos.append(galo)
	var agora: int = Dados.agora()
	var lotes: Dictionary = LotesRegras.inicial()
	lotes["lote_01"] = {"estado": LotesRegras.ESTADO_LIMPO, "galo": "", "fim": 0, "achados": 1}
	lotes["lote_02"] = {"estado": LotesRegras.ESTADO_ACHADO, "galo": "", "fim": 0, "achados": 2}
	lotes["lote_03"] = {
		"estado": LotesRegras.ESTADO_CISCANDO, "galo": "Canela-Preta", "fim": agora + LOTES_FALTA_CISCAR, "achados": 0,
	}
	lotes["lote_07"] = {
		"estado": LotesRegras.ESTADO_ROCANDO, "galo": "Brahma", "fim": agora + LOTES_FALTA_ROCAR, "achados": 0,
	}
	lotes["lote_06"] = {"estado": LotesRegras.ESTADO_LIMPO, "galo": "", "fim": 0, "achados": 2}
	Dados.granja["lotes"] = lotes
	Dados.marca_tutorial_granja_visto()
	ajuste_granja = {"rolagem": "mato"}
	if tipo == TIPO_GRANJA_LOTE_FICHA:
		ajuste_granja["ficha"] = "lote_01"
	elif tipo == TIPO_GRANJA_ACHADO:
		ajuste_granja["achado"] = "lote_02"


static func _aplicar_baixada(tipo: String) -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var fase: BairroDef = Campanha.bairro_por_id(campanha, FASE_DA_BAIXADA)
	var no_banho: bool = tipo == TIPO_GRANJA_BANHO or tipo == TIPO_FICHA_BANHO
	_semear_campanha(FASE_DA_BAIXADA, no_banho)
	_por_galos(GALOS_DO_CENTRAO)
	var protagonista: Galo = Dados.galos[0]
	protagonista.conexao = Conexao.LIMIARES[Conexao.NIVEL_GARRA - 1]
	protagonista.nome = Dados.NOME_INICIAL
	if no_banho:
		Dados.fama = GRANJA_FAMA
		Dados.dinheiro = GRANJA_DINHEIRO
		Dados.marca_tutorial_granja_visto()
		Dados.granja["niveis"][EstruturaDef.POLEIRO] = 2
		Dados.galos[1].banho_dia = Dados.dia_de_hoje()
		ajuste_granja = {"banho": true, "ficha_banho": tipo == TIPO_FICHA_BANHO}
		return
	if tipo == TIPO_DIALOGO_ESTUDIO:
		Global.falas_pendentes = _luta_por_id(campanha, Campanha.LUTA_DO_MANEKA).falas_antes
		Global.cena_apos_falas = Global.CENA_CAMPANHA
		Global.fundo_falas = fase.fundo
		return
	var id: String = Campanha.LUTA_DO_MANEKA if tipo == TIPO_LUTA_TRUQUE_MANEKA else PRIMEIRA_DA_BAIXADA
	Global.prepara_luta_campanha(_luta_por_id(campanha, id))
	Global.set_galo_selecionado(protagonista)
	var distancia: float = DISTANCIA_DO_TRANCO if tipo == TIPO_LUTA_TRANCO else DISTANCIA_DE_PERTO
	ajuste_luta = {"ia_parada": true, "congela": true, "rival_no_centro": true, "jogador_no_centro": distancia}
	if tipo == TIPO_LUTA_TRUQUE_MANEKA:
		ajuste_luta["nota_de_versao"] = true
	else:
		ajuste_luta["tranco"] = tipo == TIPO_LUTA_TRANCO


static func _aplicar_arena(tipo: String) -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var fase: BairroDef = Campanha.bairro_por_id(campanha, FASE_DA_ARENA)
	_semear_campanha(FASE_DA_ARENA, false)
	_por_galos(GALOS_DO_CENTRAO)
	var protagonista: Galo = Dados.galos[0]
	protagonista.conexao = Conexao.LIMIARES[Conexao.NIVEL_GARRA - 1]
	protagonista.nome = Dados.NOME_INICIAL
	if tipo == TIPO_DIALOGO_ARENA or tipo == TIPO_DIALOGO_CAMAROTE:
		var da_introducao: bool = tipo == TIPO_DIALOGO_ARENA
		Global.falas_pendentes = (
			Campanha.falas_da_introducao(fase) if da_introducao else _luta_por_id(campanha, "arena_laerte").falas_antes
		)
		Global.cena_apos_falas = Global.CENA_CAMPANHA
		Global.fundo_falas = fase.fundo
		return
	var vencidas: Array[String] = VENCIDAS_DA_ARENA.duplicate()
	if tipo == TIPO_LUTA_TRUQUE_LAERTE:
		vencidas.append_array(["arena_mascarado", "arena_ruan"])
	for id_vencida: String in vencidas:
		Dados.lutas_vencidas.append(id_vencida)
	protagonista.cansaco = CANSACO_DE_PROVA
	Dados.galos[2].cansaco = 1
	Dados.torneio = {"veio": protagonista.get_raca(), "galo": protagonista.get_raca(), "escolha": ""}
	if tipo == TIPO_TORNEIO:
		return
	var id: String = "arena_laerte" if tipo == TIPO_LUTA_TRUQUE_LAERTE else "arena_mascarado"
	Global.prepara_luta_campanha(_luta_por_id(campanha, id))
	if tipo == TIPO_FICHA_CANSADO:
		return
	Global.set_galo_selecionado(protagonista)
	ajuste_luta = {"ia_parada": true, "congela": true, "rival_no_centro": true, "jogador_no_centro": DISTANCIA_DE_PERTO}
	if tipo == TIPO_LUTA_TRUQUE_LAERTE:
		ajuste_luta["quina"] = true


static func _aplicar_torre(tipo: String) -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var fase: BairroDef = Campanha.bairro_por_id(campanha, FASE_DA_TORRE)
	if tipo == TIPO_CAMPANHA_FINAL:
		_semear_tudo()
		return
	_semear_campanha(FASE_DA_TORRE, false)
	_por_galos(GALOS_DO_CENTRAO)
	var protagonista: Galo = Dados.galos[0]
	protagonista.conexao = Conexao.LIMIARES[Conexao.NIVEL_GARRA]
	protagonista.nome = Dados.NOME_INICIAL
	if tipo == TIPO_CARTAO_BUSTO:
		return
	if tipo == TIPO_CREDITOS:
		Global.falas_apos_creditos = fase.falas_apos_creditos
		Global.cena_apos_creditos = Global.CENA_CAMPANHA
		return
	if tipo.begins_with("dialogo_") or tipo == TIPO_EPILOGO:
		_falas_da_torre(tipo, campanha, fase)
		return
	var id: String = CHEFE_DA_TORRE
	if tipo == TIPO_LUTA_TORRE:
		id = fase.lutas[0].id
	elif tipo.begins_with(PREFIXO_TRAPACA):
		id = str(ANDAR_DA_TRAPACA[tipo.trim_prefix(PREFIXO_TRAPACA)])
	for da_vez: LutaDef in fase.lutas:
		if da_vez.id == id:
			break
		Dados.lutas_vencidas.append(da_vez.id)
	Global.prepara_luta_campanha(_luta_por_id(campanha, id))
	Global.set_galo_selecionado(protagonista)
	ajuste_luta = {"ia_parada": true, "congela": true, "rival_no_centro": true, "jogador_no_centro": DISTANCIA_DE_PERTO}
	if tipo == TIPO_LUTA_DESPERTAR:
		ajuste_luta = {"ia_parada": true, "congela": true, "despertar": "instante"}
	elif tipo == TIPO_LUTA_TIGRINHO_ERRO:
		ajuste_luta = {"ia_parada": true, "congela": true, "despertar": "depois"}
	elif tipo == TIPO_LUTA_PRORROGACAO:
		ajuste_luta = {"ia_parada": true, "prorrogacao": true}
	elif tipo != TIPO_LUTA_TORRE:
		ajuste_luta["trapaca"] = true


static func _falas_da_torre(tipo: String, campanha: CampanhaDef, fase: BairroDef) -> void:
	Global.cena_apos_falas = Global.CENA_CAMPANHA
	Global.fundo_falas = fase.fundo
	if tipo == TIPO_DIALOGO_TORRE:
		Global.falas_pendentes = Campanha.falas_da_introducao(fase)
	elif tipo == TIPO_DIALOGO_COFRE:
		Global.falas_pendentes = _luta_por_id(campanha, CHEFE_DA_TORRE).falas_antes
	elif tipo == TIPO_EPILOGO:
		var encerramento: PackedStringArray = fase.encerramento_vitoria
		Global.falas_pendentes = encerramento.slice(encerramento.find(Campanha.DIRETIVA_FUNDO + "amanhecer"))
	else:
		var quem: String = tipo.trim_prefix(PREFIXO_BUSTO)
		var luta: LutaDef = _luta_por_id(campanha, str(LUTA_DO_BUSTO[quem]))
		Global.fundo_falas = Campanha.bairro_da_luta(campanha, luta).fundo
		var nome: String = quem.to_upper() + ": "
		var fala: String = "GALO: CÓ."
		for candidata: String in luta.falas_antes + luta.falas_depois:
			if candidata.begins_with(nome):
				fala = candidata
				break
		Global.falas_pendentes = PackedStringArray([fala])


## Troca o plantel pelas racas pedidas (arquivos de `dados/galos/`).
static func _por_galos(nomes: Array[String]) -> void:
	Dados.galos.clear()
	for galo: Galo in _galos_por_nome(nomes):
		Dados.galos.append(galo)


## Devolve e zera o ajuste do album.
static func consome_ajuste_album() -> Dictionary:
	var ajuste: Dictionary = ajuste_album
	ajuste_album = {}
	return ajuste


## Devolve e zera o ajuste da loja.
static func consome_ajuste_loja() -> Dictionary:
	var ajuste: Dictionary = ajuste_loja
	ajuste_loja = {}
	return ajuste


## Devolve e zera o ajuste do aviario.
static func consome_ajuste_aviario() -> Dictionary:
	var ajuste: Dictionary = ajuste_aviario
	ajuste_aviario = {}
	return ajuste


## Devolve e zera o ajuste da granja.
static func consome_ajuste_granja() -> Dictionary:
	var ajuste: Dictionary = ajuste_granja
	ajuste_granja = {}
	return ajuste


static func _galos_por_nome(nomes: Array[String]) -> Array[Galo]:
	var galos: Array[Galo] = []
	for nome: String in nomes:
		if not NOMES_RACAS.has(nome):
			continue
		var galo: Galo = (load(PASTA_RACAS + nome + ".tres") as Galo)
		if galo != null:
			galos.append(galo.duplicate() as Galo)
	return galos


static func _isolar_save() -> void:
	Dados.caminho_save = CAMINHO_SAVE_TEMPORARIO
	if FileAccess.file_exists(CAMINHO_SAVE_TEMPORARIO):
		DirAccess.remove_absolute(CAMINHO_SAVE_TEMPORARIO)
	Dados._estado_inicial()


## Luta de rua com o galo do jogador da raca `raca` (o temperamento do Canto), na Conexao 4.
static func _prepara_luta_canto(raca: String) -> void:
	var nomes: Array[String] = [raca]
	Dados.galos.clear()
	for galo: Galo in _galos_por_nome(nomes):
		galo.conexao = Conexao.LIMIARES[INDICE_CONEXAO_DEBUG]
		Dados.adiciona_galo(galo)
	_prepara_luta(Global.tipo_luta.RINHA)


## Devolve e zera o ajuste da luta: o `Ringue` consome uma vez, no `_ready`.
static func consome_ajuste_luta() -> Dictionary:
	var ajuste: Dictionary = ajuste_luta
	ajuste_luta = {}
	return ajuste


static func _prepara_luta(tipo_luta: Variant) -> void:
	Global.set_tipo_luta_iniciado(tipo_luta)
	Global.set_galo_selecionado(Dados.galos[0])
	Global.set_galo_inimigo(GaloManager.get_galo_por_raca(RACA_INIMIGO))
