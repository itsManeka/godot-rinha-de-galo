extends Control

# Interface da loja onde o jogador pode comprar galos e ração
# Também inclui sistema de cheats para desenvolvimento/testes

# Preços dos itens da loja
export var valor_galo_normal: float = 200.00
export var valor_galo_especial: float = 500.00
export var valor_racao: float = 100.00

# Referências de nós da interface
onready var seu_dinheiro: Label = $SeuDinheiro
onready var mensagem: Label = $ItemList/VBoxContainer/HBoxContainer5/Mensagem
onready var linha_cheat: LineEdit = $CheatCodes
onready var botao_cheat: Button = $Cheat

onready var preco_galo_normal_texto: Label = $ItemList/VBoxContainer/HBoxContainer/Preco
onready var preco_galo_especial_texto: Label = $ItemList/VBoxContainer/HBoxContainer2/Preco
onready var preco_racao_texto: Label = $ItemList/VBoxContainer/HBoxContainer3/Preco

# Dicionário com códigos de cheat disponíveis
const CHEATS: Dictionary = {
	"macacoagiota": {"tipo": "dinheiro", "valor": 500.00, "msg": "Adicionou R$ 500.00."},
	"anungunrama": {"tipo": "galo", "raca": "HellGalo", "msg": "Comprou um HellGalo."},
	"packdogalinho": {"tipo": "galo", "raca": "e-Galo", "msg": "Comprou um e-Galo."},
	"cuidadocomacuca": {"tipo": "galo", "raca": "Galo-sem-cabeça", "msg": "Comprou um Galo-sem-cabeça."},
	"ourobouros": {"tipo": "galo", "raca": "Galo 16 Bits", "msg": "Comprou um Galo 16 Bits."},
	"etreal": {"tipo": "galo", "raca": "Galo 3D", "msg": "Comprou um Galo 3D."},
	"birl!": {"tipo": "racao", "msg": "Comprou ração especial."}
}

# Inicializa a interface da loja
func _ready() -> void:
	# Configura textos dos preços
	preco_galo_normal_texto.text = "R$ " + ("%.2f" % valor_galo_normal)
	preco_galo_especial_texto.text = "R$ " + ("%.2f" % valor_galo_especial)
	preco_racao_texto.text = "R$ " + ("%.2f" % valor_racao)
	
	# Atualiza interface inicial
	atualiza_seu_dinheiro()
	atualiza_mensagem("")

# Callback do botão Voltar - retorna ao menu principal
func _on_Voltar_button_down() -> void:
	get_tree().change_scene("res://menus/MenuIniciar.tscn")

# Callback do botão comprar galo normal
func _on_Galo_button_down() -> void:
	if Dados.tem_dinheiro_suficiente(valor_galo_normal):
		var galo: Galo = GaloManager.get_galo_aleatorio_normal()
		if galo != null:
			Dados.deduz_dinheiro(valor_galo_normal)
			Dados.adiciona_galo(galo)
			atualiza_seu_dinheiro()
			atualiza_mensagem("Comprou um " + galo.get_raca() + ".")
		else:
			atualiza_mensagem("Erro ao gerar galo.")
	else:
		atualiza_mensagem("Dinheiro insuficiente.")

# Callback do botão comprar galo especial
func _on_GaloEsp_button_down() -> void:
	if Dados.tem_dinheiro_suficiente(valor_galo_especial):
		var galo: Galo = GaloManager.get_galo_aleatorio_especial()
		if galo != null:
			Dados.deduz_dinheiro(valor_galo_especial)
			Dados.adiciona_galo(galo)
			atualiza_seu_dinheiro()
			atualiza_mensagem("Comprou um " + galo.get_raca() + ".")
		else:
			atualiza_mensagem("Erro ao gerar galo especial.")
	else:
		atualiza_mensagem("Dinheiro insuficiente.")

# Callback do botão comprar ração
func _on_Racao_button_down() -> void:
	if Dados.tem_dinheiro_suficiente(valor_racao):
		Dados.deduz_dinheiro(valor_racao)
		Dados.add_racao()
		atualiza_seu_dinheiro()
		atualiza_mensagem("Comprou ração especial.")
	else:
		atualiza_mensagem("Dinheiro insuficiente.")

# Atualiza o texto mostrando o dinheiro atual do jogador
func atualiza_seu_dinheiro() -> void:
	seu_dinheiro.text = ("%.2f" % Dados.get_dinheiro())

# Atualiza a mensagem de feedback para o jogador
# @param texto: texto da mensagem a ser exibida
func atualiza_mensagem(texto: String) -> void:
	mensagem.text = texto

# Callback do botão de cheat - processa códigos especiais
func _on_Cheat_button_down() -> void:
	var codigo: String = linha_cheat.text.to_lower()
	
	if codigo in CHEATS:
		processar_cheat(CHEATS[codigo])
	else:
		atualiza_mensagem("Código inválido.")
	
	atualiza_seu_dinheiro()

# Processa um código de cheat baseado no dicionário
# @param cheat_data: dados do cheat a ser processado
func processar_cheat(cheat_data: Dictionary) -> void:
	match cheat_data.tipo:
		"dinheiro":
			Dados.soma_dinheiro(cheat_data.valor)
		"galo":
			var galo: Galo = GaloManager.get_galo_por_raca(cheat_data.raca)
			if galo != null:
				Dados.adiciona_galo(galo)
			else:
				atualiza_mensagem("Erro ao obter galo: " + cheat_data.raca)
				return
		"racao":
			Dados.add_racao()
	
	atualiza_mensagem(cheat_data.msg)
