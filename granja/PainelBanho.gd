class_name PainelBanho
extends Panel

## Ficha do banho de areia, no padrao da ficha do terreiro: os Galos em retrato (tocar escolhe), a Conexao do escolhido
## e um botao para por no banho ou tirar. So mostra: quem decide e o `Dados`, quem reage e a `Granja`.

signal descansar_pedido(galo: Galo)
signal levantar_pedido(galo: Galo)
signal fechar_pedido

const TAMANHO: Vector2 = Vector2(400.0, 200.0)
const LADO_RETRATO: float = 46.0
const ROTULO_DESCANSAR: String = "Descansar"
const ROTULO_LEVANTAR: String = "Levantar"
const TEXTO_REGRA: String = "Cada dia descansando dá +1 de Conexão. O banho tira o cansaço."
const TEXTO_PODE_LUTAR: String = "No banho ele não trabalha na granja, mas pode lutar."

var escolhido: Galo = null
var rotulo_conexao: Label = null
var rotulo_estado: Label = null
var botao_acao: Button = null
var botao_fechar: Button = null
## Retratos na ordem do plantel.
var retratos: Array[Button] = []

var _fileira: HBoxContainer = null
var _galos: Array[Galo] = []


func _init() -> void:
	name = "PainelBanho"
	size = TAMANHO


func _ready() -> void:
	var nome: Label = PecasUI.rotulo_placa(self, "Banho de areia", Rect2(10.0, 8.0, 200.0, 24.0))
	nome.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	botao_fechar = PecasUI.botao(self, "", Rect2(354.0, 4.0, 42.0, 42.0))
	botao_fechar.name = "Fechar"
	botao_fechar.icon = load(PainelEstrutura.ICONE_FECHAR) as Texture2D
	botao_fechar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	botao_fechar.pressed.connect(func() -> void: fechar_pedido.emit())
	PecasUI.rotulo_placa(self, TEXTO_REGRA, Rect2(12.0, 32.0, 340.0, 14.0))
	var rolagem: ScrollContainer = ScrollContainer.new()
	rolagem.name = "Galos"
	rolagem.position = Vector2(10.0, 52.0)
	rolagem.size = Vector2(380.0, 50.0)
	rolagem.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rolagem)
	_fileira = HBoxContainer.new()
	_fileira.add_theme_constant_override("separation", 6)
	rolagem.add_child(_fileira)
	rotulo_conexao = PecasUI.rotulo_placa(self, "", Rect2(12.0, 110.0, 376.0, 14.0))
	rotulo_estado = PecasUI.rotulo_placa(self, "", Rect2(12.0, 128.0, 376.0, 14.0))
	botao_acao = PecasUI.botao(self, ROTULO_DESCANSAR, Rect2(100.0, 150.0, 200.0, 42.0), true)
	botao_acao.name = "Acao"
	PecasUI.texto_escuro(botao_acao)
	botao_acao.pressed.connect(_ao_agir)


## Reescreve a ficha com o plantel e o estado atuais.
func atualizar() -> void:
	_galos = Dados.get_galos()
	if not _galos.has(escolhido):
		escolhido = _galos[0] if not _galos.is_empty() else null
		for galo: Galo in _galos:
			if galo.no_banho():
				escolhido = galo
	_refaz_retratos()
	if escolhido == null:
		botao_acao.disabled = true
		return
	rotulo_conexao.text = "%s: Conexão %d, %s (%d pontos)" % [
		escolhido.get_raca(), escolhido.nivel_de_conexao(), Conexao.nome(escolhido.nivel_de_conexao()), escolhido.conexao
	]
	if escolhido.no_banho():
		rotulo_estado.text = TEXTO_PODE_LUTAR
		botao_acao.text = ROTULO_LEVANTAR
		botao_acao.disabled = false
		return
	var motivo: String = Dados.motivo_para_nao_descansar(escolhido)
	rotulo_estado.text = TEXTO_PODE_LUTAR if motivo == "" else motivo
	botao_acao.text = ROTULO_DESCANSAR
	botao_acao.disabled = motivo != ""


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
			botao.pressed.connect(_escolher.bind(i))
			_fileira.add_child(botao)
			retratos.append(botao)
	for i: int in retratos.size():
		var galo: Galo = _galos[i]
		var botao: Button = retratos[i]
		botao.icon = PainelLote.retrato_de(galo)
		botao.expand_icon = botao.icon != null and botao.icon.get_width() > LADO_RETRATO + 2.0
		botao.tooltip_text = galo.get_raca()
		PainelTerreiro._moldura(botao, galo == escolhido)


func _escolher(indice: int) -> void:
	escolhido = _galos[indice]
	atualizar()


func _ao_agir() -> void:
	if escolhido == null:
		return
	if escolhido.no_banho():
		levantar_pedido.emit(escolhido)
	else:
		descansar_pedido.emit(escolhido)
