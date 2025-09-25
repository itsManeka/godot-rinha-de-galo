extends Node

# Autoload responsável por gerenciar o estado global do jogo
# Armazena informações sobre lutas, galos selecionados e progresso do campeonato

# Enums para definir possíveis resultados das lutas
enum resultado {
	GANHOU,
	PERDEU,
	EMPATE,
	REI_DOS_GALOS
}

# Enums para definir tipos de luta disponíveis
enum tipo_luta {
	RINHA,
	REI_DOS_GALOS
}

# Variáveis de estado da luta atual
var resultado_luta
var valor_aposta: float = 0.00
var galo_selecionado: Galo = null
var galo_inimigo: Galo = null
var tipo_luta_iniciado
var campeao: int = -1

# Constantes para configuração do campeonato
const TOTAL_CAMPEOES: int = 5
const NOMES_CAMPEOES: Array = ["Wendel", "Viniboy", "Wilk", "Maneka", "Laerte"]
const GALOS_CAMPEOES: Array = ["Galo 16 Bits", "e-Galo", "Galo-sem-cabeça", "HellGalo", "Galo 3D"]

func _ready() -> void:
	randomize()

# Define os dados da luta concluída para serem processados na tela de resultados
# @param resultado: resultado da luta (enum resultado)
# @param aposta: valor total apostado na luta
func set_dados_luta(resultado, aposta: float) -> void:
	resultado_luta = resultado
	valor_aposta = aposta

# Retorna o resultado da última luta
# @return: resultado da luta (enum resultado)
func get_resultado_luta():
	return resultado_luta

# Retorna o valor total apostado na última luta
# @return: valor da aposta como float
func get_valor_aposta() -> float:
	return valor_aposta

# Define o galo selecionado pelo jogador para a luta
# @param galo: instância do galo selecionado
func set_galo_selecionado(galo: Galo) -> void:
	galo_selecionado = galo

# Retorna o galo atualmente selecionado pelo jogador
# @return: instância do galo selecionado
func get_galo_selecionado() -> Galo:
	return galo_selecionado

# Define o galo inimigo para a luta
# @param galo: instância do galo inimigo
func set_galo_inimigo(galo: Galo) -> void:
	galo_inimigo = galo

# Retorna o galo inimigo atual
# @return: instância do galo inimigo
func get_galo_inimigo() -> Galo:
	return galo_inimigo

# Define o tipo de luta que será iniciado
# @param tipo: tipo da luta (enum tipo_luta)
func set_tipo_luta_iniciado(tipo) -> void:
	tipo_luta_iniciado = tipo

# Retorna o tipo de luta atualmente configurado
# @return: tipo da luta (enum tipo_luta)
func get_tipo_luta_iniciado():
	return tipo_luta_iniciado

# Reseta o progresso do campeonato para o início
func reseta_campeao() -> void:
	campeao = -1

# Avança para o próximo campeão no campeonato
func proximo_campeao() -> void:
	campeao += 1

# Retorna o índice do campeão atual
# @return: índice do campeão atual (-1 = nenhum, 0-4 = campeões)
func get_campeao() -> int:
	return campeao

# Retorna o nome do campeão atual baseado no índice
# @return: nome do campeão ou string vazia se inválido
func get_nome_campeao() -> String:
	if campeao >= 0 and campeao < NOMES_CAMPEOES.size():
		return NOMES_CAMPEOES[campeao]
	return ""

# Retorna o galo especial do campeão atual
# @return: instância do galo do campeão ou null se inválido
func get_galo_campeao() -> Galo:
	if campeao >= 0 and campeao < GALOS_CAMPEOES.size():
		return GaloManager.get_galo_por_raca(GALOS_CAMPEOES[campeao])
	return null

# Verifica se é o último campeão do campeonato
# @return: true se for o último campeão, false caso contrário
func is_ultimo_campeao() -> bool:
	return campeao == TOTAL_CAMPEOES - 1
