class_name PainelLote
extends Panel

## Ficha de um lote, na mesma moldura do `PainelEstrutura`: estado e tempo, a trilha de achados (os ja achados em cor,
## os proximos em silhueta), os retratos dos galos livres (tocar escala) e uma acao com icone (Roçar, Ciscar ou
## Recolher). So mostra: quem decide e a `Granja`.

signal rocar_pedido(raca: String)
signal ciscar_pedido(raca: String)
signal recolher_pedido
signal escalado(raca: String)
signal fechar_pedido

const TAMANHO: Vector2 = Vector2(236.0, 194.0)
const LADO_RETRATO: float = 46.0
const LADO_ACHADO: float = 32.0
const AREA_GALOS: Rect2 = Rect2(10.0, 90.0, 216.0, 52.0)
const SILHUETA: Color = Color(0.0, 0.0, 0.0, 0.38)
const APAGADO: Color = Color(1.0, 1.0, 1.0, 0.35)
const ROTULO_ROCAR: String = "Roçar"
const ROTULO_CISCAR: String = "Ciscar"
const ROTULO_RECOLHER: String = "Recolher"
const TEXTO_SEM_FARO: String = "Só galo com Faro (Prata da Casa) acha coisa no chão."
const TEXTO_FARO_OCUPADO: String = "Seu galo com Faro já está trabalhando."
const TEXTO_SEM_GALO_LIVRE: String = "Todos os seus galos estão trabalhando."
const TEXTO_FAMA: String = "Vença lutas para ganhar fama."

var id: String = ""
## Maior que zero troca o tempo da tabela no rotulo e no andamento (so o tutorial).
var duracao_fixa: int = 0
## Galo escalado (raca); vazio sem galo que sirva.
var escolhido: String = ""
var rotulo_nome: Label = null
var rotulo_estado: Label = null
var rotulo_faltam: Label = null
var rotulo_explicacao: Label = null
var icone_explicacao: TextureRect = null
var botao_acao: Button = null
var botao_fechar: Button = null
var trilha: Array[TextureRect] = []
## Retratos por raca.
var retratos: Dictionary = {}

var _galos: ScrollContainer = null
var _fileira: HBoxContainer = null
var _andamento: Control = null
var _retrato_ocupado: TextureRect = null
var _cheio: ColorRect = null
var _rotulo_tempo: Label = null
var _estado: String = ""
var _livre: bool = false


func _init(lote: String) -> void:
	id = lote
	name = "PainelLote"
	size = TAMANHO


func _ready() -> void:
	rotulo_nome = PecasUI.rotulo_placa(self, ArteLotes.nome_do_lote(id), Rect2(10.0, 8.0, 170.0, 24.0))
	rotulo_nome.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	botao_fechar = PecasUI.botao(self, "", Rect2(190.0, 4.0, 42.0, 42.0))
	botao_fechar.name = "Fechar"
	botao_fechar.icon = load(PainelEstrutura.ICONE_FECHAR) as Texture2D
	botao_fechar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	botao_fechar.pressed.connect(func() -> void: fechar_pedido.emit())
	rotulo_estado = PecasUI.rotulo_placa(self, "", Rect2(10.0, 33.0, 178.0, 14.0))
	for i: int in LotesRegras.achados_do_lote(id).size():
		var casa: Vector2 = Vector2(10.0 + 38.0 * float(i), 52.0)
		PecasUI.faixa(self, Rect2(casa, Vector2(34.0, 34.0)), Color(0.149, 0.063, 0.047, 0.18))
		var icone: TextureRect = PecasUI.imagem(
			self, ArteLotes.icone_do_item(str(LotesRegras.achados_do_lote(id)[i])), casa + Vector2.ONE
		)
		icone.name = "Achado%d" % i
		trilha.append(icone)
	rotulo_faltam = PecasUI.rotulo_placa(self, "", Rect2(126.0, 62.0, 100.0, 14.0))
	_galos = ScrollContainer.new()
	_galos.name = "Galos"
	_galos.position = AREA_GALOS.position
	_galos.size = AREA_GALOS.size
	_galos.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_galos)
	_fileira = HBoxContainer.new()
	_fileira.add_theme_constant_override("separation", 6)
	_galos.add_child(_fileira)
	icone_explicacao = PecasUI.imagem(self, null, Vector2(10.0, 100.0), Vector2(32.0, 32.0))
	icone_explicacao.name = "IconeExplicacao"
	rotulo_explicacao = PecasUI.rotulo_placa(self, "", Rect2(48.0, 100.0, 178.0, 30.0), true)
	_monta_andamento()
	botao_acao = PecasUI.botao(self, "", Rect2(10.0, 146.0, 216.0, 42.0), true)
	botao_acao.name = "Acao"
	PecasUI.texto_escuro(botao_acao)
	botao_acao.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	botao_acao.pressed.connect(_ao_agir)


