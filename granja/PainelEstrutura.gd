class_name PainelEstrutura
extends Panel

## Painel compacto de uma construcao da granja, aberto sobre o terreno: nome e nivel, o que faz agora e no proximo
## nivel, custo (moeda, milho, fama exigida), o botao de construir ou melhorar (com o motivo escrito quando nao pode)
## e a acao propria dela (galos no milharal, plantel no poleiro, loja na banca). So mostra: quem decide e a `Granja`.

signal melhorar_pedido
signal mudar_trabalhando(passo: int)
signal destino_pedido(nome: String)
signal fechar_pedido

const TAMANHO: Vector2 = Vector2(236.0, 194.0)
const ROTULO_CONSTRUIR: String = "Construir"
const ROTULO_MELHORAR: String = "Melhorar"
const ROTULO_MAXIMO: String = "Máximo"
const ICONE_FECHAR: String = "res://assets/ui/icone-fechar.png"
## Estrutura com destino proprio: [nome do no, rotulo].
const DESTINO_DA_ESTRUTURA: Dictionary = {
	"poleiro": ["Poleiro", "Ver galos"],
	"banca": ["Banca", "Abrir loja"],
}

var def: EstruturaDef = null
var rotulo_nome: Label = null
var rotulo_agora: Label = null
var rotulo_proximo: Label = null
var rotulo_custo_dinheiro: Label = null
var rotulo_custo_milho: Label = null
var rotulo_custo_fama: Label = null
var rotulo_motivo: Label = null
var rotulo_trabalhando: Label = null
var rotulo_extra: Label = null
var botao_melhorar: Button = null
var botao_fechar: Button = null
## Botoes e contador de galos no milharal: so aparecem com o milharal construido.
var controles_trabalho: Array[Control] = []
var _custos: Array[Control] = []
var _icone_milho: Control = null
var _icone_fama: Control = null


func _init(estrutura: EstruturaDef) -> void:
	def = estrutura
	name = "Painel"
	size = TAMANHO


func _ready() -> void:
	rotulo_nome = PecasUI.rotulo_placa(self, "", Rect2(10.0, 8.0, 180.0, 24.0))
	rotulo_nome.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	botao_fechar = PecasUI.botao(self, "", Rect2(196.0, 6.0, 34.0, 34.0))
	botao_fechar.name = "Fechar"
	botao_fechar.icon = load(ICONE_FECHAR) as Texture2D
	botao_fechar.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	botao_fechar.expand_icon = false
	botao_fechar.pressed.connect(func() -> void: fechar_pedido.emit())
	rotulo_agora = PecasUI.rotulo_placa(self, "", Rect2(10.0, 36.0, 184.0, 26.0), true)
	rotulo_proximo = PecasUI.rotulo_placa(self, "", Rect2(10.0, 64.0, 216.0, 14.0))
	var moeda: Control = PecasUI.icone(self, "moeda", Vector2(10.0, 82.0))
	rotulo_custo_dinheiro = PecasUI.rotulo_placa(self, "", Rect2(24.0, 81.0, 54.0, 14.0))
	_icone_milho = PecasUI.icone(self, "milho", Vector2(80.0, 82.0))
	rotulo_custo_milho = PecasUI.rotulo_placa(self, "", Rect2(94.0, 81.0, 40.0, 14.0))
	_icone_fama = PecasUI.icone(self, "fama", Vector2(136.0, 82.0))
	rotulo_custo_fama = PecasUI.rotulo_placa(self, "", Rect2(150.0, 81.0, 80.0, 14.0))
	_custos = [moeda, rotulo_custo_dinheiro]
	rotulo_motivo = PecasUI.rotulo_placa(self, "", Rect2(10.0, 97.0, 216.0, 14.0))
	rotulo_motivo.add_theme_color_override("font_color", PecasUI.COR_ALERTA)
	_monta_acao_propria()
	botao_melhorar = PecasUI.botao(self, "", Rect2(10.0, 146.0, 216.0, 42.0), true)
	botao_melhorar.name = "Melhorar"
	botao_melhorar.pressed.connect(func() -> void: melhorar_pedido.emit())


