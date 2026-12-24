extends Control

## Ninhal do Wilk (game design 6): depois da fase 5, os ovos das racas da Estrada Velha que o jogador ainda nao tem. A
## silhueta mostra o que vai nascer (nunca sorteio), a ficha e a mesma da banca (`FichaBanca`) e se paga com o dinheiro
## do jogo. No pos-jogo o cofre abre: entram tambem todas as racas comuns que faltam, em paginas de cinco.

const POR_PAGINA: int = 5
const AREA_ANTERIOR: Rect2 = Rect2(296.0, 222.0, 40.0, 36.0)
const AREA_PAGINA: Rect2 = Rect2(340.0, 230.0, 88.0, 20.0)
const AREA_PROXIMA: Rect2 = Rect2(432.0, 222.0, 40.0, 36.0)
const TEXTO_PAGINA: String = "Página %d de %d"
const FALA_COFRE: String = "WILK: O cofre abriu de vez. O que falta no seu álbum, eu tenho."
const RACAS: PackedStringArray = ["Gigante Negro de Jersey", "Barbuda", "Sumatra", "Onagadori", "Ayam Cemani"]
const PRECO: float = 300.0
## O Avo de todos e raro: o ovo dele custa o triplo.
const PRECO_RARO: float = 900.0
const RACAS_RARAS: PackedStringArray = ["Bankiva"]
const FUNDO: String = "res://assets/campanha/fundo_cemiterio.png"
const FOLHA_DO_WILK: String = "res://assets/composicao/wilk_retrato/wilk_retrato.png"
const QUADRO_DO_WILK: Rect2 = Rect2(0.0, 0.0, 160.0, 160.0)
const AREA_TITULO: Rect2 = Rect2(8.0, 6.0, 190.0, 34.0)
const AREA_SALDO: Rect2 = Rect2(344.0, 6.0, 128.0, 26.0)
const AREA_FALA: Rect2 = Rect2(150.0, 46.0, 322.0, 50.0)
const AREA_VOLTAR: Rect2 = Rect2(8.0, 226.0, 84.0, 36.0)
const NINHO: Vector2 = Vector2(62.0, 92.0)
const NINHO_X0: float = 130.0
const NINHO_PASSO: float = 70.0
const NINHO_Y: float = 120.0
const POSICAO_DA_FICHA: Vector2 = Vector2(96.0, 40.0)
const TEXTO_TITULO: String = "Ninhal do Wilk"
const FALA: String = "WILK: Caíram do caminhão. Escolha um. A palha eu cobro."
const FALA_COMPROU: String = "WILK: Cuida dele. A chocadeira faz o resto."
const FALA_TEM_TODOS: String = "WILK: Desses você já tem todos. O resto do cofre ainda não caiu."
const TEXTO_JA_TEM: String = "já tem"

var itens: Dictionary = {}
var ficha: FichaBanca = null
var mensagem: Label = null
var saldo: Label = null
var botao_voltar: Button = null
var _raca_da_ficha: String = ""
## Tudo o que o ninhal oferece nesta visita, e a pagina mostrada.
var oferta: PackedStringArray = []
var pagina: int = 0
var rotulo_pagina: Label = null


func _ready() -> void:
	PecasUI.fundo(self)
	PecasUI.imagem(self, load(FUNDO) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0)).name = "Cenario"
	var wilk: TextureRect = PecasUI.imagem(
		self, RecorteFolha.recorte(load(FOLHA_DO_WILK) as Texture2D, QUADRO_DO_WILK), Vector2(-28.0, 52.0)
	)
	wilk.name = "Wilk"
	PecasUI.placa(self, AREA_TITULO)
	var titulo: Label = PecasUI.rotulo_placa(self, TEXTO_TITULO, Rect2(AREA_TITULO.position + Vector2(10.0, 2.0), Vector2(176.0, 28.0)))
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	PecasUI.placa(self, AREA_SALDO)
	saldo = PecasUI.rotulo_placa(self, "", Rect2(AREA_SALDO.position + Vector2(6.0, 6.0), Vector2(116.0, 14.0)))
	saldo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PecasUI.placa(self, AREA_FALA)
	mensagem = PecasUI.rotulo_placa(self, FALA, Rect2(AREA_FALA.position + Vector2(10.0, 8.0), AREA_FALA.size - Vector2(20.0, 14.0)), true)
	oferta = racas_oferecidas(Dados.pos_jogo_aberto(), Dados.racas_garantidas())
	for i: int in oferta.size():
		_monta_ninho(oferta[i], Vector2(NINHO_X0 + NINHO_PASSO * float(i % POR_PAGINA), NINHO_Y))
	if oferta.size() > POR_PAGINA:
		_monta_paginas()
		mensagem.text = FALA_COFRE
	mostrar_pagina(0)
	botao_voltar = PecasUI.botao(self, "Voltar", AREA_VOLTAR)
	botao_voltar.name = "Voltar"
	botao_voltar.pressed.connect(func() -> void: get_tree().change_scene_to_file(Global.cena_de_volta()))
	atualiza()
	GameState.publicar(PonteEstado.FASE_LOJA)
	botao_voltar.grab_focus.call_deferred()


