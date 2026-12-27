extends Control

## Cena de falas da campanha: o lugar ao fundo, o retrato de quem fala ao lado da caixa (boca mexendo enquanto o
## texto aparece letra a letra) e o nome numa etiqueta. Mostra `Global.falas_pendentes` uma a uma e abre
## `Global.cena_apos_falas` depois da ultima. Toque em qualquer lugar, Enter ou Espaco: o primeiro completa o texto, o
## segundo avanca; "Pular" vai direto ao destino. A fala `QUEM: texto` mostra o nome; sem nome e narracao. A linha
## `@fundo:<id>` troca o lugar e nunca aparece.

const CAIXA_COM_RETRATO: Rect2 = Rect2(198.0, 174.0, 276.0, 88.0)
const CAIXA_SEM_RETRATO: Rect2 = Rect2(40.0, 174.0, 400.0, 88.0)
## Retrato 96x96 em escala 2, encostado na base do quadro (o busto e cortado embaixo).
const AREA_RETRATO: Rect2 = Rect2(4.0, 78.0, 192.0, 192.0)
const AREA_PULAR: Rect2 = Rect2(384.0, 12.0, 72.0, 34.0)
const AREA_CONTADOR: Rect2 = Rect2(24.0, 14.0, 36.0, 14.0)
const PASTA_CAMPANHA: String = "res://assets/campanha/"
const PASTA_FUNDOS: String = PASTA_CAMPANHA + "fundo_"
## Faixa escura da narracao (fala sem nome): legenda sobre a ilustracao, sem a placa de dialogo.
const FAIXA_NARRACAO: Rect2 = Rect2(-140.0, 204.0, 760.0, 66.0)
const TEXTO_NARRACAO: Rect2 = Rect2(40.0, 210.0, 400.0, 40.0)
const COR_NARRACAO: Color = Color("fffdf5")
## Px e segundos do passeio lento do fundo.
const PASSEIO: float = 6.0
const PASSEIO_SEGUNDOS: float = 7.0
const COR_FUNDO: Color = Color("17090a")
const TEXTO_DICA: String = "toque para continuar"
const ROTULO_PULAR: String = "Pular"
const LETRAS_POR_SEGUNDO: float = 45.0
const SEGUNDOS_POR_BOCA: float = 0.14

## Falas a mostrar, ja sem as linhas de troca de fundo: {quem, texto, fundo}.
var falas: Array[Dictionary] = []
var indice: int = 0
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()

var rotulo_quem: Label = null
var rotulo_texto: Label = null
var rotulo_contador: Label = null
var rotulo_dica: Label = null
var botao_avancar: Button = null
var botao_pular: Button = null
var cenario: TextureRect = null
var retrato: TextureRect = null
## Id do fundo na tela ("" sem imagem).
var fundo_atual: String = ""

const FICHA_VINCULO: String = "vinculo"

## Ficha do Sindicato na tela (null fora da linha `@ficha:`).
var ficha: FichaSindicato = null
## Cartao do reparo da Conexao (`@ficha:vinculo`); null fora dele.
var cartao_vinculo: FichaVinculo = null

var _caixa: Panel = null
var _etiqueta: Panel = null
var _folha: Texture2D = null
var _letras: float = 0.0
var _tempo_boca: float = 0.0
var _passeio: Tween = null
var _faixa_narracao: Panel = null


