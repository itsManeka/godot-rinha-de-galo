extends Panel

## "Dividir o milho" apertado na caixa do Vinculo (so quando `ativar_vinculo(true)`): quem decide e o aviario.
signal dividir_milho_pedido

# Ficha do galo (f770 T7, `painel_galo.yaml`): placa creme com nome, retrato, 4 atributos e descricao que rola dentro da
# placa. Reusado pelo Aviario e pelo Rei dos Galos: a API publica e `preenche(galo)`.

# Nome da raca: fonte da cena (20) e piso de legibilidade; encolhe de 1 em 1 ate o nome caber no no `Raca`
const FONTE_NOME_MAXIMA: int = 20
const FONTE_NOME_MINIMA: int = 8

## Atributos em barra: escala comum a todos os galos (valor que enche a barra), icone e cor. A linha de cada um segue os
## nos `<nome>Texto` e `<nome>` da cena.
const ATRIBUTOS: Array[Dictionary] = [
	{"no": "Tamanho", "icone": "ic_tamanho", "maximo": 1.6, "cor": Color(0.85, 0.55, 0.2)},
	{"no": "Forca", "icone": "ic_forca", "maximo": 200.0, "cor": Color(0.82, 0.25, 0.16)},
	{"no": "Velocidade", "icone": "ic_velocidade", "maximo": 120.0, "cor": Color(0.35, 0.65, 0.22)},
	{"no": "Resistencia", "icone": "ic_resistencia", "maximo": 60.0, "cor": Color(0.2, 0.52, 0.78)},
]
const BARRA_ALTURA: float = 6.0
const BARRA_LARGURA_MINIMA: float = 4.0
## Jeito de lutar por temperamento (`Galo.temperamento`), em palavras.
const JEITOS: Dictionary = {
	"agressivo": "agressivo",
	"contra_atacador": "contra-atacador",
	"veloz": "veloz",
	"pesado": "pesado",
}
const JEITO_PADRAO: String = "equilibrado"
## Ficha resumida (selecao e aviario): a descricao mostra 2 linhas; "mais" abre o texto por cima dos atributos.
const LINHAS_DO_RESUMO: int = 2
const RESUMO_DIREITA: float = 286.0
const BOTAO_MAIS: Rect2 = Rect2(294.0, 148.0, 58.0, 36.0)
const TOPO_DO_TEXTO_ABERTO: float = 30.0
const COR_PAPEL: Color = Color(0.93, 0.85, 0.66)
## Cansaco do torneio: faixa com a barrinha no pe do retrato, so com o Galo cansado.
const AREA_CANSADO: Rect2 = Rect2(41.0, 108.0, 96.0, 18.0)
const PONTO_CANSADO: Vector2 = Vector2(15.0, 3.0)
const COR_CANSADO: Color = Color("e8622c")
const COR_CANSADO_VAZIO: Color = Color(0.35, 0.3, 0.3, 1.0)
## Vinculo (Conexao): botao no canto que abre a caixa por cima dos atributos; a Raca encolhe para dar lugar a ele.
const BOTAO_VINCULO: Rect2 = Rect2(292.0, 2.0, 60.0, 34.0)
const RACA_COM_VINCULO_DIREITA: float = 284.0
const AREA_VINCULO: Rect2 = Rect2(12.0, 30.0, 342.0, 162.0)
## Trilho de cinco marcos da Conexao: o marco L fica no centro x = MARCO_X0 + MARCO_PASSO * (L - 1).
const MARCO_X0: float = 55.0
const MARCO_PASSO: float = 63.0
const MARCO_LARGURA: float = 62.0
const MARCO_Y_NOME: float = 38.0
const MARCO_ALTURA_NOME: float = 14.0
const MARCO_Y_BOLINHA: float = 56.0
const MARCO_LADO_BOLINHA: float = 8.0
const TRILHO_Y: float = 60.0
const TRILHO_ALTURA: float = 3.0
const MARCO_Y_FALTAM: float = 66.0
## Tres cartas (Gosto, Dom, Canto) lado a lado; o icone de 32 px fica no topo e o texto embaixo.
const CARTA_Y: float = 80.0
const CARTA_ALTURA: float = 76.0
const CARTA_LARGURA: float = 102.0
const CARTA_PASSO: float = 106.0
const CARTA_X0: float = 24.0
const LADO_ICONE_CARTA: float = 32.0
const TAMANHO_TEXTO_CARTA: int = 8
const COR_CARTA_TRAVADA: Color = Color(0.5, 0.5, 0.5, 1.0)
const COR_MARCO_PASSADO: Color = Color(0.95, 0.72, 0.2, 1.0)
const COR_MARCO_FUTURO: Color = Color(0.55, 0.5, 0.4, 1.0)
const COR_RACHADURA: Color = Color("ff6a52")
const TEXTO_RACHADA: String = "A Conexão rachou: sem Canto até o fim da Estrada Velha."
const COR_REMENDO: Color = Color("ffd23a")
const LARGURA_RACHADURA: float = 2.0
const LARGURA_REMENDO: float = 3.0
const AREA_AVISO_VINCULO: Rect2 = Rect2(24.0, 156.0, 170.0, 34.0)
const BOTAO_MILHO: Rect2 = Rect2(202.0, 156.0, 140.0, 34.0)
## Familia do Galo, na faixa de baixo da caixa (ao lado do "Dividir o milho"): o ovo dela, o nome com o Dom de granja e a
## linha do Dom. O aviso do milho toma o lugar enquanto aparece.
const ICONE_FAMILIA: Rect2 = Rect2(20.0, 156.0, 32.0, 32.0)
const AREA_NOME_FAMILIA: Rect2 = Rect2(54.0, 154.0, 146.0, 12.0)
const AREA_DOM_FAMILIA: Rect2 = Rect2(54.0, 165.0, 146.0, 22.0)

