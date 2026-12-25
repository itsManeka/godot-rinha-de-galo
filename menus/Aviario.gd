extends Control

@onready var grid_galos: ScrollContainer = $GridGalos
@onready var painel_galo: Panel = $PainelGalo
@onready var quantidade_racao: Label = $Quantidade
@onready var usar_racao: Button = $Melhorar

var galo_selecionado : Galo = null
## Quantas racoes o galo em foco ja tomou e o teto ("2/5").
var rotulo_racoes: Label = null

func _ready() -> void:
	PecasUI.cenario(self, "fundo_aviario")
	_monta_rodape()
	painel_galo.ativar_resumo()
	# Vinculo (Conexao) com "Dividir o milho": aqui o milho da granja e que alimenta o Galo
	painel_galo.ativar_vinculo(true)
	painel_galo.dividir_milho_pedido.connect(_on_dividir_milho)
	grid_galos.preenche(Dados.get_galos())
	atualiza_quantidade_racao()
	# Alvo de debug `galo_ficha_familia`: o Vinculo ja aberto
	if TelaDebug.consome_ajuste_aviario().has("vinculo"):
		painel_galo.alternar_vinculo.call_deferred()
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
	atualiza_quantidade_racao()

func _on_TextureButton_button_down() -> void:
	get_tree().change_scene_to_file(Global.cena_de_volta())

func _on_Melhorar_button_down() -> void:
	if Dados.melhora_galo(galo_selecionado):
		atualiza_quantidade_racao()
		painel_galo.preenche(galo_selecionado)

## "Dividir o milho" com o Galo da ficha: o motivo escrito quando nao pode; senao, o que ele ganhou e a barra sobe.
func _on_dividir_milho() -> void:
	var motivo: String = Dados.divide_o_milho(galo_selecionado)
	if motivo != "":
		painel_galo.mostrar_aviso(motivo)
	else:
		painel_galo.mostrar_aviso("Ele comeu o milho: +%d de Conexão." % Conexao.PONTOS_MILHO)
	painel_galo.atualiza_vinculo()

func atualiza_quantidade_racao() -> void:
	var racao: int = Dados.get_qtd_racao()
	quantidade_racao.text = str(racao)
	# Sem racao ou galo no teto de racoes: `cta` desligado (estilo `disabled` da variacao) e sem toque
	usar_racao.disabled = racao <= 0 or no_teto_de_racao(galo_selecionado)
	rotulo_racoes.text = texto_racoes(galo_selecionado)


## "Este galo já tomou 2/5"; no teto, diz que nao toma mais.
static func texto_racoes(galo: Galo) -> String:
	if galo == null:
		return ""
	var teto: int = Balanceamento.padrao().racao_teto
	if no_teto_de_racao(galo):
		return "Este galo: %d/%d rações (máximo)" % [galo.racoes, teto]
	return "Este galo já tomou %d/%d rações" % [galo.racoes, teto]


# Faixa escura entre os botoes: rações do galo e rações que o jogador tem
func _monta_rodape() -> void:
	var ficha: Panel = PecasUI.faixa(self, Rect2(104.0, 214.0, 240.0, 44.0))
	ficha.name = "Ficha"
	move_child(ficha, ($QuantidadeLabel as Control).get_index())
	rotulo_racoes = PecasUI.rotulo(self, "", Rect2(108.0, 219.0, 232.0, 14.0), HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_racoes.name = "RacoesDoGalo"


## O galo ja recebeu todas as racoes que pode (`Balanceamento.racao_teto`)?
static func no_teto_de_racao(galo: Galo) -> bool:
	return galo != null and galo.racoes >= Balanceamento.padrao().racao_teto
