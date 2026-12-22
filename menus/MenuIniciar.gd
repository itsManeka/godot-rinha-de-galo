extends Control

const COR_NORMAL: Color = Color(1, 1, 1, 1)
# Foco quase nao muda o brilho da imagem do modo (a imagem e opaca: 1.3 a deixava creme); quem marca o foco e o anel
const COR_FOCO: Color = Color(1.04, 1.04, 1.04, 1)
const COR_APERTADO: Color = Color(0.7, 0.7, 0.7, 1)

const DESTINO_AVIARIO: String = "res://menus/Aviario.tscn"
const DESTINO_LOJA: String = "res://menus/Loja.tscn"
const DESTINO_SELECAO: String = "res://menus/SelecionarGalo.tscn"
const DESTINO_OPCOES: String = "res://menus/Opcoes.tscn"

# Modo selecionado ao abrir: a descricao dele fica visivel desde o 1o quadro (D3=B)
const MODO_PADRAO: String = "Aviario"

# Ordem dos modos (coluna do GridContainer) e fundo de cada um (f770 T5: botao do kit 64x64 por baixo da imagem)
const MODOS: Array[String] = ["Aviario", "Comprar", "Rinha", "Mestre"]
const PASSO_MODO: float = 72.0
# x do 1o modo no quadro 480x270 (f852 T5: modos 64x64 a cada 72 px, 8 px entre eles)
const X_PRIMEIRO_MODO: float = 100.0
const TEX_BOTAO_NORMAL: Texture2D = preload("res://assets/ui/botao-normal.png")
const TEX_BOTAO_APERTADO: Texture2D = preload("res://assets/ui/botao-apertado.png")

# Anel de foco do `cta` (folga da ref): a peca cresce alem do card 64x64 para o anel aparecer em volta da imagem opaca
const ANEL_LADO: float = 2.0
const ANEL_CIMA_BAIXO: float = 3.0
const TEX_CHEIO: Texture2D = preload("res://assets/ui/cheio-normal.png")

# Botoes de link do Sobre (D4=A: nenhum link inline no texto). Lista fechada de URLs fixas.
const LINKS: Dictionary = {
	"Link1J": "https://itch.io/jam/1jam-secreto",
	"LinkJT": "https://twitter.com/jamtasticgd",
	"LinkLJ": "https://etrealjunior.itch.io/",
	"LinkiM": "https://campsite.bio/emanuel.ozorio",
}

# Troca de cena e abertura de URL injetaveis (teste); vazio = engine
var trocar_cena: Callable = Callable()
var abrir_url: Callable = Callable()

# Modo cujo fundo esta em `cta` (a acao principal da tela)
var modo_selecionado: String = ""

# Quadro (process) da ultima abertura/fechamento do Sobre
var _quadro_abertura: int = -1
var _quadro_fecho: int = -1

@onready var dinheiro: Label = $Dinheiro
@onready var rotulo_dinheiro: Label = $LabelDinheiro
@onready var rolagem_descricao: ScrollContainer = $RolagemDescricao
@onready var descricao: Label = $RolagemDescricao/Descricao
@onready var informacao: Panel = $Infos

# Saldo (f862a1): base do quadro 480x270 (offset 252..264 de hoje, com insets = 0) e a altura da linha
const SALDO_BASE_PADRAO: float = 264.0
const SALDO_ALTURA: float = 12.0
# Faixa vertical (topo, base) de cada controle do bloco de baixo no .tscn com insets 0: sobe junto com o saldo (G-EXCECAO f857 corr4)
const BLOCO_DE_BAIXO: Dictionary = {
	"FundoAviario": Vector2(116.0, 180.0),
	"FundoComprar": Vector2(116.0, 180.0),
	"FundoRinha": Vector2(116.0, 180.0),
	"FundoMestre": Vector2(116.0, 180.0),
	"GridContainer": Vector2(116.0, 203.0),
	"PlacaRotulo": Vector2(184.0, 208.0),
	"PlacaDescricao": Vector2(216.0, 244.0),
	"RolagemDescricao": Vector2(216.0, 244.0),
}

