extends Control

@onready var grid_galos: ScrollContainer = $GridGalos
@onready var painel_galo: Panel = $PainelGalo
@onready var quantidade_racao: Label = $Quantidade

var galo_selecionado : Galo = null

func _ready() -> void:
	grid_galos.preenche(Dados.get_galos())
	atualiza_quantidade_racao()

func _on_GridGalos_selecionou(galo: Galo) -> void:
	galo_selecionado = galo
	painel_galo.preenche(galo)

func _on_TextureButton_button_down() -> void:
	get_tree().change_scene_to_file("res://menus/MenuIniciar.tscn")

func _on_Melhorar_button_down() -> void:
	if Dados.get_qtd_racao() > 0:
		Dados.deduz_racao()
		galo_selecionado.aplica_racao()
		Dados.salva()
		atualiza_quantidade_racao()
		painel_galo.preenche(galo_selecionado)

func atualiza_quantidade_racao() -> void:
	quantidade_racao.text = "Quantidade: " + str(Dados.get_qtd_racao())
