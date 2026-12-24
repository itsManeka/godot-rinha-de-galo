extends Control

## O corner do ringue entre duas lutas do torneio (fase 7): o Galo cansado, o caixote, o poleiro com a toalha e as
## lampadas da plataforma. Entre uma luta e outra o jogador escolhe: descansar no caixote (tira 1 de cansaco) ou mandar
## outro Galo. "Proxima luta" segue para as falas do adversario e o ringue.

const TITULO: String = "DESAFIO ALPHA ZERO"
const TEXTO_CAIXOTE: String = "O caixote é o banquinho oficial."
const TEXTO_DESCANSADO: String = "Sentou no caixote. Respira."
const TEXTO_SEM_CANSACO: String = "Está inteiro. Pode mandar."
const TEXTO_TROCADO: String = "Subiu no caixote quem estava no poleiro."
const TEXTO_POLEIRO_VAZIO: String = "Poleiro vazio: só ele."
const ROTULO_DESCANSAR: String = "Descansar"
const ROTULO_TROCAR: String = "Trocar de galo"
const ROTULO_PROXIMA: String = "Próxima luta"
const CAIXOTE: String = "res://assets/granja/caixote.png"

const AREA_TITULO: Rect2 = Rect2(6.0, 4.0, 468.0, 20.0)
const AREA_PROXIMA: Rect2 = Rect2(60.0, 27.0, 360.0, 15.0)
const AREA_NOME: Rect2 = Rect2(70.0, 197.0, 180.0, 14.0)
const AREA_AVISO: Rect2 = Rect2(70.0, 45.0, 340.0, 14.0)
const AREA_CANSACO: Rect2 = Rect2(254.0, 197.0, 200.0, 14.0)
const SEGMENTOS_ORIGEM: Vector2 = Vector2(254.0, 214.0)
const SEGMENTO: Vector2 = Vector2(28.0, 8.0)
const PASSO_SEGMENTO: float = 31.0
const AREA_VOLTAR: Rect2 = Rect2(6.0, 228.0, 76.0, 38.0)
const AREA_DESCANSAR: Rect2 = Rect2(88.0, 228.0, 130.0, 38.0)
const AREA_TROCAR: Rect2 = Rect2(224.0, 228.0, 124.0, 38.0)
const AREA_LUTAR: Rect2 = Rect2(354.0, 228.0, 120.0, 38.0)

const PLATAFORMA_Y: float = 150.0
## Topo do caixote: os pes de quem senta nele.
const PE_NO_CAIXOTE: Vector2 = Vector2(150.0, 142.0)
const PE_NO_CHAO: Vector2 = Vector2(214.0, 172.0)
const POLEIRO_Y: float = 128.0
const POLEIRO_X: float = 306.0
const POLEIRO_PASSO: float = 58.0
## Desnivel entre os rotulos de cansaco de reservas vizinhos.
const CANSACO_DEGRAU: float = 14.0
const RESERVAS_A_MOSTRA: int = 3
## As lampadas da arte, em dobro, na frente da plataforma.
const ESCALA_DAS_LAMPADAS: float = 2.0
const LAMPADAS_Y: float = 184.0

const COR_LONA: Color = Color("39315a")
const COR_BORDA: Color = Color("c8892a")
const COR_FRENTE: Color = Color("1f1a30")
const COR_POSTE: Color = Color("7a4a2a")
const COR_ALMOFADA: Color = Color("c8382c")
const COR_CORDA: Color = Color("e8e2d0")
const COR_MADEIRA: Color = Color("b37c46")
const COR_TOALHA: Color = Color("fbeec0")
const COR_SEGMENTO_VAZIO: Color = Color(0.1, 0.07, 0.12, 0.85)
const COR_CANSACO: Color = Color("e8622c")

var luta: LutaDef = null
var bairro: BairroDef = null
var botao_descansar: Button = null
var botao_trocar: Button = null
var botao_lutar: Button = null
var botao_voltar: Button = null
var rotulo_cansaco: Label = null
var rotulo_nome: Label = null
var rotulo_aviso: Label = null
var lampadas: LampadasDoTorneio = null
var segmentos: Array[ColorRect] = []
var galo_no_caixote: GaloVisual = null
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()

