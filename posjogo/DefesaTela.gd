extends Control

## Defesa do cinturao, no fliperama do Wendel: a fileira "escolha o rival" com os sete chefes. O da vez brilha, os
## vencidos ficam com a coroa (e aceitam revanche), os seguintes esperam na sombra. Embaixo, o que o chefe tinha e o
## truque a mais.

const FUNDO: String = "res://assets/campanha/fundo_vila.png"
const TEXTO_TITULO: String = "Defesa do cinturão"
const TEXTO_COROAS: String = "Coroas %d/%d"
const TEXTO_ANTES: String = "Truque de sempre: %s"
const TEXTO_NOVO: String = "Agora também: %s"
const TEXTO_TODAS: String = "Sete coroas. O cinturão não sai mais daqui."
const COR_NEON: Color = Color("5cf0f0")
const AREA_TITULO: Rect2 = Rect2(8.0, 6.0, 240.0, 30.0)
const AREA_PLACAR: Rect2 = Rect2(352.0, 8.0, 120.0, 26.0)
const CARTAZ: Vector2 = Vector2(62.0, 92.0)
const CARTAZ_X0: float = 11.0
const CARTAZ_PASSO: float = 66.0
const CARTAZ_Y: float = 46.0
const AREA_FICHA: Rect2 = Rect2(8.0, 146.0, 464.0, 72.0)
const AREA_VOLTAR: Rect2 = Rect2(8.0, 228.0, 84.0, 36.0)
const AREA_LUTAR: Rect2 = Rect2(356.0, 224.0, 116.0, 42.0)
const ESCURECIDO: Color = Color(0.06, 0.02, 0.12, 0.66)
const SILHUETA: Color = Color(0.0, 0.0, 0.0, 0.75)

## id do chefe -> o cartaz dele.
var cartazes: Dictionary = {}
var escolhido: String = ""
var botao_lutar: Button = null
var botao_voltar: Button = null
var rotulo_nome: Label = null
var rotulo_antes: Label = null
var rotulo_novo: Label = null
var rotulo_truque: Label = null
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()

var _moldura: Panel = null


func _ready() -> void:
	PecasUI.fundo(self)
	PecasUI.imagem(self, load(FUNDO) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0)).name = "Cenario"
	PecasUI.faixa(self, Rect2(-PecasUI.SOBRA_DO_CENARIO, 0.0, 720.0, 270.0), ESCURECIDO)
	var coroas: PackedStringArray = Dados.coroas()
	PecasUI.faixa(self, AREA_TITULO)
	var titulo: Label = PecasUI.rotulo(self, TEXTO_TITULO, AREA_TITULO, HORIZONTAL_ALIGNMENT_CENTER)
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	titulo.add_theme_color_override("font_color", COR_NEON)
	PecasUI.placa(self, AREA_PLACAR)
	var placar: Label = PecasUI.rotulo_placa(self, TEXTO_COROAS % [coroas.size(), PosJogo.COROAS.size()], AREA_PLACAR)
	placar.name = "Placar"
	placar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for i: int in PosJogo.COROAS.size():
		_monta_cartaz(PosJogo.COROAS[i], Vector2(CARTAZ_X0 + CARTAZ_PASSO * float(i), CARTAZ_Y), coroas)
	_moldura = PecasUI.placa(self, Rect2(Vector2.ZERO, CARTAZ + Vector2(4.0, 4.0)))
	_moldura.name = "Moldura"
	var borda: StyleBoxFlat = StyleBoxFlat.new()
	borda.draw_center = false
	borda.border_color = PecasUI.COR_DESTAQUE
	borda.set_border_width_all(2)
	borda.set_corner_radius_all(4)
	_moldura.add_theme_stylebox_override("panel", borda)
	_monta_ficha()
	botao_voltar = PecasUI.botao(self, "Voltar", AREA_VOLTAR)
	botao_voltar.name = "Voltar"
	botao_voltar.pressed.connect(func() -> void: _trocar(Global.CENA_CAMPANHA))
	botao_lutar = PecasUI.botao(self, "Lutar", AREA_LUTAR, true)
	botao_lutar.name = "Lutar"
	PecasUI.texto_escuro(botao_lutar)
	botao_lutar.pressed.connect(_ao_lutar)
	var da_vez: String = DefesaCinturao.da_vez(coroas)
	escolher(da_vez if da_vez != "" else PosJogo.COROAS[0])
	GameState.publicar(PonteEstado.FASE_CAMPANHA)
	botao_lutar.grab_focus.call_deferred()


