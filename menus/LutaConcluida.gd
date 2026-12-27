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
## Janela depois de a tela abrir em que o `ui_accept` apertado nao conta (o jogador ainda esta batendo no Espaco).
const GUARDA_MS: int = 600

@onready var titulo: Label = $Titulo
@onready var valor: Label = $GanhosValor
@onready var ganhos_label: Label = $Ganhos
@onready var placa: Panel = $Placa
@onready var detalhe: Label = $Detalhe
@onready var botao_voltar: Button = $VoltarMenu

## Ovo ganho na coluna livre da esquerda (x 8..104, abaixo da faixa de vitoria e ao lado da placa central, que comeca em
## x 112). O desenho fica centrado em cima do rotulo; o rotulo quebra em ate 2 linhas dentro da area.
const AREA_OVO: Rect2 = Rect2(8.0, 108.0, 96.0, 32.0)
const DESVIO_ICONE_OVO: Vector2 = Vector2(32.0, -36.0)
## Conexao (M2): uma placa so na coluna livre da direita (fora da placa central 112..368, do ovo e dos botoes). De cima
## para baixo: icone e "Ele gostou", o feito e o "+N" destacado, a barra da Conexao (anima de antes para depois), "+N"
## com o nome do nivel e, na subida de nivel, o destaque dourado com o que destravou.
const AREA_PLACA_CONEXAO: Rect2 = Rect2(376.0, 68.0, 96.0, 140.0)
## Recuo dos blocos dentro da placa (px logicos), a partir do canto dela.
const RECUO_PLACA: Vector2 = Vector2(6.0, 6.0)
const LADO_ICONE_GOSTO: float = 24.0
const LARGURA_BARRA_CONEXAO: float = 84.0
const ALTURA_BARRA_CONEXAO: float = 6.0
const DURACAO_BARRA_CONEXAO: float = 0.6
const COR_TRILHO_CONEXAO: Color = Color(0.2, 0.15, 0.1, 0.35)

## Cena que o botao abre.
var destino: String = Global.CENA_MENU
## Troca de cena injetavel (teste); vazio = engine
var trocar_cena: Callable = Callable()
## Botao da revanche; null quando a luta nao admite.
var botao_revanche: Button = null
## Relogio em ms, injetavel (teste)
var relogio_ms: Callable = Time.get_ticks_msec

var _revanche_pedida: bool = false
var _aberta_ms: int = 0


func _ready() -> void:
	_aberta_ms = int(relogio_ms.call())
	destino = Global.cena_de_volta()
	botao_voltar.text = ROTULO_CONTINUAR
	MovimentoUI.entra_tela(titulo)
	var venceu: bool = (
		Global.get_resultado_luta() == Global.resultado.GANHOU
		or Global.get_resultado_luta() == Global.resultado.REI_DOS_GALOS
	)
	PecasUI.cenario(self, "fundo_resultado_vitoria" if venceu else "fundo_resultado_derrota")
	# Conexao do Galo do jogador: uma vez por luta terminada (esta tela e uma vez por luta; revanche e outra luta)
	var galo: Galo = Global.get_galo_selecionado()
	var gosto: Dictionary = gosto_da_luta(galo, Global.feitos_luta)
	# Uma vez por luta: reabrir esta tela le o resultado ja registrado (`Global.conexao_da_luta`), sem somar de novo.
	var conexao: Dictionary = Global.conexao_da_luta
	if galo != null and conexao.is_empty():
		conexao = Dados.registra_conexao_da_luta(galo, venceu, int(gosto["feitos"]))
		Global.conexao_da_luta = conexao
	if galo != null and not conexao.is_empty():
		# Total da Conexao depois da luta: a barra parte do total menos o ganho
		conexao["pontos_depois"] = galo.conexao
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
	_mostra_conexao(gosto, conexao)
	_monta_botoes()
	# Depois do ganho somado em `Dados`: o dinheiro publicado e o saldo final
	GameState.publicar(PonteEstado.FASE_RESULTADO)
	_foca_principal.call_deferred()


