extends Control

## A granja: base do jogador (ADR 0013). Mostra os recursos (dinheiro, milho, fama), as estruturas com o nivel, o
## efeito e o custo do proximo nivel, quantos galos trabalham no milharal, e os destinos: Campanha (acao principal),
## Luta de rua, Poleiro (o aviario) e Banca (a loja). Ao abrir, guarda o milho produzido desde a ultima visita.
## Montada por codigo com o kit atual; o terreno desenhado, com as estruturas e os galos andando, depende de arte.

const AREA_TITULO: Rect2 = Rect2(24.0, 6.0, 140.0, 24.0)
const AREA_SALDO: Rect2 = Rect2(336.0, 6.0, 120.0, 12.0)
const AREA_MILHO: Rect2 = Rect2(180.0, 6.0, 150.0, 12.0)
const AREA_FAMA: Rect2 = Rect2(180.0, 19.0, 150.0, 12.0)
const AREA_PLANTEL: Rect2 = Rect2(336.0, 19.0, 120.0, 12.0)
const AREA_MENSAGEM: Rect2 = Rect2(24.0, 198.0, 432.0, 12.0)
const LINHA_Y: float = 34.0
const LINHA_ALTURA: float = 38.0
const LINHA_VAO: float = 3.0
const LINHA_X: float = 24.0
const LINHA_LARGURA: float = 432.0
const BOTAO_MELHORAR: Rect2 = Rect2(296.0, 4.0, 128.0, 30.0)
const BOTAO_MENOS: Rect2 = Rect2(196.0, 6.0, 26.0, 26.0)
const BOTAO_MAIS: Rect2 = Rect2(262.0, 6.0, 26.0, 26.0)
const AREA_TRABALHANDO: Rect2 = Rect2(222.0, 13.0, 40.0, 12.0)
const AREA_EFEITO: Rect2 = Rect2(10.0, 20.0, 182.0, 12.0)
const ROTULO_CONSTRUIR: String = "Construir"
const ROTULO_MELHORAR: String = "Melhorar"
const ROTULO_MAXIMO: String = "Máximo"
## Botoes da base: [nome do no, rotulo, x, largura].
const DESTINOS: Array[Array] = [
	["Menu", "Menu", 24.0, 56.0],
	["Poleiro", "Poleiro", 83.0, 76.0],
	["Banca", "Banca", 162.0, 66.0],
	["LutaDeRua", "Luta de rua", 231.0, 104.0],
	["Campanha", "Campanha", 338.0, 118.0],
]
const CENA_AVIARIO: String = "res://menus/Aviario.tscn"
const CENA_LOJA: String = "res://menus/Loja.tscn"

var rotulo_saldo: Label = null
var rotulo_milho: Label = null
var rotulo_fama: Label = null
var rotulo_plantel: Label = null
var rotulo_mensagem: Label = null
var rotulo_trabalhando: Label = null
## Botoes e contador de galos no milharal: so aparecem com o milharal construido.
var controles_trabalho: Array[Control] = []
## Por id de estrutura: {nivel: Label, efeito: Label, botao: Button}.
var linhas: Dictionary = {}
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()


func _ready() -> void:
	PecasUI.fundo(self)
	PecasUI.titulo(self, "Granja", AREA_TITULO)
	rotulo_milho = PecasUI.rotulo(self, "", AREA_MILHO, HORIZONTAL_ALIGNMENT_RIGHT)
	rotulo_milho.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	rotulo_fama = PecasUI.rotulo(self, "", AREA_FAMA, HORIZONTAL_ALIGNMENT_RIGHT)
	rotulo_saldo = PecasUI.rotulo(self, "", AREA_SALDO, HORIZONTAL_ALIGNMENT_RIGHT)
	rotulo_saldo.add_theme_color_override("font_color", PecasUI.COR_DINHEIRO)
	rotulo_plantel = PecasUI.rotulo(self, "", AREA_PLANTEL, HORIZONTAL_ALIGNMENT_RIGHT)
	rotulo_mensagem = PecasUI.rotulo(self, "", AREA_MENSAGEM, HORIZONTAL_ALIGNMENT_CENTER)
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	for i: int in catalogo.size():
		_monta_linha(catalogo[i], LINHA_Y + float(i) * (LINHA_ALTURA + LINHA_VAO))
	for destino: Array in DESTINOS:
		var nome_no: String = destino[0]
		var botao: Button = PecasUI.botao(
			self,
			str(destino[1]),
			Rect2(float(destino[2]), PecasUI.BOTAO_Y, float(destino[3]), PecasUI.BOTAO_ALTURA),
			nome_no == "Campanha"
		)
		botao.name = nome_no
		botao.pressed.connect(_ao_escolher_destino.bind(nome_no))
		if nome_no == "Campanha":
			botao.grab_focus.call_deferred()
	var colhido: float = Dados.coleta_milho()
	if colhido >= 1.0:
		rotulo_mensagem.text = "Seus galos ciscaram %d de milho enquanto você estava fora." % int(colhido)
	atualizar()
	GameState.publicar(PonteEstado.FASE_GRANJA)