func _ready() -> void:
	informacao.visible = false
	GameState.safe_area_mudou.connect(_ao_mudar_safe_area)
	_ajusta_saldo(GameState.safe_insets)
	dinheiro.text = Formato.dinheiro(Dados.get_dinheiro())
	for botao: TextureButton in botoes_modo():
		_liga_estados(botao)
	_liga_links()
	selecionar(MODO_PADRAO)
	($GridContainer.get_node(MODO_PADRAO) as TextureButton).grab_focus()
	_monta_botao_campanha()
	MovimentoUI.entra_tela(self)
	GameState.publicar(PonteEstado.FASE_MENU)

# Entrada da campanha (ADR 0013): botao de destaque ao lado do logo. Montado por codigo ate a tela do menu ser
# recomposta na esteira com a campanha como acao principal.
const CAMPANHA_RETANGULO: Rect2 = Rect2(300.0, 56.0, 156.0, 44.0)
const CAMPANHA_ROTULO_NOVA: String = "Campanha"
const CAMPANHA_ROTULO_CONTINUAR: String = "Continuar"
var botao_campanha: Button = null

func _monta_botao_campanha() -> void:
	botao_campanha = Button.new()
	botao_campanha.name = "Campanha"
	botao_campanha.theme_type_variation = &"Cta"
	botao_campanha.text = CAMPANHA_ROTULO_CONTINUAR if Dados.prologo_visto else CAMPANHA_ROTULO_NOVA
	botao_campanha.position = CAMPANHA_RETANGULO.position
	botao_campanha.size = CAMPANHA_RETANGULO.size
	botao_campanha.pressed.connect(_on_Campanha_pressed)
	add_child(botao_campanha)

func _on_Campanha_pressed() -> void:
	_vai_para(destino_da_campanha())

## Para onde o botao da campanha leva: o prologo na primeira vez; depois a base (granja, se ja abriu) ou a campanha.
func destino_da_campanha() -> String:
	if not Dados.prologo_visto:
		Dados.marca_prologo_visto()
		var campanha: CampanhaDef = CampanhaDef.padrao()
		return Global.cena_com_falas(campanha.prologo, Global.CENA_CAMPANHA, campanha.fundo_prologo)
	if Global.cena_base() == Global.CENA_GRANJA:
		return Global.CENA_GRANJA
	return Global.CENA_CAMPANHA

func _ao_mudar_safe_area(insets: Dictionary) -> void:
	_ajusta_saldo(insets)

# O saldo (rotulo + valor) fica acima do inset inferior publicado (`safe.base`); com base 0 (ou ate 6 px) fica onde estava
func _ajusta_saldo(insets: Dictionary) -> void:
	var base: float = float(insets.get("base", 0))
	var fundo: float = minf(SALDO_BASE_PADRAO, Quadro.logico().y - base)
	rotulo_dinheiro.offset_bottom = fundo
	rotulo_dinheiro.offset_top = fundo - SALDO_ALTURA
	# Valor (fonte 15, FontVariation de FonteTextoPlaca com spacing_bottom -2, medido no Godot 4.7.2): ascent 17 / descent 3 /
	# altura 20; a base da fonte sem o wrapper, em 15, da ascent 15 / descent 5 / altura 20. O -2 nao encurta a altura: tira
	# 2 px do descent e os soma ao ascent. Linha de base do rotulo = topo do rotulo + ascent dele (9 em 10 px); a caixa do valor
	# comeca em essa linha - ascent do valor (17), entao a base do texto do valor cai na mesma linha. Altura = minima do Label (20)
	# e a caixa termina em `fundo` com insets 0 (264)
	var base_linha: float = rotulo_dinheiro.offset_top + rotulo_dinheiro.get_theme_font("font").get_ascent(rotulo_dinheiro.get_theme_font_size("font_size"))
	dinheiro.offset_top = base_linha - dinheiro.get_theme_font("font").get_ascent(dinheiro.get_theme_font_size("font_size"))
	dinheiro.offset_bottom = dinheiro.offset_top + dinheiro.get_combined_minimum_size().y
	# G-EXCECAO (f857 corr4): o saldo subiu `subida` px; o bloco de baixo (placa da descricao, grade dos modos, placa do rotulo) sobe o mesmo tanto
	var subida: float = SALDO_BASE_PADRAO - fundo
	for no: String in BLOCO_DE_BAIXO:
		var faixa: Vector2 = BLOCO_DE_BAIXO[no]
		var controle: Control = get_node(no) as Control
		controle.offset_top = faixa.x - subida
		controle.offset_bottom = faixa.y - subida

