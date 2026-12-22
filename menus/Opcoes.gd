extends Control

# Opcoes de toque (f684 T7): modo do stick e canhoto, salvos em `SaveUsuario` (`Dados.caminho_save`) e lidos pela luta.

const DESTINO_VOLTAR: String = "res://menus/MenuIniciar.tscn"

# Troca de cena injetavel (teste); vazio = engine
var trocar_cena: Callable = Callable()

var modo: ControlesToqueConfig.ModoStick = ControlesToqueConfig.MODO_PADRAO
var canhoto: bool = ControlesToqueConfig.CANHOTO_PADRAO

@onready var botao_modo: Button = $Modo
@onready var botao_canhoto: Button = $Canhoto
@onready var botao_voltar: Button = $Voltar


func _ready() -> void:
	var opcoes: Dictionary = SaveUsuario.le_opcoes(Dados.caminho_save)
	modo = opcoes["modo"]
	canhoto = opcoes["canhoto"]
	botao_modo.button_down.connect(_on_Modo_button_down)
	botao_canhoto.button_down.connect(_on_Canhoto_button_down)
	botao_voltar.button_down.connect(_on_Voltar_button_down)
	_atualiza_textos()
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
	botao_modo.text = "Stick: %s" % nome_do_modo(modo)
	botao_canhoto.text = "Canhoto: %s" % ("Sim" if canhoto else "Não")


func _on_Modo_button_down() -> void:
	alterna_modo()


func _on_Canhoto_button_down() -> void:
	alterna_canhoto()


func _on_Voltar_button_down() -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(DESTINO_VOLTAR)
	else:
		get_tree().change_scene_to_file(DESTINO_VOLTAR)