## Barra cheia de cada atributo, pelo nome do no.
var barras: Dictionary = {}
var botao_mais: Button = null
var rotulo_jeito: Label = null

var _resumo: bool = false
var _aberta: bool = false
var _larguras: Dictionary = {}
var _fundo_do_texto: Panel = null
## Galo da ficha (para o Vinculo se reescrever) e os nos da caixa do Vinculo (escondidos ate abrir).
var _galo: Galo = null
var _vinculo_nos: Array[Control] = []
var botao_vinculo: Button = null
var botao_milho: Button = null
var _vinculo_faltam: Label = null
var _vinculo_marcos: Array[Label] = []
var _vinculo_trilho_cheio: ColorRect = null
var _vinculo_bolinhas: Array[ColorRect] = []
var _vinculo_cartas: Dictionary = {}
var _vinculo_aviso: Label = null
var _familia_nos: Array[Control] = []
var _familia_icone: TextureRect = null
var _familia_nome: Label = null
var _familia_dom: Label = null
## A rachadura sobre o marco Sintonia (Garra e Canto) quando a Conexao do galo esta rachada.
var _rachadura: Control = null
## A faixa de cansaco (null com o Galo descansado).
var cansado: Control = null

@onready var raca: Label = $Raca
@onready var retrato: TextureRect = $Retrato
@onready var tamanho: Label = $Tamanho
@onready var forca: Label = $Forca
@onready var velocidade: Label = $Velocidade
@onready var resistencia: Label = $Resistencia
@onready var rolagem: ScrollContainer = $Rolagem
@onready var descricao: RichTextLabel = $Rolagem/Descricao
@onready var indicio: Polygon2D = $IndicioRolagem


func _ready() -> void:
	_monta_barras()
	_ajusta_altura_da_rolagem()
	var barra: ScrollBar = rolagem.get_v_scroll_bar()
	barra.changed.connect(_atualiza_indicio)
	barra.value_changed.connect(_atualiza_indicio_valor)
	descricao.resized.connect(_atualiza_indicio)
	rolagem.resized.connect(_atualiza_indicio)
	_atualiza_indicio()


## Liga a ficha resumida: jeito de lutar, descricao em 2 linhas e o botao "mais".
func ativar_resumo() -> void:
	if _resumo:
		return
	_resumo = true
	rotulo_jeito = PecasUI.rotulo_placa(self, "", Rect2(16.0, 132.0, 272.0, 14.0))
	rotulo_jeito.name = "Jeito"
	rotulo_jeito.add_theme_font_override("font", ($ForcaTexto as Label).get_theme_font("font"))
	_fundo_do_texto = PecasUI.faixa(self, Rect2(), COR_PAPEL)
	_fundo_do_texto.name = "FundoDoTexto"
	move_child(rotulo_jeito, rolagem.get_index())
	move_child(_fundo_do_texto, rolagem.get_index())
	botao_mais = PecasUI.botao(self, "mais", BOTAO_MAIS)
	botao_mais.name = "Mais"
	botao_mais.pressed.connect(alternar_descricao)
	rolagem.offset_right = RESUMO_DIREITA
	# A seta embaixo ja diz que ha mais texto: sem a barra escura ao lado das 2 linhas
	rolagem.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	descricao.custom_minimum_size.x = 60.0
	_aplica_abertura(false)


