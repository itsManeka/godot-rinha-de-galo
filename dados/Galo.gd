extends Node2D

class_name Galo

# Classe que representa um galo com seus atributos de combate
# Cada galo possui características únicas que influenciam no desempenho em lutas

# Propriedades visuais e de gameplay do galo
export(Texture) var sprite
export var tamanho: float = 1.0
export var velocidade_maxima: int = 80
export var forca: int = 100
export var resistencia: int = 20
export(String) var raca: String = ""
export(String, MULTILINE) var descricao: String = ""
export(bool) var especial: bool = false

# Constantes para melhorias com ração
const MULTIPLICADOR_RACAO: float = 0.1

# Retorna o sprite/textura do galo
# @return: textura do galo
func get_sprite() -> Texture:
	return sprite

# Retorna o fator de escala visual do galo
# @return: tamanho como float (1.0 = tamanho normal)
func get_tamanho() -> float:
	return tamanho

# Retorna a velocidade máxima de movimento do galo
# @return: velocidade máxima em pixels por segundo
func get_velocidade_maxima() -> int:
	return velocidade_maxima

# Retorna a força de ataque do galo
# @return: força como valor inteiro
func get_forca() -> int:
	return forca

# Retorna a resistência a danos do galo
# @return: resistência como valor inteiro
func get_resistencia() -> int:
	return resistencia

# Retorna a raça/nome do galo
# @return: nome da raça como string
func get_raca() -> String:
	return raca

# Retorna a descrição detalhada do galo
# @return: descrição como string
func get_descricao() -> String:
	return descricao

# Verifica se o galo é especial (raro)
# @return: true se especial, false se normal
func is_especial() -> bool:
	return especial

# Aplica os efeitos da ração especial, melhorando todos os atributos
# Aumenta velocidade, força e resistência em 10%
func aplica_racao() -> void:
	velocidade_maxima += int(velocidade_maxima * MULTIPLICADOR_RACAO)
	forca += int(forca * MULTIPLICADOR_RACAO)
	resistencia += int(resistencia * MULTIPLICADOR_RACAO)

# Retorna um resumo dos atributos do galo para exibição
# @return: string formatada com os atributos principais
func get_resumo_atributos() -> String:
	return "Velocidade: %d | Força: %d | Resistência: %d" % [velocidade_maxima, forca, resistencia]

# Calcula o poder total do galo baseado em seus atributos
# @return: valor numérico representando o poder total
func get_poder_total() -> int:
	return velocidade_maxima + forca + resistencia

# Compara este galo com outro baseado no poder total
# @param outro_galo: galo para comparar
# @return: true se este galo é mais forte, false caso contrário
func is_mais_forte_que(outro_galo: Galo) -> bool:
	if outro_galo == null:
		return true
	return get_poder_total() > outro_galo.get_poder_total()