# Roda antes da GUI: o aperto consumido aqui nao chega ao botao focado, e a soltura sozinha nao o aciona. O eco da tecla
# segurada nunca conta. Mouse e toque nao passam pela guarda.
func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_accept", true):
		return
	if event.is_echo() or int(relogio_ms.call()) - _aberta_ms < GUARDA_MS:
		get_viewport().set_input_as_handled()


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
# premio so na primeira vez) e segue pelas falas (`Campanha.roteiro_apos_luta`); derrota e empate voltam para a tela da
# campanha, a nao ser na luta que segue na derrota (a historia anda com o encerramento de derrota da fase).
func _conclui_campanha() -> void:
	var luta: LutaDef = Global.luta_campanha
	if luta is LutaPosJogo:
		_conclui_pos_jogo(luta as LutaPosJogo)
		return
	var bal: Balanceamento = Balanceamento.padrao()
	var feitos: Dictionary = Global.feitos_luta
	var venceu: bool = Global.get_resultado_luta() == Global.resultado.GANHOU
	var fechou_agora: bool = false
	if not venceu:
		titulo.text = "Empate!" if Global.get_resultado_luta() == Global.resultado.EMPATE else "Derrota!"
		valor.text = Formato.dinheiro(0.0)
		detalhe.text = "Sem cachê. %s continua esperando." % luta.adversario
		destino = Global.CENA_CAMPANHA
		fechou_agora = Dados.registra_derrota_campanha(luta)
		if not fechou_agora:
			return
		detalhe.text = "Sem cachê. Mas a história segue."
	else:
		titulo.text = "Vitória!"
		var pagamento: Dictionary = pagamento_da_campanha(luta, Global.get_valor_aposta(), feitos, bal)
		var total: float = pagamento["total"]
		valor.text = Formato.dinheiro(total)
		detalhe.text = texto_detalhe(pagamento, feitos, bal)
		Dados.soma_dinheiro(total)
		var ja_feita: bool = Dados.lutas_feitas().has(luta.id)
		var saiu: bool = bool(feitos.get("saiu_do_ringue", false))
		if Dados.registra_vitoria_campanha(luta, saiu):
			fechou_agora = not ja_feita
			var extras: PackedStringArray = []
			var fama_ganha: int = luta.fama + (bal.fama_saida_do_ringue if saiu else 0)
			if fama_ganha > 0:
				extras.append("Fama +%d" % fama_ganha)
			if luta.premio_ovo != "":
				mostrar_ovo(luta.premio_ovo)
			if not extras.is_empty():
				# Na linha do cache: a caixa do detalhe so comporta duas linhas
				var linhas: PackedStringArray = detalhe.text.split("\n")
				linhas[0] += "   " + "  ".join(extras)
				detalhe.text = "\n".join(linhas)
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var com_base: bool = Dados.granja_aberta()
	var roteiro: Dictionary = Campanha.roteiro_apos_luta(
		campanha, luta, venceu, fechou_agora, Dados.lutas_feitas(), Dados.introducoes_vistas, com_base
	)
	Global.introducao_a_marcar = roteiro["intro"]
	var bairro: BairroDef = Campanha.bairro_da_luta(campanha, luta)
	var fundo: String = bairro.fundo if bairro != null and bairro.fundo != "" else campanha.fundo_granja
	var final: String = Global.CENA_GRANJA if com_base else Global.CENA_CAMPANHA
	# Fase vencida agora com oferta do tigrinho: a notificacao vem depois das falas, e so se recusa
	if venceu and fechou_agora and bairro != null and not bairro.oferta_tigrinho.is_empty() and (
		Campanha.bairro_concluido(bairro, Dados.lutas_feitas())
	):
		Global.oferta_pendente = bairro.oferta_tigrinho
		Global.oferta_unico_botao = bairro.unico_botao
		# Fim da historia: creditos depois das falas, e o mapa depois deles
		if bairro.creditos:
			Global.cena_apos_creditos = Global.CENA_CAMPANHA
			Global.falas_apos_creditos = bairro.falas_apos_creditos
			final = Global.CENA_CREDITOS
		Global.cena_apos_oferta = final
		Global.falas_apos_oferta = falas_depois_da_oferta(campanha, bairro, Dados.lutas_feitas())
		Global.fundo_apos_oferta = bairro.fundo_encerramento
		final = Global.CENA_NOTIFICACAO
	if venceu and fechou_agora and bairro != null and bairro.regra_ringue == RegraRingue.TORNEIO:
		final = _segue_o_torneio(bairro, final)
	destino = Global.cena_com_falas(roteiro["falas"], final, fundo)


