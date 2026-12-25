extends Control

## Cartaz do evento (Circuito Galactico): o quintal com o foguete ao fundo, os rivais em fila na rota e o premio no
## fim. "Lutar" chama a proxima luta; o circuito completo pode ser corrido de novo pela ultima.

const TEXTO_PASSO: String = "Luta %d de %d: %s"
const TEXTO_COMPLETO: String = "Etapa completa. A Um chega numa atualização."
const TEXTO_PREMIO: String = "Prêmio: R$ %s no fim"
const TEXTO_SEM_EVENTO: String = "Nenhum circuito no ar."
const PASTA_FUNDOS: String = "res://assets/campanha/fundo_%s.png"
const CARTAZ: Vector2 = Vector2(92.0, 90.0)
const CARTAZ_X0: float = 12.0
const CARTAZ_PASSO: float = 108.0
const CARTAZ_Y: float = 76.0
const AREA_VOLTAR: Rect2 = Rect2(8.0, 228.0, 84.0, 36.0)
const AREA_LUTAR: Rect2 = Rect2(360.0, 224.0, 112.0, 42.0)
const AREA_FICHA: Rect2 = Rect2(100.0, 180.0, 252.0, 84.0)
const SOMBRA: Color = Color(0.0, 0.0, 0.0, 0.8)

var evento: EventoDef = null
var botao_lutar: Button = null
var botao_voltar: Button = null
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()

var _vencidas: int = 0


func _ready() -> void:
	evento = EventoCatalogo.ativo(Time.get_date_string_from_system())
	PecasUI.fundo(self)
	var fundo: String = evento.fundo if evento != null else "galactico"
	PecasUI.imagem(self, load(PASTA_FUNDOS % fundo) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0)).name = "Cenario"
	botao_voltar = PecasUI.botao(self, "Voltar", AREA_VOLTAR)
	botao_voltar.name = "Voltar"
	botao_voltar.pressed.connect(func() -> void: _trocar(Global.CENA_CAMPANHA))
	botao_lutar = PecasUI.botao(self, "Lutar", AREA_LUTAR, true)
	botao_lutar.name = "Lutar"
	PecasUI.texto_escuro(botao_lutar)
	botao_lutar.pressed.connect(_ao_lutar)
	if evento == null:
		PecasUI.faixa(self, Rect2(120.0, 108.0, 240.0, 24.0))
		PecasUI.rotulo(self, TEXTO_SEM_EVENTO, Rect2(120.0, 112.0, 240.0, 14.0), HORIZONTAL_ALIGNMENT_CENTER)
		botao_lutar.disabled = true
	else:
		_vencidas = mini(PosJogo.lutas_do_evento(Dados.posjogo, evento.id), evento.lutas.size())
		_monta_cartaz()
	GameState.publicar(PonteEstado.FASE_CAMPANHA)
	var foco: Button = botao_voltar if botao_lutar.disabled else botao_lutar
	foco.grab_focus.call_deferred()


func _monta_cartaz() -> void:
	PecasUI.faixa(self, Rect2(8.0, 6.0, 324.0, 62.0))
	var titulo: Label = PecasUI.rotulo(self, evento.titulo, Rect2(8.0, 9.0, 324.0, 26.0), HORIZONTAL_ALIGNMENT_CENTER)
	titulo.name = "Titulo"
	titulo.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	titulo.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	PecasUI.rotulo(self, evento.subtitulo, Rect2(8.0, 35.0, 324.0, 14.0), HORIZONTAL_ALIGNMENT_CENTER)
	PecasUI.rotulo(self, evento.descricao, Rect2(8.0, 50.0, 324.0, 14.0), HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in evento.lutas.size():
		_monta_rival(i, Vector2(CARTAZ_X0 + CARTAZ_PASSO * float(i), CARTAZ_Y))
	PecasUI.placa(self, AREA_FICHA)
	var x: float = AREA_FICHA.position.x + 8.0
	var y: float = AREA_FICHA.position.y
	var passo: String = TEXTO_COMPLETO
	if _vencidas < evento.lutas.size():
		passo = TEXTO_PASSO % [_vencidas + 1, evento.lutas.size(), evento.lutas[_vencidas].adversario]
	var rotulo: Label = PecasUI.rotulo_placa(self, passo, Rect2(x, y + 8.0, 236.0, 14.0))
	rotulo.name = "Passo"
	PecasUI.rotulo_placa(self, evento.regra_texto, Rect2(x, y + 28.0, 236.0, 30.0), true).name = "Regra"
	var premio: Label = PecasUI.rotulo_placa(
		self, TEXTO_PREMIO % Formato.dinheiro(evento.premio_dinheiro), Rect2(x, y + 62.0, 236.0, 14.0)
	)
	premio.name = "Premio"


## Um rival na rota: vencido com trofeu, o da vez com moldura, os seguintes em sombra.
func _monta_rival(i: int, canto: Vector2) -> void:
	var luta: LutaDef = evento.lutas[i]
	PecasUI.faixa(self, Rect2(canto, CARTAZ))
	var retrato: TextureRect = PecasUI.imagem(
		self, FichaBanca.retrato_da_raca(luta.raca), canto + Vector2(14.0, 4.0), Vector2(64.0, 64.0)
	)
	retrato.name = "Retrato%d" % i
	if i > _vencidas:
		retrato.modulate = SOMBRA
	var nome: String = luta.nome_curto if luta.nome_curto != "" else luta.adversario
	PecasUI.rotulo(
		self, nome, Rect2(canto + Vector2(0.0, 72.0), Vector2(CARTAZ.x, 14.0)), HORIZONTAL_ALIGNMENT_CENTER
	)
	if i < _vencidas:
		PecasUI.icone(self, "trofeu", canto + Vector2(CARTAZ.x - 16.0, 4.0))
	if i == _vencidas:
		var moldura: Button = PecasUI.alvo(self, Rect2(canto, CARTAZ))
		moldura.name = "DaVez"
		moldura.add_theme_stylebox_override("normal", moldura.get_theme_stylebox("hover"))
		moldura.pressed.connect(_ao_lutar)


func _ao_lutar() -> void:
	if evento == null or evento.lutas.is_empty():
		return
	# Circuito completo: o botao corre a final de novo
	_trocar(Global.cena_para_lutar(evento.luta(mini(_vencidas, evento.lutas.size() - 1))))


func _trocar(destino: String) -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)