func _monta_linha(def: EstruturaDef, y: float) -> void:
	var linha: Panel = PecasUI.placa(self, Rect2(LINHA_X, y, LINHA_LARGURA, LINHA_ALTURA))
	linha.name = "Linha_" + def.id
	var nivel: Label = PecasUI.rotulo_placa(linha, "", Rect2(10.0, 6.0, 110.0, 12.0))
	var efeito: Label = PecasUI.rotulo_placa(linha, "", AREA_EFEITO)
	efeito.clip_text = true
	var botao: Button = PecasUI.botao(linha, "", BOTAO_MELHORAR)
	botao.name = "Melhorar"
	botao.pressed.connect(_ao_melhorar.bind(def))
	linhas[def.id] = {"nivel": nivel, "efeito": efeito, "botao": botao}
	if def.id == EstruturaDef.MILHARAL:
		var menos: Button = PecasUI.botao(linha, "-", BOTAO_MENOS)
		menos.name = "Menos"
		menos.pressed.connect(_ao_mudar_trabalhando.bind(-1))
		var mais: Button = PecasUI.botao(linha, "+", BOTAO_MAIS)
		mais.name = "Mais"
		mais.pressed.connect(_ao_mudar_trabalhando.bind(1))
		rotulo_trabalhando = PecasUI.rotulo_placa(linha, "", AREA_TRABALHANDO)
		rotulo_trabalhando.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		controles_trabalho = [menos, mais, rotulo_trabalhando]


## Reescreve os numeros da tela a partir de `Dados`.
func atualizar() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var estado: Dictionary = Dados.granja
	rotulo_saldo.text = "R$ " + Formato.dinheiro(Dados.get_dinheiro())
	rotulo_milho.text = "Milho %d/%d" % [int(float(estado["milho"])), int(GranjaRegras.capacidade_milho(estado, catalogo))]
	rotulo_fama.text = "Fama %d" % Dados.fama
	rotulo_plantel.text = "Galos %d/%d" % [Dados.get_galos().size(), Dados.capacidade_plantel()]
	for def: EstruturaDef in catalogo:
		var linha: Dictionary = linhas[def.id]
		var nivel: int = GranjaRegras.nivel(estado, def.id)
		(linha["nivel"] as Label).text = texto_nivel(def, nivel)
		(linha["efeito"] as Label).text = texto_efeito(def, nivel)
		var botao: Button = linha["botao"]
		var motivo: String = GranjaRegras.motivo_para_nao_melhorar(estado, def, Dados.get_dinheiro(), Dados.fama)
		botao.text = texto_botao(def, nivel)
		botao.disabled = motivo != ""
		botao.tooltip_text = motivo
	if rotulo_trabalhando != null:
		rotulo_trabalhando.text = "%d/%d" % [int(estado["trabalhando"]), GranjaRegras.vagas_de_trabalho(estado, catalogo)]
	for controle: Control in controles_trabalho:
		controle.visible = GranjaRegras.nivel(estado, EstruturaDef.MILHARAL) > 0


static func texto_nivel(def: EstruturaDef, nivel: int) -> String:
	if nivel <= 0:
		return def.nome
	return "%s  nv %d" % [def.nome, nivel]


## O que a estrutura faz no nivel atual; nao construida mostra a descricao.
static func texto_efeito(def: EstruturaDef, nivel: int) -> String:
	if nivel <= 0:
		return def.descricao
	var texto: String = _com_unidade(def.valor(nivel), def.unidade)
	if nivel < def.nivel_maximo():
		texto += " (próx.: %d)" % int(def.valor(nivel + 1))
	return texto


# Numero e unidade; unidade que comeca com `%` cola no numero.
static func _com_unidade(valor: float, unidade: String) -> String:
	if unidade.begins_with("%"):
		return "%d%s" % [int(valor), unidade]
	return "%d %s" % [int(valor), unidade]


## Rotulo do botao: custo do proximo nivel, ou "Máximo".
static func texto_botao(def: EstruturaDef, nivel: int) -> String:
	var custo: Dictionary = def.custo_do_nivel(nivel + 1)
	if custo.is_empty():
		return ROTULO_MAXIMO
	var texto: String = "%s R$ %d" % [ROTULO_CONSTRUIR if nivel <= 0 else ROTULO_MELHORAR, int(float(custo["dinheiro"]))]
	if float(custo["milho"]) > 0.0:
		texto += "\n+ %d de milho" % int(float(custo["milho"]))
	return texto


func _ao_melhorar(def: EstruturaDef) -> void:
	var antes: int = GranjaRegras.nivel(Dados.granja, def.id)
	var motivo: String = Dados.melhora_estrutura(def)
	if motivo != "":
		rotulo_mensagem.text = "%s: %s" % [def.nome, motivo]
	elif antes <= 0:
		rotulo_mensagem.text = "%s construído." % def.nome
	else:
		rotulo_mensagem.text = "%s no nível %d." % [def.nome, antes + 1]
	atualizar()


func _ao_mudar_trabalhando(passo: int) -> void:
	var antes: int = int(Dados.granja["trabalhando"])
	Dados.define_trabalhando(antes + passo)
	var depois: int = int(Dados.granja["trabalhando"])
	if depois == antes and passo > 0:
		rotulo_mensagem.text = motivo_sem_vaga()
	else:
		rotulo_mensagem.text = "%d galo(s) no milharal." % depois
	atualizar()


## Por que nao da para por mais um galo no milharal.
func motivo_sem_vaga() -> String:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	if GranjaRegras.vagas_de_trabalho(Dados.granja, catalogo) <= int(Dados.granja["trabalhando"]):
		return "Sem vaga no milharal. Construa ou melhore o milharal."
	return "Um galo sempre fica livre para lutar. Aumente o plantel."


func _ao_escolher_destino(nome_no: String) -> void:
	match nome_no:
		"Menu":
			_trocar(Global.CENA_MENU)
		"Poleiro":
			_trocar(CENA_AVIARIO)
		"Banca":
			_trocar(CENA_LOJA)
		"LutaDeRua":
			Global.prepara_luta_de_rua()
			_trocar(Global.CENA_SELECAO)
		"Campanha":
			_trocar(Global.CENA_CAMPANHA)


func _trocar(destino: String) -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)
