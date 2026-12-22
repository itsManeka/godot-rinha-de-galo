extends Control

## Tela de titulo (ADR 0013): a campanha e o botao grande de destaque; os outros modos sao botoes menores com icone numa
## fileira, com uma linha curta de descricao do modo em foco. O saldo fica no topo, ao lado do Sobre e das Opcoes.

const DESTINO_AVIARIO: String = "res://menus/Aviario.tscn"
const DESTINO_LOJA: String = "res://menus/Loja.tscn"
const DESTINO_SELECAO: String = "res://menus/SelecionarGalo.tscn"
const DESTINO_OPCOES: String = "res://menus/Opcoes.tscn"

## Modo em foco ao abrir: o botao principal da campanha.
const MODO_PRINCIPAL: String = "Campanha"

## Modos da fileira, na ordem em que aparecem. `Granja` so aparece depois que ela abre.
const MODOS: Array[String] = ["Rinha", "Mestre", "Granja", "Aviario", "Comprar"]
const MODO_LARGURA: float = 88.0
const MODO_ALTURA: float = 69.0
const MODO_SEPARACAO: float = 8.0
const FILEIRA_TOPO: float = 170.0

# Botoes de link do Sobre (D4=A: nenhum link inline no texto). Lista fechada de URLs fixas.
const LINKS: Dictionary = {
	"Link1J": "https://itch.io/jam/1jam-secreto",
	"LinkJT": "https://twitter.com/jamtasticgd",
	"LinkLJ": "https://etrealjunior.itch.io/",
	"LinkiM": "https://campsite.bio/emanuel.ozorio",
}

const CAMPANHA_RETANGULO: Rect2 = Rect2(56.0, 118.0, 200.0, 46.0)
const CAMPANHA_ROTULO_NOVA: String = "Jogar"
const CAMPANHA_ROTULO_CONTINUAR: String = "Continuar"

## Fundo do bloco de baixo com insets 0 (base da linha de descricao); o bloco sobe quando `safe.base` passa disso.
const BLOCO_BASE_PADRAO: float = 264.0
## Faixa vertical (topo, base) com insets 0 dos controles que sobem com o inset inferior.
const BLOCO_DE_BAIXO: Dictionary = {
	"Campanha": Vector2(118.0, 164.0),
	"GridContainer": Vector2(FILEIRA_TOPO, FILEIRA_TOPO + MODO_ALTURA),
	"PlacaDescricao": Vector2(242.0, BLOCO_BASE_PADRAO),
	"RolagemDescricao": Vector2(242.0, BLOCO_BASE_PADRAO),
}

# Troca de cena e abertura de URL injetaveis (teste); vazio = engine
var trocar_cena: Callable = Callable()
var abrir_url: Callable = Callable()

# Modo cuja descricao esta na linha de baixo
var modo_selecionado: String = ""
var botao_campanha: Button = null

# Quadro (process) da ultima abertura/fechamento do Sobre
var _quadro_abertura: int = -1
var _quadro_fecho: int = -1

@onready var dinheiro: Label = $Dinheiro
@onready var rolagem_descricao: ScrollContainer = $RolagemDescricao
@onready var descricao: Label = $RolagemDescricao/Descricao
@onready var informacao: Panel = $Infos
@onready var fileira: GridContainer = $GridContainer


func _ready() -> void:
	informacao.visible = false
	PecasUI.cenario(self, "fundo_menu")
	_monta_saldo()
	_monta_botao_campanha()
	_monta_fileira()
	_liga_links()
	GameState.safe_area_mudou.connect(_ao_mudar_safe_area)
	_ajusta_bloco_de_baixo(GameState.safe_insets)
	dinheiro.text = Formato.dinheiro(Dados.get_dinheiro())
	selecionar(MODO_PRINCIPAL)
	botao_campanha.grab_focus()
	MovimentoUI.entra_tela(self)
	GameState.publicar(PonteEstado.FASE_MENU)


# Ficha escura com a moeda atras do valor
func _monta_saldo() -> void:
	var ficha: Panel = PecasUI.faixa(self, Rect2(290.0, 19.0, 86.0, 22.0))
	ficha.name = "FichaSaldo"
	var moeda: TextureRect = PecasUI.icone(self, "moeda", Vector2(294.0, 24.0))
	moeda.name = "Moeda"
	move_child(ficha, dinheiro.get_index())
	move_child(moeda, dinheiro.get_index())


# Entrada da campanha: montada por codigo, com o mapa como icone
func _monta_botao_campanha() -> void:
	botao_campanha = Button.new()
	botao_campanha.name = "Campanha"
	botao_campanha.theme_type_variation = &"Cta"
	botao_campanha.text = CAMPANHA_ROTULO_CONTINUAR if Dados.prologo_visto else CAMPANHA_ROTULO_NOVA
	botao_campanha.icon = PecasUI.arte_de_menu("modo_campanha")
	botao_campanha.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	botao_campanha.add_theme_constant_override("h_separation", 10)
	botao_campanha.position = CAMPANHA_RETANGULO.position
	botao_campanha.size = CAMPANHA_RETANGULO.size
	botao_campanha.pressed.connect(_on_Campanha_pressed)
	botao_campanha.focus_entered.connect(selecionar.bind(MODO_PRINCIPAL))
	botao_campanha.mouse_entered.connect(selecionar.bind(MODO_PRINCIPAL))
	add_child(botao_campanha)
	move_child(botao_campanha, fileira.get_index())


