extends Control

@onready var titulo: Label = $Titulo
@onready var valor: Label = $GanhosValor
@onready var ganhos_label: Label = $Ganhos
@onready var placa: Panel = $Placa
@onready var detalhe: Label = $Detalhe

func _ready() -> void:
	MovimentoUI.entra_tela(titulo)
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA:
		var bal: Balanceamento = Balanceamento.padrao()
		var feitos: Dictionary = Global.feitos_luta
		var pagamento: Dictionary = PagamentoLuta.luta_de_rua(
			Global.get_resultado_luta(), Global.get_valor_aposta(), feitos, bal
		)
		match Global.get_resultado_luta():
			Global.resultado.EMPATE:
				titulo.text = "Empate!"
			Global.resultado.GANHOU:
				titulo.text = "Vitória!"
			Global.resultado.PERDEU:
				titulo.text = "Derrota!"
		var total: float = pagamento["total"]
		valor.text = Formato.dinheiro(total)
		detalhe.text = texto_detalhe(pagamento, feitos, bal)
		Dados.soma_dinheiro(total)
	else:
		# f854 T6: a caixa do titulo (432x72) comporta 2 linhas de 20 px inteiras; a frase do Rei quebra no `\n`.
		if Global.get_resultado_luta() == Global.resultado.REI_DOS_GALOS:
			titulo.text = "Você venceu os campeões\ne agora é o Rei dos Galos!"
			var premio: float = PagamentoLuta.rei_dos_galos(Balanceamento.padrao())
			valor.text = Formato.dinheiro(premio)
			Dados.soma_dinheiro(premio)
		else:
			valor.visible = false
			ganhos_label.visible = false
			placa.visible = false
			titulo.text = "Derrota! Volte quando estiver mais forte."

	# Depois do ganho somado em `Dados`: o dinheiro publicado e o saldo final
	GameState.publicar(PonteEstado.FASE_RESULTADO)
	_foca_principal.call_deferred()


# Foco inicial no `cta` (Inicio)
## Linha de onde veio o dinheiro: cache e gorjeta da torcida com os feitos que ela premiou. Vazio sem pagamento.
static func texto_detalhe(pagamento: Dictionary, feitos: Dictionary, bal: Balanceamento) -> String:
	var cache: float = pagamento["cache"]
	var gorjeta: float = pagamento["gorjeta"]
	if cache <= 0.0 and gorjeta <= 0.0:
		return ""
	var texto: String = "Cachê " + Formato.dinheiro(cache)
	if gorjeta > 0.0:
		texto += "  +  Torcida " + Formato.dinheiro(gorjeta)
		var lista: PackedStringArray = PagamentoLuta.feitos_em_texto(feitos, bal)
		if not lista.is_empty():
			texto += "\n" + ", ".join(lista)
	return texto


func _foca_principal() -> void:
	if is_inside_tree():
		($VoltarMenu as Button).grab_focus()


func _on_VoltarMenu_button_down() -> void:
	get_tree().change_scene_to_file("res://menus/MenuIniciar.tscn")
