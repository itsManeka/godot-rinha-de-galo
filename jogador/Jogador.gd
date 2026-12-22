class_name Jogador
extends Lutador

## O galo do jogador: o galo selecionado, dirigido pelo `ControladorHumano`. Toda a regra da luta esta no `Lutador`.


func _galo_da_luta() -> Galo:
	return Global.get_galo_selecionado()


func _controlador_padrao() -> Controlador:
	return ControladorHumano.new()


func inicia(ringue_da_luta: Ringue) -> void:
	super.inicia(ringue_da_luta)
	oponente = ringue_da_luta.get_inimigo()