## Fim de uma luta do pos-jogo (Defesa, secreta ou evento): nao mexe na campanha. Vitoria paga e guarda o premio
## (coroa, o Prata ou o passo do evento); derrota e empate so voltam para a tela de onde se saiu.
func _conclui_pos_jogo(luta: LutaPosJogo) -> void:
	destino = Global.cena_do_pos_jogo(luta)
	if Global.get_resultado_luta() != Global.resultado.GANHOU:
		titulo.text = "Empate!" if Global.get_resultado_luta() == Global.resultado.EMPATE else "Derrota!"
		valor.text = Formato.dinheiro(0.0)
		detalhe.text = "Sem cachê. %s continua esperando." % luta.adversario
		return
	titulo.text = "Vitória!"
	var bal: Balanceamento = Balanceamento.padrao()
	var feitos: Dictionary = Global.feitos_luta
	var pagamento: Dictionary = pagamento_da_campanha(luta, Global.get_valor_aposta(), feitos, bal)
	var total: float = pagamento["total"]
	Dados.soma_dinheiro(total)
	detalhe.text = texto_detalhe(pagamento, feitos, bal)
	var premio: Dictionary = Dados.registra_vitoria_pos_jogo(luta)
	total += float(premio["dinheiro"])
	valor.text = Formato.dinheiro(total)
	if str(premio["texto"]) != "":
		var linhas: PackedStringArray = detalhe.text.split("\n")
		linhas[0] += "   " + str(premio["texto"])
		detalhe.text = "\n".join(linhas)
	destino = Global.cena_com_falas(luta.falas_depois, destino, luta.fundo)


## Luta do torneio vencida: quem lutou cansa e a proxima passa pelo corner; na final, todo mundo descansa.
func _segue_o_torneio(bairro: BairroDef, final: String) -> String:
	if Campanha.bairro_concluido(bairro, Dados.lutas_feitas()):
		Dados.encerra_torneio()
		return final
	Dados.registra_luta_do_torneio(Global.get_galo_selecionado())
	return Global.CENA_TORNEIO


## O resto do fim da fase, depois da oferta recusada: as falas do bairro e, no fim da campanha, o fim provisorio.
static func falas_depois_da_oferta(
	campanha: CampanhaDef, bairro: BairroDef, lutas_feitas: PackedStringArray
) -> PackedStringArray:
	var falas: PackedStringArray = bairro.falas_apos_oferta.duplicate()
	if not falas.is_empty() and Campanha.concluida(campanha, lutas_feitas):
		falas.append_array(campanha.fim_por_enquanto)
	return falas


## Cache da luta da campanha mais a gorjeta da torcida: {cache, gorjeta, total}.
static func pagamento_da_campanha(luta: LutaDef, pote: float, feitos: Dictionary, bal: Balanceamento) -> Dictionary:
	var com_vitoria: Dictionary = feitos.duplicate()
	com_vitoria["vitoria"] = true
	var gorjeta: float = pote * RegrasLuta.fracao_gorjeta(com_vitoria, bal)
	return {"cache": luta.cache, "gorjeta": gorjeta, "total": luta.cache + gorjeta}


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


