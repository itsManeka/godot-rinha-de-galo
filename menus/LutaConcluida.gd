extends Control

## Fim de luta: cenario da vitoria ou da derrota, faixa do resultado, resumo da luta, quanto pagou e o saldo. "Continuar"
## leva a `destino`: a base do jogador (menu, ou a granja depois que ela abre); na campanha, as falas do adversario e a
## granja, ou de volta a tela da campanha. "Revanche" volta direto ao ringue (ver `info_revanche`).

const ROTULO_CONTINUAR: String = "Continuar"
const ROTULO_REVANCHE: String = "Revanche"
const BOTAO_UNICO: Rect2 = Rect2(168.0, 212.0, 144.0, 40.0)
const BOTAO_REVANCHE: Rect2 = Rect2(96.0, 212.0, 136.0, 40.0)
const BOTAO_CONTINUAR: Rect2 = Rect2(248.0, 212.0, 136.0, 40.0)
const AREA_MOTIVO: Rect2 = Rect2(40.0, 253.0, 248.0, 13.0)
const PLACA_DA_LUTA: Rect2 = Rect2(112.0, 68.0, 256.0, 142.0)
const RESUMO_TOPO: float = 76.0
const RESUMO_PASSO: float = 22.0
## x das duas colunas da grade do resumo.
const RESUMO_COLUNAS: Array[float] = [122.0, 246.0]
const CENTRO_DA_FAIXA: Vector2 = Vector2(240.0, 36.0)

@onready var titulo: Label = $Titulo
@onready var valor: Label = $GanhosValor
@onready var ganhos_label: Label = $Ganhos
@onready var placa: Panel = $Placa
@onready var detalhe: Label = $Detalhe
@onready var botao_voltar: Button = $VoltarMenu

## Cena que o botao abre.
var destino: String = Global.CENA_MENU
## Troca de cena injetavel (teste); vazio = engine
var trocar_cena: Callable = Callable()
## Botao da revanche; null quando a luta nao admite.
var botao_revanche: Button = null

var _revanche_pedida: bool = false


func _ready() -> void:
	destino = Global.cena_de_volta()
	botao_voltar.text = ROTULO_CONTINUAR
	MovimentoUI.entra_tela(titulo)
	var venceu: bool = (
		Global.get_resultado_luta() == Global.resultado.GANHOU
		or Global.get_resultado_luta() == Global.resultado.REI_DOS_GALOS
	)
	PecasUI.cenario(self, "fundo_resultado_vitoria" if venceu else "fundo_resultado_derrota")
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
		_monta_resumo(feitos)
	elif Global.get_tipo_luta_iniciado() == Global.tipo_luta.CAMPANHA:
		_conclui_campanha()
		_monta_resumo(Global.feitos_luta)
	else:
		# f854 T6: a caixa do titulo comporta 2 linhas de 20 px inteiras; a frase do Rei quebra no `\n`.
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
	_monta_botoes()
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
	faixa.position = (CENTRO_DA_FAIXA - faixa.size / 2.0).floor()
	add_child(faixa)
	titulo.visible = false
	MovimentoUI.entra_tela(faixa)


## Linhas do resumo da luta: [icone, rotulo, valor], a partir dos feitos (`Ringue.feitos`).
static func linhas_do_resumo(feitos: Dictionary) -> Array[Array]:
	var segundos: int = roundi(float(feitos.get("duracao", 0.0)))
	return [
		["menus_fundo/ic_velocidade", "Tempo", "%d s" % segundos],
		["menus_fundo/ic_forca", "Golpes fortes", str(int(feitos.get("pesados", 0)))],
		["menus_fundo/ic_resistencia", "Esquivas", str(int(feitos.get("esquivas", 0)))],
		["hud_luta/ic_trofeu_16", "Virada", "sim" if bool(feitos.get("virada", false)) else "não"],
	]


# Placa unica das lutas pagas: resumo com icones, de onde veio o dinheiro, o ganho e o saldo
func _monta_resumo(feitos: Dictionary) -> void:
	placa.position = PLACA_DA_LUTA.position
	placa.size = PLACA_DA_LUTA.size
	var resumo: Control = Control.new()
	resumo.name = "Resumo"
	resumo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(resumo)
	# Grade 2x2: quatro linhas empilhadas nao cabem na placa sem os icones de 16 px se encostarem
	var linhas: Array[Array] = linhas_do_resumo(feitos)
	for i: int in linhas.size():
		var linha: Array = linhas[i]
		var x: float = RESUMO_COLUNAS[i % 2]
		var y: float = RESUMO_TOPO + RESUMO_PASSO * floorf(float(i) / 2.0)
		PecasUI.imagem(resumo, load("res://assets/%s.png" % str(linha[0])) as Texture2D, Vector2(x, y - 1.0))
		PecasUI.rotulo_placa(resumo, str(linha[1]), Rect2(x + 20.0, y, 66.0, 14.0))
		var numero: Label = PecasUI.rotulo_placa(resumo, str(linha[2]), Rect2(x + 84.0, y, 28.0, 14.0))
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var risco: ColorRect = ColorRect.new()
	risco.color = Color(PecasUI.COR_CONTORNO, 0.45)
	risco.position = Vector2(122.0, 121.0)
	risco.size = Vector2(236.0, 1.0)
	risco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resumo.add_child(risco)
	PecasUI.imagem(resumo, load("res://assets/hud_luta/ic_moeda_12.png") as Texture2D, Vector2(244.0, 180.0))
	var saldo: Label = PecasUI.rotulo_placa(
		resumo, "Saldo: R$ %s" % Formato.dinheiro(Dados.get_dinheiro()), Rect2(122.0, 192.0, 236.0, 14.0)
	)
	saldo.name = "Saldo"
	saldo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalhe.clip_text = true
	detalhe.position = Vector2(120.0, 124.0)
	detalhe.size = Vector2(240.0, 44.0)
	detalhe.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detalhe.add_theme_color_override("font_color", PecasUI.COR_CONTORNO)
	detalhe.add_theme_constant_override("outline_size", 0)
	detalhe.add_theme_constant_override("line_spacing", -1)
	ganhos_label.position = Vector2(160.0, 178.0)
	ganhos_label.size = Vector2(80.0, 16.0)
	valor.position = Vector2(260.0, 175.0)
	valor.size = Vector2(90.0, 22.0)
	for no: Control in [detalhe, ganhos_label, valor]:
		move_child(no, get_child_count() - 1)