func _monta_acao_propria() -> void:
	if def.id == EstruturaDef.MILHARAL:
		var texto: Label = PecasUI.rotulo_placa(self, "No milharal", Rect2(10.0, 120.0, 100.0, 14.0))
		var menos: Button = PecasUI.botao(self, "-", Rect2(114.0, 110.0, 34.0, 34.0))
		menos.name = "Menos"
		menos.pressed.connect(func() -> void: mudar_trabalhando.emit(-1))
		rotulo_trabalhando = PecasUI.rotulo_placa(self, "", Rect2(148.0, 120.0, 44.0, 14.0))
		rotulo_trabalhando.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var mais: Button = PecasUI.botao(self, "+", Rect2(192.0, 110.0, 34.0, 34.0))
		mais.name = "Mais"
		mais.pressed.connect(func() -> void: mudar_trabalhando.emit(1))
		controles_trabalho = [texto, menos, rotulo_trabalhando, mais]
		return
	if DESTINO_DA_ESTRUTURA.has(def.id):
		var destino: Array = DESTINO_DA_ESTRUTURA[def.id]
		var botao: Button = PecasUI.botao(self, str(destino[1]), Rect2(10.0, 110.0, 216.0, 36.0))
		botao.name = str(destino[0])
		botao.pressed.connect(func() -> void: destino_pedido.emit(str(destino[0])))
		return
	rotulo_extra = PecasUI.rotulo_placa(self, "", Rect2(10.0, 120.0, 216.0, 14.0))


## Reescreve o painel com o estado atual da granja e o que o jogador tem.
func atualizar(estado: Dictionary, dinheiro: float, fama: int) -> void:
	var nivel: int = GranjaRegras.nivel(estado, def.id)
	rotulo_nome.text = texto_nivel(def, nivel)
	rotulo_agora.text = texto_agora(def, nivel)
	rotulo_proximo.text = texto_proximo(def, nivel)
	var custo: Dictionary = def.custo_do_nivel(nivel + 1)
	var tem: bool = not custo.is_empty()
	for no: Control in _custos:
		no.visible = tem
	var milho: int = int(float(custo.get("milho", 0.0)))
	var fama_pedida: int = int(custo.get("fama", 0))
	rotulo_custo_dinheiro.text = str(int(float(custo.get("dinheiro", 0.0))))
	rotulo_custo_milho.text = str(milho)
	_icone_milho.visible = milho > 0
	rotulo_custo_milho.visible = milho > 0
	rotulo_custo_fama.text = "fama %d" % fama_pedida
	_icone_fama.visible = fama_pedida > 0
	rotulo_custo_fama.visible = fama_pedida > 0
	var motivo: String = GranjaRegras.motivo_para_nao_melhorar(estado, def, dinheiro, fama, Dados.teto_de_estrutura())
	rotulo_motivo.text = motivo if tem else ""
	botao_melhorar.text = texto_botao(def, nivel)
	botao_melhorar.disabled = motivo != ""
	botao_melhorar.tooltip_text = motivo
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	if rotulo_trabalhando != null:
		rotulo_trabalhando.text = "%d/%d" % [int(estado["trabalhando"]), GranjaRegras.vagas_de_trabalho(estado, catalogo)]
	for controle: Control in controles_trabalho:
		controle.visible = nivel > 0
	if rotulo_extra != null and def.id == EstruturaDef.PAIOL:
		rotulo_extra.text = "Guardado agora: %d de milho." % int(float(estado["milho"]))


static func texto_nivel(estrutura: EstruturaDef, nivel: int) -> String:
	if nivel <= 0:
		return estrutura.nome
	return "%s nv %d" % [estrutura.nome, nivel]


## O que a estrutura faz no nivel atual; nao construida mostra a descricao.
static func texto_agora(estrutura: EstruturaDef, nivel: int) -> String:
	if nivel <= 0:
		return estrutura.descricao
	return "Agora: %s" % _com_unidade(estrutura.valor(nivel), estrutura.unidade)


static func texto_proximo(estrutura: EstruturaDef, nivel: int) -> String:
	if nivel >= estrutura.nivel_maximo():
		return "Nível máximo."
	return "%s: %s" % [
		"Ao construir" if nivel <= 0 else "Próximo nível",
		_com_unidade(estrutura.valor(nivel + 1), estrutura.unidade),
	]


# Numero e unidade; unidade que comeca com `%` cola no numero.
static func _com_unidade(valor: float, unidade: String) -> String:
	if unidade.begins_with("%"):
		return "%d%s" % [int(valor), unidade]
	return "%d %s" % [int(valor), unidade]


static func texto_botao(estrutura: EstruturaDef, nivel: int) -> String:
	if estrutura.custo_do_nivel(nivel + 1).is_empty():
		return ROTULO_MAXIMO
	return ROTULO_CONSTRUIR if nivel <= 0 else ROTULO_MELHORAR
