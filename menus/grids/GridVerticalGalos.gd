extends ScrollContainer

signal selecionou(galo: Galo)

var pre_painel_galo: PackedScene = preload("res://menus/grids/GaloPanel.tscn")

@onready var container: VBoxContainer = $VBoxContainer

func preenche(galos: Array) -> void:
	for galo: Galo in galos:
		var painel: Panel = pre_painel_galo.instantiate() as Panel
		painel.set_dados(galo)
		painel.connect("selecionou", Callable(self, "_on_selecionou_galo"))
		container.add_child(painel)

	container.get_child(0).seleciona()

func _on_selecionou_galo(galo: Galo) -> void:
	emit_signal("selecionou", galo)

	for panel in container.get_children():
		if panel.get_galo() != galo:
			panel.set_selecionado(false)