var _dinamico: Control = null
var _galos: Array[GaloVisual] = []


func _ready() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	luta = Campanha.proxima_luta(campanha, Dados.lutas_feitas())
	bairro = Campanha.bairro_da_luta(campanha, luta)
	_monta_cenario()
	_monta_textos()
	_monta_botoes()
	atualiza()
	GameState.publicar(PonteEstado.FASE_CAMPANHA)


func _process(delta: float) -> void:
	for visual: GaloVisual in _galos:
		visual.avancar(delta)


func _monta_cenario() -> void:
	PecasUI.fundo(self, Color("17090a"))
	var fundo: String = bairro.fundo if bairro != null else "arena"
	var lugar: TextureRect = PecasUI.imagem(
		self, load(Campanha.caminho_do_fundo(fundo)) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0)
	)
	lugar.name = "Lugar"
	lugar.modulate = Color(0.72, 0.7, 0.8)
	var sobra: float = PecasUI.SOBRA_DO_CENARIO
	var largura: float = PecasUI.QUADRO.x + sobra * 2.0
	# Plataforma: lona, borda dourada e a frente com as lampadas
	_bloco(Rect2(-sobra, PLATAFORMA_Y, largura, 24.0), COR_LONA)
	_bloco(Rect2(-sobra, PLATAFORMA_Y + 24.0, largura, 3.0), COR_BORDA)
	_bloco(Rect2(-sobra, PLATAFORMA_Y + 27.0, largura, PecasUI.QUADRO.y - PLATAFORMA_Y - 27.0), COR_FRENTE)
	# Canto do ringue: o poste com a almofada e as cordas
	for i: int in 3:
		_bloco(Rect2(46.0, 96.0 + 18.0 * float(i), 244.0, 2.0), COR_CORDA)
		_bloco(Rect2(-sobra, 100.0 + 18.0 * float(i), sobra + 40.0, 2.0), COR_CORDA)
	_bloco(Rect2(36.0, 82.0, 12.0, 86.0), COR_POSTE)
	_bloco(Rect2(33.0, 90.0, 18.0, 50.0), COR_ALMOFADA)
	var caixote: Texture2D = load(CAIXOTE) as Texture2D
	var tamanho: Vector2 = caixote.get_size() * 2.0
	var no: TextureRect = PecasUI.imagem(self, caixote, Vector2(PE_NO_CAIXOTE.x - tamanho.x / 2.0, PE_NO_CAIXOTE.y - 14.0), tamanho)
	no.name = "Caixote"
	# Poleiro com a toalha pendurada
	_bloco(Rect2(POLEIRO_X - 14.0, POLEIRO_Y, 182.0, 5.0), COR_MADEIRA)
	_bloco(Rect2(POLEIRO_X - 8.0, POLEIRO_Y, 5.0, 44.0), COR_MADEIRA)
	_bloco(Rect2(POLEIRO_X + 156.0, POLEIRO_Y, 5.0, 44.0), COR_MADEIRA)
	_bloco(Rect2(POLEIRO_X + 134.0, POLEIRO_Y - 2.0, 18.0, 30.0), COR_TOALHA).name = "Toalha"
	_bloco(Rect2(POLEIRO_X + 134.0, POLEIRO_Y + 18.0, 18.0, 3.0), COR_ALMOFADA)
	lampadas = LampadasDoTorneio.new()
	lampadas.name = "Lampadas"
	lampadas.desenha_soquetes = true
	lampadas.scale = Vector2.ONE * ESCALA_DAS_LAMPADAS
	var miolo: float = (LampadasDoTorneio.centro(0).x + LampadasDoTorneio.centro(5).x) / 2.0
	lampadas.position = Vector2(
		PecasUI.QUADRO.x / 2.0 - miolo * ESCALA_DAS_LAMPADAS,
		LAMPADAS_Y - LampadasDoTorneio.centro(0).y * ESCALA_DAS_LAMPADAS
	)
	lampadas.acesas = Campanha.progresso_do_bairro(bairro, Dados.lutas_vencidas).x if bairro != null else 0
	add_child(lampadas)