func _monta_andamento() -> void:
	_andamento = Control.new()
	_andamento.name = "Andamento"
	_andamento.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_andamento)
	_retrato_ocupado = PecasUI.imagem(_andamento, null, Vector2(10.0, 100.0), Vector2(48.0, 48.0))
	_rotulo_tempo = PecasUI.rotulo_placa(_andamento, "", Rect2(68.0, 106.0, 158.0, 14.0))
	PecasUI.faixa(_andamento, Rect2(68.0, 126.0, 158.0, 10.0), PecasUI.COR_CONTORNO)
	_cheio = ColorRect.new()
	_cheio.color = PecasUI.COR_DESTAQUE
	_cheio.position = Vector2(70.0, 128.0)
	_cheio.size = Vector2(0.0, 6.0)
	_cheio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_andamento.add_child(_cheio)


## Imagem do galo nos retratos: o icone 48x48 da composicao (o retrato grande, sem ele).
static func retrato_de(galo: Galo) -> Texture2D:
	var icone: Texture2D = RecorteFolha.icone_composicao(galo.get_raca())
	if icone != null:
		return icone
	var retrato: Texture2D = RecorteFolha.retrato_composicao(galo.get_raca())
	if retrato != null:
		return retrato
	var familia: String = Familias.icone(galo.familia)
	return load(familia) as Texture2D if familia != "" else null


## Reescreve a ficha. `lotes` ja normalizado em `agora`; `galos` e o plantel.
func atualizar(lotes: Dictionary, fama: int, agora: int, galos: Array[Galo]) -> void:
	var entrada: Dictionary = lotes.get(id, LotesRegras.entrada_vazia())
	_estado = str(entrada["estado"])
	_livre = LotesRegras.desbloqueado(id, fama)
	var achados: int = int(entrada["achados"])
	var faltam: int = LotesRegras.restantes(id, lotes)
	for i: int in trilha.size():
		trilha[i].modulate = Color.WHITE if i < achados else SILHUETA
	rotulo_faltam.text = "tudo achado" if faltam == 0 else ("falta %d" % faltam if faltam == 1 else "faltam %d" % faltam)
	var trabalhando: bool = _estado == LotesRegras.ESTADO_ROCANDO or _estado == LotesRegras.ESTADO_CISCANDO
	var escala_galo: bool = _livre and (
		_estado == LotesRegras.ESTADO_MATO or (_estado == LotesRegras.ESTADO_LIMPO and faltam > 0)
	)
	var livres: Array[Galo] = []
	var tem_faro: bool = false
	var chaves: PackedStringArray = LotesRegras.chaves(galos)
	var chaves_livres: PackedStringArray = []
	var servem: PackedStringArray = []
	for i: int in galos.size():
		var galo: Galo = galos[i]
		tem_faro = tem_faro or Familias.pode_ciscar(galo.familia)
		if not LotesRegras.galo_ocupado(lotes, chaves[i], agora) and not Treino.treinando(galo, agora):
			livres.append(galo)
			chaves_livres.append(chaves[i])
			if _estado != LotesRegras.ESTADO_LIMPO or Familias.pode_ciscar(galo.familia):
				servem.append(chaves[i])
	if not servem.has(escolhido):
		escolhido = servem[0] if not servem.is_empty() else ""
	var explicacao: String = ""
	var icone: Texture2D = null
	if not _livre:
		explicacao = "%s Fama: %d de %d." % [TEXTO_FAMA, fama, LotesRegras.fama_exigida(id)]
		icone = load("%sic_cadeado_16.png" % PecasUI.PASTA_ICONES) as Texture2D
	elif _estado == LotesRegras.ESTADO_LIMPO and faltam > 0 and servem.is_empty():
		explicacao = TEXTO_FARO_OCUPADO if tem_faro else TEXTO_SEM_FARO
		icone = load(Familias.icone(Familias.PRATA_DA_CASA)) as Texture2D
	elif _estado == LotesRegras.ESTADO_MATO and livres.is_empty():
		explicacao = TEXTO_SEM_GALO_LIVRE
	rotulo_explicacao.text = explicacao
	icone_explicacao.texture = icone
	icone_explicacao.size = icone.get_size() if icone != null else Vector2.ZERO
	icone_explicacao.position = Vector2(26.0, 116.0) - icone_explicacao.size / 2.0
	_galos.visible = escala_galo and explicacao == ""
	_refaz_retratos(
		livres if _galos.visible else ([] as Array[Galo]),
		chaves_livres if _galos.visible else PackedStringArray()
	)
	_marca_retratos(servem)
	_andamento.visible = trabalhando
	if trabalhando:
		_atualiza_andamento(entrada, agora, galos)
	rotulo_estado.text = _texto_do_estado(faltam)
	_atualiza_acao(entrada, galos, escala_galo)


