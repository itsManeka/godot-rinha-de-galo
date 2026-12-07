extends Control

const COR_NORMAL: Color = Color(1, 1, 1, 1)
const COR_FOCO: Color = Color(1.3, 1.3, 1.3, 1)
const COR_APERTADO: Color = Color(0.7, 0.7, 0.7, 1)

const DESTINO_AVIARIO: String = "res://menus/Aviario.tscn"
const DESTINO_LOJA: String = "res://menus/Loja.tscn"
const DESTINO_SELECAO: String = "res://menus/SelecionarGalo.tscn"
const DESTINO_OPCOES: String = "res://menus/Opcoes.tscn"

# Modo selecionado ao abrir: a descricao dele fica visivel desde o 1o quadro (D3=B)
const MODO_PADRAO: String = "Aviario"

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

@onready var dinheiro: Label = $Dinheiro
@onready var descricao: Label = $Descricao
@onready var informacao: Panel = $Infos

func _ready() -> void:
	informacao.visible = false
	dinheiro.text = Formato.dinheiro(Dados.get_dinheiro())
	for botao: TextureButton in botoes_modo():
		_liga_estados(botao)
	_liga_links()
	selecionar(MODO_PADRAO)
	($GridContainer.get_node(MODO_PADRAO) as TextureButton).grab_focus()
	MovimentoUI.entra_tela(self)
	GameState.publicar(PonteEstado.FASE_MENU)

func botoes_modo() -> Array[TextureButton]:
	var botoes: Array[TextureButton] = []
	for nome_botao: String in ["Aviario", "Comprar", "Rinha", "Mestre"]:
		botoes.append($GridContainer.get_node(nome_botao) as TextureButton)
	return botoes

# Foco (teclado) e pressionado (toque/clique) do TextureButton: a textura e a mesma, o estado muda so o brilho
func _liga_estados(botao: TextureButton) -> void:
	botao.focus_entered.connect(_pinta.bind(botao, COR_FOCO))
	botao.focus_entered.connect(selecionar.bind(String(botao.name)))
	botao.focus_exited.connect(_pinta.bind(botao, COR_NORMAL))
	botao.button_down.connect(_pinta.bind(botao, COR_APERTADO))
	botao.button_up.connect(_pinta_solto.bind(botao))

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
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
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
		"Aposte R$%s e lute uma rinha com um galo aleatório. Ganhe %d%% das apostas se vencer e %d%% se terminar em empate."
		% [
			Formato.dinheiro(balanceamento.entrada_rinha),
			int(round(balanceamento.fator_vitoria * 100)),
			int(round(balanceamento.fator_empate * 100))
		]
	)

func _on_Mestre_mouse_entered() -> void:
	selecionar("Mestre")

func _on_Fechar_button_down() -> void:
	informacao.visible = false

func _on_Opcoes_button_down() -> void:
	_vai_para(DESTINO_OPCOES)

func _on_Sobre_button_down() -> void:
	informacao.visible = true
