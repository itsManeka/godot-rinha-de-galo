class_name PainelTerreiro
extends Panel

## Ficha do terreiro, na moldura do `PainelLote`: os Galos em retrato (tocar escolhe), um cartao por atributo com os
## graus em pontinhos (tocar escolhe) e o botao Treinar com o custo em milho e o tempo do proximo grau. So mostra: quem
## decide e o `Dados`, quem reage e a `Granja`.

signal treinar_pedido(galo: Galo, atributo: String)
signal fechar_pedido

const TAMANHO: Vector2 = Vector2(400.0, 236.0)
const LADO_RETRATO: float = 46.0
const CARTAO: Vector2 = Vector2(122.0, 70.0)
const CARTAO_Y: float = 103.0
const CARTAO_PASSO: float = 129.0
const PONTO: float = 11.0
const PONTO_PASSO: float = 13.0
const ROTULO_TREINAR: String = "Treinar"
const COR_PONTO_CHEIO: Color = Color("c9571b")
const COR_PONTO_VAZIO: Color = Color(0.149, 0.063, 0.047, 0.28)
## Grau que a Classe ainda nao libera.
const COR_PONTO_TRANCADO: Color = Color(0.149, 0.063, 0.047, 0.1)

var escolhido: Galo = null
var atributo: String = Treino.FORCA
var rotulo_classe: Label = null
var rotulo_linha: Label = null
var botao_treinar: Button = null
var botao_fechar: Button = null
## Retratos na ordem do plantel.
var retratos: Array[Button] = []
## Por atributo: {botao: Button, grau: Label, pontos: Array[ColorRect]}.
var cartoes: Dictionary = {}

var _fileira: HBoxContainer = null
var _galos: Array[Galo] = []
var _icone_milho: TextureRect = null


func _init() -> void:
	name = "PainelTerreiro"
	size = TAMANHO


func _ready() -> void:
	var nome: Label = PecasUI.rotulo_placa(self, "Terreiro", Rect2(10.0, 8.0, 130.0, 24.0))
	nome.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	rotulo_classe = PecasUI.rotulo_placa(self, "", Rect2(130.0, 14.0, 214.0, 14.0))
	botao_fechar = PecasUI.botao(self, "", Rect2(354.0, 4.0, 42.0, 42.0))
	botao_fechar.name = "Fechar"
	botao_fechar.icon = load(PainelEstrutura.ICONE_FECHAR) as Texture2D
	botao_fechar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	botao_fechar.pressed.connect(func() -> void: fechar_pedido.emit())
	var rolagem: ScrollContainer = ScrollContainer.new()
	rolagem.name = "Galos"
	rolagem.position = Vector2(10.0, 48.0)
	rolagem.size = Vector2(380.0, 50.0)
	rolagem.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rolagem)
	_fileira = HBoxContainer.new()
	_fileira.add_theme_constant_override("separation", 6)
	rolagem.add_child(_fileira)
	for i: int in Treino.ATRIBUTOS.size():
		_monta_cartao(Treino.ATRIBUTOS[i], 10.0 + CARTAO_PASSO * float(i))
	_icone_milho = PecasUI.icone(self, "milho", Vector2(12.0, 178.0))
	rotulo_linha = PecasUI.rotulo_placa(self, "", Rect2(28.0, 177.0, 362.0, 14.0))
	botao_treinar = PecasUI.botao(self, ROTULO_TREINAR, Rect2(100.0, 190.0, 200.0, 42.0), true)
	botao_treinar.name = "Treinar"
	botao_treinar.icon = ArteLotes.textura("tesouro_saco_milho")
	botao_treinar.expand_icon = true
	botao_treinar.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	PecasUI.texto_escuro(botao_treinar)
	botao_treinar.pressed.connect(_ao_treinar)


func _monta_cartao(qual: String, x: float) -> void:
	var botao: Button = Button.new()
	botao.name = "Cartao_" + qual
	botao.position = Vector2(x, CARTAO_Y)
	botao.size = CARTAO
	botao.pressed.connect(_escolher_atributo.bind(qual))
	add_child(botao)
	var titulo: Label = PecasUI.rotulo_placa(botao, str(Treino.NOMES[qual]), Rect2(0.0, 5.0, CARTAO.x, 14.0))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pontos: Array[ColorRect] = []
	var inicio: float = roundf((CARTAO.x - PONTO_PASSO * float(Treino.GRAU_MAXIMO) + PONTO_PASSO - PONTO) / 2.0)
	for i: int in Treino.GRAU_MAXIMO:
		var ponto: ColorRect = ColorRect.new()
		ponto.name = "Ponto%d" % i
		ponto.position = Vector2(inicio + PONTO_PASSO * float(i), 29.0)
		ponto.size = Vector2(PONTO, PONTO)
		ponto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		botao.add_child(ponto)
		pontos.append(ponto)
	var grau: Label = PecasUI.rotulo_placa(botao, "", Rect2(0.0, 50.0, CARTAO.x, 14.0))
	grau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartoes[qual] = {"botao": botao, "grau": grau, "pontos": pontos}


