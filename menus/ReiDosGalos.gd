extends Control

const CENA_MENU: String = "res://menus/MenuIniciar.tscn"

@onready var painel_galo: Panel = $PainelGalo
@onready var sprite_personagem: Sprite2D = $Personagem
@onready var sprite_galo: Sprite2D = $Galo
@onready var nome: Label = $Nome

var galo_inimigo : Galo = null
var campeao: int = -1

func _ready() -> void:
	# So leitura: o avanco do campeao ocorre antes de abrir esta cena (SelecionarGalo e Ringue)
	campeao = Global.get_campeao()
	galo_inimigo = Global.get_galo_campeao()
	Global.set_galo_inimigo(galo_inimigo)
	sprite_personagem.frame = campeao
	sprite_galo.texture = galo_inimigo.get_sprite()
	painel_galo.preenche(galo_inimigo)
	nome.text = Global.get_nome_campeao()
	MovimentoUI.entra_tela(painel_galo)
	GameState.publicar(PonteEstado.FASE_REI)

func _on_Lutar_button_down() -> void:
	get_tree().change_scene_to_file("res://Ringue.tscn")

# Voltar leva ao menu (D1); nao paga nem grava nada: o campeao ja avancou na Selecao, o proximo Mestre o reseta
func destino_voltar() -> String:
	return CENA_MENU

func _on_Voltar_button_down() -> void:
	get_tree().change_scene_to_file(destino_voltar())