static func preco_da(raca: String) -> float:
	return PRECO_RARO if RACAS_RARAS.has(raca) else PRECO


## Os ovos da Estrada Velha e, no pos-jogo, as demais racas comuns que o jogador nao tem nem guardou.
static func racas_oferecidas(pos_jogo: bool, garantidas: PackedStringArray) -> PackedStringArray:
	var lista: PackedStringArray = RACAS.duplicate()
	if not pos_jogo:
		return lista
	for raca: String in GaloManager.racas_comuns():
		if not lista.has(raca) and not garantidas.has(raca):
			lista.append(raca)
	return lista


func _monta_paginas() -> void:
	var anterior: Button = PecasUI.botao(self, "<", AREA_ANTERIOR)
	anterior.name = "Anterior"
	anterior.pressed.connect(func() -> void: mostrar_pagina(pagina - 1))
	PecasUI.faixa(self, AREA_PAGINA)
	rotulo_pagina = PecasUI.rotulo(self, "", AREA_PAGINA, HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_pagina.name = "Pagina"
	rotulo_pagina.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var proxima: Button = PecasUI.botao(self, ">", AREA_PROXIMA)
	proxima.name = "Proxima"
	proxima.pressed.connect(func() -> void: mostrar_pagina(pagina + 1))


## So os ninhos da pagina `qual` (com volta) ficam na tela.
func mostrar_pagina(qual: int) -> void:
	var paginas: int = maxi(ceili(float(oferta.size()) / float(POR_PAGINA)), 1)
	pagina = posmod(qual, paginas)
	for i: int in oferta.size():
		(itens[oferta[i]] as Button).visible = i / POR_PAGINA == pagina
	if rotulo_pagina != null:
		rotulo_pagina.text = TEXTO_PAGINA % [pagina + 1, paginas]


func _monta_ninho(raca: String, canto: Vector2) -> void:
	var botao: Button = PecasUI.botao(self, "", Rect2(canto, NINHO))
	botao.name = "Ninho_%s" % RecorteFolha.slug_raca(raca)
	var silhueta: TextureRect = PecasUI.imagem(botao, FichaBanca.retrato_da_raca(raca), Vector2(3.0, 6.0), Vector2(56.0, 56.0))
	silhueta.name = "Silhueta"
	silhueta.modulate = FichaBanca.SILHUETA
	var preco: Label = PecasUI.rotulo(botao, "", Rect2(0.0, 68.0, NINHO.x, 14.0), HORIZONTAL_ALIGNMENT_CENTER)
	preco.name = "Preco"
	botao.pressed.connect(abrir_ficha.bind(raca))
	itens[raca] = botao


func atualiza() -> void:
	saldo.text = Formato.dinheiro(Dados.get_dinheiro())
	var tem: PackedStringArray = Dados.racas_garantidas()
	var faltam: int = 0
	for raca: String in oferta:
		var botao: Button = itens[raca]
		var possui: bool = tem.has(raca)
		botao.disabled = possui
		(botao.get_node("Preco") as Label).text = TEXTO_JA_TEM if possui else "R$ %d" % roundi(preco_da(raca))
		faltam += 0 if possui else 1
	if faltam == 0:
		mensagem.text = FALA_TEM_TODOS


func abrir_ficha(raca: String) -> void:
	fechar_ficha()
	_raca_da_ficha = raca
	ficha = FichaBanca.new()
	ficha.position = POSICAO_DA_FICHA
	add_child(ficha)
	ficha.mostrar_ovo(
		GaloManager.get_galo_por_raca(raca).familia, raca, preco_da(raca), preco_da(raca), Dados.get_dinheiro()
	)
	ficha.comprar_pedido.connect(func(_item: String) -> void: comprar(_raca_da_ficha))
	ficha.fechar_pedido.connect(fechar_ficha)
	var foco: Button = ficha.botao_fechar if ficha.botao_comprar.disabled else ficha.botao_comprar
	foco.grab_focus.call_deferred()


func fechar_ficha() -> void:
	if ficha == null:
		return
	remove_child(ficha)
	ficha.queue_free()
	ficha = null


func comprar(raca: String) -> void:
	var motivo: String = Dados.compra_ovo_ninhal(raca, preco_da(raca))
	fechar_ficha()
	mensagem.text = motivo if motivo != "" else FALA_COMPROU
	atualiza()
	botao_voltar.grab_focus()