func _monta_textos() -> void:
	PecasUI.faixa(self, AREA_TITULO)
	var titulo: Label = PecasUI.rotulo(self, TITULO, Rect2(14.0, 7.0, 452.0, 14.0), HORIZONTAL_ALIGNMENT_CENTER)
	titulo.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	var proxima: Label = _placa_escura(texto_da_proxima(bairro, luta), AREA_PROXIMA)
	proxima.name = "ProximaLuta"
	rotulo_aviso = _placa_escura("", AREA_AVISO)
	rotulo_aviso.name = "Aviso"
	rotulo_nome = _placa_escura("", AREA_NOME)
	rotulo_nome.name = "Nome"
	rotulo_cansaco = _placa_escura("", AREA_CANSACO)
	rotulo_cansaco.name = "Cansaco"
	for i: int in Cansaco.MAXIMO:
		var segmento: ColorRect = _bloco(Rect2(SEGMENTOS_ORIGEM + Vector2(PASSO_SEGMENTO * float(i), 0.0), SEGMENTO), COR_SEGMENTO_VAZIO)
		segmento.name = "Segmento%d" % i
		segmentos.append(segmento)


func _monta_botoes() -> void:
	botao_voltar = PecasUI.botao(self, "Voltar", AREA_VOLTAR)
	botao_voltar.name = "Voltar"
	botao_voltar.pressed.connect(_ao_voltar)
	botao_descansar = PecasUI.botao(self, ROTULO_DESCANSAR, AREA_DESCANSAR)
	botao_descansar.name = "Descansar"
	botao_descansar.pressed.connect(descansar)
	botao_trocar = PecasUI.botao(self, ROTULO_TROCAR, AREA_TROCAR)
	botao_trocar.name = "Trocar"
	botao_trocar.pressed.connect(trocar)
	botao_lutar = PecasUI.botao(self, ROTULO_PROXIMA, AREA_LUTAR, true)
	botao_lutar.name = "Lutar"
	PecasUI.texto_escuro(botao_lutar)
	botao_lutar.pressed.connect(lutar)
	botao_lutar.disabled = luta == null
	botao_lutar.grab_focus.call_deferred()


## "Próxima: Dona Neide, Orpington" (ou a marca da final).
static func texto_da_proxima(da_fase: BairroDef, proxima: LutaDef) -> String:
	if da_fase == null or proxima == null:
		return "Torneio encerrado."
	if proxima.chefe:
		return "A FINAL: %s, %s" % [proxima.adversario, proxima.raca]
	var progresso: Vector2i = Campanha.progresso_do_bairro(da_fase, Dados.lutas_vencidas)
	return "Luta %d de %d: %s, %s" % [progresso.x + 1, progresso.y, proxima.adversario, proxima.raca]


static func nome_do_galo(galo: Galo) -> String:
	return galo.nome if galo.nome != "" else galo.get_raca()


## Os outros galos do plantel, a partir de quem vem depois de quem esta no caixote (a ordem do "Trocar").
static func reservas(plantel: Array[Galo], atual: Galo) -> Array[Galo]:
	var onde: int = plantel.find(atual)
	var saida: Array[Galo] = []
	for i: int in range(1, plantel.size()):
		saida.append(plantel[(onde + i) % plantel.size()])
	return saida


func descansar() -> void:
	if Dados.descansa_no_caixote():
		atualiza()


func trocar() -> void:
	var galo: Galo = Dados.galo_do_torneio()
	var fila: Array[Galo] = reservas(Dados.get_galos(), galo)
	if fila.is_empty() or not Dados.troca_no_torneio(fila[0]):
		return
	atualiza()


