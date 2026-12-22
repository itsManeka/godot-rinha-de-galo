extends Control

## Tela da campanha: o mapa da cidade com um marcador por bairro (vencido, atual, trancado) e, embaixo, o cartao da
## proxima luta (adversario, galo, cache, fama, premio e a dica de como lutar). "Lutar" leva a selecao de galo;
## "Voltar" leva a base do jogador. Os bairros e os pontos deles no mapa vem de `CampanhaDef`.

const MAPA: String = "res://assets/campanha/mapa_cidade.png"
const MARCADOR: String = "res://assets/campanha/marcador_%s.png"
const COR_MAPA: Color = Color("555c30")
## O mapa sobe este tanto para os marcadores ficarem acima do cartao.
const SUBIDA_DO_MAPA: float = 44.0
const ANCORA_MARCADOR: Vector2 = Vector2(12.0, 27.0)
const TAMANHO_MARCADOR: Vector2 = Vector2(24.0, 28.0)
const ALVO_MARCADOR: Vector2 = Vector2(36.0, 36.0)
## Duracao (s) de cada quadro do marcador atual (manifesto da arte).
const QUADROS_ATUAL: Array[float] = [0.26, 0.18]
const ESTADO_VENCIDO: String = "vencido"
const ESTADO_ATUAL: String = "atual"
const ESTADO_TRANCADO: String = "trancado"
const AREA_CARTAO: Rect2 = Rect2(4.0, 170.0, 472.0, 98.0)
const AREA_RETRATO: Rect2 = Rect2(8.0, 171.0, 96.0, 96.0)
const AREA_ETAPA: Rect2 = Rect2(112.0, 174.0, 256.0, 12.0)
const AREA_ADVERSARIO: Rect2 = Rect2(112.0, 184.0, 260.0, 22.0)
const AREA_GALO: Rect2 = Rect2(112.0, 207.0, 256.0, 12.0)
const PREMIOS_Y: float = 221.0
const AREA_DICA: Rect2 = Rect2(112.0, 235.0, 258.0, 30.0)
const AREA_LUTAR: Rect2 = Rect2(374.0, 175.0, 96.0, 46.0)
const AREA_VOLTAR: Rect2 = Rect2(374.0, 227.0, 96.0, 36.0)
const AREA_INFO: Rect2 = Rect2(60.0, 27.0, 360.0, 15.0)
const TEXTO_CHEFE: String = "CHEFE DO BAIRRO"
const TEXTO_FIM: String = "Você venceu tudo o que a cidade tem por enquanto. O próximo bairro chega numa atualização."
const TEXTO_EM_BREVE: String = "em breve"

var luta: LutaDef = null
var botao_lutar: Button = null
var botao_voltar: Button = null
var rotulo_adversario: Label = null
var rotulo_etapa: Label = null
var rotulo_dica: Label = null
var rotulo_premio: Label = null
## Explicacao do bairro tocado no mapa.
var rotulo_info: Label = null
var rotulo_bairro: Label = null
## Um por ponto do mapa: {nome, estado, imagem: TextureRect, alvo: Button}.
var marcadores: Array[Dictionary] = []
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()

var _campanha: CampanhaDef = null
var _tempo: float = 0.0