func _ready() -> void:
	falas = separar_falas(Global.falas_pendentes, Global.fundo_falas)
	var fundo: ColorRect = PecasUI.fundo(self, COR_FUNDO)
	cenario = PecasUI.imagem(self, null, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0), Vector2(720.0, 270.0))
	cenario.name = "Cenario"
	# Botao invisivel do tamanho da janela: o toque em qualquer lugar avanca e o foco recebe Enter/Espaco
	botao_avancar = Button.new()
	botao_avancar.name = "Avancar"
	botao_avancar.flat = true
	botao_avancar.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	botao_avancar.pressed.connect(avancar)
	add_child(botao_avancar)
	# Acompanha o fundo (area visivel inteira, fora do quadro tambem), inclusive quando a janela muda
	fundo.item_rect_changed.connect(_cobrir.bind(fundo))
	_cobrir(fundo)
	retrato = PecasUI.imagem(self, null, AREA_RETRATO.position, AREA_RETRATO.size)
	retrato.name = "Retrato"
	_faixa_narracao = PecasUI.faixa(self, FAIXA_NARRACAO, Color(0.06, 0.02, 0.03, 0.82))
	_faixa_narracao.name = "FaixaNarracao"
	_caixa = PecasUI.placa(self, CAIXA_SEM_RETRATO)
	rotulo_texto = PecasUI.rotulo_placa(self, "", Rect2(), true)
	rotulo_dica = PecasUI.rotulo_placa(self, TEXTO_DICA, Rect2())
	rotulo_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rotulo_dica.modulate = Color(1.0, 1.0, 1.0, 0.6)
	_etiqueta = PecasUI.faixa(self, Rect2(), Color(0.149, 0.063, 0.047, 0.96))
	rotulo_quem = PecasUI.rotulo(self, "", Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_quem.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	PecasUI.faixa(self, AREA_CONTADOR.grow_individual(2.0, 1.0, 2.0, 1.0))
	rotulo_contador = PecasUI.rotulo(self, "", AREA_CONTADOR, HORIZONTAL_ALIGNMENT_CENTER)
	botao_pular = PecasUI.botao(self, ROTULO_PULAR, AREA_PULAR)
	botao_pular.name = "Pular"
	botao_pular.modulate = Color(1.0, 1.0, 1.0, 0.85)
	botao_pular.pressed.connect(concluir)
	GameState.publicar(PonteEstado.FASE_DIALOGO)
	if falas.is_empty():
		concluir.call_deferred()
		return
	_mostrar()
	botao_avancar.grab_focus.call_deferred()


## Tira as linhas `@fundo:` e marca em cada fala o lugar em que ela acontece.
static func separar_falas(brutas: PackedStringArray, fundo_inicial: String) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	var fundo: String = fundo_inicial
	for bruta: String in brutas:
		var partes: Dictionary = Campanha.fala(bruta)
		if partes.has("fundo"):
			fundo = partes["fundo"]
			continue
		saida.append({"quem": partes["quem"], "texto": partes["texto"], "fundo": fundo, "ficha": str(partes.get("ficha", ""))})
	return saida


func _cobrir(fundo: Control) -> void:
	botao_avancar.position = fundo.position
	botao_avancar.size = fundo.size


func digitando() -> bool:
	return rotulo_texto.visible_characters >= 0


## Primeiro toque completa o texto que esta aparecendo; o seguinte passa de fala.
func avancar() -> void:
	if digitando():
		completar()
		return
	indice += 1
	if indice >= falas.size():
		concluir()
		return
	_mostrar()


func completar() -> void:
	rotulo_texto.visible_characters = -1
	rotulo_dica.visible = true
	_boca(0)


func concluir() -> void:
	var destino: String = Global.cena_apos_falas
	if Global.marcar_prologo_ao_concluir:
		Global.marcar_prologo_ao_concluir = false
		Dados.marca_prologo_visto()
	if Global.introducao_a_marcar != "":
		Dados.marca_introducao_vista(Global.introducao_a_marcar)
		Global.introducao_a_marcar = ""
	Global.falas_pendentes = PackedStringArray()
	Global.fundo_falas = ""
	set_process(false)
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)


func _process(delta: float) -> void:
	if falas.is_empty() or not digitando():
		return
	_letras += delta * LETRAS_POR_SEGUNDO
	if int(_letras) >= rotulo_texto.text.length():
		completar()
		return
	rotulo_texto.visible_characters = int(_letras)
	_tempo_boca += delta
	_boca(int(_tempo_boca / SEGUNDOS_POR_BOCA) % 2)


func _boca(quadro: int) -> void:
	if _folha != null:
		retrato.texture = Retratos.quadro(_folha, quadro)


