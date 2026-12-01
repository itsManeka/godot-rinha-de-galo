extends Control

var valor_galo_normal: float = Balanceamento.padrao().preco_galo
var valor_galo_especial: float = Balanceamento.padrao().preco_galo_especial
var valor_racao: float = Balanceamento.padrao().preco_racao

var _cheats_habilitados: bool = false

@onready var seu_dinheiro: Label = $SeuDinheiro
@onready var mensagem: Label = $ItemList/VBoxContainer/HBoxContainer5/Mensagem
@onready var linha_cheat: LineEdit = $CheatCodes
@onready var botao_cheat: Button = $Cheat

@onready var preco_galo_normal_texto: Label = $ItemList/VBoxContainer/HBoxContainer/Preco
@onready var preco_galo_especial_texto: Label = $ItemList/VBoxContainer/HBoxContainer2/Preco
@onready var preco_racao_texto: Label = $ItemList/VBoxContainer/HBoxContainer3/Preco

func _ready() -> void:
	preco_galo_normal_texto.text = "R$ " + ("%.2f" % valor_galo_normal)
	preco_galo_especial_texto.text = "R$ " + ("%.2f" % valor_galo_especial)
	preco_racao_texto.text = "R$ " + ("%.2f" % valor_racao)

	atualiza_seu_dinheiro()
	atualiza_mensagem("")
	aplica_visibilidade_cheats(OS.is_debug_build())

func _on_Voltar_button_down() -> void:
	get_tree().change_scene_to_file("res://menus/MenuIniciar.tscn")

func _on_Galo_button_down() -> void:
	if Dados.get_dinheiro() >= valor_galo_normal:
		Dados.deduz_dinheiro(valor_galo_normal)
		var galo : Galo = GaloManager.get_galo_aleatorio_normal()
		Dados.adiciona_galo(galo)
		atualiza_seu_dinheiro()
		atualiza_mensagem("Comprou um " + galo.get_raca() + ".")
	else:
		atualiza_mensagem("Dinheiro insuficiente.")

func _on_GaloEsp_button_down() -> void:
	if Dados.get_dinheiro() >= valor_galo_especial:
		Dados.deduz_dinheiro(valor_galo_especial)
		var galo : Galo = GaloManager.get_galo_aleatorio_especial()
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
	seu_dinheiro.text = ("%.2f" % Dados.get_dinheiro())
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