## Refaz o que muda com a escolha: os galos, o cansaco e os botoes.
func atualiza() -> void:
	var galo: Galo = Dados.galo_do_torneio()
	if galo == null:
		return
	var escolha: String = Dados.escolha_do_torneio()
	if _dinamico != null:
		_dinamico.free()
	_galos.clear()
	_dinamico = Control.new()
	_dinamico.name = "Galos"
	_dinamico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dinamico)
	var sentado: bool = escolha == Dados.ESCOLHA_DESCANSO
	galo_no_caixote = _galo_em(galo, PE_NO_CAIXOTE, "dizzy" if galo.cansaco >= 3 and not sentado else "idle")
	galo_no_caixote.name = "GaloNoCaixote"
	var fila: Array[Galo] = reservas(Dados.get_galos(), galo)
	for i: int in mini(fila.size(), RESERVAS_A_MOSTRA):
		var pe: Vector2 = Vector2(POLEIRO_X + 18.0 + POLEIRO_PASSO * float(i), POLEIRO_Y + 2.0)
		_galo_em(fila[i], pe, "idle").name = "Reserva%d" % i
		# Rotulos em duas alturas: lado a lado eles se encostavam
		var marca: Label = PecasUI.rotulo(
			_dinamico, "cansaço %d" % fila[i].cansaco,
			Rect2(pe.x - 28.0, POLEIRO_Y + 8.0 + CANSACO_DEGRAU * float(i % 2), 56.0, 12.0), HORIZONTAL_ALIGNMENT_CENTER
		)
		marca.name = "CansacoReserva%d" % i
	if fila.is_empty():
		var vazio: Label = PecasUI.rotulo(
			_dinamico, TEXTO_POLEIRO_VAZIO, Rect2(POLEIRO_X - 14.0, POLEIRO_Y - 20.0, 182.0, 12.0), HORIZONTAL_ALIGNMENT_CENTER
		)
		vazio.name = "PoleiroVazio"
	rotulo_nome.text = nome_do_galo(galo)
	rotulo_cansaco.text = Cansaco.texto(galo.cansaco)
	for i: int in segmentos.size():
		segmentos[i].color = COR_CANSACO if i < galo.cansaco else COR_SEGMENTO_VAZIO
	rotulo_aviso.text = texto_do_aviso(escolha, galo)
	botao_descansar.disabled = escolha != "" or galo.cansaco <= 0 or Dados.torneio.is_empty()
	botao_trocar.disabled = escolha == Dados.ESCOLHA_DESCANSO or fila.is_empty() or Dados.torneio.is_empty()


static func texto_do_aviso(escolha: String, galo: Galo) -> String:
	if escolha == Dados.ESCOLHA_DESCANSO:
		return TEXTO_DESCANSADO
	if escolha == Dados.ESCOLHA_TROCA:
		return TEXTO_TROCADO
	return TEXTO_SEM_CANSACO if galo.cansaco <= 0 else TEXTO_CAIXOTE


func _galo_em(galo: Galo, pe: Vector2, clipe: String) -> GaloVisual:
	var visual: GaloVisual = GaloVisual.new()
	visual.configurar(galo)
	_dinamico.add_child(visual)
	if visual.sprite != null:
		visual.sprite.position = (pe - visual.apoio()).round()
	visual.tocar(clipe)
	_galos.append(visual)
	return visual


func _placa_escura(texto: String, area: Rect2) -> Label:
	var rotulo: Label = PecasUI.rotulo(self, texto, area, HORIZONTAL_ALIGNMENT_CENTER)
	rotulo.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	return rotulo


func _bloco(area: Rect2, cor: Color) -> ColorRect:
	var no: ColorRect = ColorRect.new()
	no.position = area.position
	no.size = area.size
	no.color = cor
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(no)
	return no


func lutar() -> void:
	if luta == null:
		return
	Global.prepara_luta_campanha(luta)
	var galo: Galo = Dados.galo_do_torneio()
	if luta.galo_obrigatorio != "":
		galo = Global.galo_da_luta_campanha(luta)
	if galo == null:
		_trocar_cena(Global.CENA_SELECAO)
		return
	_trocar_cena(Global.cena_da_luta_campanha(galo))


func _ao_voltar() -> void:
	_trocar_cena(Global.cena_base())


func _trocar_cena(destino: String) -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)
