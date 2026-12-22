extends Control

## Tela da campanha: o bairro atual, o progresso nele e a proxima luta (adversario, galo, premio e a dica de como
## lutar). "Lutar" leva a selecao de galo; "Voltar" leva a base do jogador. Montada por codigo com o kit atual; o mapa
## da cidade e os retratos dos adversarios dependem de arte da esteira.

const AREA_TITULO: Rect2 = Rect2(24.0, 8.0, 280.0, 24.0)
const AREA_SALDO: Rect2 = Rect2(304.0, 8.0, 152.0, 12.0)
const AREA_FAMA: Rect2 = Rect2(304.0, 22.0, 152.0, 12.0)
const AREA_DESCRICAO: Rect2 = Rect2(24.0, 34.0, 432.0, 14.0)
const AREA_PLACA: Rect2 = Rect2(24.0, 52.0, 432.0, 154.0)
const AREA_RETRATO: Rect2 = Rect2(36.0, 64.0, 96.0, 96.0)
const AREA_ETAPA: Rect2 = Rect2(144.0, 62.0, 300.0, 12.0)
const AREA_ADVERSARIO: Rect2 = Rect2(144.0, 76.0, 300.0, 24.0)
const AREA_GALO: Rect2 = Rect2(144.0, 102.0, 300.0, 12.0)
const AREA_PREMIO: Rect2 = Rect2(144.0, 116.0, 300.0, 12.0)
const AREA_DICA: Rect2 = Rect2(144.0, 134.0, 300.0, 66.0)
const AREA_VOLTAR: Rect2 = Rect2(24.0, 214.0, 72.0, 44.0)
const AREA_LUTAR: Rect2 = Rect2(360.0, 214.0, 96.0, 44.0)
const TEXTO_CHEFE: String = "CHEFE DO BAIRRO"
const TEXTO_FIM: String = "Você venceu tudo o que a cidade tem por enquanto. O próximo bairro chega numa atualização."

var luta: LutaDef = null
var botao_lutar: Button = null
var botao_voltar: Button = null
var rotulo_adversario: Label = null
var rotulo_etapa: Label = null
var rotulo_dica: Label = null
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()


func _ready() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	luta = Campanha.proxima_luta(campanha, Dados.lutas_vencidas)
	var bairro: BairroDef = Campanha.bairro_da_luta(campanha, luta)
	if bairro == null:
		bairro = campanha.bairros[campanha.bairros.size() - 1]
	PecasUI.fundo(self)
	PecasUI.titulo(self, bairro.nome, AREA_TITULO)
	var saldo: Label = PecasUI.rotulo(
		self, "R$ " + Formato.dinheiro(Dados.get_dinheiro()), AREA_SALDO, HORIZONTAL_ALIGNMENT_RIGHT
	)
	saldo.add_theme_color_override("font_color", PecasUI.COR_DINHEIRO)
	PecasUI.rotulo(self, "Fama %d" % Dados.fama, AREA_FAMA, HORIZONTAL_ALIGNMENT_RIGHT)
	PecasUI.rotulo(self, bairro.descricao, AREA_DESCRICAO)
	PecasUI.placa(self, AREA_PLACA)
	rotulo_etapa = PecasUI.rotulo_placa(self, "", AREA_ETAPA)
	rotulo_adversario = PecasUI.rotulo_placa(self, "", AREA_ADVERSARIO)
	rotulo_adversario.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	rotulo_dica = PecasUI.rotulo_placa(self, "", AREA_DICA, true)
	botao_voltar = PecasUI.botao(self, "Voltar", AREA_VOLTAR)
	botao_voltar.name = "Voltar"
	botao_voltar.pressed.connect(_ao_voltar)
	botao_lutar = PecasUI.botao(self, "Lutar", AREA_LUTAR, true)
	botao_lutar.name = "Lutar"
	botao_lutar.pressed.connect(_ao_lutar)
	if luta == null:
		rotulo_etapa.text = texto_etapa(bairro, Dados.lutas_vencidas, null)
		rotulo_dica.text = TEXTO_FIM
		botao_lutar.disabled = true
		botao_voltar.grab_focus.call_deferred()
	else:
		_mostrar_luta(bairro)
		botao_lutar.grab_focus.call_deferred()
	GameState.publicar(PonteEstado.FASE_CAMPANHA)


func _mostrar_luta(bairro: BairroDef) -> void:
	var galo: Galo = GaloManager.get_galo_por_raca(luta.raca)
	rotulo_etapa.text = texto_etapa(bairro, Dados.lutas_vencidas, luta)
	rotulo_adversario.text = luta.adversario
	PecasUI.rotulo_placa(self, texto_galo(luta, galo), AREA_GALO)
	PecasUI.rotulo_placa(self, texto_premio(luta), AREA_PREMIO)
	rotulo_dica.text = luta.dica
	var retrato: TextureRect = TextureRect.new()
	retrato.name = "Retrato"
	retrato.position = AREA_RETRATO.position
	retrato.size = AREA_RETRATO.size
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	retrato.texture = retrato_da_raca(luta.raca, galo)
	add_child(retrato)


## Retrato 96x96 da composicao; raca sem retrato cai no quadro de frente do sprite do jogo, ampliado (como no aviario).
static func retrato_da_raca(raca: String, galo: Galo) -> Texture2D:
	var composicao: Texture2D = RecorteFolha.retrato_composicao(raca)
	if composicao != null:
		return composicao
	if galo == null or galo.get_sprite() == null:
		return null
	return RecorteFolha.ampliado_no_quadro(RecorteFolha.quadro_frente(galo.get_sprite()), RecorteFolha.ESCALA_FALLBACK)


## "Luta 2 de 4" (ou a marca de chefe); bairro concluido mostra o total vencido.
static func texto_etapa(bairro: BairroDef, vencidas: PackedStringArray, proxima: LutaDef) -> String:
	var progresso: Vector2i = Campanha.progresso_do_bairro(bairro, vencidas)
	if proxima == null:
		return "%d de %d lutas vencidas" % [progresso.x, progresso.y]
	if proxima.chefe:
		return TEXTO_CHEFE
	return "Luta %d de %d" % [progresso.x + 1, progresso.y]


## Raca e jeito de lutar do galo adversario.
static func texto_galo(luta_mostrada: LutaDef, galo: Galo) -> String:
	var jeito: String = galo.temperamento.replace("_", "-") if galo != null else ""
	if jeito == "":
		return luta_mostrada.raca
	return "%s, %s" % [luta_mostrada.raca, jeito]


static func texto_premio(luta_mostrada: LutaDef) -> String:
	var texto: String = "Cachê R$ %s" % Formato.dinheiro(luta_mostrada.cache)
	if luta_mostrada.fama > 0:
		texto += "   Fama +%d" % luta_mostrada.fama
	if luta_mostrada.premio_raca != "":
		texto += "   Prêmio: %s" % luta_mostrada.premio_raca
	return texto


func _ao_lutar() -> void:
	if luta == null:
		return
	Global.prepara_luta_campanha(luta)
	_trocar(Global.CENA_SELECAO)


func _ao_voltar() -> void:
	_trocar(Global.cena_base())


func _trocar(destino: String) -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)
