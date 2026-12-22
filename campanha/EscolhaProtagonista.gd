extends Control

## "Quem é você?": o jogador escolhe o protagonista (homem ou mulher) antes da introdução. A escolha vai para o save
## (`Dados.protagonista`) e decide o retrato de "VOCÊ" nas falas. Depois de escolher, a cena segue para as falas
## pendentes (o prólogo, preparado por `Global.cena_da_abertura`).

const TITULO: String = "Quem é você?"
const SUBTITULO: String = "Perdeu tudo no Tigrinho. Vai recomeçar com um galo."
const AREA_TITULO: Rect2 = Rect2(40.0, 14.0, 400.0, 22.0)
const AREA_SUBTITULO: Rect2 = Rect2(40.0, 38.0, 400.0, 14.0)
## Cartões das duas opções: [escolha, rótulo, retângulo].
const OPCOES: Array[Array] = [
	["m", "Ele", Rect2(96.0, 64.0, 128.0, 160.0)],
	["f", "Ela", Rect2(256.0, 64.0, 128.0, 160.0)],
]
const RETRATO: Vector2 = Vector2(96.0, 96.0)
const FUNDO: String = "fundo_rua_noite"

## Injetável no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()
## Botão de cada escolha, por "m"/"f".
var botoes: Dictionary = {}


func _ready() -> void:
	PecasUI.fundo(self, Color("17090a"))
	var cenario: TextureRect = PecasUI.imagem(
		self, load("res://assets/campanha/%s.png" % FUNDO) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0)
	)
	cenario.modulate = Color(0.55, 0.55, 0.6, 1.0)
	var titulo: Label = PecasUI.rotulo(self, TITULO, AREA_TITULO, HORIZONTAL_ALIGNMENT_CENTER)
	titulo.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	titulo.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	titulo.add_theme_constant_override("outline_size", 3)
	PecasUI.rotulo(self, SUBTITULO, AREA_SUBTITULO, HORIZONTAL_ALIGNMENT_CENTER)
	for opcao: Array in OPCOES:
		_monta_cartao(str(opcao[0]), str(opcao[1]), opcao[2] as Rect2)
	GameState.publicar(PonteEstado.FASE_DIALOGO)
	(botoes["m"] as Button).grab_focus.call_deferred()


func _monta_cartao(escolha: String, rotulo: String, area: Rect2) -> void:
	PecasUI.placa(self, area)
	var folha: Texture2D = load(Retratos.PASTA + Retratos.arquivo(Retratos.QUEM_JOGADOR, escolha) + ".png") as Texture2D
	PecasUI.imagem(
		self, Retratos.quadro(folha, 0), area.position + Vector2((area.size.x - RETRATO.x) / 2.0, 10.0), RETRATO
	)
	var botao: Button = PecasUI.botao(
		self, rotulo, Rect2(area.position.x + 16.0, area.end.y - 44.0, area.size.x - 32.0, 34.0), true
	)
	botao.name = "Escolha_" + escolha
	botao.pressed.connect(escolher.bind(escolha))
	botoes[escolha] = botao
	# O cartão inteiro escolhe, não só o botão
	var alvo: Button = PecasUI.alvo(self, Rect2(area.position, Vector2(area.size.x, area.size.y - 46.0)))
	alvo.focus_mode = Control.FOCUS_NONE
	alvo.pressed.connect(escolher.bind(escolha))


func escolher(escolha: String) -> void:
	Dados.escolhe_protagonista(escolha)
	var destino: String = Global.CENA_DIALOGO if not Global.falas_pendentes.is_empty() else Global.cena_apos_falas
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)
