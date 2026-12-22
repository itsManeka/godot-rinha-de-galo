extends Control

## Fim de luta: titulo do resultado, quanto pagou e de onde veio o dinheiro. O botao leva a `destino`: a base do jogador
## (menu, ou a granja depois que ela abre); na campanha, as falas do adversario e a granja, ou de volta a tela da campanha.

const ROTULO_CONTINUAR: String = "Continuar"

@onready var titulo: Label = $Titulo
@onready var valor: Label = $GanhosValor
@onready var ganhos_label: Label = $Ganhos
@onready var placa: Panel = $Placa
@onready var detalhe: Label = $Detalhe
@onready var botao_voltar: Button = $VoltarMenu

## Cena que o botao abre.
var destino: String = Global.CENA_MENU


func _ready() -> void:
	destino = Global.cena_base()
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
	elif Global.get_tipo_luta_iniciado() == Global.tipo_luta.CAMPANHA:
		_conclui_campanha()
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

	_mostrar_faixa()
	# Depois do ganho somado em `Dados`: o dinheiro publicado e o saldo final
	GameState.publicar(PonteEstado.FASE_RESULTADO)
	_foca_principal.call_deferred()


# Vitória e derrota das lutas pagas usam a faixa da esteira no lugar do título (o texto segue no nó, escondido).
# Empate e o Rei dos Galos continuam com o título escrito.
func _mostrar_faixa() -> void:
	var tipo: Variant = Global.get_tipo_luta_iniciado()
	if tipo != Global.tipo_luta.RINHA and tipo != Global.tipo_luta.CAMPANHA:
		return
	var arquivo: String = ""
	if Global.get_resultado_luta() == Global.resultado.GANHOU:
		arquivo = "faixa_vitoria.png"
	elif Global.get_resultado_luta() == Global.resultado.PERDEU:
		arquivo = "faixa_derrota.png"
	if arquivo == "":
		return
	var faixa: TextureRect = TextureRect.new()
	faixa.name = "Faixa"
	faixa.texture = ManifestoArte.textura(ManifestoArte.HUD, arquivo)
	faixa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.size = faixa.texture.get_size()
	faixa.position = (titulo.position + (titulo.size - faixa.size) / 2.0).floor()
	add_child(faixa)
	titulo.visible = false
	MovimentoUI.entra_tela(faixa)


# Fim de uma luta da campanha: vitoria paga o cache da luta e a gorjeta da torcida, registra o progresso (fama e
# premio so na primeira vez) e segue pelas falas do adversario; derrota e empate voltam para a tela da campanha.
func _conclui_campanha() -> void:
	var luta: LutaDef = Global.luta_campanha
	var bal: Balanceamento = Balanceamento.padrao()
	var feitos: Dictionary = Global.feitos_luta
	botao_voltar.text = ROTULO_CONTINUAR
	if Global.get_resultado_luta() != Global.resultado.GANHOU:
		titulo.text = "Empate!" if Global.get_resultado_luta() == Global.resultado.EMPATE else "Derrota!"
		valor.text = Formato.dinheiro(0.0)
		detalhe.text = "Sem cachê. %s continua esperando." % luta.adversario
		destino = Global.CENA_CAMPANHA
		return
	titulo.text = "Vitória!"
	var pagamento: Dictionary = pagamento_da_campanha(luta, Global.get_valor_aposta(), feitos, bal)
	var total: float = pagamento["total"]
	valor.text = Formato.dinheiro(total)
	detalhe.text = texto_detalhe(pagamento, feitos, bal)
	var era_a_primeira: bool = Dados.lutas_vencidas.is_empty()
	Dados.soma_dinheiro(total)
	if Dados.registra_vitoria_campanha(luta) and luta.fama > 0:
		# Na linha do cache: a caixa do detalhe so comporta duas linhas antes do botao
		var linhas: PackedStringArray = detalhe.text.split("\n")
		linhas[0] += "   Fama +%d" % luta.fama
		detalhe.text = "\n".join(linhas)
	destino = Global.cena_com_falas(
		falas_apos_vitoria(luta, era_a_primeira), Global.CENA_GRANJA, CampanhaDef.padrao().fundo_granja
	)


## Cache da luta da campanha mais a gorjeta da torcida: {cache, gorjeta, total}.
static func pagamento_da_campanha(luta: LutaDef, pote: float, feitos: Dictionary, bal: Balanceamento) -> Dictionary:
	var com_vitoria: Dictionary = feitos.duplicate()
	com_vitoria["vitoria"] = true
	var gorjeta: float = pote * RegrasLuta.fracao_gorjeta(com_vitoria, bal)
	return {"cache": luta.cache, "gorjeta": gorjeta, "total": luta.cache + gorjeta}


## Falas depois de vencer: as do adversario, as da abertura da granja (primeira vitoria) e as de fim de conteudo.
## Chamar depois de registrar a vitoria (o fim de conteudo olha o progresso ja atualizado).
static func falas_apos_vitoria(luta: LutaDef, era_a_primeira: bool) -> PackedStringArray:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var falas: PackedStringArray = luta.falas_depois.duplicate()
	if era_a_primeira:
		falas.append_array(campanha.apos_primeira_vitoria)
	if Campanha.concluida(campanha, Dados.lutas_vencidas):
		falas.append_array(campanha.fim_por_enquanto)
	return falas


## Linha de onde veio o dinheiro: cache e gorjeta da torcida com os feitos que ela premiou. Vazio sem pagamento.
static func texto_detalhe(pagamento: Dictionary, feitos: Dictionary, bal: Balanceamento) -> String:
	var cache: float = pagamento["cache"]
	var gorjeta: float = pagamento["gorjeta"]
	if cache <= 0.0 and gorjeta <= 0.0:
		return ""
	var texto: String = "Cachê " + Formato.dinheiro(cache)
	if gorjeta > 0.0:
		texto += "  +  Torcida " + Formato.dinheiro(gorjeta)
		var com_vitoria: Dictionary = feitos.duplicate()
		com_vitoria["vitoria"] = true
		var lista: PackedStringArray = PagamentoLuta.feitos_em_texto(com_vitoria, bal)
		if not lista.is_empty():
			texto += "\n" + ", ".join(lista)
	return texto


# Foco inicial no `cta`
func _foca_principal() -> void:
	if is_inside_tree():
		botao_voltar.grab_focus()


func _on_VoltarMenu_button_down() -> void:
	get_tree().change_scene_to_file(destino)
