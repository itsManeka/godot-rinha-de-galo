extends Control

# Opcoes de toque (f684 T7): modo do stick e canhoto, salvos em `SaveUsuario` (`Dados.caminho_save`) e lidos pela luta.
# Apagar progresso: o 1o toque arma (confirmacao na propria tela), o 2o apaga; Cancelar, Voltar ou sair da tela desarmam.

const DESTINO_VOLTAR: String = "res://menus/MenuIniciar.tscn"
const TEXTO_APAGAR: String = "Apagar progresso"
const TEXTO_INTRODUCAO: String = "Rever introdução"
const AREA_INTRODUCAO: Rect2 = Rect2(300.0, 216.0, 156.0, 40.0)

var botao_introducao: Button = null
const TEXTO_CONFIRMAR: String = "Tem certeza? Apaga tudo"
const AVISO_APAGADO: String = "Progresso apagado"
## Fim em x do Apagar: com o Cancelar ao lado (armado) ou ocupando a linha inteira (desarmado).
const APAGAR_FIM_ARMADO: float = 298.0
const APAGAR_FIM_LIVRE: float = 408.0
const ESTADOS_BOTAO: Array[String] = ["normal", "hover", "pressed", "focus"]

# Troca de cena injetavel (teste); vazio = engine
var trocar_cena: Callable = Callable()

var modo: ControlesToqueConfig.ModoStick = ControlesToqueConfig.MODO_PADRAO
var canhoto: bool = ControlesToqueConfig.CANHOTO_PADRAO
var armado: bool = false

@onready var botao_modo: Button = $Modo
@onready var botao_canhoto: Button = $Canhoto
@onready var botao_apagar: Button = $Apagar
@onready var botao_cancelar: Button = $Cancelar
@onready var aviso: Label = $Aviso
@onready var botao_voltar: Button = $Voltar


func _ready() -> void:
	PecasUI.cenario(self, "fundo_menu")
	var opcoes: Dictionary = SaveUsuario.le_opcoes(Dados.caminho_save)
	modo = opcoes["modo"]
	canhoto = opcoes["canhoto"]
	botao_modo.button_down.connect(_on_Modo_button_down)
	botao_canhoto.button_down.connect(_on_Canhoto_button_down)
	botao_apagar.button_down.connect(_on_Apagar_button_down)
	botao_cancelar.button_down.connect(_on_Cancelar_button_down)
	botao_voltar.button_down.connect(_on_Voltar_button_down)
	botao_introducao = PecasUI.botao(self, TEXTO_INTRODUCAO, AREA_INTRODUCAO)
	botao_introducao.name = "Introducao"
	botao_introducao.pressed.connect(_on_Introducao_pressed)
	_atualiza_textos()
	_arma(false)
	botao_modo.grab_focus()
	MovimentoUI.entra_tela(self)
	GameState.publicar(PonteEstado.FASE_MENU, PonteEstado.SUB_OPCOES)


func destino_voltar() -> String:
	return DESTINO_VOLTAR


func nome_do_modo(valor: ControlesToqueConfig.ModoStick) -> String:
	match valor:
		ControlesToqueConfig.ModoStick.FIXO:
			return "Fixo"
		ControlesToqueConfig.ModoStick.FLUTUANTE:
			return "Flutuante"
	return str(ControlesToqueConfig.ModoStick.find_key(valor))


# Passa para o proximo modo do enum (volta ao primeiro depois do ultimo) e salva
func alterna_modo() -> void:
	var valores: Array = ControlesToqueConfig.ModoStick.values()
	var proximo: int = (valores.find(modo) + 1) % valores.size()
	modo = valores[proximo]
	_salva()


func alterna_canhoto() -> void:
	canhoto = not canhoto
	_salva()


func _salva() -> void:
	var erro: Error = SaveUsuario.grava_opcoes(Dados.caminho_save, modo, canhoto)
	if erro != OK:
		push_warning("Opcoes: falha ao gravar as opcoes (%s): %s" % [Dados.caminho_save, error_string(erro)])
	_atualiza_textos()


func _atualiza_textos() -> void:
	botao_modo.text = nome_do_modo(modo)
	botao_canhoto.text = "Sim" if canhoto else "Não"


# Armado: o Apagar vira a confirmacao em cor de perigo e aparece o Cancelar ao lado. Desarmado: volta ao normal.
func _arma(ligado: bool) -> void:
	armado = ligado
	botao_apagar.text = TEXTO_CONFIRMAR if ligado else TEXTO_APAGAR
	botao_apagar.offset_right = APAGAR_FIM_ARMADO if ligado else APAGAR_FIM_LIVRE
	botao_cancelar.visible = ligado
	for estado: String in ESTADOS_BOTAO:
		if ligado:
			botao_apagar.add_theme_stylebox_override(estado, PecasUI.caixa_escura(PecasUI.COR_ALERTA))
		else:
			botao_apagar.remove_theme_stylebox_override(estado)
	if ligado:
		botao_apagar.add_theme_color_override("font_color", PecasUI.COR_TEXTO)
	else:
		botao_apagar.remove_theme_color_override("font_color")
	aviso.text = ""


# O 1o toque arma; o 2o apaga o progresso (dinheiro, galos, racao, campanha, granja), zera o estado de sessao e
# mantem as opcoes de toque (`Dados.apaga_progresso` grava por cima do que ja esta no arquivo).
func _on_Apagar_button_down() -> void:
	if not armado:
		_arma(true)
		return
	Dados.apaga_progresso()
	Global.reseta_campeao()
	Global.origem = ""
	_arma(false)
	aviso.text = AVISO_APAGADO


func _on_Cancelar_button_down() -> void:
	_arma(false)
	botao_apagar.grab_focus()


func _on_Modo_button_down() -> void:
	alterna_modo()


func _on_Canhoto_button_down() -> void:
	alterna_canhoto()


## Rever a introducao da historia: volta para as opcoes do menu depois; nao mexe no progresso.
func _on_Introducao_pressed() -> void:
	_arma(false)
	var cena: String = Global.cena_da_abertura(DESTINO_VOLTAR, false)
	if trocar_cena.is_valid():
		trocar_cena.call(cena)
	else:
		get_tree().change_scene_to_file(cena)


func _on_Voltar_button_down() -> void:
	_arma(false)
	if trocar_cena.is_valid():
		trocar_cena.call(DESTINO_VOLTAR)
	else:
		get_tree().change_scene_to_file(DESTINO_VOLTAR)
