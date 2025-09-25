extends Node

# Autoload responsável por gerenciar os dados persistentes do jogador
# Armazena informações sobre dinheiro, galos adquiridos e itens

# Configurações iniciais do jogo
const DINHEIRO_INICIAL: float = 160.00
const GALO_INICIAL: String = "Rhode Island Red"

# Dados persistentes do jogador
var dinheiro: float = DINHEIRO_INICIAL
var galos: Array = []
var qtd_racao_especial: int = 0

func _ready() -> void:
	# Adiciona o galo inicial ao inventário
	galos.append(GaloManager.get_galo_por_raca(GALO_INICIAL))

# Adiciona um novo galo ao inventário do jogador
# @param galo: instância do galo a ser adicionado
func adiciona_galo(galo: Galo) -> void:
	if galo != null:
		galos.append(galo)

# Remove dinheiro do jogador (para compras)
# @param valor: quantidade de dinheiro a ser deduzida
func deduz_dinheiro(valor: float) -> void:
	dinheiro = max(0.0, dinheiro - valor)

# Adiciona dinheiro ao jogador (por vitórias, cheats, etc.)
# @param valor: quantidade de dinheiro a ser adicionada
func soma_dinheiro(valor: float) -> void:
	dinheiro += valor

# Retorna a quantidade atual de dinheiro do jogador
# @return: quantidade de dinheiro como float
func get_dinheiro() -> float:
	return dinheiro

# Retorna o array com todos os galos do jogador
# @return: array com instâncias dos galos
func get_galos() -> Array:
	return galos

# Retorna a quantidade de ração especial disponível
# @return: quantidade de ração como int
func get_qtd_racao() -> int:
	return qtd_racao_especial

# Adiciona uma unidade de ração especial ao inventário
func add_racao() -> void:
	qtd_racao_especial += 1

# Remove uma unidade de ração especial do inventário
func deduz_racao() -> void:
	qtd_racao_especial = max(0, qtd_racao_especial - 1)

# Verifica se o jogador tem dinheiro suficiente para uma compra
# @param valor: valor a ser verificado
# @return: true se tem dinheiro suficiente, false caso contrário
func tem_dinheiro_suficiente(valor: float) -> bool:
	return dinheiro >= valor

# Verifica se o jogador tem ração disponível
# @return: true se tem ração, false caso contrário
func tem_racao_disponivel() -> bool:
	return qtd_racao_especial > 0

# Retorna o número total de galos no inventário
# @return: quantidade de galos como int
func get_total_galos() -> int:
	return galos.size()
