extends Control

## Album de racas no posto do Sindicato: um album de figurinhas em pagina dupla, uma por familia. Figurinha colada para
## a raca que o jogador ja teve, sombra para a que so viu, "?" para a desconhecida; a familia completa ganha o selo.
## Folheia pelas abas das familias, pelas setas, pelo arrasto do dedo ou pelas teclas; tocar uma figurinha diz o nome.

const FUNDO: String = "res://assets/campanha/fundo_camarote.png"
const TEXTO_TITULO: String = "Álbum do Sindicato"
const TEXTO_TOTAL: String = "Álbum %d de %d figurinhas"
const TEXTO_COLADAS: String = "%d de %d coladas"
const NOME_DESCONHECIDO: String = "Raça ainda desconhecida"
const TEXTO_SO_VISTA: String = "%s (só viu de longe)"
const TINTA: Color = Color("6e5434")
const AREA_TITULO: Rect2 = Rect2(320.0, 8.0, 156.0, 26.0)
const COR_TITULO: Color = Color("26100c")
## A pagina dupla (366x194, tamanho fixo) e as abas, que saem de tras dela.
const PAGINA: Vector2 = Vector2(57.0, 40.0)
const ABA_X: PackedInt32Array = [9, 45, 81, 117, 153, 189, 225]
const ABA_Y: float = -31.0
const ABA_LADO: float = 34.0
const VAGAS: Array[Vector2] = [
	Vector2(32.0, 36.0), Vector2(104.0, 36.0), Vector2(32.0, 110.0), Vector2(104.0, 110.0),
	Vector2(206.0, 36.0), Vector2(278.0, 36.0), Vector2(206.0, 110.0), Vector2(278.0, 110.0),
]
const FIGURINHA: Vector2 = Vector2(56.0, 64.0)
const ICONE_EM: Vector2 = Vector2(4.0, 4.0)
const AREA_NOME_DA_FAMILIA: Rect2 = Rect2(38.0, 12.0, 112.0, 17.0)
const AREA_COLADAS: Rect2 = Rect2(216.0, 13.0, 112.0, 17.0)
const SELO_EM: Vector2 = Vector2(284.0, 108.0)
const AREA_ANTERIOR: Rect2 = Rect2(14.0, 110.0, 34.0, 52.0)
const AREA_PROXIMA: Rect2 = Rect2(432.0, 110.0, 34.0, 52.0)
const AREA_VOLTAR: Rect2 = Rect2(8.0, 236.0, 84.0, 30.0)
const AREA_LEGENDA: Rect2 = Rect2(120.0, 242.0, 240.0, 20.0)
const ARRASTO_MINIMO: float = 48.0

var pagina: int = 0
var botao_voltar: Button = null
var botao_anterior: Button = null
var botao_proxima: Button = null
var abas: Array[Button] = []
var rotulo_legenda: Label = null
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()

var _folha: Control = null
var _teve: PackedStringArray = []
var _viu: PackedStringArray = []
var _toque_x: float = -1.0


func _ready() -> void:
	_teve = Dados.racas_do_plantel()
	_viu = Dados.racas_apresentadas()
	_viu.append_array(AlbumRacas.enfrentadas(CampanhaDef.padrao(), Dados.lutas_feitas()))
	_viu.append_array(Dados.racas_garantidas())
	PecasUI.fundo(self)
	PecasUI.imagem(self, load(FUNDO) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0)).name = "Cenario"
	PecasUI.faixa(self, Rect2(-PecasUI.SOBRA_DO_CENARIO, 0.0, 720.0, 270.0), Color(0.05, 0.03, 0.02, 0.55))
	PecasUI.faixa(self, AREA_TITULO, COR_TITULO)
	var titulo: Label = PecasUI.rotulo(self, TEXTO_TITULO, AREA_TITULO, HORIZONTAL_ALIGNMENT_CENTER)
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titulo.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	PecasUI.faixa(self, AREA_LEGENDA)
	rotulo_legenda = PecasUI.rotulo(self, "", AREA_LEGENDA, HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_legenda.name = "Legenda"
	rotulo_legenda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	botao_anterior = PecasUI.botao(self, "<", AREA_ANTERIOR)
	botao_anterior.name = "Anterior"
	botao_anterior.pressed.connect(folhear.bind(-1))
	botao_proxima = PecasUI.botao(self, ">", AREA_PROXIMA)
	botao_proxima.name = "Proxima"
	botao_proxima.pressed.connect(folhear.bind(1))
	botao_voltar = PecasUI.botao(self, "Voltar", AREA_VOLTAR)
	botao_voltar.name = "Voltar"
	botao_voltar.pressed.connect(func() -> void: _trocar(Global.CENA_CAMPANHA))
	mostrar(int(TelaDebug.consome_ajuste_album().get("pagina", pagina)))
	GameState.publicar(PonteEstado.FASE_CAMPANHA)
	botao_proxima.grab_focus.call_deferred()


func folhear(sentido: int) -> void:
	mostrar(posmod(pagina + sentido, Familias.TODAS.size()))


## Monta a pagina da familia `indice`.
func mostrar(indice: int) -> void:
	pagina = clampi(indice, 0, Familias.TODAS.size() - 1)
	if _folha != null:
		remove_child(_folha)
		_folha.queue_free()
	_folha = Control.new()
	_folha.name = "Folha"
	_folha.position = PAGINA
	_folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_folha)
	var familia: String = Familias.TODAS[pagina]
	_monta_abas()
	PecasUI.imagem(_folha, ArtePosJogo.textura("album_pagina"), Vector2.ZERO)
	var nome: Label = PecasUI.rotulo_placa(_folha, Familias.nome(familia), AREA_NOME_DA_FAMILIA)
	nome.name = "Familia"
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var racas: PackedStringArray = AlbumRacas.racas_da_familia(familia)
	var conta: Vector2i = AlbumRacas.contagem(racas, _teve)
	var coladas: Label = PecasUI.rotulo_placa(_folha, TEXTO_COLADAS % [conta.x, conta.y], AREA_COLADAS)
	coladas.name = "Contagem"
	coladas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i: int in mini(racas.size(), VAGAS.size()):
		_monta_figurinha(racas[i], VAGAS[i], i)
	if AlbumRacas.completa(familia, _teve):
		PecasUI.imagem(_folha, ArtePosJogo.textura("selo_familia_completa"), SELO_EM).name = "Selo"
	var total: Vector2i = AlbumRacas.contagem_total(_teve)
	rotulo_legenda.text = TEXTO_TOTAL % [total.x, total.y]