## Abre ou recolhe a descricao inteira (so na ficha resumida).
func alternar_descricao() -> void:
	_aplica_abertura(not _aberta)


func descricao_aberta() -> bool:
	return _aberta


func _aplica_abertura(aberta: bool) -> void:
	_aberta = aberta
	var linha: int = _altura_de_linha()
	var linhas: int = LINHAS_DO_RESUMO
	if aberta:
		var altura: float = offset_bottom - offset_top + rolagem.offset_bottom - TOPO_DO_TEXTO_ABERTO
		linhas = maxi(LINHAS_DO_RESUMO, floori(altura / float(linha)))
	rolagem.offset_top = rolagem.offset_bottom - float(linhas * linha)
	rolagem.scroll_vertical = 0
	botao_mais.text = "menos" if aberta else "mais"
	_fundo_do_texto.visible = aberta
	var topo: float = offset_bottom - offset_top + rolagem.offset_top
	_fundo_do_texto.position = Vector2(8.0, topo - 3.0)
	_fundo_do_texto.size = Vector2(offset_right - offset_left - 16.0, float(linhas * linha) + 6.0)
	_atualiza_indicio.call_deferred()


# Icone, trilho e barra cheia de cada atributo, abaixo da descricao na ordem de desenho
func _monta_barras() -> void:
	for dados: Dictionary in ATRIBUTOS:
		var nome_no: String = dados["no"]
		var texto: Label = get_node(nome_no + "Texto") as Label
		var valor: Label = get_node(nome_no) as Label
		var meio: float = (texto.offset_top + texto.offset_bottom) / 2.0
		var icone: TextureRect = PecasUI.imagem(
			self, PecasUI.arte_de_menu(str(dados["icone"])), Vector2(texto.offset_left - 18.0, meio - 8.0)
		)
		icone.name = "Icone" + nome_no
		var inicio: float = texto.offset_left + 70.0
		var largura: float = valor.offset_left + 8.0 - inicio
		var area: Rect2 = Rect2(inicio, meio - BARRA_ALTURA / 2.0, largura, BARRA_ALTURA)
		var trilho: NinePatchRect = _barra("atributo_trilho", area)
		trilho.name = "Trilho" + nome_no
		var cheio: NinePatchRect = _barra("atributo_cheio", area)
		cheio.name = "Barra" + nome_no
		cheio.modulate = dados["cor"]
		barras[nome_no] = cheio
		_larguras[nome_no] = largura
		for no: Control in [icone, trilho, cheio]:
			move_child(no, rolagem.get_index())


func _barra(arte: String, area: Rect2) -> NinePatchRect:
	var no: NinePatchRect = NinePatchRect.new()
	no.texture = PecasUI.arte_de_menu(arte)
	no.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	no.patch_margin_left = 2
	no.patch_margin_top = 2
	no.patch_margin_right = 2
	no.patch_margin_bottom = 2
	no.position = area.position
	no.size = area.size
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(no)
	return no


func _enche_barras(galo: Galo) -> void:
	var valores: Dictionary = {
		"Tamanho": galo.get_tamanho(),
		"Forca": float(galo.get_forca()),
		"Velocidade": float(galo.get_velocidade_maxima()),
		"Resistencia": float(galo.get_resistencia()),
	}
	for dados: Dictionary in ATRIBUTOS:
		var nome_no: String = dados["no"]
		var fracao: float = clampf(float(valores[nome_no]) / float(dados["maximo"]), 0.0, 1.0)
		var cheio: NinePatchRect = barras[nome_no]
		cheio.size.x = maxf(BARRA_LARGURA_MINIMA, roundf(fracao * float(_larguras[nome_no])))


func _atualiza_indicio_valor(_valor: float) -> void:
	_atualiza_indicio()


# f853a: seta para baixo na margem de baixo da placa, abaixo da janela da descricao, enquanto ainda ha texto para rolar
# (descricao maior que a janela e fim ainda nao alcancado); descricao curta ou rolagem no fim: sem seta.
func _atualiza_indicio() -> void:
	var sobra: float = descricao.size.y - rolagem.size.y
	var falta_rolar: bool = sobra > 0.5 and float(rolagem.scroll_vertical) < sobra - 1.0
	indicio.visible = falta_rolar
	indicio.position = Vector2(rolagem.position.x + rolagem.size.x - 12.0, rolagem.position.y + rolagem.size.y + 2.0)
	if botao_mais != null:
		botao_mais.visible = (_aberta or descricao.size.y > float(LINHAS_DO_RESUMO * _altura_de_linha()) + 0.5) and not vinculo_aberto()


