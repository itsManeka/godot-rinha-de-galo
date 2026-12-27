class_name LeituraLuta
extends Node2D

## O que a luta diz ao jogador em cima dos galos: a barra de carga do golpe forte (enche enquanto o golpe carrega e
## pisca quando está cheia), a tontura que cada acerto somou ("+12%", "FORTE! +30%"), a esquiva que funcionou e o
## aviso de falta de fôlego. A placa do HUD mostra o estado; aqui aparece o efeito de cada ação, onde o olho já está.

const COR_CONTORNO: Color = Color("26100c")
const COR_CARGA: Color = Color("ffd23a")
const COR_CARGA_CHEIA: Color = Color("fffdf5")
const COR_TRILHO: Color = Color(0.15, 0.06, 0.05, 0.85)
const COR_ESQUIVA: Color = Color("7fd8ff")
const COR_AVISO: Color = Color("ff8a70")
const TEXTO_ESQUIVA: String = "ESQUIVOU!"
const TEXTO_SEM_FOLEGO: String = "SEM FÔLEGO"
const TEXTO_FORTE: String = "FORTE!"
const TEXTO_PEGOU: String = "PEGOU!"
## Marca do Dom Barba de Mestre sobre o rival que comeca a carregar.
const TEXTO_BARBA: String = "!"
const ALTURA_BARBA: float = 46.0
## Px na tela, do pé à barra de carga e ao texto, para um galo de porte 1.
## Negativo = abaixo do pé: em cima do galo ficam a marca "VOCÊ" e as estrelas.
const ALTURA_CARGA: float = -8.0
## Perto do galo que apanhou. Não garante distância da marca "VOCÊ": com os galos colados os dois ainda se cruzam, e
## é a marca que cede a vez (`MarcaJogador`).
const ALTURA_TEXTO: float = 50.0
## Grupo dos textos curtos de `soltar_texto`, que a marca consulta.
const GRUPO_TEXTO: StringName = &"texto_de_golpe"
const BARRA: Vector2 = Vector2(24.0, 4.0)
const TEXTO_SUBIDA: float = 16.0
const TEXTO_DURACAO: float = 1.1
const TAMANHO_FONTE: int = 10
const TAMANHO_FONTE_FORTE: int = 14
const TAMANHO_FONTE_FAIXA: int = 16
## Altura da faixa de aviso (abaixo do relogio) e quanto ela fica na tela.
const FAIXA_Y: float = 30.0
const FAIXA_DURACAO: float = 1.6
## Largura maxima da faixa: mais que isso ela passa por baixo dos botoes de toque e quebra em duas linhas.
const FAIXA_LARGURA_MAXIMA: float = 210.0
const FAIXA_SUBIDA_DE_DUAS_LINHAS: float = 16.0
const COR_ACERTO: Color = Color("fffdf5")
## Intervalo mínimo entre dois avisos de falta de fôlego (o sinal repete enquanto o botão fica apertado).
const INTERVALO_AVISO: float = 1.0
const PISCA_RITMO: float = 12.0
const PROFUNDIDADE: int = 998
const DICA_TECLADO: String = "Espaço: bicada (segure: golpe forte)   X ou Shift: esquiva"
## Tecla do Canto (ação `canto`, E): so entra na legenda quando o galo do jogador tem Garra.
const DICA_CANTO: String = "   E: canto"
const DICA_DURACAO: float = 6.0

var lutadores: Array[Lutador] = []
var jogador: Lutador = null
## Tontura de cada galo no quadro anterior, por id: o acerto mostra a diferença.
var _tontura_vista: Dictionary = {}
var _aviso_resta: float = 0.0
var _tempo: float = 0.0


## Texto do acerto: quanto de tontura o golpe somou; o golpe carregado vem com "FORTE!".
static func texto_do_acerto(ganho: float, pesado: bool) -> String:
	var numero: String = "+%d%%" % maxi(roundi(ganho), 1)
	return "%s %s" % [TEXTO_FORTE, numero] if pesado else numero