## Abas das familias, antes da pagina (a base fica por baixo dela).
func _monta_abas() -> void:
	abas.clear()
	for i: int in Familias.TODAS.size():
		var nome: String = "aba_%s%s" % [Familias.TODAS[i], "_ativa" if i == pagina else ""]
		var canto: Vector2 = Vector2(float(ABA_X[i]), ABA_Y)
		PecasUI.imagem(_folha, ArtePosJogo.textura(nome), canto)
		var alvo: Button = PecasUI.alvo(_folha, Rect2(canto, Vector2(ABA_LADO, ABA_LADO - 3.0)))
		alvo.name = "Aba%d" % i
		alvo.pressed.connect(mostrar.bind(i))
		abas.append(alvo)


func _monta_figurinha(raca: String, canto: Vector2, indice: int) -> void:
	var estado: AlbumRacas.Estado = AlbumRacas.estado(raca, _teve, _viu)
	var vaga: Control = Control.new()
	vaga.name = "Figurinha%d" % indice
	vaga.position = canto
	vaga.size = FIGURINHA
	vaga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vaga.set_meta("raca", raca)
	vaga.set_meta("estado", estado)
	_folha.add_child(vaga)
	var base: String = "figurinha_vazia"
	if estado == AlbumRacas.Estado.TEVE:
		base = "figurinha_colada"
	elif estado == AlbumRacas.Estado.VIU:
		base = "figurinha_silhueta"
	PecasUI.imagem(vaga, ArtePosJogo.textura(base), Vector2.ZERO).name = "Base"
	if estado != AlbumRacas.Estado.DESCONHECIDA:
		var icone: TextureRect = PecasUI.imagem(vaga, _icone(raca), ICONE_EM, Vector2(48.0, 48.0))
		icone.name = "Retrato"
		if estado == AlbumRacas.Estado.VIU:
			icone.material = _material_chapado()
		else:
			PecasUI.imagem(vaga, ArtePosJogo.textura("figurinha_brilho"), Vector2.ZERO).name = "Brilho"
	var alvo: Button = PecasUI.alvo(vaga, Rect2(Vector2.ZERO, FIGURINHA))
	alvo.name = "Alvo"
	alvo.pressed.connect(dizer_nome.bind(raca))


## A legenda de baixo diz quem e a figurinha tocada.
func dizer_nome(raca: String) -> void:
	match AlbumRacas.estado(raca, _teve, _viu):
		AlbumRacas.Estado.TEVE:
			rotulo_legenda.text = raca
		AlbumRacas.Estado.VIU:
			rotulo_legenda.text = TEXTO_SO_VISTA % raca
		_:
			rotulo_legenda.text = NOME_DESCONHECIDO


static func _icone(raca: String) -> Texture2D:
	var icone: Texture2D = RecorteFolha.icone_composicao(raca)
	return icone if icone != null else FichaBanca.retrato_da_raca(raca)


## O icone inteiro na tinta da silhueta, com o alfa dele (modular multiplicaria as cores da arte).
static func _material_chapado() -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = "shader_type canvas_item;\nuniform vec4 tinta : source_color;\n" \
		+ "void fragment() { COLOR = vec4(tinta.rgb, texture(TEXTURE, UV).a); }\n"
	var material_novo: ShaderMaterial = ShaderMaterial.new()
	material_novo.shader = shader
	material_novo.set_shader_parameter("tinta", TINTA)
	return material_novo


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_page_up"):
		folhear(-1)
	elif evento.is_action_pressed("ui_page_down"):
		folhear(1)
	var toque: InputEventMouseButton = evento as InputEventMouseButton
	if toque == null or toque.button_index != MOUSE_BUTTON_LEFT:
		return
	if toque.pressed:
		_toque_x = toque.position.x
		return
	var andou: float = toque.position.x - _toque_x
	if _toque_x >= 0.0 and absf(andou) >= ARRASTO_MINIMO:
		folhear(-1 if andou > 0.0 else 1)
	_toque_x = -1.0


func _trocar(destino: String) -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)