func botoes_modo() -> Array[TextureButton]:
	var botoes: Array[TextureButton] = []
	for nome_botao: String in MODOS:
		botoes.append($GridContainer.get_node(nome_botao) as TextureButton)
	return botoes

# Foco (teclado) e pressionado (toque/clique) do TextureButton: a textura e a mesma, o estado muda so o brilho
func _liga_estados(botao: TextureButton) -> void:
	botao.focus_entered.connect(_pinta.bind(botao, COR_FOCO))
	botao.focus_entered.connect(selecionar.bind(String(botao.name)))
	botao.focus_exited.connect(_pinta.bind(botao, COR_NORMAL))
	botao.button_down.connect(_pinta.bind(botao, COR_APERTADO))
	botao.button_down.connect(_fundo_apertado.bind(String(botao.name)))
	botao.button_up.connect(_pinta_solto.bind(botao))
	botao.button_up.connect(_atualiza_fundos)

func _liga_links() -> void:
	for nome_link: String in LINKS:
		var botao: Button = informacao.get_node(nome_link) as Button
		botao.pressed.connect(_abre_link.bind(str(LINKS[nome_link])))

func _abre_link(url: String) -> void:
	if abrir_url.is_valid():
		abrir_url.call(url)
	else:
		OS.shell_open(url)

func _pinta_solto(botao: TextureButton) -> void:
	_pinta(botao, COR_FOCO if botao.has_focus() else COR_NORMAL)

func _pinta(botao: TextureButton, cor: Color) -> void:
	botao.self_modulate = cor

func _vai_para(destino: String) -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	else:
		get_tree().change_scene_to_file(destino)

# Descricao sempre visivel do modo selecionado (foco, mouse ou a selecao padrao inicial)
func selecionar(nome_modo: String) -> void:
	descricao.text = texto_modo(nome_modo)
	rolagem_descricao.scroll_vertical = 0
	modo_selecionado = nome_modo
	_atualiza_fundos()

# Selecionado = `cta` em foco; os demais = botao normal; a placa do rotulo acompanha o selecionado
func _atualiza_fundos() -> void:
	for nome_modo: String in MODOS:
		var estilo: StyleBoxTexture = (
			_estilo_cta_foco() if nome_modo == modo_selecionado else _estilo(TEX_BOTAO_NORMAL, 17.0, 19.0)
		)
		_fundo(nome_modo).add_theme_stylebox_override("panel", estilo)
	var indice: int = MODOS.find(modo_selecionado)
	var placa: Panel = $PlacaRotulo as Panel
	placa.visible = indice >= 0
	if indice >= 0:
		placa.position.x = X_PRIMEIRO_MODO + PASSO_MODO * indice
		placa.add_theme_stylebox_override("panel", _estilo(TEX_CHEIO, 6.0, 3.0))

func _fundo_apertado(nome_modo: String) -> void:
	_fundo(nome_modo).add_theme_stylebox_override("panel", _estilo(TEX_BOTAO_APERTADO, 17.0, 19.0))

func _fundo(nome_modo: String) -> Panel:
	return get_node("Fundo%s" % nome_modo) as Panel