## Regra da revanche. Luta de rua: sempre oferecida, cobrando a entrada de novo (desligada com o motivo se o saldo nao
## paga). Campanha: so em derrota ou empate, sem entrada. Rei dos Galos: nao ha.
static func info_revanche(tipo: Variant, resultado: Variant, saldo: float, tem_luta: bool) -> Dictionary:
	var info: Dictionary = {"visivel": false, "disponivel": false, "motivo": ""}
	if tipo == Global.tipo_luta.RINHA:
		var entrada: float = Balanceamento.padrao().entrada_rinha
		info["visivel"] = true
		info["disponivel"] = saldo >= entrada
		if saldo >= entrada:
			info["motivo"] = "Revanche: entrada R$ %s" % Formato.dinheiro(entrada)
		else:
			info["motivo"] = "Falta dinheiro: entrada R$ %s" % Formato.dinheiro(entrada)
	elif tipo == Global.tipo_luta.CAMPANHA and resultado != Global.resultado.GANHOU and tem_luta:
		info["visivel"] = true
		info["disponivel"] = true
		info["motivo"] = "Revanche: sem entrada"
	return info


## Prepara a mesma luta de novo com o mesmo galo, sem falas, e devolve a cena do ringue; "" quando nao pode (nada muda).
## Na luta de rua cobra a entrada; o rival e o mesmo galo (`Global.galo_inimigo` nao muda).
func prepara_revanche() -> String:
	var info: Dictionary = info_revanche(
		Global.get_tipo_luta_iniciado(), Global.get_resultado_luta(), Dados.get_dinheiro(), Global.luta_campanha != null
	)
	if not info["disponivel"]:
		return ""
	if Global.get_tipo_luta_iniciado() == Global.tipo_luta.RINHA:
		Dados.deduz_dinheiro(Balanceamento.padrao().entrada_rinha)
	else:
		Global.prepara_luta_campanha(Global.luta_campanha)
	return Global.CENA_RINGUE


func _monta_botoes() -> void:
	var info: Dictionary = info_revanche(
		Global.get_tipo_luta_iniciado(), Global.get_resultado_luta(), Dados.get_dinheiro(), Global.luta_campanha != null
	)
	var continuar: Rect2 = BOTAO_CONTINUAR if info["visivel"] else BOTAO_UNICO
	botao_voltar.position = continuar.position
	botao_voltar.size = continuar.size
	if not info["visivel"]:
		return
	botao_revanche = PecasUI.botao(self, ROTULO_REVANCHE, BOTAO_REVANCHE)
	botao_revanche.name = "Revanche"
	botao_revanche.add_theme_font_override("font", botao_voltar.get_theme_font("font"))
	botao_revanche.disabled = not info["disponivel"]
	botao_revanche.pressed.connect(_on_Revanche_pressed)
	var motivo: Label = PecasUI.rotulo(self, str(info["motivo"]), AREA_MOTIVO, HORIZONTAL_ALIGNMENT_CENTER)
	motivo.name = "Motivo"


func _on_Revanche_pressed() -> void:
	if _revanche_pedida:
		return
	var cena: String = prepara_revanche()
	if cena.is_empty():
		return
	_revanche_pedida = true
	_vai_para(cena)


func _vai_para(cena: String) -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(cena)
	else:
		get_tree().change_scene_to_file(cena)


# Fim de uma luta da campanha: vitoria paga o cache da luta e a gorjeta da torcida, registra o progresso (fama e
# premio so na primeira vez) e segue pelas falas do adversario; derrota e empate voltam para a tela da campanha.
func _conclui_campanha() -> void:
	var luta: LutaDef = Global.luta_campanha
	var bal: Balanceamento = Balanceamento.padrao()
	var feitos: Dictionary = Global.feitos_luta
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
		# Na linha do cache: a caixa do detalhe so comporta duas linhas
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
	_vai_para(destino)
