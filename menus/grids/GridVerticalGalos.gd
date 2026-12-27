extends ScrollContainer

# Lista vertical de galos (f684 T4): cada item e tocavel (selecao) e a lista rola por arraste do dedo. O item consome o
# toque e avisa `arrastou`; o arraste move `scroll_vertical` e nunca chega a `pressed` do item (ver GaloPanel).

signal selecionou(galo: Galo)

var pre_painel_galo: PackedScene = preload("res://menus/grids/GaloPanel.tscn")

@onready var container: VBoxContainer = $VBoxContainer


## Luta com Galo obrigatorio: so ele fica disponivel (e ja selecionado); os outros ficam trancados.
func travar_fora(obrigatorio: Galo) -> void:
	for painel: Node in container.get_children():
		if painel.get_galo() != obrigatorio:
			painel.trancar()
			painel.set_selecionado(false)
	for painel: Node in container.get_children():
		if painel.get_galo() == obrigatorio:
			painel.seleciona()


func preenche(galos: Array) -> void:
	for galo: Galo in galos:
		var painel: Panel = pre_painel_galo.instantiate() as Panel
		painel.set_dados(galo)
		painel.connect("selecionou", Callable(self, "_on_selecionou_galo"))
		painel.connect("arrastou", Callable(self, "_on_arrastou_item"))
		container.add_child(painel)

	if container.get_child_count() > 0:
		container.get_child(0).seleciona()


func _on_selecionou_galo(galo: Galo) -> void:
	emit_signal("selecionou", galo)

	for panel in container.get_children():
		if panel.get_galo() != galo:
			panel.set_selecionado(false)


func _on_arrastou_item(relativo: Vector2) -> void:
	scroll_vertical -= roundi(relativo.y)
