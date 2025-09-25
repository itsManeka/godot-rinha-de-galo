extends Control

# Menu principal do jogo
# Centraliza navegação para todos os modos e funcionalidades

# Referências de nós da interface
onready var dinheiro: Label = $Dinheiro
onready var descricao: Label = $Descricao
onready var informacao: Control = $Infos

# Textos de descrição dos botões
const DESCRICOES: Dictionary = {
	"aviario": "Visualize e gerencie seus galos.",
	"comprar": "Compre galos novos ou ração para aumentar o poder de seus galos.",
	"rinha": "Aposte R$20.00 e lute uma rinha com um galo aleatório. Ganhe 25% das apostas se vencer e 10% se terminar em empate.",
	"mestre": "Derrote os 5 campeões e seus galos especiais e seja o Rei dos Galos."
}

# Inicializa o menu principal
func _ready() -> void:
	informacao.visible = false
	atualiza_dinheiro()

# Atualiza o display do dinheiro atual
func atualiza_dinheiro() -> void:
	dinheiro.text = ("%.2f" % Dados.get_dinheiro())

# Callback do botão Rinha - inicia luta normal
func _on_Rinha_button_down() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	get_tree().change_scene("res://menus/SelecionarGalo.tscn")

# Callback do botão Aviário - vai para gerenciamento de galos
func _on_Aviario_button_down() -> void:
	get_tree().change_scene("res://menus/Aviario.tscn")

# Callback do botão Comprar - vai para a loja
func _on_Comprar_button_down() -> void:
	get_tree().change_scene("res://menus/Loja.tscn")

# Callback do botão Rei dos Galos - inicia campeonato
func _on_Mestre_button_down() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.reseta_campeao()
	get_tree().change_scene("res://menus/SelecionarGalo.tscn")

# Callbacks de mouse hover para mostrar descrições
func _on_Aviario_mouse_entered() -> void:
	descricao.text = DESCRICOES.aviario

func _on_Comprar_mouse_entered() -> void:
	descricao.text = DESCRICOES.comprar

func _on_Rinha_mouse_entered() -> void:
	descricao.text = DESCRICOES.rinha

func _on_Mestre_mouse_entered() -> void:
	descricao.text = DESCRICOES.mestre

# Callback para abrir links externos
# @param meta: URL ou caminho a ser aberto
func _on_RichTextLabel_meta_clicked(meta: String) -> void:
	OS.shell_open(meta)

# Callback do botão Fechar - fecha janela de informações
func _on_Fechar_button_down() -> void:
	informacao.visible = false

# Callback do botão Sobre - mostra informações do jogo
func _on_Sobre_button_down() -> void:
	informacao.visible = true