# A granja so entra na fileira depois de aberta; a fileira fica centrada com os botoes que sobraram
func _monta_fileira() -> void:
	var granja: Button = fileira.get_node("Granja") as Button
	granja.visible = Global.cena_base() == Global.CENA_GRANJA
	var total: int = 0
	for botao: Button in botoes_modo():
		botao.focus_entered.connect(selecionar.bind(String(botao.name)))
		botao.mouse_entered.connect(selecionar.bind(String(botao.name)))
		if botao.visible:
			total += 1
	var largura: float = total * MODO_LARGURA + (total - 1) * MODO_SEPARACAO
	fileira.offset_left = floorf((Quadro.logico().x - largura) / 2.0)
	fileira.offset_right = fileira.offset_left + largura


func _on_Campanha_pressed() -> void:
	_vai_para(destino_da_campanha())


## Para onde o botao principal leva: o prologo na primeira vez; depois a base (granja, se ja abriu) ou a campanha.
func destino_da_campanha() -> String:
	if not Dados.prologo_visto:
		Dados.marca_prologo_visto()
		var campanha: CampanhaDef = CampanhaDef.padrao()
		return Global.cena_com_falas(campanha.prologo, Global.CENA_CAMPANHA, campanha.fundo_prologo)
	if Global.cena_base() == Global.CENA_GRANJA:
		return Global.CENA_GRANJA
	return Global.CENA_CAMPANHA


func _ao_mudar_safe_area(insets: Dictionary) -> void:
	_ajusta_bloco_de_baixo(insets)


# O botao principal, a fileira e a descricao sobem o mesmo tanto para ficar acima do inset inferior (`safe.base`)
func _ajusta_bloco_de_baixo(insets: Dictionary) -> void:
	var base: float = float(insets.get("base", 0))
	var subida: float = maxf(0.0, BLOCO_BASE_PADRAO - (Quadro.logico().y - base))
	for no: String in BLOCO_DE_BAIXO:
		var faixa: Vector2 = BLOCO_DE_BAIXO[no]
		var controle: Control = get_node(no) as Control
		controle.offset_top = faixa.x - subida
		controle.offset_bottom = faixa.y - subida


func botoes_modo() -> Array[Button]:
	var botoes: Array[Button] = []
	for nome_botao: String in MODOS:
		botoes.append($GridContainer.get_node(nome_botao) as Button)
	return botoes


func _liga_links() -> void:
	for nome_link: String in LINKS:
		var botao: Button = informacao.get_node(nome_link) as Button
		botao.pressed.connect(_abre_link.bind(str(LINKS[nome_link])))


func _abre_link(url: String) -> void:
	if abrir_url.is_valid():
		abrir_url.call(url)
	else:
		OS.shell_open(url)


func _vai_para(destino: String) -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	else:
		get_tree().change_scene_to_file(destino)


# Linha curta do modo em foco (ou sob o mouse)
func selecionar(nome_modo: String) -> void:
	descricao.text = texto_modo(nome_modo)
	rolagem_descricao.scroll_vertical = 0
	modo_selecionado = nome_modo


func texto_modo(nome_modo: String) -> String:
	match nome_modo:
		"Campanha":
			return "A história: conquiste a cidade bairro por bairro."
		"Granja":
			return "Sua base: construa e ponha os galos para trabalhar."
		"Aviario":
			return "Visualize e gerencie seus galos."
		"Comprar":
			return "Compre galos novos ou ração para seus galos."
		"Rinha":
			return texto_rinha()
		"Mestre":
			return "Derrote os 5 campeões e seja o Rei dos Galos."
	return ""


func texto_rinha() -> String:
	var balanceamento: Balanceamento = Balanceamento.padrao()
	return (
		"Entrada de R$%s. Vença: cachê de R$%s e gorjeta da torcida."
		% [
			Formato.dinheiro(balanceamento.entrada_rinha),
			Formato.dinheiro(balanceamento.cache_vitoria)
		]
	)


# O Fechar do Sobre fica por cima da fileira: o mouse emulado do mesmo toque, no mesmo quadro, nao abre um modo
func _toque_do_fechar() -> bool:
	return _quadro_fecho == Engine.get_process_frames()


func _on_Rinha_button_down() -> void:
	if _toque_do_fechar():
		return
	Global.prepara_luta_de_rua()
	_vai_para(DESTINO_SELECAO)


func _on_Granja_button_down() -> void:
	if not _toque_do_fechar():
		_vai_para(Global.CENA_GRANJA)


func _on_Aviario_button_down() -> void:
	if not _toque_do_fechar():
		_vai_para(DESTINO_AVIARIO)


func _on_Comprar_button_down() -> void:
	if not _toque_do_fechar():
		_vai_para(DESTINO_LOJA)


func _on_Mestre_button_down() -> void:
	if _toque_do_fechar():
		return
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.reseta_campeao()
	_vai_para(DESTINO_SELECAO)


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
	for botao: Button in botoes_modo():
		botao.focus_mode = Control.FOCUS_ALL if ativo else Control.FOCUS_NONE
