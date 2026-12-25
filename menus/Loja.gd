extends Control

# Precos ja com o desconto da banca da granja (nivel 1 = sem desconto)
var valor_galo_normal: float = Dados.preco_na_banca(Balanceamento.padrao().preco_galo)
var valor_galo_especial: float = Dados.preco_na_banca(Balanceamento.padrao().preco_galo_especial)
var valor_racao: float = Dados.preco_na_banca(Balanceamento.padrao().preco_racao)
const SAUDACAO: String = "O que vai ser hoje?"
const MENSAGEM_POLEIRO_CHEIO: String = "Poleiro cheio. Melhore o poleiro na granja."

var _cheats_habilitados: bool = false
# Arraste na lista (rolagem por toque): o item sob o dedo nao compra quando o gesto foi um arraste
var _arrastou: bool = false
var _arraste_acumulado: float = 0.0

@onready var seu_dinheiro: Label = $SeuDinheiro
@onready var mensagem: Label = $Mensagem
@onready var linha_cheat: LineEdit = $CheatCodes
@onready var botao_cheat: Button = $Cheat
@onready var painel_lista: Panel = $ItemList
@onready var rolagem: ScrollContainer = $ItemList/Rolagem

@onready var preco_galo_normal_texto: Label = $ItemList/Rolagem/VBoxContainer/HBoxContainer/Preco
@onready var preco_galo_especial_texto: Label = $ItemList/Rolagem/VBoxContainer/HBoxContainer2/Preco
@onready var preco_racao_texto: Label = $ItemList/Rolagem/VBoxContainer/HBoxContainer3/Preco

## Quadros do vendedor atras do balcao (`vendedor_banca.png`, 96x120 cada) e quanto cada um dura (s): o ultimo pisca.
const VENDEDOR_QUADRO: Vector2 = Vector2(96.0, 120.0)
const VENDEDOR_SEGUNDOS: Array[float] = [0.7, 0.5, 0.6, 0.14]

var _quadro_vendedor: int = 0
var _resta_vendedor: float = VENDEDOR_SEGUNDOS[0]


func _process(delta: float) -> void:
	_resta_vendedor -= delta
	if _resta_vendedor > 0.0:
		return
	_quadro_vendedor = (_quadro_vendedor + 1) % VENDEDOR_SEGUNDOS.size()
	_resta_vendedor = VENDEDOR_SEGUNDOS[_quadro_vendedor]
	($Vendedor as Sprite2D).region_rect = Rect2(
		Vector2(VENDEDOR_QUADRO.x * float(_quadro_vendedor), 0.0), VENDEDOR_QUADRO
	)


func _ready() -> void:
	PecasUI.cenario(self, "fundo_loja")
	_monta_saldo()
	_monta_cartoes()
	MovimentoUI.entra_tela(painel_lista)
	var bal: Balanceamento = Balanceamento.padrao()
	preco_galo_normal_texto.text = texto_preco(valor_galo_normal, bal.preco_galo)
	preco_galo_especial_texto.text = texto_preco(valor_galo_especial, bal.preco_galo_especial)
	preco_racao_texto.text = texto_preco(valor_racao, bal.preco_racao)

	atualiza_seu_dinheiro()
	atualiza_mensagem(SAUDACAO)
	aplica_visibilidade_cheats(OS.is_debug_build())
	_foca_principal.call_deferred()


## "R$ N"; com o desconto da banca, o percentual vai junto ("R$ 90,00  -10%").
static func texto_preco(preco: float, preco_cheio: float) -> String:
	var texto: String = "R$ " + Formato.dinheiro(preco)
	if preco < preco_cheio and preco_cheio > 0.0:
		texto += "   -%d%%" % roundi((1.0 - preco / preco_cheio) * 100.0)
	return texto


# Ficha escura com a moeda atras do saldo
func _monta_saldo() -> void:
	var ficha: Panel = PecasUI.faixa(self, Rect2(20.0, 12.0, 116.0, 20.0))
	ficha.name = "FichaSaldo"
	var moeda: TextureRect = PecasUI.icone(self, "moeda", Vector2(26.0, 16.0))
	moeda.name = "Moeda"
	move_child(ficha, seu_dinheiro.get_index())
	move_child(moeda, seu_dinheiro.get_index())


# Cada item vira um cartao com o icone do que se compra e a moeda antes do preco
func _monta_cartoes() -> void:
	var base: String = "ItemList/Rolagem/VBoxContainer/"
	var icones: Dictionary = {"HBoxContainer": "modo_luta_rua", "HBoxContainer2": "modo_rei"}
	for linha_nome: String in ["HBoxContainer", "HBoxContainer2", "HBoxContainer3"]:
		var linha: Control = get_node(base + linha_nome) as Control
		var moeda: TextureRect = PecasUI.icone(linha, "moeda", Vector2(16.0, 20.0))
		moeda.name = "Moeda"
		(linha.get_node("Preco") as Label).offset_left = 31.0
		if icones.has(linha_nome):
			var icone: TextureRect = PecasUI.imagem(linha, PecasUI.arte_de_menu(str(icones[linha_nome])), Vector2(196.0, 4.0))
			icone.name = "IconeItem"