## Reescreve a ficha com o plantel e o estado atuais.
func atualizar() -> void:
	_galos = Dados.get_galos()
	if not _galos.has(escolhido):
		escolhido = _galos[0] if not _galos.is_empty() else null
	var agora: int = Dados.agora()
	var teto: int = Dados.grau_maximo_de_treino()
	rotulo_classe.text = "Classe %s: treina até o grau %d" % [Classe.NOMES[Dados.classe()], teto]
	_refaz_retratos()
	var em_treino: bool = escolhido != null and Treino.treinando(escolhido, agora)
	if em_treino:
		atributo = escolhido.treinando
	for qual: String in cartoes:
		_atualiza_cartao(qual, teto, em_treino)
	_atualiza_acao(agora, em_treino)


func _atualiza_cartao(qual: String, teto: int, em_treino: bool) -> void:
	var cartao: Dictionary = cartoes[qual]
	var atual: int = Treino.grau(escolhido, qual) if escolhido != null else 0
	var pontos: Array = cartao["pontos"]
	for i: int in pontos.size():
		var cor: Color = COR_PONTO_CHEIO if i < atual else (COR_PONTO_VAZIO if i < teto else COR_PONTO_TRANCADO)
		if em_treino and qual == atributo and i == atual:
			cor = PecasUI.COR_DESTAQUE
		(pontos[i] as ColorRect).color = cor
	(cartao["grau"] as Label).text = "grau %d  (+%d%%)" % [atual, roundi(Treino.BONUS_POR_GRAU * 100.0) * atual]
	var botao: Button = cartao["botao"]
	_moldura(botao, qual == atributo)
	botao.disabled = em_treino


func _atualiza_acao(agora: int, em_treino: bool) -> void:
	if escolhido == null:
		botao_treinar.disabled = true
		return
	if em_treino:
		rotulo_linha.text = "Treinando %s: falta %s. Ele ainda pode lutar." % [
			str(Treino.NOMES[atributo]).to_lower(), ArteLotes.texto_do_tempo(Treino.restam(escolhido, agora))
		]
		botao_treinar.text = "Treinando"
		botao_treinar.disabled = true
		_icone_milho.visible = false
		rotulo_linha.position.x = 12.0
		return
	_icone_milho.visible = true
	rotulo_linha.position.x = 28.0
	var motivo: String = Dados.motivo_para_nao_treinar(escolhido, atributo)
	var atual: int = Treino.grau(escolhido, atributo)
	if atual >= Treino.GRAU_MAXIMO or atual >= Dados.grau_maximo_de_treino():
		rotulo_linha.text = motivo
	else:
		rotulo_linha.text = "Grau %d: %d de milho, %s.%s" % [
			atual + 1, Treino.custo(atual), ArteLotes.texto_do_tempo(Dados.segundos_de_treino(escolhido, atributo)),
			"" if motivo == "" else " " + motivo
		]
	botao_treinar.text = ROTULO_TREINAR
	botao_treinar.disabled = motivo != ""


func _refaz_retratos() -> void:
	if retratos.size() != _galos.size():
		for antigo: Button in retratos:
			_fileira.remove_child(antigo)
			antigo.queue_free()
		retratos.clear()
		for i: int in _galos.size():
			var botao: Button = Button.new()
			botao.name = "Retrato%d" % i
			botao.custom_minimum_size = Vector2(LADO_RETRATO, LADO_RETRATO)
			botao.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			botao.pressed.connect(_escolher_galo.bind(i))
			_fileira.add_child(botao)
			retratos.append(botao)
	for i: int in retratos.size():
		var galo: Galo = _galos[i]
		var botao: Button = retratos[i]
		botao.icon = PainelLote.retrato_de(galo)
		botao.expand_icon = botao.icon != null and botao.icon.get_width() > LADO_RETRATO + 2.0
		botao.tooltip_text = galo.get_raca()
		_moldura(botao, galo == escolhido)


static func _moldura(botao: Button, marcado: bool) -> void:
	var caixa: StyleBoxFlat = StyleBoxFlat.new()
	caixa.bg_color = Color(0.95, 0.71, 0.2, 0.35) if marcado else Color(0.55, 0.36, 0.18, 0.12)
	caixa.border_color = Color("c9571b") if marcado else PecasUI.COR_CONTORNO
	caixa.set_border_width_all(3 if marcado else 1)
	caixa.set_corner_radius_all(4)
	for estado: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		botao.add_theme_stylebox_override(estado, caixa)


func _escolher_galo(indice: int) -> void:
	escolhido = _galos[indice]
	atualizar()


func _escolher_atributo(qual: String) -> void:
	atributo = qual
	atualizar()


func _ao_treinar() -> void:
	treinar_pedido.emit(escolhido, atributo)
