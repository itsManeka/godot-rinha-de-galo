extends Node2D

# Manager responsável por gerenciar e fornecer instâncias de galos
# Centraliza a lógica de obtenção de galos aleatórios e específicos

# Retorna uma cópia aleatória de qualquer galo disponível
# @return: instância duplicada de um galo aleatório
func get_galo_aleatorio() -> Galo:
	if get_child_count() == 0:
		push_error("GaloManager: Nenhum galo disponível!")
		return null
	
	var indice_aleatorio: int = randi() % get_child_count()
	return get_child(indice_aleatorio).duplicate()

# Busca e retorna uma cópia de um galo específico pela raça
# @param raca: nome da raça do galo procurado
# @return: instância duplicada do galo encontrado ou null se não existir
func get_galo_por_raca(raca: String) -> Galo:
	for galo in get_children():
		if galo.get_raca() == raca:
			return galo.duplicate()
	
	push_warning("GaloManager: Galo da raça '%s' não encontrado!" % raca)
	return null

# Retorna uma cópia aleatória de um galo normal (não especial)
# @return: instância duplicada de um galo normal aleatório
func get_galo_aleatorio_normal() -> Galo:
	var galos_normais: Array = []
	
	# Filtra apenas galos normais
	for galo in get_children():
		if not galo.is_especial():
			galos_normais.append(galo)
	
	if galos_normais.empty():
		push_error("GaloManager: Nenhum galo normal disponível!")
		return null
	
	var indice_aleatorio: int = randi() % galos_normais.size()
	return galos_normais[indice_aleatorio].duplicate()

# Retorna uma cópia aleatória de um galo especial
# @return: instância duplicada de um galo especial aleatório
func get_galo_aleatorio_especial() -> Galo:
	var galos_especiais: Array = []
	
	# Filtra apenas galos especiais
	for galo in get_children():
		if galo.is_especial():
			galos_especiais.append(galo)
	
	if galos_especiais.empty():
		push_error("GaloManager: Nenhum galo especial disponível!")
		return null
	
	var indice_aleatorio: int = randi() % galos_especiais.size()
	return galos_especiais[indice_aleatorio].duplicate()

# Retorna uma lista com todos os galos disponíveis
# @return: array com cópias de todos os galos
func get_todos_galos() -> Array:
	var todos_galos: Array = []
	for galo in get_children():
		todos_galos.append(galo.duplicate())
	return todos_galos

# Retorna apenas os galos normais disponíveis
# @return: array com cópias de todos os galos normais
func get_galos_normais() -> Array:
	var galos_normais: Array = []
	for galo in get_children():
		if not galo.is_especial():
			galos_normais.append(galo.duplicate())
	return galos_normais

# Retorna apenas os galos especiais disponíveis
# @return: array com cópias de todos os galos especiais
func get_galos_especiais() -> Array:
	var galos_especiais: Array = []
	for galo in get_children():
		if galo.is_especial():
			galos_especiais.append(galo.duplicate())
	return galos_especiais

# Verifica se um galo de determinada raça existe
# @param raca: nome da raça a verificar
# @return: true se existe, false caso contrário
func existe_raca(raca: String) -> bool:
	for galo in get_children():
		if galo.get_raca() == raca:
			return true
	return false

# Retorna o número total de galos cadastrados
# @return: quantidade total de galos
func get_total_galos() -> int:
	return get_child_count()
