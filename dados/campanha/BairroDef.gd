class_name BairroDef
extends Resource

## Uma fase da campanha (o "bairro"): cenario, introducao, lutas em ordem (a ultima e o chefe) e encerramento. Uma fase
## nova = um `.tres` novo em `dados/campanha/bairros/` acrescentado a `campanha.tres` (sem codigo).

@export var id: String = ""
@export var nome: String = ""
@export_multiline var descricao: String = ""
@export var lutas: Array[LutaDef] = []
## Fundo das falas antes das lutas do bairro (`assets/campanha/fundo_<id>.png`).
@export var fundo: String = ""
## Falas da introducao da fase, mostradas uma vez, antes da primeira luta.
@export var introducao: PackedStringArray = []
## Falas do encerramento depois de vencer o chefe (vem depois das `falas_depois` dele).
@export var encerramento_vitoria: PackedStringArray = []
## Falas do encerramento quando o chefe `segue_na_derrota` e o jogador perdeu.
@export var encerramento_derrota: PackedStringArray = []
## Fundo em que o encerramento comeca (vazio = o da fase).
@export var fundo_encerramento: String = ""
## Fase em sequencia: sem ponto no mapa enquanto e a fase em curso; o jogador vai de luta em luta no cartaz dela.
@export var em_sequencia: bool = false
## Fase escrita mas ainda sem arte: fica em `CampanhaDef.bairros_em_producao`, fora da campanha jogavel (no mapa,
## "em breve").
@export var em_producao: bool = false
## Arte do ringue (`Ringues`): "" = o padrao.
@export var ringue: String = ""
## Regra do ringue da fase (`RegraRingue`): "" = nenhuma.
@export var regra_ringue: String = ""
## O que a fase abre ao ser concluida (`Campanha.ABRE_*`): "granja", "mapa", "chocadeira".
@export var abre: PackedStringArray = []
## Oferta do tigrinho depois do encerramento de vitoria (`Notificacao`): [texto da oferta, reacao do Galo]. Vazio = nao ha.
@export var oferta_tigrinho: PackedStringArray = []
## Falas depois de recusar a oferta (o fim da fase continua ali).
@export var falas_apos_oferta: PackedStringArray = []
## Rotulo do unico botao da notificacao ("Desinstalar"): sem o botao de aceitar. "" = a oferta comum, com "Recusar".
@export var unico_botao: String = ""
## Fim da historia: os creditos entram depois das falas da oferta, e `falas_apos_creditos` depois deles.
@export var creditos: bool = false
@export var falas_apos_creditos: PackedStringArray = []
