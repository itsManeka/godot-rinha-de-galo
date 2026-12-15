extends Control

@onready var titulo: Label = $Titulo
@onready var valor: Label = $GanhosValor
@onready var ganhos_label: Label = $Ganhos
@onready var placa: Panel = $Placa

func _ready() -> void:
	MovimentoUI.entra_tela(titulo)
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA:
		var valor_aposta: float = 0.0
		var bal: Balanceamento = Balanceamento.padrao()

		match Global.get_resultado_luta():
			Global.resultado.EMPATE:
				titulo.text = "Empate!"
				valor_aposta = PagamentoLuta.empate(Global.get_valor_aposta(), bal)

			Global.resultado.GANHOU:
				titulo.text = "Vitória!"
				valor_aposta = PagamentoLuta.vitoria(Global.get_valor_aposta(), bal)

			Global.resultado.PERDEU:
				titulo.text = "Derrota!"
				valor_aposta = PagamentoLuta.derrota(Global.get_valor_aposta(), bal)

		valor.text = Formato.dinheiro(valor_aposta)
		Dados.soma_dinheiro(valor_aposta)
	else:
		# Frases longas nao cabem em 2 linhas de 20 px dentro da caixa do titulo (36 px): 12 px deixa a placa livre.
		titulo.add_theme_font_size_override("font_size", 12)
		if Global.get_resultado_luta() == Global.resultado.REI_DOS_GALOS:
			titulo.text = "Você venceu os campeões e agora é o Rei dos Galos!"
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
func _foca_principal() -> void:
	if is_inside_tree():
		($VoltarMenu as Button).grab_focus()


func _on_VoltarMenu_button_down() -> void:
	get_tree().change_scene_to_file("res://menus/MenuIniciar.tscn")