# Estilo `focus` da peca `cta` do tema (copia: o recurso do tema e de todas as telas), com o anel fora da imagem
func _estilo_cta_foco() -> StyleBoxTexture:
	var estilo: StyleBoxTexture = (get_theme_stylebox("focus", "Cta") as StyleBoxTexture).duplicate() as StyleBoxTexture
	estilo.expand_margin_left = ANEL_LADO
	estilo.expand_margin_right = ANEL_LADO
	estilo.expand_margin_top = ANEL_CIMA_BAIXO
	estilo.expand_margin_bottom = ANEL_CIMA_BAIXO
	return estilo

func _estilo(textura: Texture2D, margem: float, margem_baixo: float) -> StyleBoxTexture:
	var estilo: StyleBoxTexture = StyleBoxTexture.new()
	estilo.texture = textura
	estilo.texture_margin_left = margem
	estilo.texture_margin_top = margem
	estilo.texture_margin_right = margem
	estilo.texture_margin_bottom = margem_baixo
	return estilo

func texto_modo(nome_modo: String) -> String:
	match nome_modo:
		"Aviario":
			return "Visualize e gerencie seus galos."
		"Comprar":
			return "Compre galos novos ou ração para aumentar o poder de seus galos."
		"Rinha":
			return texto_rinha()
		"Mestre":
			return "Derrote os 5 campeões e seus galos especiais e seja o Rei dos Galos."
	return ""

func _on_Rinha_button_down() -> void:
	Global.prepara_luta_de_rua()
	_vai_para(DESTINO_SELECAO)

func _on_Aviario_button_down() -> void:
	_vai_para(DESTINO_AVIARIO)

func _on_Comprar_button_down() -> void:
	_vai_para(DESTINO_LOJA)

func _on_Mestre_button_down() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.reseta_campeao()
	_vai_para(DESTINO_SELECAO)

func _on_Aviario_mouse_entered() -> void:
	selecionar("Aviario")

func _on_Comprar_mouse_entered() -> void:
	selecionar("Comprar")

func _on_Rinha_mouse_entered() -> void:
	selecionar("Rinha")

func texto_rinha() -> String:
	var balanceamento: Balanceamento = Balanceamento.padrao()
	return (
		"Entrada de R$%s. Vença para levar o cachê de R$%s e a gorjeta da torcida: quanto mais estilo, mais ela paga."
		% [
			Formato.dinheiro(balanceamento.entrada_rinha),
			Formato.dinheiro(balanceamento.cache_vitoria)
		]
	)

func _on_Mestre_mouse_entered() -> void:
	selecionar("Mestre")

func _on_Fechar_button_down() -> void:
	fecha_sobre()

func _on_Opcoes_button_down() -> void:
	_vai_para(DESTINO_OPCOES)

func _on_Sobre_button_down() -> void:
	abre_sobre()

# Sobre aberto: o menu por baixo sai de cena (Sobre/Opcoes somem, modos sem foco) e o 1o link (1J, em foco na YAML)
# assume o foco; o Fechar (que a YAML poe sobre o Sobre) segue alcancavel pelas setas. O toque gera o mouse emulado no mesmo quadro, no mesmo ponto: sem a guarda de quadro o
# Fechar fecharia e o Sobre recem-visivel reabriria (A2 da f684).
func abre_sobre() -> void:
	if informacao.visible or _quadro_fecho == Engine.get_process_frames():
		return
	_quadro_abertura = Engine.get_process_frames()
	informacao.visible = true
	_menu_ativo(false)
	(informacao.get_node("Link1J") as Button).grab_focus()
	GameState.publicar_sub_menu(PonteEstado.SUB_SOBRE)

func fecha_sobre() -> void:
	if not informacao.visible or _quadro_abertura == Engine.get_process_frames():
		return
	_quadro_fecho = Engine.get_process_frames()
	informacao.visible = false
	_menu_ativo(true)
	($Sobre as Button).grab_focus()
	GameState.publicar_sub_menu("")

func _menu_ativo(ativo: bool) -> void:
	$Sobre.visible = ativo
	$Opcoes.visible = ativo
	botao_campanha.visible = ativo
	for botao: TextureButton in botoes_modo():
		botao.focus_mode = Control.FOCUS_ALL if ativo else Control.FOCUS_NONE