## A carga cheia pisca entre a cor cheia e a cor da carga; antes disso é sempre a cor da carga.
static func cor_da_carga(fracao: float, tempo: float) -> Color:
	if fracao < 1.0:
		return COR_CARGA
	return COR_CARGA_CHEIA if int(tempo * PISCA_RITMO) % 2 == 0 else COR_CARGA


var _faixa: Label = null
## Topo da faixa de aviso: desce quando o medidor da torcida ocupa o lugar de sempre.
var faixa_y: float = FAIXA_Y

func ligar(galo_jogador: Lutador, galo_adversario: Lutador) -> void:
	jogador = galo_jogador
	lutadores = [galo_jogador, galo_adversario]
	z_index = PROFUNDIDADE
	for galo: Lutador in lutadores:
		_tontura_vista[galo.get_instance_id()] = galo.tontura
		galo.golpe_acertou.connect(_ao_acertar)
		galo.esquivou_de_golpe.connect(_ao_esquivar.bind(galo))
	jogador.faltou_folego.connect(_ao_faltar_folego)


func _process(delta: float) -> void:
	_tempo += delta
	_aviso_resta = maxf(_aviso_resta - delta, 0.0)
	for galo: Lutador in lutadores:
		_tontura_vista[galo.get_instance_id()] = galo.tontura
	queue_redraw()


func _draw() -> void:
	for galo: Lutador in lutadores:
		if galo.terminou or galo.estado != Lutador.Estado.CARREGANDO:
			continue
		var fracao: float = galo.fracao_carga()
		var canto: Vector2 = (_acima(galo, ALTURA_CARGA) - Vector2(BARRA.x / 2.0, 0.0)).round()
		draw_rect(Rect2(canto - Vector2.ONE, BARRA + Vector2(2.0, 2.0)), COR_CONTORNO)
		draw_rect(Rect2(canto, BARRA), COR_TRILHO)
		draw_rect(Rect2(canto, Vector2(roundf(BARRA.x * fracao), BARRA.y)), cor_da_carga(fracao, _tempo))
		if galo != jogador and jogador.valor_do_dom(Dom.ANTECIPA_CARREGADO) > 0.0:
			var marca: Vector2 = (_acima(galo, ALTURA_BARBA) - Vector2(3.0, 0.0)).round()
			draw_string_outline(
				ThemeDB.fallback_font, marca, TEXTO_BARBA, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TAMANHO_FONTE_FAIXA, 4, COR_CONTORNO
			)
			draw_string(
				ThemeDB.fallback_font, marca, TEXTO_BARBA, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TAMANHO_FONTE_FAIXA, COR_AVISO
			)


func _ao_acertar(alvo: Lutador, pesado: bool, _empurrao: float) -> void:
	var antes: float = float(_tontura_vista.get(alvo.get_instance_id(), 0.0))
	# Claro sobre a terra do ringue; o golpe forte vem maior e na cor da carga
	var texto: String = texto_do_acerto(alvo.tontura - antes, pesado)
	# No escuro (ou sem cabeca) o acerto aparece, mas nao quanto ele somou
	if alvo != jogador and alvo.tontura_oculta():
		texto = TEXTO_FORTE if pesado else TEXTO_PEGOU
	var rotulo: Label = soltar_texto(texto, alvo, COR_CARGA if pesado else COR_ACERTO)
	if rotulo != null and pesado:
		rotulo.add_theme_font_size_override("font_size", TAMANHO_FONTE_FORTE)
		rotulo.size = rotulo.get_combined_minimum_size()
		rotulo.position.x = roundf(_acima(alvo, ALTURA_TEXTO).x - rotulo.size.x / 2.0)
	_tontura_vista[alvo.get_instance_id()] = alvo.tontura


func _ao_esquivar(galo: Lutador) -> void:
	soltar_texto(TEXTO_ESQUIVA, galo, COR_ESQUIVA)


