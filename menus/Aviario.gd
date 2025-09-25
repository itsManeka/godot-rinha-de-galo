extends Control

# Interface do aviário onde o jogador pode visualizar e melhorar seus galos
# Permite usar ração especial para aumentar atributos dos galos

# Referências de nós da interface
onready var grid_galos = $GridGalos
onready var painel_galo = $PainelGalo
onready var quantidade_racao: Label = $Quantidade

# Galo atualmente selecionado para visualização/melhoria
var galo_selecionado: Galo = null

# Inicializa a interface do aviário
func _ready() -> void:
	grid_galos.preenche(Dados.get_galos())
	atualiza_quantidade_racao()

# Callback quando um galo é selecionado no grid
# @param galo: galo que foi selecionado
func _on_GridGalos_selecionou(galo: Galo) -> void:
	galo_selecionado = galo
	painel_galo.preenche(galo)

# Callback do botão voltar - retorna ao menu principal
func _on_TextureButton_button_down() -> void:
	get_tree().change_scene("res://menus/MenuIniciar.tscn")

# Callback do botão melhorar - usa ração para melhorar galo selecionado
func _on_Melhorar_button_down() -> void:
	if not pode_melhorar_galo():
		return
	
	# Aplica melhoria
	Dados.deduz_racao()
	galo_selecionado.aplica_racao()
	
	# Atualiza interface
	atualiza_quantidade_racao()
	painel_galo.preenche(galo_selecionado)

# Verifica se é possível melhorar o galo atual
# @return: true se pode melhorar, false caso contrário
func pode_melhorar_galo() -> bool:
	if not Dados.tem_racao_disponivel():
		# Poderia mostrar uma mensagem de feedback aqui
		return false
	
	if galo_selecionado == null:
		# Poderia mostrar uma mensagem de feedback aqui
		return false
	
	return true

# Atualiza o texto mostrando a quantidade de ração disponível
func atualiza_quantidade_racao() -> void:
	quantidade_racao.text = "Quantidade: " + str(Dados.get_qtd_racao())
