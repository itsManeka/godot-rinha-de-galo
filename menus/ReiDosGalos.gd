extends Control

const CENA_MENU: String = "res://menus/MenuIniciar.tscn"
# Retrato do campeao da vez (f770 T11, `rei_dos_galos*.yaml`): folha de 160x160 por quadro; o quadro 0 (idle de frente)
# recortado so na faixa da figura, para o retangulo nao cobrir o `Lutar` nem o painel do galo.
const PASTA_RETRATOS: String = "res://assets/composicao/%s_retrato/%s_retrato.png"
# A figura acaba na linha 146 do quadro: o recorte para ali para os pes cairem no tablado do fundo (`personagem_base`).
const REGIAO_RETRATO: Rect2 = Rect2(48, 0, 60, 146)
const SOMBRA: Rect2 = Rect2(391.0, 210.0, 48.0, 8.0)

@onready var painel_galo: Panel = $PainelGalo
@onready var retrato_campeao: TextureRect = $Campeao
@onready var nome: Label = $Nome

var galo_inimigo : Galo = null
var campeao: int = -1

func _ready() -> void:
	PecasUI.cenario(self, "fundo_selecao")
	# So leitura: o avanco do campeao ocorre antes de abrir esta cena (SelecionarGalo e Ringue)
	campeao = Global.get_campeao()
	galo_inimigo = Global.get_galo_campeao()
	Global.set_galo_inimigo(galo_inimigo)
	Global.nivel_ia = nivel_do_campeao(campeao)
	painel_galo.preenche(galo_inimigo)
	var nome_campeao: Variant = Global.get_nome_campeao()
	nome.text = str(nome_campeao)
	retrato_campeao.texture = _retrato_do_campeao(str(nome_campeao))
	_poe_sombra()
	MovimentoUI.entra_tela(painel_galo)
	GameState.publicar(PonteEstado.FASE_REI)
	_foca_principal.call_deferred()


# Sombra no tablado, sob os pes do campeao: sem ela a figura parece colada por cima do fundo
func _poe_sombra() -> void:
	var sombra: Panel = Panel.new()
	sombra.name = "SombraCampeao"
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caixa: StyleBoxFlat = StyleBoxFlat.new()
	caixa.bg_color = Color(0.0, 0.0, 0.0, 0.32)
	caixa.set_corner_radius_all(4)
	sombra.add_theme_stylebox_override("panel", caixa)
	sombra.position = SOMBRA.position
	sombra.size = SOMBRA.size
	add_child(sombra)
	move_child(sombra, retrato_campeao.get_index())


# Foco inicial no `cta` (Lutar)
func _foca_principal() -> void:
	if is_inside_tree():
		($Lutar as Button).grab_focus()


# Recorte do quadro 0 de `<campeao>_retrato`; campeao sem folha (ou sem nome) fica sem retrato.
func _retrato_do_campeao(nome_campeao: String) -> Texture2D:
	var slug: String = nome_campeao.to_lower()
	var caminho: String = PASTA_RETRATOS % [slug, slug]
	if not ResourceLoader.exists(caminho):
		return null
	return RecorteFolha.recorte(load(caminho) as Texture2D, REGIAO_RETRATO)

func _on_Lutar_button_down() -> void:
	get_tree().change_scene_to_file("res://Ringue.tscn")

# Voltar leva ao menu (D1); nao paga nem grava nada: o campeao ja avancou na Selecao, o proximo Mestre o reseta
func destino_voltar() -> String:
	return CENA_MENU

func _on_Voltar_button_down() -> void:
	get_tree().change_scene_to_file(destino_voltar())


## Nivel da IA de cada campeao: do 3 (primeiro) ao 5 (ultimo).
static func nivel_do_campeao(indice: int) -> int:
	return clampi(3 + indice / 2, 3, NivelIA.MAXIMO)