func _ao_faltar_folego() -> void:
	if _aviso_resta > 0.0:
		return
	_aviso_resta = INTERVALO_AVISO
	soltar_texto(TEXTO_SEM_FOLEGO, jogador, COR_AVISO)


## Texto curto que nasce sobre o galo, sobe e some. Sem visual (`Lutador.sem_visual`), nada é criado.
func soltar_texto(texto: String, galo: Lutador, cor: Color) -> Label:
	if Lutador.sem_visual or not is_inside_tree():
		return null
	var rotulo: Label = Label.new()
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", TAMANHO_FONTE)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_color_override("font_outline_color", COR_CONTORNO)
	rotulo.add_theme_constant_override("outline_size", 3)
	rotulo.add_to_group(GRUPO_TEXTO)
	add_child(rotulo)
	var tamanho: Vector2 = rotulo.get_combined_minimum_size()
	rotulo.size = tamanho
	rotulo.position = (_acima(galo, ALTURA_TEXTO) - Vector2(tamanho.x / 2.0, tamanho.y)).round()
	var animacao: Tween = rotulo.create_tween()
	animacao.tween_property(rotulo, "position:y", rotulo.position.y - TEXTO_SUBIDA, TEXTO_DURACAO)
	animacao.parallel().tween_property(rotulo, "modulate:a", 0.0, TEXTO_DURACAO * 0.4).set_delay(TEXTO_DURACAO * 0.6)
	animacao.tween_callback(rotulo.queue_free)
	return rotulo


## Aviso grande no alto do ringue (truque do chefe, regra da fase): nao disputa lugar com os textos dos galos.
func faixa(texto: String, cor: Color = COR_CARGA, segura: float = FAIXA_DURACAO) -> Label:
	if Lutador.sem_visual or not is_inside_tree():
		return null
	if _faixa != null and is_instance_valid(_faixa):
		_faixa.queue_free()
	var rotulo: Label = Label.new()
	rotulo.name = "Faixa"
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", TAMANHO_FONTE_FAIXA)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_color_override("font_outline_color", COR_CONTORNO)
	rotulo.add_theme_constant_override("outline_size", 4)
	add_child(rotulo)
	var tamanho: Vector2 = rotulo.get_combined_minimum_size()
	rotulo.size = tamanho
	var subida: float = 0.0
	if tamanho.x > FAIXA_LARGURA_MAXIMA:
		# Duas linhas sobem (sem passar da altura de quem nao tem medidor no alto) para nao cobrir o "VOCE" do galo
		subida = clampf(faixa_y - FAIXA_Y, 0.0, FAIXA_SUBIDA_DE_DUAS_LINHAS)
		rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rotulo.add_theme_constant_override("line_spacing", -4)
		rotulo.size = Vector2(FAIXA_LARGURA_MAXIMA, tamanho.y)
		var linhas: int = rotulo.get_line_count()
		var entre_linhas: int = rotulo.get_theme_constant("line_spacing")
		tamanho = Vector2(FAIXA_LARGURA_MAXIMA, linhas * rotulo.get_line_height() + (linhas - 1) * entre_linhas)
		rotulo.size = tamanho
	rotulo.position = Vector2(GeometriaRingue.centro().x - tamanho.x / 2.0, faixa_y - subida).round()
	rotulo.pivot_offset = tamanho / 2.0
	rotulo.scale = Vector2(1.4, 1.4)
	var animacao: Tween = rotulo.create_tween()
	animacao.tween_property(rotulo, "scale", Vector2.ONE, 0.18)
	animacao.tween_interval(segura)
	animacao.tween_property(rotulo, "modulate:a", 0.0, 0.4)
	animacao.tween_callback(rotulo.queue_free)
	_faixa = rotulo
	return rotulo


## Tira a faixa de aviso da tela (outro aviso vai ocupar o lugar).
func esconder_faixa() -> void:
	if _faixa != null and is_instance_valid(_faixa):
		_faixa.visible = false


func _acima(galo: Lutador, altura: float) -> Vector2:
	var pe: Vector2 = GeometriaRingue.plano_para_tela(galo.global_position)
	return pe - Vector2(0.0, altura * galo.tamanho)


