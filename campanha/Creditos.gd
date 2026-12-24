extends Control

## Creditos curtos do fim da historia: o nome do jogo e quem fez, sobre o amanhecer. Um botao segue para as falas depois
## dos creditos (`Global.falas_apos_creditos`) e delas para `Global.cena_apos_creditos`.

const FUNDO: String = "res://assets/campanha/fundo_amanhecer.png"
const TITULO: String = "Super Galo Fighter Alpha Zero"
const AUTOR: String = "um jogo de itsManeka"
const ROTULO_CONTINUAR: String = "Continuar"
const FUNDO_DAS_FALAS: String = "granja_noite"
## Alta o bastante para o Galo no caixote aparecer por inteiro abaixo da placa.
const AREA_PLACA: Rect2 = Rect2(60.0, 16.0, 360.0, 68.0)
const AREA_TITULO: Rect2 = Rect2(60.0, 26.0, 360.0, 24.0)
const AREA_AUTOR: Rect2 = Rect2(60.0, 58.0, 360.0, 16.0)
const AREA_CONTINUAR: Rect2 = Rect2(165.0, 204.0, 150.0, 46.0)

var rotulo_titulo: Label = null
var rotulo_autor: Label = null
var botao_continuar: Button = null
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()


func _ready() -> void:
	PecasUI.fundo(self, Color("17090a"))
	PecasUI.imagem(self, load(FUNDO) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0))
	PecasUI.faixa(self, AREA_PLACA, Color(0.06, 0.02, 0.03, 0.88))
	rotulo_titulo = PecasUI.rotulo(self, TITULO, AREA_TITULO, HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_titulo.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	rotulo_titulo.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	rotulo_autor = PecasUI.rotulo(self, AUTOR, AREA_AUTOR, HORIZONTAL_ALIGNMENT_CENTER)
	botao_continuar = PecasUI.botao(self, ROTULO_CONTINUAR, AREA_CONTINUAR, true)
	botao_continuar.name = "Continuar"
	PecasUI.texto_escuro(botao_continuar)
	botao_continuar.pressed.connect(continuar)
	botao_continuar.grab_focus.call_deferred()
	GameState.publicar(PonteEstado.FASE_DIALOGO)


func continuar() -> void:
	var destino: String = Global.cena_com_falas(
		Global.falas_apos_creditos, Global.cena_apos_creditos, FUNDO_DAS_FALAS
	)
	Global.falas_apos_creditos = PackedStringArray()
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)
