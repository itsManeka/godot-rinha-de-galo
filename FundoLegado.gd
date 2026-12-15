class_name FundoLegado
extends ColorRect

## `Fundo` das cenas de menu legadas (f851 T3): centraliza a raiz da cena no quadro (`LayoutLegado`) e cobre o quadro inteiro.
## Filhos da raiz ficam com as mesmas coordenadas locais de antes.


func _ready() -> void:
	var raiz: Control = get_parent() as Control
	if raiz != null:
		LayoutLegado.centralizar_menu(raiz)
	LayoutLegado.ajustar_fundo(self)
