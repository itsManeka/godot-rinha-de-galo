extends Control

@onready var grid_galos: ScrollContainer = $GridGalos
@onready var painel_galo: Panel = $PainelGalo
@onready var quantidade_racao: Label = $Quantidade
@onready var usar_racao: Button = $Melhorar

var galo_selecionado : Galo = null

func _ready() -> void:
	grid_galos.preenche(Dados.get_galos())
	atualiza_quantidade_racao()
	# Ponte do smoke: fase `aviario` (padrao de Loja.gd)
	GameState.publicar(PonteEstado.FASE_AVIARIO)
	_foca_principal.call_deferred()


# Foco inicial no `cta` (Usar ração); sem ração ele fica desligado e o foco cai no Voltar
func _foca_principal() -> void:
	if not is_inside_tree():
		return
	var alvo: Button = $Voltar as Button
	if not usar_racao.disabled:
		alvo = usar_racao
	alvo.grab_focus()


func _on_GridGalos_selecionou(galo: Galo) -> void:
	galo_selecionado = galo
	painel_galo.preenche(galo)

func _on_TextureButton_button_down() -> void:
	get_tree().change_scene_to_file("res://menus/MenuIniciar.tscn")

func _on_Melhorar_button_down() -> void:
	if Dados.melhora_galo(galo_selecionado):
		atualiza_quantidade_racao()
		painel_galo.preenche(galo_selecionado)

func atualiza_quantidade_racao() -> void:
	var racao: int = Dados.get_qtd_racao()
	quantidade_racao.text = "Quantidade: " + str(racao)
	# Sem racao: `cta` desligado (estilo `disabled` da variacao) e sem toque
	usar_racao.disabled = racao <= 0
