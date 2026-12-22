extends GutTest
## Tabela de colisao (layer/mask) de Inimigo, Jogador e Ringue. Os valores esperados sao literais
## (fonte: tabela do 01-requirements da f643), nao lidos do .tscn.

const INIMIGO: PackedScene = preload("res://inimigo/Inimigo.tscn")
const JOGADOR: PackedScene = preload("res://jogador/Jogador.tscn")
const RINGUE: PackedScene = preload("res://Ringue.tscn")

var _raizes: Array[Node] = []


func after_each() -> void:
	for raiz: Node in _raizes:
		if is_instance_valid(raiz):
			raiz.free()
	_raizes.clear()


func _instancia(cena: PackedScene) -> Node:
	var raiz: Node = cena.instantiate()
	_raizes.append(raiz)
	return raiz


## Cada linha: [rotulo, no, layer esperada, mask esperada].
func _linhas() -> Array:
	var inimigo: Node = _instancia(INIMIGO)
	var jogador: Node = _instancia(JOGADOR)
	var ringue: Node = _instancia(RINGUE)
	return [
		["Inimigo corpo", inimigo, 4, 2],
		["Inimigo AreaLimite", inimigo.get_node("AreaLimite"), 128, 1],
		["Jogador corpo", jogador, 2, 4],
		["Jogador AreaLimite", jogador.get_node("AreaLimite"), 64, 1],
		["Ringue", ringue.get_node("Ringue"), 1, 192],
		["Ringue LimiteIA", ringue.get_node("LimiteIA"), 32, 128],
	]


## O golpe e resolvido por distancia e cone (`RegrasLuta.acerta`): os galos nao tem mais area de golpe.
func test_lutadores_nao_tem_area_de_golpe() -> void:
	assert_null(_instancia(INIMIGO).get_node_or_null("AreaColisao"), "Inimigo sem AreaColisao")
	assert_null(_instancia(JOGADOR).get_node_or_null("AreaColisao"), "Jogador sem AreaColisao")


func test_tabela_colisao_6_linhas() -> void:
	var linhas: Array = _linhas()
	assert_eq(linhas.size(), 6, "tabela com 6 linhas")
	for linha: Array in linhas:
		var rotulo: String = linha[0]
		var no: CollisionObject2D = linha[1]
		assert_eq(no.collision_layer, linha[2], "%s collision_layer = %d" % [rotulo, no.collision_layer])
		assert_eq(no.collision_mask, linha[3], "%s collision_mask = %d" % [rotulo, no.collision_mask])


func test_todo_bit_ligado_tem_nome() -> void:
	var total: int = 0
	for linha: Array in _linhas():
		var rotulo: String = linha[0]
		var no: CollisionObject2D = linha[1]
		for campo: String in ["collision_layer", "collision_mask"]:
			var valor: int = no.get(campo)
			for i: int in range(32):
				if valor & (1 << i) == 0:
					continue
				total += 1
				var chave: String = "layer_names/2d_physics/layer_%d" % (i + 1)
				var nome: String = str(ProjectSettings.get_setting(chave, ""))
				assert_ne(nome, "", "%s %s bit %d sem nome" % [rotulo, campo, i + 1])
	assert_gt(total, 0, "a tabela liga ao menos um bit")


func test_area_limite_sem_mask_escrita_fica_no_default_ringue() -> void:
	var inimigo: Node = _instancia(INIMIGO)
	var jogador: Node = _instancia(JOGADOR)
	var area_inimigo: Area2D = inimigo.get_node("AreaLimite")
	var area_jogador: Area2D = jogador.get_node("AreaLimite")
	assert_eq(area_inimigo.collision_mask, 1, "Inimigo AreaLimite mask default 1 (ringue)")
	assert_eq(area_jogador.collision_mask, 1, "Jogador AreaLimite mask default 1 (ringue)")
	assert_eq(str(ProjectSettings.get_setting("layer_names/2d_physics/layer_1", "")), "ringue", "bit 1 = ringue")