## Texto da legenda do teclado: a Garra cheia acrescenta a tecla do Canto.
static func texto_da_dica(com_canto: bool) -> String:
	return DICA_TECLADO + (DICA_CANTO if com_canto else "")


## Lembrete dos comandos no pe da tela, para quem joga no teclado (no toque os botoes ja dizem). Some sozinho. Fica numa
## placa escura translucida (como os outros textos do HUD), centralizada e so da largura do proprio texto.
func mostrar_dica(texto: String = DICA_TECLADO, duracao: float = DICA_DURACAO) -> Label:
	if Lutador.sem_visual or not is_inside_tree():
		return null
	var rotulo: Label = Label.new()
	rotulo.name = "Dica"
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", TAMANHO_FONTE)
	rotulo.add_theme_color_override("font_color", COR_CARGA_CHEIA)
	rotulo.add_theme_color_override("font_outline_color", COR_CONTORNO)
	rotulo.add_theme_constant_override("outline_size", 0)
	rotulo.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	add_child(rotulo)
	var quadro: Vector2 = Quadro.logico()
	var tamanho: Vector2 = rotulo.get_combined_minimum_size()
	rotulo.size = tamanho
	rotulo.position = Vector2(roundf((quadro.x - tamanho.x) / 2.0), quadro.y - tamanho.y - 6.0)
	var animacao: Tween = rotulo.create_tween()
	animacao.tween_property(rotulo, "modulate:a", 0.0, 0.6).set_delay(duracao)
	animacao.tween_callback(rotulo.queue_free)
	return rotulo


## Faixa do continue do chefe: "CONTINUE?" na faixa de sempre, a moeda caindo e a contagem 3, 2, 1.
func faixa_de_continue(duracao: float) -> Control:
	var rotulo: Label = faixa(TruqueChefe.Continue.TEXTO, COR_CARGA, maxf(duracao - 0.4, FAIXA_DURACAO))
	if rotulo == null:
		return null
	# A faixa dura o mesmo que a contagem
	var contagem: ContagemContinue = ContagemContinue.new()
	contagem.name = "Continue"
	contagem.duracao = duracao
	contagem.position = Vector2(GeometriaRingue.centro().x, faixa_y + rotulo.size.y + 2.0).round()
	add_child(contagem)
	return contagem


class ContagemContinue:
	extends Control

	const PASSOS: int = 3
	const MOEDA: String = "res://assets/hud_luta/ic_moeda_16.png"

	var duracao: float = 2.1
	var tempo: float = 0.0
	var numero: Label = null
	var moeda: TextureRect = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		moeda = TextureRect.new()
		moeda.name = "Moeda"
		moeda.texture = load(MOEDA) as Texture2D
		moeda.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		moeda.scale = Vector2(2.0, 2.0)
		moeda.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(moeda)
		numero = Label.new()
		numero.name = "Numero"
		numero.add_theme_font_size_override("font_size", 30)
		numero.add_theme_color_override("font_color", Color("fffdf5"))
		numero.add_theme_color_override("font_outline_color", Color("26100c"))
		numero.add_theme_constant_override("outline_size", 5)
		numero.position = Vector2(6.0, 0.0)
		add_child(numero)
		avancar(0.0)

	func _process(delta: float) -> void:
		avancar(delta)

	## Numero mostrado agora (3 a 1).
	func contagem() -> int:
		return clampi(PASSOS - int(tempo / (duracao / float(PASSOS))), 1, PASSOS)

	func avancar(delta: float) -> void:
		tempo += delta
		if tempo >= duracao:
			queue_free()
			return
		numero.text = str(contagem())
		# A moeda cai no primeiro terco, ao lado do numero
		var queda: float = clampf(tempo / (duracao / float(PASSOS)), 0.0, 1.0)
		moeda.position = Vector2(-36.0, roundf(lerpf(-28.0, 3.0, queda * queda)))