## Gosto e feitos do gosto desta luta: as chaves do contrato (`feitos.gosto`, `feitos.feitos_do_gosto`) quando a luta as
## publica; sem elas, o gosto do temperamento e os feitos antigos (`Gosto.feitos_antigos`).
static func gosto_da_luta(galo: Galo, feitos: Dictionary) -> Dictionary:
	var temperamento: String = galo.temperamento if galo != null else ""
	return {
		"gosto": str(feitos.get("gosto", Gosto.do_temperamento(temperamento))),
		"feitos": int(feitos.get("feitos_do_gosto", Gosto.feitos_antigos(temperamento, feitos))),
	}


## As linhas da Conexao: "Ele gostou" e "Conexão +N" na coluna da direita; o destaque de subida de nivel na da esquerda.
func _mostra_conexao(gosto: Dictionary, conexao: Dictionary) -> void:
	if conexao.is_empty():
		return
	var origem: Vector2 = AREA_PLACA_CONEXAO.position
	PecasUI.placa(self, AREA_PLACA_CONEXAO).name = "ConexaoPlaca"
	var feitos: int = int(gosto["feitos"])
	var gosto_id: String = str(gosto["gosto"])
	# Bloco do gosto: icone, "Ele gostou" e, se houve feito, o texto do feito com o "+N" destacado.
	var icone: TextureRect = PecasUI.imagem(
		self, _arte_do_gosto(gosto_id), origem + Vector2((AREA_PLACA_CONEXAO.size.x - LADO_ICONE_GOSTO) / 2.0, RECUO_PLACA.y),
		Vector2(LADO_ICONE_GOSTO, LADO_ICONE_GOSTO)
	)
	icone.name = "GostoIcone"
	var texto_titulo: String = "Ele gostou" if feitos > 0 else "Ele não gostou"
	var rotulo_titulo: Label = PecasUI.rotulo_placa(self, texto_titulo, Rect2(origem.x + 2.0, origem.y + 32.0, 92.0, 12.0))
	rotulo_titulo.name = "Gostou"
	rotulo_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if feitos > 0:
		var feito: Label = PecasUI.rotulo_placa(self, Gosto.texto(gosto_id, feitos), Rect2(origem.x + 6.0, origem.y + 46.0, 84.0, 20.0), true)
		feito.name = "GostouFeito"
		feito.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		PecasUI.faixa(self, Rect2(origem.x + 30.0, origem.y + 68.0, 36.0, 12.0))
		var pontos_gosto: Label = PecasUI.rotulo(self, "+%d" % Conexao.pontos_dos_feitos(feitos), Rect2(origem.x + 30.0, origem.y + 68.0, 36.0, 12.0), HORIZONTAL_ALIGNMENT_CENTER)
		pontos_gosto.name = "GostouPontos"
		pontos_gosto.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	# Bloco da Conexao: "+N" ganho, barra de antes para depois e o nome do nivel.
	var depois: int = int(conexao["nivel_depois"])
	var pontos_depois: int = int(conexao.get("pontos_depois", 0))
	var ganho: int = int(conexao["pontos"])
	var pontos_antes: int = maxi(0, pontos_depois - ganho)
	var linha_conexao: ColorRect = ColorRect.new()
	linha_conexao.color = Color(PecasUI.COR_CONTORNO, 0.45)
	linha_conexao.position = origem + Vector2(RECUO_PLACA.x, 86.0)
	linha_conexao.size = Vector2(LARGURA_BARRA_CONEXAO, 1.0)
	linha_conexao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(linha_conexao)
	var nome_nivel: String = Conexao.nome(depois)
	var texto_ganho: Label = PecasUI.rotulo_placa(self, "+%d  %s" % [ganho, nome_nivel], Rect2(origem.x + 2.0, origem.y + 90.0, 92.0, 12.0))
	texto_ganho.name = "Conexao"
	texto_ganho.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var trilho: ColorRect = _retangulo_resultado(origem + Vector2(RECUO_PLACA.x, 106.0), COR_TRILHO_CONEXAO)
	trilho.name = "ConexaoTrilho"
	var barra: ColorRect = _retangulo_resultado(origem + Vector2(RECUO_PLACA.x, 106.0), PecasUI.COR_DESTAQUE)
	barra.name = "ConexaoBarra"
	barra.size.x = roundf(Conexao.fracao_do_nivel(pontos_antes) * LARGURA_BARRA_CONEXAO)
	var alvo: float = Conexao.fracao_do_nivel(pontos_depois)
	var subiu: bool = depois > int(conexao["nivel_antes"])
	# Na subida a barra enche ate o fim do nivel antigo e so depois mostra o novo; sem subida, anda de antes para depois.
	var tween: Tween = create_tween()
	if subiu:
		tween.tween_property(barra, "size:x", LARGURA_BARRA_CONEXAO, DURACAO_BARRA_CONEXAO)
		tween.tween_property(barra, "size:x", roundf(alvo * LARGURA_BARRA_CONEXAO), 0.0)
	else:
		tween.tween_property(barra, "size:x", roundf(alvo * LARGURA_BARRA_CONEXAO), DURACAO_BARRA_CONEXAO)
	# Subida de nivel: destaque dourado com o que destravou (texto curto, sem quebra no meio da frase).
	if subiu:
		# Abaixo do trilho (origem.y + 106, altura 3): a faixa nao cobre a barra
		PecasUI.faixa(self, Rect2(origem.x + 4.0, origem.y + 112.0, 88.0, 26.0), PecasUI.COR_DESTAQUE).name = "SubiuPlaca"
		var destravou: Label = PecasUI.rotulo_placa(self, _texto_destravou(depois), Rect2(origem.x + 7.0, origem.y + 112.0, 82.0, 26.0), true)
		destravou.name = "Subiu"
		destravou.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		destravou.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		destravou.add_theme_color_override("font_color", PecasUI.COR_CONTORNO)