func _monta_cartaz(id: String, canto: Vector2, coroas: PackedStringArray) -> void:
	var dados: Dictionary = DefesaCinturao.chefe(id)
	var luta: LutaPosJogo = DefesaCinturao.luta(id)
	var aberto: bool = DefesaCinturao.disponivel(id, coroas)
	PecasUI.faixa(self, Rect2(canto, CARTAZ), Color(0.23, 0.13, 0.3, 0.95) if aberto else Color(0.1, 0.07, 0.14, 0.9))
	var folha: Texture2D = Retratos.folha_do_adversario(luta.adversario)
	if folha != null:
		var retrato: TextureRect = PecasUI.imagem(
			self, Retratos.quadro(folha, 0), canto + Vector2(7.0, 30.0), Vector2(48.0, 48.0)
		)
		retrato.name = "Retrato_%s" % id
		if not aberto:
			retrato.modulate = SILHUETA
	# A coroa ainda por ganhar aparece em sombra
	var coroa: TextureRect = PecasUI.imagem(self, ArtePosJogo.coroa(id), canto + Vector2(15.0, 0.0))
	coroa.name = "Coroa_%s" % id
	if not coroas.has(id):
		coroa.modulate = SILHUETA
	if not aberto:
		PecasUI.icone(self, "cadeado", canto + Vector2(25.0, 48.0))
	PecasUI.rotulo(
		self, str(dados["curto"]), Rect2(canto + Vector2(0.0, 79.0), Vector2(CARTAZ.x, 13.0)), HORIZONTAL_ALIGNMENT_CENTER
	)
	var alvo: Button = PecasUI.alvo(self, Rect2(canto, CARTAZ))
	alvo.name = "Chefe_%s" % id
	alvo.pressed.connect(escolher.bind(id))
	cartazes[id] = alvo


func _monta_ficha() -> void:
	PecasUI.placa(self, AREA_FICHA)
	var x: float = AREA_FICHA.position.x + 10.0
	var y: float = AREA_FICHA.position.y
	rotulo_nome = PecasUI.rotulo_placa(self, "", Rect2(x, y + 6.0, 250.0, 22.0))
	rotulo_nome.name = "Nome"
	rotulo_nome.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	rotulo_truque = PecasUI.rotulo_placa(self, "", Rect2(x + 252.0, y + 10.0, 192.0, 14.0))
	rotulo_truque.name = "Truque"
	rotulo_truque.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo_truque.add_theme_color_override("font_color", PecasUI.COR_ALERTA)
	rotulo_antes = PecasUI.rotulo_placa(self, "", Rect2(x, y + 33.0, 444.0, 14.0))
	rotulo_antes.name = "Antes"
	rotulo_novo = PecasUI.rotulo_placa(self, "", Rect2(x, y + 50.0, 444.0, 14.0))
	rotulo_novo.name = "Novo"
	rotulo_novo.add_theme_color_override("font_color", PecasUI.COR_ALERTA)


## Mostra o chefe `id` na ficha; o trancado aparece, mas nao luta.
func escolher(id: String) -> void:
	var dados: Dictionary = DefesaCinturao.chefe(id)
	if dados.is_empty():
		return
	escolhido = id
	var coroas: PackedStringArray = Dados.coroas()
	var luta: LutaPosJogo = DefesaCinturao.luta(id)
	rotulo_nome.text = luta.adversario
	rotulo_truque.text = str(dados["nome"])
	rotulo_antes.text = TEXTO_ANTES % str(dados["antes"])
	rotulo_novo.text = TEXTO_NOVO % str(dados["novo"])
	if DefesaCinturao.da_vez(coroas) == "":
		rotulo_antes.text = TEXTO_TODAS
	botao_lutar.disabled = not DefesaCinturao.disponivel(id, coroas)
	_moldura.position = (cartazes[id] as Button).position - Vector2(2.0, 2.0)


func _ao_lutar() -> void:
	if escolhido == "" or not DefesaCinturao.disponivel(escolhido, Dados.coroas()):
		return
	_trocar(Global.cena_para_lutar(DefesaCinturao.luta(escolhido)))


func _trocar(destino: String) -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)