func _mostrar() -> void:
	var fala: Dictionary = falas[indice]
	var quem: String = fala["quem"]
	_trocar_fundo(str(fala["fundo"]))
	_folha = Retratos.folha(quem)
	retrato.visible = _folha != null
	retrato.texture = Retratos.quadro(_folha, 0) if _folha != null else null
	var caixa: Rect2 = CAIXA_COM_RETRATO if _folha != null else CAIXA_SEM_RETRATO
	_caixa.position = caixa.position
	_caixa.size = caixa.size
	rotulo_texto.text = fala["texto"]
	rotulo_texto.position = caixa.position + Vector2(14.0, 16.0)
	rotulo_texto.size = caixa.size - Vector2(28.0, 34.0)
	rotulo_dica.position = Vector2(caixa.position.x + 14.0, caixa.end.y - 20.0)
	rotulo_dica.size = Vector2(caixa.size.x - 26.0, 14.0)
	# Narracao: legenda clara numa faixa escura, centrada, sem a placa
	var narracao: bool = quem == ""
	_caixa.visible = not narracao
	_faixa_narracao.visible = narracao
	rotulo_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if narracao else HORIZONTAL_ALIGNMENT_LEFT
	rotulo_texto.add_theme_color_override("font_color", COR_NARRACAO if narracao else PecasUI.COR_CONTORNO)
	rotulo_dica.add_theme_color_override("font_color", COR_NARRACAO if narracao else PecasUI.COR_CONTORNO)
	if narracao:
		rotulo_texto.position = TEXTO_NARRACAO.position
		rotulo_texto.size = TEXTO_NARRACAO.size
		rotulo_dica.position = Vector2(TEXTO_NARRACAO.position.x, TEXTO_NARRACAO.end.y + 2.0)
		rotulo_dica.size = Vector2(TEXTO_NARRACAO.size.x, 14.0)
	rotulo_quem.text = quem
	rotulo_quem.visible = quem != ""
	_etiqueta.visible = quem != ""
	var largura: float = maxf(rotulo_quem.get_minimum_size().x + 16.0, 64.0)
	_etiqueta.position = caixa.position + Vector2(10.0, -10.0)
	_etiqueta.size = Vector2(largura, 18.0)
	rotulo_quem.position = _etiqueta.position + Vector2(0.0, 2.0)
	rotulo_quem.size = Vector2(largura, 14.0)
	rotulo_contador.text = "%d/%d" % [indice + 1, falas.size()]
	_letras = 0.0
	_tempo_boca = 0.0
	rotulo_texto.visible_characters = 0
	rotulo_dica.visible = false
	_mostrar_ficha(str(fala.get("ficha", "")))


# A ficha do Sindicato e um cartao de corte de cena: ocupa o lugar da caixa de fala e ja vem "completa".
func _mostrar_ficha(classe: String) -> void:
	if ficha != null:
		remove_child(ficha)
		ficha.queue_free()
		ficha = null
	if cartao_vinculo != null:
		remove_child(cartao_vinculo)
		cartao_vinculo.queue_free()
		cartao_vinculo = null
	if classe == "":
		return
	var cartao_da_cena: Control = null
	if classe == FICHA_VINCULO:
		cartao_vinculo = FichaVinculo.new()
		cartao_da_cena = cartao_vinculo
	else:
		ficha = FichaSindicato.new(Classe.NOMES.find(classe.capitalize()))
		cartao_da_cena = ficha
	add_child(cartao_da_cena)
	move_child(cartao_da_cena, botao_pular.get_index())
	_caixa.visible = false
	_faixa_narracao.visible = false
	rotulo_texto.visible_characters = -1
	rotulo_dica.visible = false


func _trocar_fundo(id: String) -> void:
	fundo_atual = id
	cenario.texture = load(caminho_do_fundo(id)) as Texture2D if id != "" else null
	# Passeio lento da imagem: a cena parada vira quadro de abertura
	if _passeio != null:
		_passeio.kill()
	cenario.position.x = -PecasUI.SOBRA_DO_CENARIO
	if cenario.texture != null and is_inside_tree():
		_passeio = cenario.create_tween().set_loops()
		_passeio.tween_property(cenario, "position:x", -PecasUI.SOBRA_DO_CENARIO - PASSEIO, PASSEIO_SEGUNDOS)
		_passeio.tween_property(cenario, "position:x", -PecasUI.SOBRA_DO_CENARIO, PASSEIO_SEGUNDOS)


static func caminho_do_fundo(id: String) -> String:
	return Campanha.caminho_do_fundo(id)
