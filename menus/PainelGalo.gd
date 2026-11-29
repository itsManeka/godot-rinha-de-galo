extends Panel

@onready var raca: Label = $VBoxContainer/Raca
@onready var tamanho: Label = $VBoxContainer/HBoxContainer/Coluna2/Tamanho
@onready var forca: Label = $VBoxContainer/HBoxContainer/Coluna2/Forca
@onready var velocidade: Label = $VBoxContainer/HBoxContainer/Coluna5/Velocidade
@onready var resistencia: Label = $VBoxContainer/HBoxContainer/Coluna5/Resistencia
@onready var descricao: RichTextLabel = $VBoxContainer/Descricao

func preenche(galo : Galo) -> void:
	raca.text = galo.get_raca()
	tamanho.text = str(galo.get_tamanho())
	forca.text = str(galo.get_forca())
	velocidade.text = str(galo.get_velocidade_maxima())
	resistencia.text = str(galo.get_resistencia())
	descricao.text = str(galo.get_descricao())