# A janela da descricao mostra so linhas inteiras: a folga que a cena reserva (offset_bottom - offset_top, ja com os
# overrides da cena consumidora) vira N x altura de linha da fonte efetiva da `Descricao` (N = floor, minimo 1). A borda
# de baixo fica onde a cena a pos; o topo sobe/desce. A altura de linha e lida da fonte em runtime, nunca numero magico.
func _ajusta_altura_da_rolagem() -> void:
	var linha: int = _altura_de_linha()
	var folga: float = rolagem.offset_bottom - rolagem.offset_top
	var linhas: int = maxi(1, floori(folga / float(linha)))
	rolagem.offset_top = rolagem.offset_bottom - float(linhas * linha)


func _altura_de_linha() -> int:
	var fonte: Font = descricao.get_theme_font("normal_font")
	var corpo: int = descricao.get_theme_font_size("normal_font_size")
	return maxi(1, ceili(fonte.get_height(corpo)) + descricao.get_theme_constant("line_separation"))


func preenche(galo: Galo) -> void:
	# Com nome do jogador, o nome vem primeiro e a raca entre parenteses (ex.: "Treze (Índio Combatente)")
	raca.text = "%s (%s)" % [galo.nome, galo.get_raca()] if galo.nome != "" else galo.get_raca()
	_ajusta_fonte_do_nome()
	tamanho.text = Formato.decimal(galo.get_tamanho())
	forca.text = str(galo.get_forca())
	velocidade.text = str(galo.get_velocidade_maxima())
	resistencia.text = str(galo.get_resistencia())
	_enche_barras(galo)
	if _resumo:
		rotulo_jeito.text = "Jeito de lutar: %s" % JEITOS.get(galo.temperamento, JEITO_PADRAO)
		_aplica_abertura(false)
	# Topo antes de trocar o texto: com o scroll preso no fim do galo longo anterior, o ScrollContainer mantinha a barra do
	# texto antigo ao entrar um galo curto. `reset_size` + `queue_sort` fazem a janela reavaliar a barra com o texto novo.
	rolagem.scroll_vertical = 0
	descricao.text = str(galo.get_descricao())
	descricao.reset_size()
	rolagem.queue_sort()
	rolagem.scroll_vertical = 0
	retrato.texture = _retrato_de(galo)
	_galo = galo
	if _vinculo_aviso != null:
		_vinculo_aviso.text = TEXTO_RACHADA if Dados.conexao_rachada(galo) else ""
	_mostra_cansaco(galo)
	atualiza_vinculo()
	_atualiza_indicio.call_deferred()


func _mostra_cansaco(galo: Galo) -> void:
	if cansado != null:
		cansado.free()
		cansado = null
	if galo.cansaco <= 0:
		return
	cansado = Control.new()
	cansado.name = "Cansado"
	cansado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cansado)
	move_child(cansado, retrato.get_index() + 1)
	PecasUI.faixa(cansado, AREA_CANSADO)
	var rotulo: Label = PecasUI.rotulo(
		cansado, "Cansado -%d%%" % Cansaco.perda_em_porcento(galo.cansaco),
		Rect2(AREA_CANSADO.position, Vector2(AREA_CANSADO.size.x, 12.0)), HORIZONTAL_ALIGNMENT_CENTER
	)
	rotulo.name = "Texto"
	for i: int in Cansaco.MAXIMO:
		var ponto: ColorRect = ColorRect.new()
		ponto.name = "Ponto%d" % i
		ponto.position = AREA_CANSADO.position + Vector2(11.0 + PONTO_CANSADO.x * float(i), 13.0)
		ponto.size = Vector2(PONTO_CANSADO.x - 2.0, PONTO_CANSADO.y)
		ponto.color = COR_CANSADO if i < galo.cansaco else COR_CANSADO_VAZIO
		ponto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cansado.add_child(ponto)