## Texto curto da subida: o nome do Dom (marco 2) ou do Canto (marco 3) do galo da luta; o resto cai na tabela.
static func _texto_destravou(nivel: int) -> String:
	var galo: Galo = Global.get_galo_selecionado()
	if galo != null and nivel == Conexao.NIVEL_DOM and Dom.tem(galo.raca):
		return "Dom: %s" % Dom.nome(galo.raca)
	if galo != null and nivel == Conexao.NIVEL_GARRA:
		return "Canto: %s" % Canto.nome(Canto.do_temperamento(galo.temperamento))
	return "Destravou: %s" % Conexao.destrava(nivel)


func _retangulo_resultado(posicao: Vector2, cor: Color) -> ColorRect:
	var no: ColorRect = ColorRect.new()
	no.position = posicao
	no.size = Vector2(LARGURA_BARRA_CONEXAO, ALTURA_BARRA_CONEXAO)
	no.color = cor
	no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(no)
	return no


static func _arte_do_gosto(gosto: String) -> Texture2D:
	return load("res://assets/hud_luta/%s.png" % ("toque_esquiva" if gosto == Gosto.ESQUIVA else "toque_ataque")) as Texture2D


## O ovo ganho na luta: o desenho dele e o nome, numa faixa propria entre o titulo e a placa do premio (a linha do
## cache nao comporta mais texto).
func mostrar_ovo(id: String) -> void:
	var rotulo: Label = PecasUI.rotulo(self, "Ganhou: %s" % Ovos.nome(id), AREA_OVO, HORIZONTAL_ALIGNMENT_CENTER)
	rotulo.name = "Ovo"
	# Sem autowrap na entrada na arvore, a minima e o texto inteiro e o Control amplia o tamanho; ligada a quebra, o
	# tamanho volta a area (o `Detalhe` faz igual). clip_text segura o texto na area.
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.clip_text = true
	rotulo.size = AREA_OVO.size
	rotulo.add_theme_constant_override("line_spacing", -1)
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	rotulo.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	var icone: TextureRect = PecasUI.imagem(self, PainelChocadeira.textura_do_ovo(id), AREA_OVO.position + DESVIO_ICONE_OVO)
	icone.name = "OvoIcone"


# Foco inicial no `cta`
func _foca_principal() -> void:
	if is_inside_tree():
		botao_voltar.grab_focus()


func _on_VoltarMenu_pressed() -> void:
	_vai_para(destino)
