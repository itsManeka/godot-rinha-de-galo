extends Resource

class_name Galo

@export var sprite: Texture2D
## Caminho (res://) do .glb do modelo 3D da raca; o .materiais.json fica ao lado, com o mesmo nome base.
@export var modelo: String = ""
@export var tamanho: float = 1.0
## Px (porte 1) que o corpo do modelo fica a frente do centro (cauda longa): o desenho recua isto, sem mexer na fisica.
@export var deslocamento_sprite: float = 0.0
@export var velocidade_maxima: int = 80
@export var forca: int = 100
@export var resistencia: int = 20
@export var raca: String = ""
## Familia da granja (`Familias`): id de uma das sete familias; define o ovo que a raca bota e o Dom de granja.
@export var familia: String = ""
@export_multiline var descricao: String = ""
@export var especial: bool = false
## Nunca entra no plantel do jogador nem em sorteio (bicho do mato, o Fantasma): so aparece como adversario de historia.
@export var fora_do_plantel: bool = false
## Raca do cofre do pos-jogo: so chega por ovo do ninhal depois do final; fica fora da banca, e fora da rua antes do fim.
@export var so_no_ninhal: bool = false
## Jeito de lutar quando a IA dirige: id de `dados/temperamentos/` (vazio = padrao).
@export var temperamento: String = ""
## Racoes ja dadas a este galo (teto em `Balanceamento.racao_teto`).
@export var racoes: int = 0
## Pontos de Conexao (`Conexao`): so sobem. `desperto` vem da historia (nivel 5).
@export var conexao: int = 0
@export var desperto: bool = false
## Dia (`Conexao.dia`) da ultima luta e do ultimo milho dividido com ele; -1 = nunca.
@export var dia_da_ultima_luta: int = -1
@export var dia_do_milho: int = -1
## Nome dado pelo jogador (o primeiro galo nasce "Treze"); vazio = so a raca aparece.
@export var nome: String = ""
## Graus de treino do terreiro (0 a `Treino.GRAU_MAXIMO`).
@export var treino_forca: int = 0
@export var treino_velocidade: int = 0
@export var treino_resistencia: int = 0
## Atributo em treino ("" = nenhum) e o instante (unix s) em que o grau fica pronto.
@export var treinando: String = ""
@export var treino_fim: int = 0
## Banho de areia: ultimo dia (`Conexao.dia`) ja contado do descanso; -1 = fora do banho.
@export var banho_dia: int = -1
## Cansaco do torneio (`Cansaco`), 0 a 5.
@export var cansaco: int = 0

func get_sprite() -> Texture2D:
	return sprite

func get_tamanho() -> float:
	return tamanho

func get_velocidade_maxima() -> int:
	return velocidade_maxima

func get_forca() -> int:
	return forca

func get_resistencia() -> int:
	return resistencia

func get_raca() -> String:
	return raca

func get_descricao() -> String:
	return descricao

func is_especial() -> bool:
	return especial

func no_banho() -> bool:
	return banho_dia >= 0

func nivel_de_conexao() -> int:
	return Conexao.nivel(conexao, desperto)

func aplica_racao() -> void:
	racoes += 1
	var fator: float = Balanceamento.padrao().fator_racao
	velocidade_maxima += int(velocidade_maxima * fator)
	forca += int(forca * fator)
	resistencia += int(resistencia * fator)
