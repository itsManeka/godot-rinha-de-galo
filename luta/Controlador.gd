class_name Controlador
extends RefCounted

## Quem dirige um `Lutador`: humano (`ControladorHumano`) ou IA (`ControladorIA`). O lutador chama `comando` uma vez por
## tick de fisica e executa o que voltar; nenhuma regra da luta mora no controlador. Base do versus local e do PvP
## assincrono: trocar o controlador troca quem joga, sem tocar o galo.


## Comando do tick. `eu` e o lutador dirigido, `outro` o adversario (pode ser null antes do inicio da luta).
func comando(_eu: Lutador, _outro: Lutador, _delta: float) -> Comando:
	return Comando.new()
