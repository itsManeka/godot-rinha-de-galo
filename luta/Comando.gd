class_name Comando
extends RefCounted

## O que um `Controlador` pede ao `Lutador` num tick: direcao do movimento, botao de ataque (estado segurado: o lutador
## detecta o aperto e a soltura) e esquiva (pulso de um tick).

var direcao: Vector2 = Vector2.ZERO
var atacar: bool = false
var esquivar: bool = false
## Pulso do Canto (so vale com a Garra cheia; `Lutador.pode_cantar`).
var canto: bool = false