## Liga o Vinculo (Conexao): um botao "Vínculo" abre, por cima dos atributos, o nivel com a barra, o gosto, o Dom e o
## Canto. `com_milho` poe o "Dividir o milho" (so o aviario tem o milho da granja).
func ativar_vinculo(com_milho: bool = false) -> void:
	if not _vinculo_nos.is_empty():
		return
	raca.offset_right = RACA_COM_VINCULO_DIREITA
	botao_vinculo = PecasUI.botao(self, "Vínculo", BOTAO_VINCULO)
	botao_vinculo.name = "Vinculo"
	botao_vinculo.pressed.connect(alternar_vinculo)
	var caixa: Panel = PecasUI.placa(self, AREA_VINCULO)
	caixa.name = "VinculoCaixa"
	_vinculo_nos = [caixa]
	_monta_marcos()
	_monta_cartas()
	_monta_familia()
	_vinculo_aviso = PecasUI.rotulo_placa(self, "", AREA_AVISO_VINCULO, true)
	_vinculo_aviso.name = "VinculoAviso"
	_vinculo_nos.append(_vinculo_aviso)
	_monta_rachadura()
	# O botao de 34 px desce 6 px sobre a borda de cima da caixa (y 30): fica por cima dela para seguir clicavel aberto.
	botao_vinculo.move_to_front()
	if com_milho:
		botao_milho = PecasUI.botao(self, "Dividir o milho  %d" % int(Conexao.CUSTO_MILHO), BOTAO_MILHO)
		botao_milho.name = "DividirMilho"
		botao_milho.icon = _arte_hud("ic_milho_16")
		botao_milho.pressed.connect(func() -> void: dividir_milho_pedido.emit())
		_vinculo_nos.append(botao_milho)
	_mostra_vinculo(false)


## Cinco marcos da Conexao (nome; o atual em destaque, os passados acesos), a linha que os liga e o "faltam N" sob o proximo.
func _monta_marcos() -> void:
	var trilho_vazio: ColorRect = _retangulo(Vector2(_marco_x(1), TRILHO_Y), Vector2(_marco_x(5) - _marco_x(1), TRILHO_ALTURA), COR_MARCO_FUTURO)
	trilho_vazio.name = "VinculoTrilho"
	_vinculo_trilho_cheio = _retangulo(Vector2(_marco_x(1), TRILHO_Y), Vector2(0.0, TRILHO_ALTURA), COR_MARCO_PASSADO)
	_vinculo_trilho_cheio.name = "VinculoBarra"
	for nivel: int in range(1, Conexao.NIVEL_DESPERTAR + 1):
		var x: float = _marco_x(nivel) - MARCO_LARGURA / 2.0
		var nome: String = Conexao.nome(nivel)
		var destaque: Panel = PecasUI.faixa(self, Rect2(x, MARCO_Y_NOME - 1.0, MARCO_LARGURA, MARCO_ALTURA_NOME + 2.0), COR_MARCO_PASSADO)
		destaque.name = "VinculoDestaque%d" % nivel
		destaque.visible = false
		var rotulo: Label = PecasUI.rotulo_placa(self, nome, Rect2(x, MARCO_Y_NOME, MARCO_LARGURA, MARCO_ALTURA_NOME), false)
		rotulo.name = "VinculoMarco%d" % nivel
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_vinculo_marcos.append(rotulo)
		var bolinha: ColorRect = _retangulo(
			Vector2(_marco_x(nivel) - MARCO_LADO_BOLINHA / 2.0, MARCO_Y_BOLINHA), Vector2(MARCO_LADO_BOLINHA, MARCO_LADO_BOLINHA), COR_MARCO_FUTURO
		)
		bolinha.name = "VinculoBolinha%d" % nivel
		_vinculo_bolinhas.append(bolinha)
	_vinculo_faltam = PecasUI.rotulo_placa(self, "", Rect2(0.0, MARCO_Y_FALTAM, MARCO_LARGURA + 20.0, 12.0), false)
	_vinculo_faltam.name = "VinculoFaltam"
	_vinculo_faltam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for no: Control in _vinculo_marcos:
		_vinculo_nos.append(no)
	for bolinha_no: Control in _vinculo_bolinhas:
		_vinculo_nos.append(bolinha_no)
	_vinculo_nos.append(trilho_vazio)
	_vinculo_nos.append(_vinculo_trilho_cheio)
	_vinculo_nos.append(_vinculo_faltam)
	for destaque_no: Node in get_children():
		if destaque_no is Panel and destaque_no.name.begins_with("VinculoDestaque"):
			_vinculo_nos.append(destaque_no as Control)


