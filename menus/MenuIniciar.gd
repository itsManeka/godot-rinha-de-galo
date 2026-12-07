extends Control

const COR_NORMAL: Color = Color(1, 1, 1, 1)
const COR_FOCO: Color = Color(1.3, 1.3, 1.3, 1)
const COR_APERTADO: Color = Color(0.7, 0.7, 0.7, 1)

@onready var dinheiro: Label = $Dinheiro
@onready var descricao: Label = $Descricao
@onready var informacao: Panel = $Infos

func _ready() -> void:
	informacao.visible = false
	dinheiro.text = ("%.2f" % Dados.get_dinheiro())
	for botao: TextureButton in botoes_modo():
		_liga_estados(botao)
	GameState.publicar(PonteEstado.FASE_MENU)

func botoes_modo() -> Array[TextureButton]:
	var botoes: Array[TextureButton] = []
	for nome_botao: String in ["Aviario", "Comprar", "Rinha", "Mestre"]:
		botoes.append($GridContainer.get_node(nome_botao) as TextureButton)
	return botoes

# Foco (teclado) e pressionado (toque/clique) do TextureButton: a textura e a mesma, o estado muda so o brilho
func _liga_estados(botao: TextureButton) -> void:
	botao.focus_entered.connect(_pinta.bind(botao, COR_FOCO))
	botao.focus_exited.connect(_pinta.bind(botao, COR_NORMAL))
	botao.button_down.connect(_pinta.bind(botao, COR_APERTADO))
	botao.button_up.connect(_pinta_solto.bind(botao))

func _pinta_solto(botao: TextureButton) -> void:
	_pinta(botao, COR_FOCO if botao.has_focus() else COR_NORMAL)

func _pinta(botao: TextureButton, cor: Color) -> void:
	botao.self_modulate = cor

func _on_Rinha_button_down() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	get_tree().change_scene_to_file("res://menus/SelecionarGalo.tscn")

func _on_Aviario_button_down() -> void:
	get_tree().change_scene_to_file("res://menus/Aviario.tscn")

func _on_Comprar_button_down() -> void:
	get_tree().change_scene_to_file("res://menus/Loja.tscn")

func _on_Mestre_button_down() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.reseta_campeao()
	get_tree().change_scene_to_file("res://menus/SelecionarGalo.tscn")

func _on_Aviario_mouse_entered() -> void:
	descricao.text = "Visualize e gerencie seus galos."

func _on_Comprar_mouse_entered() -> void:
	descricao.text = "Compre galos novos ou ração para aumentar o poder de seus galos."

func _on_Rinha_mouse_entered() -> void:
	descricao.text = texto_rinha()


func texto_rinha() -> String:
	var balanceamento: Balanceamento = Balanceamento.padrao()
	return (
		"Aposte R$%.2f e lute uma rinha com um galo aleatório. Ganhe %d%% das apostas se vencer e %d%% se terminar em empate."
		% [
			balanceamento.entrada_rinha,
			int(round(balanceamento.fator_vitoria * 100)),
			int(round(balanceamento.fator_empate * 100))
		]
	)

func _on_Mestre_mouse_entered() -> void:
	descricao.text = "Derrote os 5 campeões e seus galos especiais e seja o Rei dos Galos."

func _on_RichTextLabel_meta_clicked(meta: Variant) -> void:
	OS.shell_open(str(meta))

func _on_Fechar_button_down() -> void:
	informacao.visible = false

func _on_Sobre_button_down() -> void:
	informacao.visible = true
