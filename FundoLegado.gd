class_name FundoLegado
extends ColorRect

## `Fundo` das cenas de menu legadas (f851 T3): centraliza a raiz da cena no retangulo seguro (`LayoutLegado`) e cobre a area
## visivel inteira (sem barras: f851 T8). Filhos da raiz ficam com as mesmas coordenadas locais de antes.
## Sob a variante A (padrao) o menu tambem poe o raiz em `expand`/fracionario e o devolve ao sair; a janela que muda de
## tamanho refaz o layout.

var _usa_raiz: bool = false


func _ready() -> void:
	var janela: Window = get_tree().root
	_usa_raiz = MundoSubViewport.aplicar_raiz(janela, MundoSubViewport.variante_atual())
	janela.size_changed.connect(_ajustar)
	_ajustar()


func _exit_tree() -> void:
	var janela: Window = get_tree().root
	if janela.size_changed.is_connected(_ajustar):
		janela.size_changed.disconnect(_ajustar)
	MundoSubViewport.restaurar_raiz(janela, _usa_raiz)
	_usa_raiz = false


func _ajustar() -> void:
	var raiz: Control = get_parent() as Control
	if raiz != null:
		LayoutLegado.centralizar_menu(raiz)
	LayoutLegado.ajustar_fundo(self)
