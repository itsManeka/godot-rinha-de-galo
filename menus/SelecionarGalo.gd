extends Control

@onready var grid_galos: ScrollContainer = $GridGalos
@onready var painel_galo: Panel = $PainelGalo
@onready var dinheiro: Label = $Dinheiro
@onready var label_dinheiro: Label = $DinheiroLabel
@onready var botao_batalhar: Button = $Batalhar

var galo_selecionado : Galo = null

func _ready() -> void:
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.REI_DOS_GALOS:
		label_dinheiro.visible = false
		dinheiro.visible = false

	dinheiro.text = ("%.2f" % Dados.get_dinheiro())
	grid_galos.preenche(Dados.get_galos())

	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA:
		if Dados.get_dinheiro() < Balanceamento.padrao().entrada_rinha:
			botao_batalhar.disabled = true

	GameState.publicar(PonteEstado.FASE_SELECAO)

func _on_GridGalos_selecionou(galo: Galo) -> void:
	galo_selecionado = galo
	painel_galo.preenche(galo)
	GameState.selecionou_galo(galo.get_raca())

func _on_Batalhar_button_down() -> void:
	Global.set_galo_selecionado(galo_selecionado)
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA:
		cobra_entrada()
		get_tree().change_scene_to_file("res://Ringue.tscn")
	else:
		get_tree().change_scene_to_file("res://menus/ReiDosGalos.tscn")

func cobra_entrada() -> void:
	Dados.deduz_dinheiro(Balanceamento.padrao().entrada_rinha)

func _on_Voltar_button_down() -> void:
	get_tree().change_scene_to_file("res://menus/MenuIniciar.tscn")