func _texto_do_estado(faltam: int) -> String:
	if not _livre:
		return "Trancado: precisa de fama %d." % LotesRegras.fama_exigida(id)
	match _estado:
		LotesRegras.ESTADO_ROCANDO:
			return "Roçando o mato."
		LotesRegras.ESTADO_CISCANDO:
			return "Ciscando o chão."
		LotesRegras.ESTADO_ACHADO:
			return "Tem coisa no chão!"
		LotesRegras.ESTADO_LIMPO:
			return "Lote limpo." if faltam > 0 else "Lote limpo, nada mais a achar."
	return "Mato alto."


func _atualiza_andamento(entrada: Dictionary, agora: int, galos: Array[Galo]) -> void:
	var restam: int = maxi(int(entrada["fim"]) - agora, 0)
	_rotulo_tempo.text = "Falta %s" % ArteLotes.texto_do_tempo(restam)
	var galo: Galo = LotesRegras.galo_da_chave(galos, str(entrada["galo"]))
	if galo == null:
		return
	_retrato_ocupado.texture = retrato_de(galo)
	var total: int = duracao_fixa if duracao_fixa > 0 else LotesCena.duracao(id, _estado, galo.familia)
	_cheio.size.x = roundf(154.0 * LotesCena.progresso(restam, total))


func _atualiza_acao(entrada: Dictionary, galos: Array[Galo], escala_galo: bool) -> void:
	botao_acao.visible = _livre and (escala_galo or _estado == LotesRegras.ESTADO_ACHADO)
	botao_acao.disabled = false
	if _estado == LotesRegras.ESTADO_ACHADO:
		botao_acao.text = ROTULO_RECOLHER
		botao_acao.icon = ArteLotes.icone_do_item(str(LotesRegras.achados_do_lote(id)[int(entrada["achados"])]))
		return
	var cisca: bool = _estado == LotesRegras.ESTADO_LIMPO
	botao_acao.text = ROTULO_CISCAR if cisca else ROTULO_ROCAR
	botao_acao.icon = icone_da_acao(cisca)
	botao_acao.disabled = escolhido == ""
	var galo: Galo = LotesRegras.galo_da_chave(galos, escolhido)
	if galo != null:
		var total: int = LotesCena.duracao(
			id, LotesRegras.ESTADO_CISCANDO if cisca else LotesRegras.ESTADO_ROCANDO, galo.familia
		)
		botao_acao.text += " (%s)" % ArteLotes.texto_do_tempo(duracao_fixa if duracao_fixa > 0 else total)


## Um tufo do proprio desenho do mato, 1:1 (roçar), ou o ovo saindo da terra (ciscar).
static func icone_da_acao(cisca: bool) -> Texture2D:
	if cisca:
		return ArteLotes.textura("tesouro_ovo_enterrado")
	return RecorteFolha.recorte(ArteLotes.textura("lote_mato"), Rect2(2.0, 36.0, 34.0, 33.0))


func _refaz_retratos(livres: Array[Galo], chaves: PackedStringArray) -> void:
	if Array(chaves) == retratos.keys():
		return
	for raca: String in retratos:
		var antigo: Button = retratos[raca]
		_fileira.remove_child(antigo)
		antigo.queue_free()
	retratos.clear()
	for i: int in livres.size():
		var galo: Galo = livres[i]
		var botao: Button = Button.new()
		botao.name = "Retrato%d" % retratos.size()
		botao.custom_minimum_size = Vector2(LADO_RETRATO, LADO_RETRATO)
		botao.icon = retrato_de(galo)
		botao.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		botao.expand_icon = botao.icon != null and botao.icon.get_width() > LADO_RETRATO + 2.0
		botao.tooltip_text = galo.get_raca()
		botao.pressed.connect(_escalar.bind(chaves[i]))
		_fileira.add_child(botao)
		retratos[chaves[i]] = botao


# Moldura dourada no escalado; quem nao serve para a acao fica apagado.
func _marca_retratos(servem: PackedStringArray) -> void:
	for raca: String in retratos:
		var botao: Button = retratos[raca]
		botao.disabled = not servem.has(raca)
		botao.modulate = Color.WHITE if servem.has(raca) else APAGADO
		var caixa: StyleBoxFlat = StyleBoxFlat.new()
		caixa.bg_color = Color(0.55, 0.36, 0.18, 0.35 if raca == escolhido else 0.15)
		caixa.border_color = PecasUI.COR_DESTAQUE if raca == escolhido else PecasUI.COR_CONTORNO
		caixa.set_border_width_all(3 if raca == escolhido else 1)
		caixa.set_corner_radius_all(4)
		for estado: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			botao.add_theme_stylebox_override(estado, caixa)


func _escalar(raca: String) -> void:
	escolhido = raca
	var servem: PackedStringArray = []
	for outra: String in retratos:
		if not (retratos[outra] as Button).disabled:
			servem.append(outra)
	_marca_retratos(servem)
	escalado.emit(raca)


func _ao_agir() -> void:
	if _estado == LotesRegras.ESTADO_ACHADO:
		recolher_pedido.emit()
	elif _estado == LotesRegras.ESTADO_LIMPO:
		ciscar_pedido.emit(escolhido)
	else:
		rocar_pedido.emit(escolhido)
