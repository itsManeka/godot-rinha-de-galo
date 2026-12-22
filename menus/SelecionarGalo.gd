extends Control

@onready var grid_galos: ScrollContainer = $GridGalos
@onready var painel_galo: Panel = $PainelGalo
@onready var dinheiro: Label = $Dinheiro
@onready var label_dinheiro: Label = $DinheiroLabel
@onready var botao_batalhar: Button = $Batalhar

var galo_selecionado : Galo = null

func _ready() -> void:
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.REI_DOS_GALOS:
		label_dinheiro.visible = false
		dinheiro.visible = false

	dinheiro.text = Formato.dinheiro(Dados.get_dinheiro())
	grid_galos.preenche(Dados.get_galos())

	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA:
		if Dados.get_dinheiro() < Balanceamento.padrao().entrada_rinha:
			botao_batalhar.disabled = true

	GameState.publicar(PonteEstado.FASE_SELECAO)
	_foca_principal.call_deferred()


# Foco inicial no `cta` (Batalhar); desligado por saldo, cai no Voltar
func _foca_principal() -> void:
	if not is_inside_tree():
		return
	var alvo: Button = $Voltar as Button
	if not botao_batalhar.disabled:
		alvo = botao_batalhar
	alvo.grab_focus()


func _on_GridGalos_selecionou(galo: Galo) -> void:
	galo_selecionado = galo
	painel_galo.preenche(galo)
	GameState.selecionou_galo(galo.get_raca())

func _on_Batalhar_button_down() -> void:
	var destino: Variant = prepara_batalha()
	if destino == null:
		return
	get_tree().change_scene_to_file(destino as String)

# Decide e prepara a batalha sem trocar de cena (testavel). Devolve a cena destino, ou null sem galo selecionado.
# Rinha: cobra a entrada. Rei dos Galos: avanca o campeao (-1 -> 0 na 1a vez) antes de abrir ReiDosGalos.
func prepara_batalha() -> Variant:
	if galo_selecionado == null:
		return null
	Global.set_galo_selecionado(galo_selecionado)
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA:
		cobra_entrada()
		return "res://Ringue.tscn"
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.CAMPANHA:
		# Luta da campanha: sem entrada; as falas do adversario vem antes do ringue
		var bairro: BairroDef = Campanha.bairro_da_luta(CampanhaDef.padrao(), Global.luta_campanha)
		var fundo: String = bairro.fundo if bairro != null else ""
		return Global.cena_com_falas(Global.luta_campanha.falas_antes, Global.CENA_RINGUE, fundo)
	Global.proximo_campeao()
	return "res://menus/ReiDosGalos.tscn"

func cobra_entrada() -> void:
	Dados.deduz_dinheiro(Balanceamento.padrao().entrada_rinha)

func _on_Voltar_button_down() -> void:
	get_tree().change_scene_to_file(destino_de_volta())

## Voltar: a tela da campanha quando a luta e dela; senao a base do jogador.
static func destino_de_volta() -> String:
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.CAMPANHA:
		return Global.CENA_CAMPANHA
	return Global.cena_base()