## Rachadura em zigue-zague que corta o marco Sintonia, do nome a linha (contorno escuro e miolo claro).
func _monta_rachadura() -> void:
	_rachadura = Control.new()
	_rachadura.name = "VinculoRachadura"
	_rachadura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rachadura.visible = false
	add_child(_rachadura)
	# No vao depois do marco: parte a linha sem cobrir nome nenhum
	var x: float = _marco_x(Conexao.NIVEL_GARRA) + MARCO_PASSO / 2.0
	var pontos: PackedVector2Array = PackedVector2Array([
		Vector2(x + 3.0, MARCO_Y_NOME - 4.0), Vector2(x - 3.0, MARCO_Y_NOME + 6.0), Vector2(x + 3.0, MARCO_Y_NOME + 13.0),
		Vector2(x - 3.0, MARCO_Y_BOLINHA + 3.0), Vector2(x + 2.0, MARCO_Y_BOLINHA + 11.0),
	])
	for traco: Array in [[5.0, PecasUI.COR_CONTORNO], [LARGURA_RACHADURA, COR_RACHADURA]]:
		var linha: Line2D = Line2D.new()
		linha.width = float(traco[0])
		linha.default_color = traco[1]
		linha.points = pontos
		_rachadura.add_child(linha)


## Centro x do marco `nivel` (1..5) na linha da Conexao.
func _marco_x(nivel: int) -> float:
	return MARCO_X0 + MARCO_PASSO * float(nivel - 1)


func _retangulo(posicao: Vector2, medida: Vector2, cor: Color) -> ColorRect:
	var no: ColorRect = ColorRect.new()
	no.position = posicao
	no.size = medida
	no.color = cor
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(no)
	return no


## Tres cartas (Gosto, Dom, Canto): cada uma tem icone, nome e efeito; Dom e Canto travados ficam apagados com cadeado.
func _monta_cartas() -> void:
	for indice: int in range(3):
		var chave: String = ["gosto", "dom", "canto"][indice]
		var x: float = CARTA_X0 + CARTA_PASSO * float(indice)
		var carta: Panel = PecasUI.placa(self, Rect2(x, CARTA_Y, CARTA_LARGURA, CARTA_ALTURA))
		carta.name = "VinculoCarta" + chave.capitalize()
		var icone: TextureRect = PecasUI.imagem(
			self, null, Vector2(x + (CARTA_LARGURA - LADO_ICONE_CARTA) / 2.0, CARTA_Y + 2.0), Vector2(LADO_ICONE_CARTA, LADO_ICONE_CARTA)
		)
		icone.name = "VinculoIcone" + chave.capitalize()
		var titulo: Label = PecasUI.rotulo_placa(self, chave.capitalize(), Rect2(x, CARTA_Y + 32.0, CARTA_LARGURA, 12.0), false)
		titulo.name = "VinculoTitulo" + chave.capitalize()
		titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titulo.add_theme_font_size_override("font_size", TAMANHO_TEXTO_CARTA + 1)
		var texto: Label = PecasUI.rotulo_placa(self, "", Rect2(x + 4.0, CARTA_Y + 43.0, CARTA_LARGURA - 8.0, CARTA_ALTURA - 43.0), true)
		# Tres linhas (o efeito do Dom) cabem dentro da carta
		texto.add_theme_constant_override("line_spacing", -2)
		texto.name = "Vinculo" + chave.capitalize()
		texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		texto.add_theme_font_size_override("font_size", TAMANHO_TEXTO_CARTA)
		_vinculo_cartas[chave] = {"carta": carta, "icone": icone, "texto": texto, "titulo": titulo}
		for no: Control in [carta, icone, titulo, texto]:
			_vinculo_nos.append(no)


func _monta_familia() -> void:
	_familia_icone = PecasUI.imagem(self, null, ICONE_FAMILIA.position, ICONE_FAMILIA.size)
	_familia_icone.name = "VinculoFamiliaIcone"
	_familia_nome = PecasUI.rotulo_placa(self, "", AREA_NOME_FAMILIA)
	_familia_nome.name = "VinculoFamilia"
	_familia_nome.add_theme_color_override("font_color", PecasUI.COR_ALERTA)
	_familia_dom = PecasUI.rotulo_placa(self, "", AREA_DOM_FAMILIA, true)
	_familia_dom.name = "VinculoFamiliaDom"
	_familia_dom.add_theme_constant_override("line_spacing", -2)
	_familia_nos = [_familia_icone, _familia_nome, _familia_dom]
	_vinculo_nos.append_array(_familia_nos)