func _ready() -> void:
	_campanha = CampanhaDef.padrao()
	luta = Campanha.proxima_luta(_campanha, Dados.lutas_vencidas)
	var bairro: BairroDef = Campanha.bairro_da_luta(_campanha, luta)
	if bairro == null:
		bairro = _campanha.bairros[_campanha.bairros.size() - 1]
	PecasUI.fundo(self, COR_MAPA)
	PecasUI.imagem(self, load(MAPA) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, -SUBIDA_DO_MAPA))
	_monta_marcadores()
	_monta_barra(bairro)
	_monta_cartao(bairro)
	rotulo_info = PecasUI.rotulo(self, "", AREA_INFO, HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_info.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	rotulo_info.visible = false
	var foco: Button = botao_voltar if luta == null else botao_lutar
	foco.grab_focus.call_deferred()
	GameState.publicar(PonteEstado.FASE_CAMPANHA)


func _monta_barra(bairro: BairroDef) -> void:
	PecasUI.faixa(self, Rect2(6.0, 4.0, 468.0, 20.0))
	rotulo_bairro = PecasUI.rotulo(self, bairro.nome, Rect2(14.0, 7.0, 220.0, 14.0))
	rotulo_bairro.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	PecasUI.icone(self, "moeda", Vector2(300.0, 8.0))
	var saldo: Label = PecasUI.rotulo(self, "R$ " + Formato.dinheiro(Dados.get_dinheiro()), Rect2(315.0, 7.0, 90.0, 14.0))
	saldo.add_theme_color_override("font_color", PecasUI.COR_DINHEIRO)
	PecasUI.icone(self, "fama", Vector2(420.0, 8.0))
	PecasUI.rotulo(self, str(Dados.fama), Rect2(435.0, 7.0, 36.0, 14.0))


## Estado do bairro do ponto `indice`: sem dado ainda ou fechado = trancado; com luta por vencer = atual.
static func estado_do_marcador(campanha: CampanhaDef, indice: int, vencidas: PackedStringArray) -> String:
	if indice >= campanha.bairros.size():
		return ESTADO_TRANCADO
	var bairro: BairroDef = campanha.bairros[indice]
	if not Campanha.bairro_aberto(campanha, bairro, vencidas):
		return ESTADO_TRANCADO
	var progresso: Vector2i = Campanha.progresso_do_bairro(bairro, vencidas)
	return ESTADO_VENCIDO if progresso.x >= progresso.y else ESTADO_ATUAL


## O que se diz ao tocar o ponto `indice` do mapa.
static func texto_do_bairro(campanha: CampanhaDef, indice: int, vencidas: PackedStringArray) -> String:
	var nome: String = campanha.mapa_nomes[indice]
	if indice >= campanha.bairros.size():
		return "%s: %s, numa atualização." % [nome, TEXTO_EM_BREVE]
	var bairro: BairroDef = campanha.bairros[indice]
	match estado_do_marcador(campanha, indice, vencidas):
		ESTADO_TRANCADO:
			return "%s: vença o chefe de %s para abrir." % [nome, campanha.bairros[indice - 1].nome]
		ESTADO_VENCIDO:
			return "%s: todas as lutas vencidas." % nome
	return bairro.descricao


func _monta_marcadores() -> void:
	for i: int in mini(_campanha.mapa_nomes.size(), _campanha.mapa_pontos.size()):
		var ponto: Vector2 = _campanha.mapa_pontos[i] - Vector2(0.0, SUBIDA_DO_MAPA)
		var estado: String = estado_do_marcador(_campanha, i, Dados.lutas_vencidas)
		var textura: Texture2D = load(MARCADOR % estado) as Texture2D
		if estado == ESTADO_ATUAL:
			textura = RecorteFolha.recorte(textura, Rect2(Vector2.ZERO, TAMANHO_MARCADOR))
		var imagem: TextureRect = PecasUI.imagem(self, textura, ponto - ANCORA_MARCADOR, TAMANHO_MARCADOR)
		imagem.name = "Marcador%d" % i
		var alvo: Button = PecasUI.alvo(self, Rect2(ponto - Vector2(ALVO_MARCADOR.x / 2.0, 30.0), ALVO_MARCADOR))
		alvo.name = "Bairro%d" % i
		alvo.pressed.connect(_ao_tocar_bairro.bind(i))
		var texto: String = ""
		if estado == ESTADO_ATUAL:
			texto = _campanha.mapa_nomes[i]
		elif i >= _campanha.bairros.size():
			texto = TEXTO_EM_BREVE
		if texto != "":
			var etiqueta: Label = PecasUI.rotulo(self, texto, Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
			etiqueta.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
			if estado == ESTADO_ATUAL:
				etiqueta.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
			etiqueta.size = etiqueta.get_combined_minimum_size()
			etiqueta.position = Vector2(maxf(ponto.x - etiqueta.size.x / 2.0, 2.0), ponto.y - 2.0).round()
		marcadores.append({"nome": _campanha.mapa_nomes[i], "estado": estado, "imagem": imagem, "alvo": alvo})


func _ao_tocar_bairro(indice: int) -> void:
	rotulo_info.text = texto_do_bairro(_campanha, indice, Dados.lutas_vencidas)
	rotulo_info.visible = true


func _process(delta: float) -> void:
	_tempo = fmod(_tempo + delta, QUADROS_ATUAL[0] + QUADROS_ATUAL[1])
	var quadro: int = 0 if _tempo < QUADROS_ATUAL[0] else 1
	for marcador: Dictionary in marcadores:
		if marcador["estado"] == ESTADO_ATUAL:
			var atlas: AtlasTexture = (marcador["imagem"] as TextureRect).texture as AtlasTexture
			atlas.region.position.x = TAMANHO_MARCADOR.x * float(quadro)


func _monta_cartao(bairro: BairroDef) -> void:
	PecasUI.placa(self, AREA_CARTAO).name = "Cartao"
	rotulo_etapa = PecasUI.rotulo_placa(self, texto_etapa(bairro, Dados.lutas_vencidas, luta), AREA_ETAPA)
	rotulo_adversario = PecasUI.rotulo_placa(self, "", AREA_ADVERSARIO)
	rotulo_adversario.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	botao_voltar = PecasUI.botao(self, "Voltar", AREA_VOLTAR)
	botao_voltar.name = "Voltar"
	botao_voltar.pressed.connect(_ao_voltar)
	botao_lutar = PecasUI.botao(self, "Lutar", AREA_LUTAR, true)
	botao_lutar.name = "Lutar"
	botao_lutar.pressed.connect(_ao_lutar)
	if luta == null:
		rotulo_dica = PecasUI.rotulo_placa(self, TEXTO_FIM, Rect2(20.0, 194.0, 340.0, 60.0), true)
		botao_lutar.disabled = true
		return
	_mostrar_luta()


func _mostrar_luta() -> void:
	var galo: Galo = GaloManager.get_galo_por_raca(luta.raca)
	rotulo_adversario.text = luta.adversario
	PecasUI.rotulo_placa(self, texto_galo(luta, galo), AREA_GALO)
	_monta_premios()
	rotulo_dica = PecasUI.rotulo_placa(self, luta.dica, AREA_DICA, true)
	PecasUI.faixa(self, AREA_RETRATO, Color("3a2b40"))
	var folha: Texture2D = Retratos.folha_do_adversario(luta.adversario)
	var textura: Texture2D = Retratos.quadro(folha, 0) if folha != null else retrato_da_raca(luta.raca, galo)
	var retrato: TextureRect = PecasUI.imagem(self, textura, AREA_RETRATO.position, AREA_RETRATO.size)
	retrato.name = "Retrato"
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED


# Cache, fama e premio em linha, cada um com o seu icone.
func _monta_premios() -> void:
	var x: float = AREA_ETAPA.position.x
	x = _premio("moeda", "R$ " + Formato.dinheiro(luta.cache), x)
	if luta.fama > 0:
		x = _premio("fama", "+%d" % luta.fama, x)
	if luta.premio_raca != "":
		_premio("trofeu", luta.premio_raca, x)


func _premio(icone: String, texto: String, x: float) -> float:
	PecasUI.icone(self, icone, Vector2(x, PREMIOS_Y + 1.0))
	var rotulo: Label = PecasUI.rotulo_placa(self, texto, Rect2(x + 15.0, PREMIOS_Y, 0.0, 14.0))
	if icone == "trofeu":
		rotulo_premio = rotulo
	return x + 15.0 + rotulo.get_minimum_size().x + 12.0


## Retrato 96x96 do galo, para adversario sem retrato de pessoa; raca sem retrato cai no quadro de frente do sprite do
## jogo, ampliado (como no aviario).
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
