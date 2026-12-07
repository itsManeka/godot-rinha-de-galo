extends Control

var aposta_galo : float = 0.00
var aposta_adv : float = 0.00

@onready var label_aposta_galo: Label = $Panel/ApostaSeuGalo
@onready var label_aposta_adv: Label = $Panel/ApostaGaloAdv

func _ready() -> void:
	var balanceamento: Balanceamento = Balanceamento.padrao()
	aposta_galo = balanceamento.pote_inicial_esquerda
	aposta_adv = balanceamento.pote_inicial_direita

	atualiza_texto_aposta()

func adiciona_aposta_galo(valor: float) -> void:
	aposta_galo += valor
	atualiza_texto_aposta()

func adiciona_aposta_adv(valor: float) -> void:
	aposta_adv += valor
	atualiza_texto_aposta()

func atualiza_texto_aposta() -> void:
	label_aposta_galo.text = Formato.dinheiro(aposta_galo)
	label_aposta_adv.text = Formato.dinheiro(aposta_adv)

func get_total_aposta() -> float:
	return aposta_galo + aposta_adv
