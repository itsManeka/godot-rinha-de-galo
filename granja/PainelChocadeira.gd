class_name PainelChocadeira
extends Panel

## Painel da chocadeira da granja: um ovo por vez, em tempo real. Vazia, lista os ovos guardados (um botao por ovo);
## chocando, mostra quanto falta; pronta, oferece recolher o Galo. So mostra: quem decide e a `Granja`.

signal chocar_pedido(indice: int)
signal recolher_pedido
signal fechar_pedido

const TAMANHO: Vector2 = Vector2(236.0, 194.0)
const ICONE_FECHAR: String = "res://assets/ui/icone-fechar.png"
const PASTA_ICONES: String = "res://assets/granja/"
## Quantos ovos guardados cabem na lista (os demais esperam a vez).
const MAX_NA_LISTA: int = 3
const TEXTO_VAZIA: String = "Vazia. Escolha um ovo para chocar."
const TEXTO_SEM_OVO: String = "Vazia. Você não tem ovo guardado: chefe vencido entrega um."
const TEXTO_PRONTO: String = "O ovo rachou!"
const TEXTO_PLANTEL_CHEIO: String = "Plantel cheio: aumente o poleiro. O ovo espera."
const ROTULO_RECOLHER: String = "Recolher"

var rotulo_estado: Label = null
var rotulo_tempo: Label = null
var rotulo_motivo: Label = null
var botao_fechar: Button = null
var botao_recolher: Button = null
var botoes_de_ovo: Array[Button] = []

var _lista: Control = null
var _icone: TextureRect = null


func _init() -> void:
	name = "PainelChocadeira"
	size = TAMANHO


func _ready() -> void:
	var titulo: Label = PecasUI.rotulo_placa(self, "Chocadeira", Rect2(10.0, 8.0, 180.0, 24.0))
	titulo.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	botao_fechar = PecasUI.botao(self, "", Rect2(196.0, 6.0, 34.0, 34.0))
	botao_fechar.name = "Fechar"
	botao_fechar.icon = load(ICONE_FECHAR) as Texture2D
	botao_fechar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	botao_fechar.expand_icon = false
	botao_fechar.pressed.connect(func() -> void: fechar_pedido.emit())
	_icone = PecasUI.imagem(self, null, Vector2(6.0, 34.0), Vector2(32.0, 32.0))
	rotulo_estado = PecasUI.rotulo_placa(self, "", Rect2(42.0, 36.0, 184.0, 28.0), true)
	rotulo_tempo = PecasUI.rotulo_placa(self, "", Rect2(10.0, 68.0, 216.0, 14.0))
	rotulo_motivo = PecasUI.rotulo_placa(self, "", Rect2(10.0, 126.0, 216.0, 14.0))
	rotulo_motivo.add_theme_color_override("font_color", PecasUI.COR_ALERTA)
	_lista = Control.new()
	_lista.name = "Lista"
	add_child(_lista)
	botao_recolher = PecasUI.botao(self, ROTULO_RECOLHER, Rect2(10.0, 146.0, 216.0, 42.0), true)
	botao_recolher.name = "Recolher"
	botao_recolher.pressed.connect(func() -> void: recolher_pedido.emit())


## "2 h 05 min", "12 min", "40 s".
static func texto_do_tempo(segundos: int) -> String:
	if segundos >= 3600:
		return "%d h %02d min" % [segundos / 3600, (segundos % 3600) / 60]
	if segundos >= 60:
		return "%d min" % ceili(float(segundos) / 60.0)
	return "%d s" % maxi(segundos, 0)


## Arquivo do icone do ovo `id` (sem pasta).
static func icone_do_ovo(id: String) -> String:
	if id == Ovos.MISTERIOSO:
		return "ovo_misterioso.png"
	if id.begins_with(Ovos.PREFIXO_CHEFE):
		return "ovo_chefe.png"
	return "ovo_comum.png"


static func textura_do_ovo(id: String) -> Texture2D:
	var caminho: String = PASTA_ICONES + icone_do_ovo(id)
	return load(caminho) as Texture2D if ResourceLoader.exists(caminho) else null


## Reescreve o painel: `estado` da granja, ovos guardados, relogio e se o plantel esta cheio.
func atualizar(estado: Dictionary, ovos: PackedStringArray, agora: int, plantel_cheio: bool) -> void:
	var chocando: String = GranjaRegras.chocando(estado)
	var pronto: bool = GranjaRegras.ovo_pronto(estado, agora)
	_icone.texture = textura_do_ovo(chocando) if chocando != "" else null
	rotulo_motivo.text = ""
	rotulo_tempo.text = ""
	botao_recolher.visible = pronto
	botao_recolher.disabled = plantel_cheio
	if pronto:
		rotulo_estado.text = "%s\n%s" % [Ovos.nome(chocando), TEXTO_PRONTO]
		if plantel_cheio:
			rotulo_motivo.text = TEXTO_PLANTEL_CHEIO
	elif chocando != "":
		rotulo_estado.text = "Chocando: %s" % Ovos.nome(chocando)
		rotulo_tempo.text = "Falta %s." % texto_do_tempo(GranjaRegras.segundos_para_chocar(estado, agora))
	else:
		rotulo_estado.text = TEXTO_SEM_OVO if ovos.is_empty() else TEXTO_VAZIA
	_refaz_lista(ovos if chocando == "" else PackedStringArray())


func _refaz_lista(ovos: PackedStringArray) -> void:
	if ovos.size() == botoes_de_ovo.size() or (ovos.size() > MAX_NA_LISTA and botoes_de_ovo.size() == MAX_NA_LISTA):
		return
	for botao: Button in botoes_de_ovo:
		botao.queue_free()
	botoes_de_ovo.clear()
	for i: int in mini(ovos.size(), MAX_NA_LISTA):
		var texto: String = "%s (%s)" % [Ovos.nome(ovos[i]), texto_do_tempo(Ovos.segundos(ovos[i]))]
		var botao: Button = PecasUI.botao(_lista, texto, Rect2(10.0, 70.0 + 38.0 * float(i), 216.0, 36.0), i == 0)
		botao.name = "Ovo%d" % i
		botao.icon = textura_do_ovo(ovos[i])
		botao.pressed.connect(func() -> void: chocar_pedido.emit(i))
		botoes_de_ovo.append(botao)