# Raca sem familia (especiais) nao mostra nada; com o aviso do milho na tela, ele fica no lugar.
func _atualiza_familia() -> void:
	if _familia_nos.is_empty() or _galo == null:
		return
	var familia: String = _galo.familia
	var mostra: bool = vinculo_aberto() and Familias.valida(familia) and _vinculo_aviso.text == ""
	for no: Control in _familia_nos:
		no.visible = mostra
	if not Familias.valida(familia):
		return
	_familia_icone.texture = load(Familias.icone(familia)) as Texture2D
	_familia_nome.text = "%s: %s" % [Familias.nome(familia), Familias.dom_nome(familia)]
	_familia_dom.text = Familias.dom_texto(familia)


func vinculo_aberto() -> bool:
	return not _vinculo_nos.is_empty() and _vinculo_nos[0].visible


func alternar_vinculo() -> void:
	_mostra_vinculo(not vinculo_aberto())


func _mostra_vinculo(aberto: bool) -> void:
	for no: Control in _vinculo_nos:
		no.visible = aberto
	if not aberto:
		_rachadura.visible = false
	if aberto:
		atualiza_vinculo()
	_atualiza_indicio()


## Aviso curto dentro da caixa do Vinculo (motivo de nao poder dividir o milho, ou o que ele comeu).
func mostrar_aviso(texto: String) -> void:
	if _vinculo_aviso != null:
		_vinculo_aviso.text = texto
		_atualiza_familia()


## Reescreve a caixa do Vinculo com o Galo da ficha: nivel, faltam, barra, gosto, Dom e Canto.
func atualiza_vinculo() -> void:
	if _vinculo_nos.is_empty() or _galo == null:
		return
	var rachada: bool = Dados.conexao_rachada(_galo)
	var reparada: bool = Dados.conexao_reparada(_galo)
	_rachadura.visible = vinculo_aberto() and (rachada or reparada)
	# Depois do reparo a rachadura continua la, com o remendo dourado
	var traco_miolo: Line2D = _rachadura.get_child(1) as Line2D
	traco_miolo.default_color = COR_REMENDO if reparada else COR_RACHADURA
	traco_miolo.width = LARGURA_REMENDO if reparada else LARGURA_RACHADURA
	var textos: Dictionary = textos_do_vinculo(_galo, rachada)
	var nivel: int = int(textos["nivel_numero"])
	for indice: int in range(_vinculo_marcos.size()):
		var marco: int = indice + 1
		var atual: bool = marco == nivel
		(get_node("VinculoDestaque%d" % marco) as Panel).visible = vinculo_aberto() and atual
		_vinculo_marcos[indice].add_theme_color_override("font_color", PecasUI.COR_TEXTO if atual else PecasUI.COR_CONTORNO)
		_vinculo_bolinhas[indice].color = COR_MARCO_PASSADO if marco <= nivel else COR_MARCO_FUTURO
	_vinculo_faltam.text = str(textos["faltam"])
	_vinculo_faltam.position.x = _marco_x(mini(nivel + 1, Conexao.NIVEL_DESPERTAR)) - (MARCO_LARGURA + 20.0) / 2.0
	_vinculo_trilho_cheio.size.x = roundf(_marco_x(nivel) - _marco_x(1) + float(textos["fracao"]) * MARCO_PASSO) if nivel < Conexao.NIVEL_DESPERTAR else _marco_x(5) - _marco_x(1)
	for chave: String in ["gosto", "dom", "canto"]:
		_preenche_carta(chave, textos["cartas"][chave] as Dictionary)
	_atualiza_familia()


## Uma carta: icone, nome e efeito; travada = apagada, cadeado e "Conexao N" no lugar do efeito.
func _preenche_carta(chave: String, dados: Dictionary) -> void:
	var partes: Dictionary = _vinculo_cartas[chave]
	var carta: Panel = partes["carta"]
	var icone: TextureRect = partes["icone"]
	var texto: Label = partes["texto"]
	var travada: bool = bool(dados["travada"])
	var arte: Texture2D = _arte_hud("ic_cadeado_16") if travada else _arte_do_icone(str(dados["icone"]))
	# Escala inteira da arte (2x ou 1/2 para o toque de 48 px): o pixel fica nitido
	var lado: float = float(LADO_ICONE_CARTA) if travada else float(dados["lado"])
	var x_carta: float = carta.position.x
	icone.texture = arte
	icone.size = Vector2(lado, lado)
	icone.position = Vector2(x_carta + (CARTA_LARGURA - lado) / 2.0, CARTA_Y + (LADO_ICONE_CARTA - lado) / 2.0 + 2.0)
	texto.text = str(dados["texto"])
	carta.modulate = COR_CARTA_TRAVADA if travada else Color(1.0, 1.0, 1.0, 1.0)
	(partes["titulo"] as Label).text = str(dados["titulo"])


