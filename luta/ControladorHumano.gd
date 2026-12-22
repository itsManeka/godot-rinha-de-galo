class_name ControladorHumano
extends Controlador

## Teclado, controle fisico e toque (os controles de toque pressionam as mesmas acoes). Segurar `ataque` alem do preparo
## carrega o golpe; `esquiva` e um pulso.

const ACAO_ATAQUE: StringName = &"ataque"
const ACAO_ESQUIVA: StringName = &"esquiva"


func comando(_eu: Lutador, _outro: Lutador, _delta: float) -> Comando:
	var cmd: Comando = Comando.new()
	cmd.direcao = Vector2(
		float(Input.is_action_pressed("ui_right")) - float(Input.is_action_pressed("ui_left")),
		float(Input.is_action_pressed("ui_down")) - float(Input.is_action_pressed("ui_up"))
	).normalized()
	cmd.atacar = Input.is_action_pressed(ACAO_ATAQUE)
	cmd.esquivar = Input.is_action_just_pressed(ACAO_ESQUIVA)
	return cmd