# Foco inicial no 1o item que o saldo compra; nenhum comprável cai no Voltar
func _foca_principal() -> void:
	if not is_inside_tree():
		return
	var base: String = "ItemList/Rolagem/VBoxContainer/"
	var saldo: float = Dados.get_dinheiro()
	var alvo: Button = $Voltar as Button
	if saldo >= valor_galo_normal:
		alvo = get_node(base + "HBoxContainer/Galo") as Button
	elif saldo >= valor_galo_especial:
		alvo = get_node(base + "HBoxContainer2/GaloEsp") as Button
	elif saldo >= valor_racao:
		alvo = get_node(base + "HBoxContainer3/Racao") as Button
	alvo.grab_focus()

func _on_Voltar_button_down() -> void:
	get_tree().change_scene_to_file(Global.cena_de_volta())

# Compra so no toque solto (`pressed`) e se o gesto nao foi um arraste da lista
func _on_Galo_pressed() -> void:
	if not _arrastou:
		_on_Galo_button_down()

func _on_GaloEsp_pressed() -> void:
	if not _arrastou:
		_on_GaloEsp_button_down()

func _on_Racao_pressed() -> void:
	if not _arrastou:
		_on_Racao_button_down()

func _on_Rolagem_gui_input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed:
		_reinicia_arraste()
	elif evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed:
		_reinicia_arraste()
	elif evento is InputEventScreenDrag:
		_soma_arraste(absf((evento as InputEventScreenDrag).relative.y))
	elif evento is InputEventMouseMotion and (evento as InputEventMouseMotion).button_mask != 0:
		_soma_arraste(absf((evento as InputEventMouseMotion).relative.y))

func _reinicia_arraste() -> void:
	_arrastou = false
	_arraste_acumulado = 0.0

func _soma_arraste(passo: float) -> void:
	_arraste_acumulado += passo
	if _arraste_acumulado > float(rolagem.scroll_deadzone):
		_arrastou = true

func _on_Galo_button_down() -> void:
	if Dados.plantel_cheio():
		atualiza_mensagem(MENSAGEM_POLEIRO_CHEIO)
	elif Dados.get_dinheiro() >= valor_galo_normal:
		var galo: Galo = GaloManager.sortear_fora_de(false, Dados.racas_do_plantel())
		if galo == null:
			atualiza_mensagem("Você já tem todos os galos comuns.")
			return
		Dados.deduz_dinheiro(valor_galo_normal)
		Dados.adiciona_galo(galo)
		atualiza_seu_dinheiro()
		atualiza_mensagem("Comprou um " + galo.get_raca() + ".")
	else:
		atualiza_mensagem("Dinheiro insuficiente.")

func _on_GaloEsp_button_down() -> void:
	if Dados.plantel_cheio():
		atualiza_mensagem(MENSAGEM_POLEIRO_CHEIO)
	elif Dados.get_dinheiro() >= valor_galo_especial:
		var galo: Galo = GaloManager.sortear_fora_de(true, Dados.racas_do_plantel())
		if galo == null:
			atualiza_mensagem("Você já tem todos os galos especiais.")
			return
		Dados.deduz_dinheiro(valor_galo_especial)
		Dados.adiciona_galo(galo)
		atualiza_seu_dinheiro()
		atualiza_mensagem("Comprou um " + galo.get_raca() + ".")
	else:
		atualiza_mensagem("Dinheiro insuficiente.")

func _on_Racao_button_down() -> void:
	if Dados.get_dinheiro() >= valor_racao:
		Dados.deduz_dinheiro(valor_racao)
		Dados.add_racao()
		atualiza_seu_dinheiro()
		atualiza_mensagem("Comprou ração especial.")
	else:
		atualiza_mensagem("Dinheiro insuficiente.")

func atualiza_seu_dinheiro() -> void:
	seu_dinheiro.text = Formato.dinheiro(Dados.get_dinheiro())
	# Ponte do smoke: a fase `loja` e o saldo corrente (no _ready e depois de cada compra/cheat)
	GameState.publicar(PonteEstado.FASE_LOJA)

func atualiza_mensagem(texto: String) -> void:
	mensagem.text = texto

func aplica_visibilidade_cheats(is_debug: bool) -> void:
	_cheats_habilitados = CheatsLoja.habilitado(is_debug)
	if _cheats_habilitados:
		return
	if is_instance_valid(linha_cheat):
		linha_cheat.queue_free()
	if is_instance_valid(botao_cheat):
		botao_cheat.queue_free()

func _on_Cheat_button_down() -> void:
	if not is_instance_valid(linha_cheat):
		return
	atualiza_mensagem(CheatsLoja.aplica(linha_cheat.text, _cheats_habilitados))
	atualiza_seu_dinheiro()
