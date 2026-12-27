extends Control

## Tela de titulo: so dois botoes, "Novo jogo" (ou "Continuar") e "Configurações". Os modos antigos da fileira foram
## para dentro do jogo: luta de rua, loja e fliperama (Rei dos Galos) ficam na Cidade, no mapa; o aviario e o poleiro da
## granja. A fileira continua na cena, escondida, e os metodos dela seguem validos (a Cidade e a granja usam os mesmos
## destinos).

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

## 230 de largura: o minimo do botao com o icone e o rotulo "Continuar história" no titulo (20); menor que isso ele cresce
const CAMPANHA_RETANGULO: Rect2 = Rect2(56.0, 118.0, 230.0, 46.0)
## Rotulo do botao principal, pelo destino de `destino_da_campanha`: jogo novo, base (granja) ou so a campanha.
const CAMPANHA_ROTULO_NOVA: String = "Novo jogo"
const CAMPANHA_ROTULO_GRANJA: String = "Continuar"
const CAMPANHA_ROTULO_CONTINUAR: String = "Continuar"
const ROTULO_CONFIGURACOES: String = "Configurações"
const CONFIGURACOES_RETANGULO: Rect2 = Rect2(56.0, 172.0, 230.0, 38.0)
const TEXTO_CAMPANHA: String = "Um Galo, três moedas e uma cidade inteira para reconquistar."
const TEXTO_CAMPANHA_NA_BASE: String = "De volta à sua granja: daqui você parte para a próxima luta."

## Fundo do bloco de baixo com insets 0 (base da linha de descricao); o bloco sobe quando `safe.base` passa disso.
const BLOCO_BASE_PADRAO: float = 264.0
## Faixa vertical (topo, base) com insets 0 dos controles que sobem com o inset inferior.
const BLOCO_DE_BAIXO: Dictionary = {
	"Campanha": Vector2(118.0, 164.0),
	"Configuracoes": Vector2(172.0, 210.0),
	"GridContainer": Vector2(FILEIRA_TOPO, FILEIRA_TOPO + MODO_ALTURA),
	"PlacaDescricao": Vector2(242.0, BLOCO_BASE_PADRAO),
	"RolagemDescricao": Vector2(242.0, BLOCO_BASE_PADRAO),
}

# Troca de cena injetavel (teste); vazio = engine
var trocar_cena: Callable = Callable()

# Modo cuja descricao esta na linha de baixo
var modo_selecionado: String = ""
var botao_campanha: Button = null
var botao_configuracoes: Button = null

@onready var dinheiro: Label = $Dinheiro
@onready var rolagem_descricao: ScrollContainer = $RolagemDescricao
@onready var descricao: Label = $RolagemDescricao/Descricao
@onready var fileira: GridContainer = $GridContainer


func _ready() -> void:
	FundoMenuAnimado.montar(self)
	_monta_saldo()
	_monta_botao_campanha()
	_monta_fileira()
	_monta_configuracoes()
	GameState.safe_area_mudou.connect(_ao_mudar_safe_area)
	_ajusta_bloco_de_baixo(GameState.safe_insets)
	dinheiro.text = Formato.dinheiro(Dados.get_dinheiro())
	selecionar(MODO_PRINCIPAL)
	botao_campanha.grab_focus()
	MovimentoUI.entra_tela(self)
	GameState.publicar(PonteEstado.FASE_MENU)


# Ficha escura com a moeda atras do valor. Antes do prologo (jogo novo) o saldo ainda nao existe para o jogador: ficha, moeda e valor ficam escondidos
func _monta_saldo() -> void:
	var ficha: Panel = PecasUI.faixa(self, Rect2(290.0, 19.0, 86.0, 22.0))
	ficha.name = "FichaSaldo"
	var moeda: TextureRect = PecasUI.icone(self, "moeda", Vector2(294.0, 24.0))
	moeda.name = "Moeda"
	move_child(ficha, dinheiro.get_index())
	move_child(moeda, dinheiro.get_index())
	ficha.visible = Dados.prologo_visto
	moeda.visible = Dados.prologo_visto
	dinheiro.visible = Dados.prologo_visto


# Entrada da campanha: montada por codigo, com o mapa como icone
func _monta_botao_campanha() -> void:
	botao_campanha = Button.new()
	botao_campanha.name = "Campanha"
	botao_campanha.theme_type_variation = &"Cta"
	botao_campanha.text = rotulo_campanha()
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


# "Configurações" por extenso, embaixo do botao principal; a engrenagem do topo sai (seria o mesmo destino duas vezes)
func _monta_configuracoes() -> void:
	botao_configuracoes = PecasUI.botao(self, ROTULO_CONFIGURACOES, CONFIGURACOES_RETANGULO)
	botao_configuracoes.name = "Configuracoes"
	botao_configuracoes.pressed.connect(_on_Opcoes_button_down)
	($Opcoes as Button).visible = false
	botao_campanha.focus_neighbor_bottom = botao_campanha.get_path_to(botao_configuracoes)
	botao_configuracoes.focus_neighbor_top = botao_configuracoes.get_path_to(botao_campanha)


# A fileira dos modos antigos fica escondida (os modos moram na Cidade e na granja); os nos seguem na cena
func _monta_fileira() -> void:
	fileira.visible = false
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
		# O prologo so e gravado como visto quando termina (`Dialogo.concluir`); antes vem a escolha do protagonista
		return Global.cena_da_abertura(Global.CENA_CAMPANHA)
	if Global.cena_base() == Global.CENA_GRANJA:
		return Global.CENA_GRANJA
	return Global.cena_da_campanha()


## Rotulo do botao principal: "Jogar" antes do prologo; "Minha granja" quando o destino e a base; "Continuar história" so a campanha.
func rotulo_campanha() -> String:
	if not Dados.prologo_visto:
		return CAMPANHA_ROTULO_NOVA
	if _destino_e_a_granja():
		return CAMPANHA_ROTULO_GRANJA
	return CAMPANHA_ROTULO_CONTINUAR


## Linha de descricao do modo da campanha: na base, diz que de la sai a proxima luta da historia.
func texto_campanha() -> String:
	if _destino_e_a_granja():
		return TEXTO_CAMPANHA_NA_BASE
	return TEXTO_CAMPANHA


func _destino_e_a_granja() -> bool:
	return Dados.prologo_visto and Global.cena_base() == Global.CENA_GRANJA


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


func _vai_para(destino: String) -> void:
	Global.sair_de(Global.CENA_MENU)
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
			return texto_campanha()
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


func _on_Rinha_button_down() -> void:
	Global.prepara_luta_de_rua()
	_vai_para(DESTINO_SELECAO)


func _on_Granja_button_down() -> void:
	_vai_para(Global.CENA_GRANJA)


func _on_Aviario_button_down() -> void:
	_vai_para(DESTINO_AVIARIO)


func _on_Comprar_button_down() -> void:
	_vai_para(DESTINO_LOJA)


func _on_Mestre_button_down() -> void:
	# Depois do fim da historia o Rei dos Galos vira a Defesa do cinturao
	if Dados.pos_jogo_aberto():
		_vai_para(Global.CENA_DEFESA)
		return
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.reseta_campeao()
	_vai_para(DESTINO_SELECAO)


func _on_Opcoes_button_down() -> void:
	_vai_para(DESTINO_OPCOES)
