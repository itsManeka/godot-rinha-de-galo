class_name LutaDef
extends Resource

## Uma luta da campanha (dado puro; fica dentro de um `BairroDef`).
## Fala: `Quem: texto`; sem `Quem:` e narracao. Cada fala cabe em duas linhas da caixa (ate 80 caracteres).

## Identificador estavel: vai para o save. Nunca renomear depois de publicado.
@export var id: String = ""
## Nome do dono do galo adversario (quem aparece na tela).
@export var adversario: String = ""
## Nome na placa da luta quando o completo nao cabe (vazio = `adversario`).
@export var nome_curto: String = ""
## Raca do galo adversario (`Galo.raca`).
@export var raca: String = ""
## Nivel da IA (1 a 5).
@export_range(1, 5) var nivel_ia: int = 1
## Cache pago na vitoria (a gorjeta da torcida soma por cima).
@export var cache: float = 0.0
## Fama ganha na primeira vitoria.
@export var fama: int = 0
## Chefe do bairro: vence-lo abre o bairro seguinte.
@export var chefe: bool = false
## Primeira luta guiada: enquanto não for vencida, mostra os cartões do tutorial (`TutorialLuta`).
@export var tutorial: bool = false
## Raca entregue ao jogador na primeira vitoria (vazio = nenhuma).
@export var premio_raca: String = ""
## Dica de como lutar, mostrada antes da luta (vazio = sem dica).
@export_multiline var dica: String = ""
## Perder tambem avanca a historia (com o encerramento de derrota da fase). A luta segue aberta para a revanche.
@export var segue_na_derrota: bool = false
## Truque do chefe (`TruqueChefe`): "" = nenhum.
@export var truque: String = ""
## Raca com que o jogador tem de lutar (vazio = escolhe do plantel).
@export var galo_obrigatorio: String = ""
## Ovo entregue na primeira vitoria (`Ovos`: "misterioso" ou "chefe:<raca>"; vazio = nenhum).
@export var premio_ovo: String = ""
## Adversario sem mestre (raposa, gamba): ninguem a beira do ringue; quem fala e o Fiscal.
@export var criatura: bool = false
## Finta do rival a cada N s (0 = nenhuma): comeca um golpe e desfaz no preparo, para atrair a esquiva (`ControladorIA`).
@export var finta_a_cada: float = 0.0
## Rival com o Dom da raca (so vale se o rival tem Dom na tabela de `Dom`).
@export var rival_com_dom: bool = false
## Rival com Canto (`Canto`): so ele usa o golpe especial da garra.
@export var rival_com_canto: bool = false
@export var falas_antes: PackedStringArray = []
@export var falas_depois: PackedStringArray = []
## Cena no meio da luta: o chefe final decreta PRORROGACAO e, depois destas falas, o Galo do jogador desperta.
@export var falas_prorrogacao: PackedStringArray = []