static func _arte_do_icone(nome: String) -> Texture2D:
	return load("res://assets/hud_luta/%s.png" % nome) as Texture2D


func _arte_hud(nome: String) -> Texture2D:
	return _arte_do_icone(nome)


## Textos do Vinculo de um Galo (puro, para o GUT). Cada carta traz titulo, icone, texto e se esta travada; Dom ou Canto
## travados dizem em que Conexao destravam; raca sem Dom na tabela (especiais) deixa o Dom sem efeito.
static func textos_do_vinculo(galo: Galo, rachada: bool = false) -> Dictionary:
	var conexao: int = galo.conexao
	var nivel: int = galo.nivel_de_conexao()
	var falta: int = Conexao.falta(conexao)
	var gosto: String = Gosto.do_temperamento(galo.temperamento)
	var canto: String = Canto.do_temperamento(galo.temperamento)
	var cartas: Dictionary = {
		"gosto": {
			"titulo": "Gosto",
			"icone": "toque_esquiva" if gosto == Gosto.ESQUIVA else "toque_ataque",
			"lado": 24.0,
			"texto": _primeira_letra_maiuscula(str(Gosto.SINGULAR.get(gosto, ""))),
			"travada": false,
		},
		"dom": _carta_do_dom(galo, nivel),
		"canto": (
			{"titulo": "Canto", "icone": "ic_canto_16", "lado": 32.0, "texto": "Rachado", "travada": true}
			if rachada else _carta_do_canto(canto, nivel)
		),
	}
	return {
		"nivel_numero": nivel,
		"nivel": "Conexão: %s" % Conexao.nome(nivel),
		"faltam": "faltam %d" % falta if falta > 0 else "",
		"fracao": Conexao.fracao_do_nivel(conexao),
		"cartas": cartas,
	}


static func _carta_do_dom(galo: Galo, nivel: int) -> Dictionary:
	if not Dom.tem(galo.raca):
		return {"titulo": "Dom", "icone": "ic_garra_12", "lado": 24.0, "texto": "", "travada": false}
	var travada: bool = not Conexao.tem_dom(nivel)
	return {
		"titulo": "Dom",
		"icone": "ic_garra_12",
		"lado": 24.0,
		"texto": "Conexão %d" % Conexao.NIVEL_DOM if travada else "%s\n%s" % [Dom.nome(galo.raca), Dom.texto(galo.raca)],
		"travada": travada,
	}


static func _carta_do_canto(canto: String, nivel: int) -> Dictionary:
	var travada: bool = not Conexao.tem_garra(nivel)
	return {
		"titulo": "Canto",
		"icone": "ic_canto_16",
		"lado": 32.0,
		"texto": "Conexão %d" % Conexao.NIVEL_GARRA if travada else "%s\n%s" % [Canto.nome(canto), Canto.descricao(canto)],
		"travada": travada,
	}


static func _primeira_letra_maiuscula(texto: String) -> String:
	return texto.substr(0, 1).to_upper() + texto.substr(1)


# Retrato da composicao (quadro 96x96 de `<raca>_retrato_galo.png`); raca sem retrato cai no quadro de frente do sprite do
# jogo, ampliado em escala inteira.
func _retrato_de(galo: Galo) -> Texture2D:
	var composicao: Texture2D = RecorteFolha.retrato_composicao(galo.get_raca())
	if composicao != null:
		return composicao
	var folha: Texture2D = galo.get_sprite()
	if folha == null:
		return null
	return RecorteFolha.ampliado_no_quadro(RecorteFolha.quadro_frente(folha), RecorteFolha.ESCALA_FALLBACK)


# O `Raca` corta o texto (`clip_text`): a fonte desce ate o nome caber na largura util do no (cena a cena a largura muda).
func _ajusta_fonte_do_nome() -> void:
	var fonte: Font = raca.get_theme_font("font")
	var largura: float = raca.offset_right - raca.offset_left - raca.get_theme_stylebox("normal").get_minimum_size().x
	var corpo: int = FONTE_NOME_MAXIMA
	while corpo > FONTE_NOME_MINIMA and fonte.get_string_size(raca.text, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > largura:
		corpo -= 1
	raca.add_theme_font_size_override("font_size", corpo)
