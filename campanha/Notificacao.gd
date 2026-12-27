extends Control

## A oferta do tigrinho, depois de um Rei vencido: o celular vibra e a tela mostra a notificacao. So existe um botao
## que funciona: "Recusar". O botao de aceitar foge do dedo, encolhe e, na terceira tentativa, o Galo bica e ele some.
## Nao existe caminho de codigo para aceitar: o jogo e contra a aposta. Mostra `Global.oferta_pendente` ([texto da
## oferta, reacao do Galo]) e segue para `Global.cena_apos_oferta`.

const FUNDO: String = "res://assets/campanha/abertura_celular.png"
## Abaixo do valor do saldo da arte (termina em y 169); o fundo opaco esconde o "APOSTAR" inteiro.
const AREA_OFERTA: Rect2 = Rect2(8.0, 173.0, 464.0, 28.0)
## A tela de botao unico (fim da historia) mantem a oferta mais alta e translucida.
const AREA_OFERTA_UNICA: Rect2 = Rect2(8.0, 150.0, 464.0, 44.0)
const AREA_RECUSAR: Rect2 = Rect2(300.0, 206.0, 150.0, 46.0)
const AREA_ACEITAR: Rect2 = Rect2(30.0, 210.0, 130.0, 40.0)
## No topo, acima do titulo da arte.
const AREA_REACAO: Rect2 = Rect2(8.0, 4.0, 464.0, 16.0)
const ROTULO_RECUSAR: String = "Recusar"
const ROTULO_ACEITAR: String = "DOBRAR!"
## Tentativas de aceitar ate o Galo bicar o botao.
const TENTATIVAS: int = 3
## Para onde o botao foge, em ordem, e quanto encolhe a cada fuga.
const FUGAS: Array[Vector2] = [Vector2(364.0, 56.0), Vector2(16.0, 124.0)]
const ENCOLHE: float = 0.78
const REACAO_PADRAO: String = "O Galo bicou o botão. A oferta sumiu."
const REACOES_DE_FUGA: PackedStringArray = ["O botão escorregou.", "O botão fugiu de novo. O Galo está olhando."]

var botao_recusar: Button = null
var botao_aceitar: Button = null
var rotulo_oferta: Label = null
var rotulo_reacao: Label = null
var tentativas: int = 0
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()


func _ready() -> void:
	PecasUI.fundo(self, Color("17090a"))
	PecasUI.imagem(self, load(FUNDO) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0))
	var oferta: PackedStringArray = Global.oferta_pendente
	var unico: bool = Global.oferta_unico_botao != ""
	var area_oferta: Rect2 = AREA_OFERTA_UNICA if unico else AREA_OFERTA
	PecasUI.faixa(self, area_oferta.grow(2.0), Color(0.06, 0.02, 0.03, 0.88 if unico else 1.0))
	rotulo_oferta = PecasUI.rotulo(self, oferta[0] if oferta.size() > 0 else "", area_oferta, HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_oferta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_oferta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo_oferta.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	rotulo_reacao = PecasUI.rotulo(self, "", AREA_REACAO, HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_reacao.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	rotulo_reacao.visible = false
	botao_aceitar = PecasUI.botao(self, ROTULO_ACEITAR, AREA_ACEITAR)
	botao_aceitar.name = "Aceitar"
	botao_aceitar.focus_mode = Control.FOCUS_NONE
	botao_aceitar.button_down.connect(tentar_aceitar)
	botao_recusar = PecasUI.botao(self, ROTULO_RECUSAR, AREA_RECUSAR, true)
	botao_recusar.name = "Recusar"
	botao_recusar.pressed.connect(recusar)
	botao_recusar.grab_focus.call_deferred()
	# Fim da historia: nao ha oferta, so o botao de tirar o aplicativo, no meio da tela
	if Global.oferta_unico_botao != "":
		botao_aceitar.visible = false
		botao_aceitar.disabled = true
		botao_recusar.text = Global.oferta_unico_botao
		botao_recusar.position.x = roundf((PecasUI.QUADRO.x - botao_recusar.size.x) / 2.0)
	GameState.publicar(PonteEstado.FASE_DIALOGO)


## O jogador tentou aceitar: o botao foge e encolhe; na ultima tentativa o Galo bica e ele some. Nunca aceita.
func tentar_aceitar() -> void:
	tentativas += 1
	rotulo_reacao.visible = true
	if tentativas >= TENTATIVAS:
		var oferta: PackedStringArray = Global.oferta_pendente
		rotulo_reacao.text = oferta[1] if oferta.size() > 1 else REACAO_PADRAO
		botao_aceitar.visible = false
		botao_aceitar.disabled = true
		return
	rotulo_reacao.text = REACOES_DE_FUGA[mini(tentativas - 1, REACOES_DE_FUGA.size() - 1)]
	botao_aceitar.size = (botao_aceitar.size * ENCOLHE).round()
	botao_aceitar.position = FUGAS[(tentativas - 1) % FUGAS.size()]


func recusar() -> void:
	var destino: String = Global.cena_com_falas(
		Global.falas_apos_oferta, Global.cena_apos_oferta, Global.fundo_apos_oferta
	)
	Global.falas_apos_oferta = PackedStringArray()
	Global.oferta_pendente = PackedStringArray()
	Global.oferta_unico_botao = ""
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)
