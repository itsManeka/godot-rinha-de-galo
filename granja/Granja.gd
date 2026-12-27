extends Control

## A granja: base do jogador (ADR 0013), desenhada como lugar. O terreno cobre a janela, cada estrutura e uma
## construcao no estagio do nivel atual (tocavel e focavel; abre o `PainelEstrutura`), os galos do plantel andam pelo
## quintal (`Quintal`), os recursos ficam na barra de cima e os destinos na de baixo. O Poleiro leva ao aviario e a
## Banca a loja pelo painel da propria construcao. Ao abrir, guarda o milho produzido desde a ultima visita.
## A direita do quintal ficam os lotes de mato (`LotesCena`): o `mundo` rola na horizontal (`RolagemGranja`) e a barra,
## os botoes e os paineis ficam parados.

const COR_TERRENO: Color = Color("646b32")
const AREA_BARRA: Rect2 = Rect2(6.0, 4.0, 468.0, 20.0)
const AREA_AVISO: Rect2 = Rect2(80.0, 27.0, 320.0, 15.0)
const AVISO_SEGUNDOS: float = 3.5
## Altura da seta da direita quando ha a estante das coroas (acima dela).
const SETA_COM_ESTANTE_Y: float = 30.0
const PAINEL_Y: float = 45.0
const PAINEL_MARGEM: float = 8.0
## Botoes da base: [nome do no, rotulo, x, largura].
const DESTINOS: Array[Array] = [
	["Menu", "Menu", 8.0, 76.0],
	["Campanha", "Campanha", 366.0, 108.0],
]
const DESTINO_Y: float = 222.0
const ROTULO_PROXIMA_LUTA: String = "Próxima luta"
const ROTULO_MAPA: String = "Mapa"
const DESTINO_ALTURA: float = 44.0
const CENA_AVIARIO: String = "res://menus/Aviario.tscn"
const CENA_LOJA: String = "res://menus/Loja.tscn"

var rotulo_saldo: Label = null
var rotulo_milho: Label = null
var rotulo_fama: Label = null
var rotulo_plantel: Label = null
## Aviso curto que some (milho colhido, obra feita, vaga no milharal).
var rotulo_mensagem: Label = null
var quintal: Quintal = null
var painel: PainelEstrutura = null
## Painel da chocadeira (aberto no lugar do de estrutura); null fechado.
var painel_chocadeira: PainelChocadeira = null
var alvo_chocadeira: Button = null
var tutorial: TutorialGranja = null
var guia: GuiaGranja = null
var _sprite_chocadeira: Sprite2D = null
var _sprite_caixote: Sprite2D = null
var _etiqueta_chocadeira: Label = null
var _relogio_chocadeira: float = 0.0
## Por id de estrutura: {def, no: Node2D, sprite: Sprite2D, alvo: Button, etiqueta: Label}.
var construcoes: Dictionary = {}
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()

## Tudo que rola com a camera (terreno, quintal, lotes e os alvos em cima deles).
var mundo: Control = null
var lotes: LotesCena = null
var rolagem: RolagemGranja = null
var painel_lote: PainelLote = null
## Terreiro (treino): null antes do registro no Sindicato.
var terreiro: TerreiroCena = null
var painel_terreiro: PainelTerreiro = null
## Banho de areia: null antes de vencer o Maneka.
var banho: BanhoCena = null
var painel_banho: PainelBanho = null
## Album das reliquias, aberto pelo caixote; null fechado.
var painel_album: AlbumReliquias = null
var alvo_caixote: Button = null
## Prateleira das coroas (so depois do fim da historia).
var prateleira: PrateleiraCoroas = null
var _etiqueta_coroas: Label = null
var _etiqueta_caixote: Label = null

var _relogio_lotes: float = 0.0
var _veu: Button = null
var _destinos: Array[Button] = []
var _tween_aviso: Tween = null


func _ready() -> void:
	PecasUI.fundo(self, COR_TERRENO)
	mundo = Control.new()
	mundo.name = "Mundo"
	mundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mundo)
	PecasUI.imagem(mundo, load(ArteGranja.TERRENO) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0))
	var mato: TextureRect = PecasUI.imagem(
		mundo, TerrenoMato.textura(), Vector2(float(TerrenoMato.EMENDA_X) - PecasUI.SOBRA_DO_CENARIO, 0.0)
	)
	mato.name = "TerrenoMato"
	var chao: Node2D = Node2D.new()
	chao.name = "ChaoLotes"
	mundo.add_child(chao)
	quintal = Quintal.new()
	mundo.add_child(quintal)
	_monta_construcoes()
	_monta_chocadeira()
	_monta_lotes(chao)
	_monta_terreiro(chao)
	_monta_banho(chao)
	_monta_coroas(chao)
	rolagem =RolagemGranja.new()
	rolagem.name = "Rolagem"
	add_child(rolagem)
	rolagem.montar(self, mundo, get_node("Fundo") as Control)
	if prateleira != null:
		rolagem.seta_direita_y = SETA_COM_ESTANTE_Y
	_monta_barra()
	_monta_destinos()
	_veu = PecasUI.alvo(self, Rect2(Vector2.ZERO, PecasUI.QUADRO))
	_veu.name = "Veu"
	var escuro: StyleBoxFlat = PecasUI.caixa_escura(Color(0.08, 0.04, 0.02, 0.35))
	escuro.set_corner_radius_all(0)
	for estado: String in ["normal", "hover", "pressed", "focus"]:
		_veu.add_theme_stylebox_override(estado, escuro if estado != "focus" else StyleBoxEmpty.new())
	_veu.focus_mode = Control.FOCUS_NONE
	_veu.visible = false
	_veu.pressed.connect(fechar_painel)
	rotulo_mensagem = PecasUI.rotulo(self, "", AREA_AVISO, HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_mensagem.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	rotulo_mensagem.visible = false
	var formados: PackedStringArray = Dados.conclui_treinos()
	formados.append_array(Dados.conclui_banho())
	var colhido: float = Dados.coleta_milho()
	quintal.povoar(Dados.get_galos(), int(Dados.granja["trabalhando"]))
	atualizar()
	if colhido >= 1.0:
		avisar("Seus galos ciscaram %d de milho enquanto você estava fora." % int(colhido))
	if not formados.is_empty():
		avisar(formados[0])
	if TutorialGranja.deve_ensinar(Dados.granja, Dados.granja_aberta()):
		_inicia_tutorial()
	_aplicar_ajuste_de_debug.call_deferred(TelaDebug.consome_ajuste_granja())
	GameState.publicar(PonteEstado.FASE_GRANJA)


func _monta_barra() -> void:
	PecasUI.faixa(self, AREA_BARRA)
	var titulo: Label = PecasUI.rotulo(self, "Sua granja", Rect2(14.0, 7.0, 80.0, 14.0))
	titulo.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	PecasUI.icone(self, "moeda", Vector2(86.0, 8.0))
	rotulo_saldo = PecasUI.rotulo(self, "", Rect2(101.0, 7.0, 90.0, 14.0))
	rotulo_saldo.add_theme_color_override("font_color", PecasUI.COR_DINHEIRO)
	PecasUI.icone(self, "milho", Vector2(200.0, 8.0))
	rotulo_milho = PecasUI.rotulo(self, "", Rect2(215.0, 7.0, 70.0, 14.0))
	PecasUI.icone(self, "fama", Vector2(300.0, 8.0))
	rotulo_fama = PecasUI.rotulo(self, "", Rect2(315.0, 7.0, 50.0, 14.0))
	rotulo_plantel = PecasUI.rotulo(self, "", Rect2(380.0, 7.0, 86.0, 14.0), HORIZONTAL_ALIGNMENT_RIGHT)


func _monta_destinos() -> void:
	for destino: Array in DESTINOS:
		var nome_no: String = destino[0]
		var botao: Button = PecasUI.botao(
			self, str(destino[1]), Rect2(float(destino[2]), DESTINO_Y, float(destino[3]), DESTINO_ALTURA), nome_no == "Campanha"
		)
		botao.name = nome_no
		if nome_no == "Campanha":
			PecasUI.texto_escuro(botao)
			botao.text = rotulo_da_campanha(Campanha.proxima_luta(CampanhaDef.padrao(), Dados.lutas_feitas()) != null)
		botao.pressed.connect(_ao_escolher_destino.bind(nome_no))
		_destinos.append(botao)
		if nome_no == "Campanha":
			_focar.call_deferred(botao)


# Foco adiado: ate o fim do quadro o botao pode ter saido da tela ou ficado sem foco (painel aberto).
func _focar(botao: Variant) -> void:
	if not is_instance_valid(botao):
		return
	var alvo: Button = botao
	if alvo.is_inside_tree() and alvo.focus_mode != Control.FOCUS_NONE:
		alvo.grab_focus()


# Construcoes de tras para a frente (y da base): o alvo da frente fica por cima onde dois se cruzam.
func _monta_construcoes() -> void:
	var ordem: Array[EstruturaDef] = EstruturaDef.catalogo().duplicate()
	ordem.sort_custom(func(a: EstruturaDef, b: EstruturaDef) -> bool: return ArteGranja.posicao(a.id).y < ArteGranja.posicao(b.id).y)
	for def: EstruturaDef in ordem:
		var no: Node2D = Node2D.new()
		no.name = "Construcao_" + def.id
		no.position = ArteGranja.posicao(def.id)
		quintal.add_child(no)
		var sprite: Sprite2D = Sprite2D.new()
		sprite.centered = false
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		no.add_child(sprite)
		var alvo: Button = PecasUI.alvo(mundo, ArteGranja.AREA_SEM_ARTE)
		alvo.name = "Alvo_" + def.id
		alvo.pressed.connect(_ao_tocar_construcao.bind(def.id))
		construcoes[def.id] = {"def": def, "no": no, "sprite": sprite, "alvo": alvo, "etiqueta": null}
	# Etiquetas por cima de todos os alvos
	for def: EstruturaDef in ordem:
		var etiqueta: Label = PecasUI.rotulo(mundo, "", Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
		etiqueta.name = "Etiqueta_" + def.id
		etiqueta.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
		construcoes[def.id]["etiqueta"] = etiqueta


# Poe o desenho do nivel e acerta o alvo de toque e a etiqueta em volta dele.
func _vestir(def: EstruturaDef, nivel: int) -> void:
	var dados: Dictionary = construcoes[def.id]
	var sprite: Sprite2D = dados["sprite"]
	var area: Rect2 = ArteGranja.AREA_SEM_ARTE
	var nome: String = ArteGranja.nome_do_desenho(def.id, nivel)
	if nome != "":
		sprite.texture = load(ArteGranja.PASTA + nome + ".png") as Texture2D
		sprite.position = -(ArteGranja.ANCORAS[nome] as Vector2)
		area = Rect2(ArteGranja.posicao(def.id) + sprite.position, sprite.texture.get_size())
	var alvo: Button = dados["alvo"]
	alvo.position = area.position
	alvo.size = area.size.max(Vector2(PecasUI.ALVO_MINIMO, PecasUI.ALVO_MINIMO))
	var etiqueta: Label = dados["etiqueta"]
	etiqueta.text = "%s: construir" % def.nome if nivel <= 0 else "%s %d" % [def.nome, nivel]
	var pode: bool = GranjaRegras.motivo_para_nao_melhorar(Dados.granja, def, Dados.get_dinheiro(), Dados.fama, Dados.teto_de_estrutura()) == ""
	etiqueta.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE if pode else PecasUI.COR_TEXTO)
	etiqueta.size = Vector2.ZERO
	etiqueta.size = etiqueta.get_combined_minimum_size()
	etiqueta.position = Vector2(ArteGranja.posicao(def.id).x - etiqueta.size.x / 2.0, area.end.y - etiqueta.size.y + 2.0).round()


## Reescreve os numeros, as construcoes, os galos e o painel aberto a partir de `Dados`.
func atualizar() -> void:
	var catalogo: Array[EstruturaDef] = EstruturaDef.catalogo()
	var estado: Dictionary = Dados.granja
	rotulo_saldo.text = "R$ " + Formato.dinheiro(Dados.get_dinheiro())
	rotulo_milho.text = "%d/%d" % [int(float(estado["milho"])), int(GranjaRegras.capacidade_milho(estado, catalogo))]
	rotulo_fama.text = str(Dados.fama)
	rotulo_plantel.text = "Galos %d/%d" % [Dados.get_galos().size(), Dados.capacidade_plantel()]
	for def: EstruturaDef in catalogo:
		_vestir(def, GranjaRegras.nivel(estado, def.id))
	quintal.definir_trabalhando(int(estado["trabalhando"]))
	if painel != null:
		painel.atualizar(estado, Dados.get_dinheiro(), Dados.fama)
	_atualizar_chocadeira()
	_atualizar_caixote()
	_atualizar_lotes()
	_atualizar_terreiro()
	_atualizar_banho()
	_atualizar_zonas()


## Diz ao quintal onde galo nenhum para: construcoes, etiquetas e os botoes da base. Quem trabalha no milharal so
## respeita a etiqueta dele.
func _atualizar_zonas() -> void:
	var gerais: Array[Rect2] = []
	var do_milharal: Array[Rect2] = []
	for id: String in construcoes:
		var sprite: Sprite2D = construcoes[id]["sprite"]
		var etiqueta: Label = construcoes[id]["etiqueta"]
		if sprite.texture != null:
			gerais.append(Rect2(ArteGranja.posicao(id) + sprite.position, sprite.texture.get_size()))
		gerais.append(_zona_da_etiqueta(etiqueta))
		if id == EstruturaDef.MILHARAL:
			do_milharal.append(_zona_da_etiqueta(etiqueta))
	if alvo_chocadeira != null:
		for desenho: Sprite2D in [_sprite_chocadeira, _sprite_caixote]:
			if desenho.texture != null:
				gerais.append(Rect2((desenho.get_parent() as Node2D).position + desenho.position, desenho.texture.get_size()))
		gerais.append(_zona_da_etiqueta(_etiqueta_chocadeira))
		gerais.append(_zona_da_etiqueta(_etiqueta_caixote))
	if terreiro != null:
		gerais.append(Rect2(TerreiroCena.POSICAO + TerreiroCena.ALVO.position, TerreiroCena.ALVO.size))
		gerais.append(_zona_da_etiqueta(terreiro.etiqueta))
	if banho != null:
		gerais.append(Rect2(BanhoCena.POSICAO + BanhoCena.ALVO.position, BanhoCena.ALVO.size))
		gerais.append(_zona_da_etiqueta(banho.etiqueta))
	for destino: Array in DESTINOS:
		gerais.append(Rect2(float(destino[2]), DESTINO_Y, float(destino[3]), DESTINO_ALTURA))
	if prateleira != null:
		gerais.append(Rect2(PrateleiraCoroas.POSICAO, PrateleiraCoroas.TAMANHO))
		gerais.append(_zona_da_etiqueta(_etiqueta_coroas))
	quintal.definir_zonas(gerais, do_milharal)


## Depois do fim da historia, a prateleira das coroas com a etiqueta dela.
func _monta_coroas(chao: Node2D) -> void:
	if not Dados.pos_jogo_aberto():
		return
	var ganhas: PackedStringArray = Dados.coroas()
	prateleira = PrateleiraCoroas.new(ganhas)
	chao.add_child(prateleira)
	var area: Rect2 = Rect2(PrateleiraCoroas.POSICAO + Vector2(40.0, 104.0), Vector2(80.0, 13.0))
	_etiqueta_coroas = PecasUI.rotulo(
		mundo, "Coroas %d/%d" % [ganhas.size(), PosJogo.COROAS.size()], area, HORIZONTAL_ALIGNMENT_CENTER
	)
	_etiqueta_coroas.name = "EtiquetaCoroas"
	_etiqueta_coroas.add_theme_stylebox_override("normal", PecasUI.caixa_escura())


## Entra nas falas e segue para o ringue contra o Prata (ou passa antes pela selecao do galo).
func _lutar_com_o_prata() -> void:
	_trocar(Global.cena_para_lutar(LutaSecreta.luta()))


func _zona_da_etiqueta(etiqueta: Label) -> Rect2:
	return Rect2(etiqueta.position, etiqueta.size).grow(1.0)


func abrir_painel(id: String) -> void:
	if _painel_aberto() or not construcoes.has(id):
		return
	painel = PainelEstrutura.new(construcoes[id]["def"])
	var lado_esquerdo: bool = ArteGranja.posicao(id).x >= PecasUI.QUADRO.x / 2.0
	painel.position = Vector2(
		PAINEL_MARGEM if lado_esquerdo else PecasUI.QUADRO.x - PAINEL_MARGEM - PainelEstrutura.TAMANHO.x, PAINEL_Y
	)
	_cobrir_janela(_veu)
	_veu.visible = true
	_mostrar_destinos(false)
	_focar_terreno(false)
	add_child(painel)
	painel.melhorar_pedido.connect(_ao_melhorar)
	painel.mudar_trabalhando.connect(_ao_mudar_trabalhando)
	painel.destino_pedido.connect(_ao_escolher_destino)
	painel.fechar_pedido.connect(fechar_painel)
	painel.atualizar(Dados.granja, Dados.get_dinheiro(), Dados.fama)
	if id == EstruturaDef.MILHARAL:
		_avanca_tutorial(TutorialGranja.Passo.MILHARAL)
	_por_por_cima()
	var foco: Button = painel.botao_fechar if painel.botao_melhorar.disabled else painel.botao_melhorar
	_atualiza_etiquetas()
	_focar.call_deferred(foco)


# As etiquetas do terreno (construcoes e chocadeira) somem com qualquer painel aberto: o painel corta a etiqueta da borda.
func _atualiza_etiquetas() -> void:
	var aberto: bool = _painel_aberto()
	if _etiqueta_chocadeira != null:
		_etiqueta_chocadeira.visible = not aberto
	if _etiqueta_caixote != null:
		_etiqueta_caixote.visible = not aberto
	if _etiqueta_coroas != null:
		_etiqueta_coroas.visible = not aberto
	if terreiro != null:
		terreiro.etiqueta.visible = not aberto
	if banho != null:
		banho.etiqueta.visible = not aberto
	for id: String in construcoes:
		var etiqueta: Label = construcoes[id]["etiqueta"] as Label
		if etiqueta != null:
			etiqueta.visible = not aberto


# Os botoes de destino somem com o painel aberto: ele ocupa a faixa de baixo e os cortaria.
func _mostrar_destinos(visiveis: bool) -> void:
	for destino: Array in DESTINOS:
		var botao: Control = find_child(str(destino[0]), true, false) as Control
		if botao != null:
			botao.visible = visiveis


func fechar_painel() -> void:
	if painel_album != null:
		_fechar_album()
		return
	if painel_terreiro != null:
		_fechar_terreiro()
		return
	if painel_banho != null:
		_fechar_banho()
		return
	if painel_lote != null:
		_fechar_lote()
		return
	if painel_chocadeira != null:
		_fechar_chocadeira()
		return
	if painel == null:
		return
	var alvo: Button = construcoes[painel.def.id]["alvo"]
	remove_child(painel)
	painel.queue_free()
	painel = null
	_veu.visible = false
	_atualiza_etiquetas()
	_mostrar_destinos(true)
	_focar_terreno(true)
	if alvo.is_inside_tree():
		alvo.grab_focus()
	_mostra_passo_do_tutorial()


func _unhandled_input(evento: InputEvent) -> void:
	if _painel_aberto() and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar_painel()


# Com o painel aberto o foco do teclado nao passa para o terreno nem para os destinos.
func _focar_terreno(ligado: bool) -> void:
	var modo: Control.FocusMode = Control.FOCUS_ALL if ligado else Control.FOCUS_NONE
	for id: String in construcoes:
		(construcoes[id]["alvo"] as Button).focus_mode = modo
	for botao: Button in _destinos:
		botao.focus_mode = modo
	if alvo_chocadeira != null:
		alvo_chocadeira.focus_mode = modo
	if alvo_caixote != null:
		alvo_caixote.focus_mode = modo
	if terreiro != null:
		terreiro.alvo.focus_mode = modo
	if banho != null:
		banho.alvo.focus_mode = modo
	for id: String in lotes.vistas:
		(lotes.vistas[id]["alvo"] as Button).focus_mode = modo
	rolagem.ligada = ligado and tutorial == null
	rolagem.ajustar()


func _cobrir_janela(no: Control) -> void:
	var fundo: Control = get_node("Fundo") as Control
	no.position = fundo.position
	no.size = fundo.size


func avisar(texto: String) -> void:
	rotulo_mensagem.text = texto
	rotulo_mensagem.visible = true
	rotulo_mensagem.modulate.a = 1.0
	if _tween_aviso != null:
		_tween_aviso.kill()
	_tween_aviso = create_tween()
	_tween_aviso.tween_interval(AVISO_SEGUNDOS)
	_tween_aviso.tween_property(rotulo_mensagem, "modulate:a", 0.0, 0.5)
	_tween_aviso.tween_callback(rotulo_mensagem.hide)


func _ao_melhorar() -> void:
	var def: EstruturaDef = painel.def
	var antes: int = GranjaRegras.nivel(Dados.granja, def.id)
	var motivo: String = Dados.melhora_estrutura(def)
	atualizar()
	if motivo != "":
		avisar("%s: %s" % [def.nome, motivo])
		return
	avisar("%s construído." % def.nome if antes <= 0 else "%s no nível %d." % [def.nome, antes + 1])
	_pular(construcoes[def.id]["no"], ArteGranja.posicao(def.id))


# A construcao nova "assenta": sobe, cresce um pouco e volta.
func _pular(no: Node2D, base: Vector2) -> void:
	var tween: Tween = create_tween()
	no.scale = Vector2(1.15, 0.85)
	tween.tween_property(no, "position", base + Vector2(0.0, -10.0), 0.12)
	tween.parallel().tween_property(no, "scale", Vector2(0.95, 1.1), 0.12)
	tween.tween_property(no, "position", base, 0.14)
	tween.parallel().tween_property(no, "scale", Vector2.ONE, 0.14)


func _ao_mudar_trabalhando(passo: int) -> void:
	var antes: int = int(Dados.granja["trabalhando"])
	Dados.define_trabalhando(antes + passo)
	var depois: int = int(Dados.granja["trabalhando"])
	atualizar()
	if depois == antes and passo > 0:
		avisar(motivo_sem_vaga())
	else:
		avisar("%d galo(s) no milharal." % depois)
	if depois > antes:
		_avanca_tutorial(TutorialGranja.Passo.MAIS)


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
			_trocar(Global.cena_da_campanha())


## O botao principal da granja diz o que ele faz: leva a proxima luta da historia; sem luta pendente, ao mapa.
static func rotulo_da_campanha(tem_luta: bool) -> String:
	return ROTULO_PROXIMA_LUTA if tem_luta else ROTULO_MAPA


func _trocar(destino: String) -> void:
	Global.sair_de(Global.CENA_GRANJA)
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)


# --- Chocadeira e o caixote: so depois da fase que entrega a granja com eles ---

func _monta_chocadeira() -> void:
	if not Dados.chocadeira_aberta():
		return
	_sprite_caixote = _sprite_do_quintal("Caixote", "caixote", ArteGranja.CAIXOTE_POSICAO, ArteGranja.CAIXOTE_ANCORA)
	_sprite_caixote.visible = _sprite_caixote.texture != null
	_sprite_chocadeira = _sprite_do_quintal(
		"Chocadeira", ArteGranja.CHOCADEIRA_VAZIA, ArteGranja.CHOCADEIRA_POSICAO, ArteGranja.CHOCADEIRA_ANCORA
	)
	alvo_chocadeira = PecasUI.alvo(mundo, ArteGranja.AREA_SEM_ARTE)
	alvo_chocadeira.name = "Alvo_chocadeira"
	alvo_chocadeira.pressed.connect(_ao_tocar_chocadeira)
	# O caixote do Galo abre o album das reliquias
	alvo_caixote = PecasUI.alvo(mundo, ArteGranja.CAIXOTE_ALVO)
	alvo_caixote.name = "Alvo_caixote"
	alvo_caixote.pressed.connect(_ao_tocar_caixote)
	_etiqueta_caixote = PecasUI.rotulo(mundo, "", Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	_etiqueta_caixote.name = "Etiqueta_caixote"
	_etiqueta_caixote.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	_etiqueta_chocadeira = PecasUI.rotulo(mundo, "", Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
	_etiqueta_chocadeira.name = "Etiqueta_chocadeira"
	_etiqueta_chocadeira.add_theme_stylebox_override("normal", PecasUI.caixa_escura())


func _sprite_do_quintal(nome_no: String, desenho: String, posicao: Vector2, ancora: Vector2) -> Sprite2D:
	var no: Node2D = Node2D.new()
	no.name = nome_no
	no.position = posicao
	# Sem z proprio: o `y_sort` do quintal ordena pelo y da base, e os paineis ficam por cima
	quintal.add_child(no)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = -ancora
	var caminho: String = ArteGranja.PASTA + desenho + ".png"
	if ResourceLoader.exists(caminho):
		sprite.texture = load(caminho) as Texture2D
	no.add_child(sprite)
	return sprite


## Texto da etiqueta da chocadeira no terreno.
static func texto_da_chocadeira(estado: Dictionary, quantos_ovos: int, agora: int) -> String:
	if GranjaRegras.ovo_pronto(estado, agora):
		return "Chocadeira: nasceu!"
	if GranjaRegras.chocando(estado) != "":
		return "Chocadeira: %s" % PainelChocadeira.texto_do_tempo(GranjaRegras.segundos_para_chocar(estado, agora))
	return "Chocadeira: %d ovo%s" % [quantos_ovos, "" if quantos_ovos == 1 else "s"] if quantos_ovos > 0 else "Chocadeira"


func _atualizar_chocadeira() -> void:
	if alvo_chocadeira == null:
		return
	var agora: int = Dados.agora()
	var caminho: String = ArteGranja.PASTA + ArteGranja.desenho_da_chocadeira(Dados.granja, agora) + ".png"
	var area: Rect2 = ArteGranja.AREA_SEM_ARTE
	if ResourceLoader.exists(caminho):
		_sprite_chocadeira.texture = load(caminho) as Texture2D
		area = Rect2(ArteGranja.CHOCADEIRA_POSICAO - ArteGranja.CHOCADEIRA_ANCORA, _sprite_chocadeira.texture.get_size())
	alvo_chocadeira.position = area.position
	alvo_chocadeira.size = area.size.max(Vector2(PecasUI.ALVO_MINIMO, PecasUI.ALVO_MINIMO))
	_etiqueta_chocadeira.text = texto_da_chocadeira(Dados.granja, Dados.ovos.size(), agora)
	var chama: bool = GranjaRegras.ovo_pronto(Dados.granja, agora) or (
		GranjaRegras.chocando(Dados.granja) == "" and not Dados.ovos.is_empty()
	)
	_etiqueta_chocadeira.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE if chama else PecasUI.COR_TEXTO)
	_etiqueta_chocadeira.size = Vector2.ZERO
	_etiqueta_chocadeira.size = _etiqueta_chocadeira.get_combined_minimum_size()
	_etiqueta_chocadeira.position = Vector2(
		ArteGranja.CHOCADEIRA_POSICAO.x - _etiqueta_chocadeira.size.x / 2.0, area.end.y - 2.0
	).round()
	if painel_chocadeira != null:
		painel_chocadeira.atualizar(Dados.granja, Dados.ovos, agora, Dados.plantel_cheio())
		# O alvo do passo muda com o painel (ovo, relogio, Recolher)
		_mostra_passo_do_tutorial()


# O relogio da chocadeira anda com a tela aberta: a etiqueta e o painel se reescrevem a cada segundo.
func _process(delta: float) -> void:
	# A camera pode estar andando: o anel do tutorial acompanha o alvo
	if tutorial != null and tutorial.no_lote():
		_desenha_guia()
	_relogio_lotes += delta
	if _relogio_lotes >= 1.0:
		_relogio_lotes = 0.0
		var prontos: PackedStringArray = Dados.conclui_treinos()
		prontos.append_array(Dados.conclui_banho())
		if not prontos.is_empty():
			avisar(prontos[0])
		_atualizar_lotes()
		_atualizar_terreiro()
		_atualizar_banho()
	if alvo_chocadeira == null:
		return
	_relogio_chocadeira += delta
	if _relogio_chocadeira >= 1.0:
		_relogio_chocadeira = 0.0
		_atualizar_chocadeira()


func abrir_chocadeira() -> void:
	if _painel_aberto():
		return
	painel_chocadeira = PainelChocadeira.new()
	painel_chocadeira.position = Vector2(PecasUI.QUADRO.x - PAINEL_MARGEM - PainelChocadeira.TAMANHO.x, PAINEL_Y)
	_cobrir_janela(_veu)
	_veu.visible = true
	_mostrar_destinos(false)
	_focar_terreno(false)
	add_child(painel_chocadeira)
	painel_chocadeira.chocar_pedido.connect(_ao_chocar)
	painel_chocadeira.recolher_pedido.connect(_ao_recolher)
	painel_chocadeira.fechar_pedido.connect(fechar_painel)
	_por_por_cima()
	_atualizar_chocadeira()
	_atualiza_etiquetas()
	_focar.call_deferred(painel_chocadeira.botao_fechar)


func _fechar_chocadeira() -> void:
	remove_child(painel_chocadeira)
	painel_chocadeira.queue_free()
	painel_chocadeira = null
	_veu.visible = false
	_atualiza_etiquetas()
	_mostrar_destinos(true)
	_focar_terreno(true)
	if alvo_chocadeira.is_inside_tree():
		alvo_chocadeira.grab_focus()
	_mostra_passo_do_tutorial()


func _ao_chocar(indice: int) -> void:
	var rapido: bool = tutorial != null and tutorial.passo == TutorialGranja.Passo.CHOCAR
	var motivo: String = Dados.poe_para_chocar(indice, TutorialGranja.SEGUNDOS_DE_TUTORIAL if rapido else 0)
	if motivo != "":
		avisar(motivo)
	else:
		avisar("O ovo está na chocadeira.")
		_avanca_tutorial(TutorialGranja.Passo.CHOCAR)
	_atualizar_chocadeira()


# --- Tutorial da granja: na primeira visita depois de ganha-la (`TutorialGranja`); pode pular ---
func _inicia_tutorial() -> void:
	tutorial = TutorialGranja.new()
	guia = GuiaGranja.new()
	guia.name = "GuiaTutorial"
	add_child(guia)
	guia.pular_pedido.connect(_encerra_tutorial.bind(true))
	rolagem.ligada = false
	rolagem.rolar_para(0.0)
	_mostra_passo_do_tutorial()


func _avanca_tutorial(feito: TutorialGranja.Passo) -> void:
	if tutorial == null or not tutorial.avanca(feito):
		return
	if tutorial.concluido():
		_encerra_tutorial(false)
	else:
		_mostra_passo_do_tutorial()
		if tutorial != null and tutorial.no_lote():
			_ir_ao_primeiro_lote()


# Os passos do mato acontecem no primeiro lote: a camera rola sozinha ate ele (o lote fica na metade esquerda).
func _ir_ao_primeiro_lote() -> void:
	rolagem.rolar_para(ArteLotes.centro(TutorialGranja.LOTE).x - PecasUI.QUADRO.x * 0.3, true)


func _mostra_passo_do_tutorial() -> void:
	if tutorial == null:
		return
	var entrada: Dictionary = Dados.lotes()[TutorialGranja.LOTE]
	var base: Dictionary = _base_do_tutorial()
	var estava_no_lote: bool = tutorial.no_lote()
	while tutorial.ja_cumprido(entrada, base):
		tutorial.avanca(tutorial.passo)
	if tutorial.concluido():
		_encerra_tutorial(false)
		return
	if tutorial.no_lote() and not estava_no_lote:
		_ir_ao_primeiro_lote()
	# Ovo posto antes do tutorial chegar aqui: ninguem espera horas para aprender a recolher
	var no_recolher: bool = tutorial.passo == TutorialGranja.Passo.RECOLHER
	if no_recolher and Dados.encurta_chocadeira(TutorialGranja.SEGUNDOS_DE_TUTORIAL):
		_atualizar_chocadeira()
	_desenha_guia()


## O que o save ja tem, para o tutorial saltar o que nao ha como fazer.
func _base_do_tutorial() -> Dictionary:
	return {
		"ovos": Dados.ovos.size(),
		"chocando": GranjaRegras.chocando(Dados.granja) != "",
		"chocadeira_aberta": Dados.chocadeira_aberta(),
		"plantel_cheio": Dados.plantel_cheio(),
		"trabalhando": int(Dados.granja["trabalhando"]),
		"teto": GranjaRegras.teto_no_milharal(
			Dados.granja, EstruturaDef.catalogo(), Dados.get_galos().size(), Dados.galos_nos_lotes()
		),
	}


func _desenha_guia() -> void:
	var fala: String = tutorial.texto()
	if _botao_de_fechar_no_caminho() != null:
		fala = TutorialGranja.TEXTO_FECHAR
	elif tutorial.alvo() == "Mais" and painel == null:
		fala = TutorialGranja.TEXTO_ABRIR_MILHARAL
	guia.mostra(fala, _area_do_alvo(tutorial.alvo()), _area_do_painel())


# O `Fechar` do painel aberto quando ele nao e o do passo (ou nao tem o que tocar); null se nada atrapalha.
func _botao_de_fechar_no_caminho() -> Button:
	var aberto: Panel = _painel_na_tela()
	if aberto == null:
		return null
	var serve: bool = false
	match tutorial.alvo():
		"Mais":
			serve = painel != null and painel.def.id == EstruturaDef.MILHARAL
		"chocadeira":
			serve = painel_chocadeira != null
		TutorialGranja.ALVO_LOTE:
			serve = painel_lote != null and painel_lote.botao_acao.visible
	return null if serve else aberto.get("botao_fechar") as Button


# O tutorial e o aviso ficam por cima do painel que acabou de abrir.
func _por_por_cima() -> void:
	if guia != null:
		move_child(guia, -1)
		_mostra_passo_do_tutorial()
	move_child(rotulo_mensagem, -1)


func _painel_na_tela() -> Panel:
	for candidato: Panel in [painel, painel_chocadeira, painel_lote, painel_album, painel_terreiro, painel_banho]:
		if candidato != null:
			return candidato
	return null


func _area_do_painel() -> Rect2:
	var aberto: Panel = _painel_na_tela()
	return Rect2(aberto.position, aberto.size) if aberto != null else Rect2()


func _encerra_tutorial(pulado: bool) -> void:
	if tutorial == null:
		return
	if pulado:
		tutorial.pular()
	tutorial = null
	rolagem.ligada = not _painel_aberto()
	rolagem.ajustar()
	Dados.marca_tutorial_granja_visto()
	# A ficha aberta no passo do mato deixa de anunciar o tempo curto: quem pulou paga o tempo da tabela
	if painel_lote != null:
		painel_lote.duracao_fixa = 0
		_atualizar_lotes()
	if guia != null and is_instance_valid(guia):
		guia.queue_free()
	guia = null


## Area do que tocar agora para o passo, no espaco da granja: o alvo dele, o botao dentro do painel dele, ou o `Fechar`
## do painel que esta no caminho.
func _area_do_alvo(alvo: String) -> Rect2:
	var no: Control = _botao_de_fechar_no_caminho() if tutorial != null else null
	if no != null:
		pass
	elif alvo == "Mais":
		if painel != null:
			no = painel.find_child("Mais", true, false) as Control
		else:
			no = construcoes[EstruturaDef.MILHARAL]["alvo"] as Control
	elif alvo == "chocadeira":
		if painel_chocadeira == null:
			no = alvo_chocadeira
		elif painel_chocadeira.botao_recolher.visible:
			no = painel_chocadeira.botao_recolher
		elif not painel_chocadeira.botoes_de_ovo.is_empty():
			no = painel_chocadeira.botoes_de_ovo[0]
		else:
			no = painel_chocadeira.rotulo_tempo
	elif alvo == TutorialGranja.ALVO_LOTE:
		if painel_lote == null:
			no = lotes.vistas[TutorialGranja.LOTE]["alvo"] as Control
		else:
			no = painel_lote.botao_acao
	elif construcoes.has(alvo):
		no = construcoes[alvo]["alvo"] as Control
	if no == null:
		return Rect2()
	var global: Rect2 = no.get_global_rect()
	return Rect2(global.position - global_position, global.size)


func _ao_recolher() -> void:
	var nascido: Galo = Dados.recolhe_da_chocadeira()
	if nascido == null:
		avisar(PainelChocadeira.TEXTO_PLANTEL_CHEIO if Dados.plantel_cheio() else "Ainda não nasceu.")
		return
	avisar("Nasceu: %s! Já está no seu plantel." % nascido.get_raca())
	_avanca_tutorial(TutorialGranja.Passo.RECOLHER)
	quintal.povoar(Dados.get_galos(), int(Dados.granja["trabalhando"]))
	atualizar()


# --- Terreiro (M4): treino de atributos, depois do registro no Sindicato ---

func _monta_terreiro(chao: Node2D) -> void:
	if not Dados.terreiro_aberto():
		return
	terreiro = TerreiroCena.new()
	terreiro.name = "TerreiroCena"
	add_child(terreiro)
	terreiro.montar(chao, quintal, mundo)
	terreiro.tocado.connect(_ao_tocar_terreiro)


func _atualizar_terreiro() -> void:
	if terreiro == null:
		return
	terreiro.atualizar(Dados.get_galos(), Dados.agora())
	if painel_terreiro != null:
		painel_terreiro.atualizar()


func _ao_tocar_terreiro() -> void:
	if not rolagem.arrastando and tutorial == null:
		abrir_terreiro()


func abrir_terreiro() -> void:
	if _painel_aberto() or terreiro == null:
		return
	painel_terreiro = PainelTerreiro.new()
	painel_terreiro.position = ((PecasUI.QUADRO - PainelTerreiro.TAMANHO) / 2.0 + Vector2(0.0, 10.0)).round()
	_cobrir_janela(_veu)
	_veu.visible = true
	_mostrar_destinos(false)
	_focar_terreno(false)
	add_child(painel_terreiro)
	painel_terreiro.treinar_pedido.connect(_ao_treinar)
	painel_terreiro.fechar_pedido.connect(fechar_painel)
	_por_por_cima()
	_atualiza_etiquetas()
	painel_terreiro.atualizar()
	_focar.call_deferred(painel_terreiro.botao_fechar)


func _fechar_terreiro() -> void:
	remove_child(painel_terreiro)
	painel_terreiro.queue_free()
	painel_terreiro = null
	_veu.visible = false
	_atualiza_etiquetas()
	_mostrar_destinos(true)
	_focar_terreno(true)
	if terreiro.alvo.is_inside_tree():
		terreiro.alvo.grab_focus()


func _ao_treinar(galo: Galo, atributo: String) -> void:
	var antes: int = int(Dados.granja["trabalhando"])
	var motivo: String = Dados.treina(galo, atributo)
	if motivo != "":
		avisar(motivo)
	elif int(Dados.granja["trabalhando"]) < antes:
		avisar("Ele saiu do milharal para treinar.")
	else:
		avisar("%s começou a treinar %s." % [galo.get_raca(), str(Treino.NOMES[atributo]).to_lower()])
	atualizar()


# --- Banho de areia (fase 6): descanso que rende Conexao, depois de vencer o Maneka ---

func _monta_banho(chao: Node2D) -> void:
	if not Dados.banho_aberto():
		return
	banho = BanhoCena.new()
	banho.name = "BanhoCena"
	add_child(banho)
	banho.montar(chao, mundo)
	banho.tocado.connect(_ao_tocar_banho)


func _atualizar_banho() -> void:
	if banho == null:
		return
	banho.atualizar(Dados.get_galos())
	if painel_banho != null:
		painel_banho.atualizar()


func _ao_tocar_banho() -> void:
	if not rolagem.arrastando and tutorial == null:
		abrir_banho()


func abrir_banho() -> void:
	if _painel_aberto() or banho == null:
		return
	painel_banho = PainelBanho.new()
	painel_banho.position = ((PecasUI.QUADRO - PainelBanho.TAMANHO) / 2.0 + Vector2(0.0, 10.0)).round()
	_cobrir_janela(_veu)
	_veu.visible = true
	_mostrar_destinos(false)
	_focar_terreno(false)
	add_child(painel_banho)
	painel_banho.descansar_pedido.connect(_ao_descansar)
	painel_banho.levantar_pedido.connect(_ao_levantar)
	painel_banho.fechar_pedido.connect(fechar_painel)
	_por_por_cima()
	_atualiza_etiquetas()
	painel_banho.atualizar()
	_focar.call_deferred(painel_banho.botao_fechar)


func _fechar_banho() -> void:
	remove_child(painel_banho)
	painel_banho.queue_free()
	painel_banho = null
	_veu.visible = false
	_atualiza_etiquetas()
	_mostrar_destinos(true)
	_focar_terreno(true)
	if banho.alvo.is_inside_tree():
		banho.alvo.grab_focus()


func _ao_descansar(galo: Galo) -> void:
	var antes: int = int(Dados.granja["trabalhando"])
	var motivo: String = Dados.descansa(galo)
	if motivo != "":
		avisar(motivo)
	elif int(Dados.granja["trabalhando"]) < antes:
		avisar("Ele saiu do milharal para descansar.")
	else:
		avisar("%s foi para o banho de areia." % galo.get_raca())
	atualizar()


func _ao_levantar(galo: Galo) -> void:
	Dados.levanta(galo)
	avisar("%s saiu do banho de areia." % galo.get_raca())
	atualizar()


# --- Lotes de mato (M3): tocar abre a ficha; lote com achado entrega o tesouro no proprio toque ---

func _painel_aberto() -> bool:
	return _painel_na_tela() != null


# Toque que terminou um arrasto da camera nao abre nada.
func _ao_tocar_construcao(id: String) -> void:
	if not rolagem.arrastando:
		abrir_painel(id)


func _ao_tocar_chocadeira() -> void:
	if not rolagem.arrastando:
		abrir_chocadeira()


func _monta_lotes(chao: Node2D) -> void:
	lotes = LotesCena.new()
	lotes.name = "Lotes"
	add_child(lotes)
	lotes.montar(chao, quintal, mundo)
	lotes.lote_tocado.connect(_ao_tocar_lote)
	for id: String in lotes.vistas:
		var alvo: Button = lotes.vistas[id]["alvo"]
		alvo.focus_entered.connect(_mostrar_lote.bind(id))


func _mostrar_lote(id: String) -> void:
	# Foco por toque nao mexe na camera: o alvo sairia de baixo do dedo
	if rolagem.apertado:
		return
	var x: float = ArteLotes.centro(id).x
	rolagem.mostrar(x - ArteLotes.ALVO.x / 2.0, x + ArteLotes.ALVO.x / 2.0)


func _atualizar_lotes() -> void:
	var estado: Dictionary = Dados.lotes()
	var agora: int = Dados.agora()
	lotes.atualizar(estado, Dados.fama, agora, Dados.get_galos())
	var fora: PackedStringArray = lotes.escalados()
	fora.append_array(TerreiroCena.em_treino(Dados.get_galos(), agora))
	var galos: Array[Galo] = Dados.get_galos()
	var chaves: PackedStringArray = LotesRegras.chaves(galos)
	for i: int in galos.size():
		if galos[i].no_banho():
			fora.append(chaves[i])
	quintal.definir_fora(fora)
	quintal.definir_trabalhando(int(Dados.granja["trabalhando"]))
	if painel_lote != null:
		painel_lote.atualizar(estado, Dados.fama, agora, Dados.get_galos())
	_mostra_passo_do_tutorial()


func _ao_tocar_lote(id: String) -> void:
	if rolagem.arrastando or _painel_aberto():
		return
	# No passo do mato o tutorial e no primeiro lote: os outros esperam
	if tutorial != null and tutorial.no_lote() and id != TutorialGranja.LOTE:
		return
	if str(Dados.lotes()[id]["estado"]) == LotesRegras.ESTADO_ACHADO and LotesRegras.desbloqueado(id, Dados.fama):
		recolher_lote(id)
	else:
		abrir_lote(id)


func abrir_lote(id: String) -> void:
	if _painel_aberto():
		return
	painel_lote = PainelLote.new(id)
	if tutorial != null and tutorial.no_lote() and id == TutorialGranja.LOTE:
		painel_lote.duracao_fixa = TutorialGranja.SEGUNDOS_DE_TUTORIAL
	# A ficha fica do lado oposto ao do lote na tela
	var lado_esquerdo: bool = ArteLotes.centro(id).x - rolagem.posicao >= PecasUI.QUADRO.x / 2.0
	painel_lote.position = Vector2(
		PAINEL_MARGEM if lado_esquerdo else PecasUI.QUADRO.x - PAINEL_MARGEM - PainelLote.TAMANHO.x, PAINEL_Y
	)
	_cobrir_janela(_veu)
	_veu.visible = true
	_mostrar_destinos(false)
	_focar_terreno(false)
	add_child(painel_lote)
	painel_lote.rocar_pedido.connect(_ao_rocar)
	painel_lote.ciscar_pedido.connect(_ao_ciscar)
	painel_lote.recolher_pedido.connect(_ao_recolher_da_ficha)
	painel_lote.escalado.connect(func(_raca: String) -> void: _atualizar_lotes())
	painel_lote.fechar_pedido.connect(fechar_painel)
	_por_por_cima()
	_atualiza_etiquetas()
	_atualizar_lotes()
	var foco: Button = painel_lote.botao_acao if painel_lote.botao_acao.visible else painel_lote.botao_fechar
	_focar.call_deferred(foco)


func _fechar_lote() -> void:
	var alvo: Button = lotes.vistas[painel_lote.id]["alvo"]
	remove_child(painel_lote)
	painel_lote.queue_free()
	painel_lote = null
	_veu.visible = false
	_atualiza_etiquetas()
	_mostrar_destinos(true)
	_focar_terreno(true)
	if alvo.is_inside_tree():
		alvo.grab_focus()
	_mostra_passo_do_tutorial()


func _ao_rocar(raca: String) -> void:
	_mandar_ao_lote(Dados.roca_lote, raca, TutorialGranja.Passo.ROCAR)


func _ao_ciscar(raca: String) -> void:
	_mandar_ao_lote(Dados.cisca_lote, raca, TutorialGranja.Passo.CISCAR)


# Manda o galo ao lote da ficha aberta; no passo do tutorial a tarefa leva segundos.
func _mandar_ao_lote(acao: Callable, raca: String, passo: TutorialGranja.Passo) -> void:
	var id: String = painel_lote.id
	var ensina: bool = tutorial != null and tutorial.passo == passo and id == TutorialGranja.LOTE
	var antes: int = int(Dados.granja["trabalhando"])
	var motivo: String = acao.call(id, raca, TutorialGranja.SEGUNDOS_DE_TUTORIAL if ensina else 0)
	_concluir_acao(motivo)
	if motivo != "":
		return
	if int(Dados.granja["trabalhando"]) < antes:
		atualizar()
		avisar("Esse galo saiu do milharal para o lote.")
	if ensina:
		_avanca_tutorial(passo)


# Comecou: a ficha fecha e o galo aparece no lote. Recusou: o motivo vai no aviso.
func _concluir_acao(motivo: String) -> void:
	if motivo != "":
		avisar(motivo)
		_atualizar_lotes()
		return
	fechar_painel()
	_atualizar_lotes()


func _ao_recolher_da_ficha() -> void:
	var id: String = painel_lote.id
	fechar_painel()
	recolher_lote(id)


## Recolhe o achado do lote: soma, grava e faz o tesouro subir do chao. Devolve a animacao (null se nao havia nada).
func recolher_lote(id: String) -> AchadoSubindo:
	var feito: Dictionary = Dados.recolhe_achado(id)
	if str(feito["motivo"]) != "":
		avisar(str(feito["motivo"]))
		return null
	var item: String = str(feito["achado"])
	var texto: String = ArteLotes.texto_do_ganho(item, (Dados.granja["reliquias"] as Array).size())
	var subindo: AchadoSubindo = AchadoSubindo.new(ArteLotes.icone_do_item(item), texto)
	subindo.position = ArteLotes.centro(id)
	mundo.add_child(subindo)
	if item.begins_with(LotesRegras.PREFIXO_RELIQUIA):
		subindo.terminou.connect(abrir_album.bind(LotesRegras.RELIQUIAS.find(item)))
	if tutorial != null and id == TutorialGranja.LOTE:
		_avanca_tutorial(TutorialGranja.Passo.TESOURO)
	var fundo: Control = get_node("Fundo") as Control
	# O texto fica entre as setas
	var margem: float = RolagemGranja.SETA.x + RolagemGranja.MARGEM * 2.0
	var esquerda: float = fundo.position.x + rolagem.posicao + margem
	subindo.conter(esquerda, esquerda + fundo.size.x - margem * 2.0)
	atualizar()
	return subindo


# --- Album das reliquias (o caixote do Galo) ---

func _ao_tocar_caixote() -> void:
	if not rolagem.arrastando:
		abrir_album()


## Abre o album na reliquia `aberta` (-1: a primeira achada).
func abrir_album(aberta: int = -1) -> void:
	if _painel_aberto():
		return
	painel_album = AlbumReliquias.new()
	painel_album.position = ((PecasUI.QUADRO - AlbumReliquias.TAMANHO) / 2.0 + Vector2(0.0, 13.0)).round()
	_cobrir_janela(_veu)
	_veu.visible = true
	_mostrar_destinos(false)
	_focar_terreno(false)
	add_child(painel_album)
	painel_album.fechar_pedido.connect(fechar_painel)
	painel_album.atualizar(Dados.granja["reliquias"] as Array, aberta)
	if Dados.luta_secreta_aberta():
		painel_album.oferecer_secreta()
		painel_album.secreta_pedida.connect(_lutar_com_o_prata)
	_por_por_cima()
	_atualiza_etiquetas()
	_focar.call_deferred(painel_album.botao_fechar)


func _fechar_album() -> void:
	remove_child(painel_album)
	painel_album.queue_free()
	painel_album = null
	_veu.visible = false
	_atualiza_etiquetas()
	_mostrar_destinos(true)
	_focar_terreno(true)
	if alvo_caixote != null and alvo_caixote.is_inside_tree():
		alvo_caixote.grab_focus()
	_mostra_passo_do_tutorial()


func _atualizar_caixote() -> void:
	if _etiqueta_caixote == null:
		return
	_etiqueta_caixote.text = "%d/%d" % [(Dados.granja["reliquias"] as Array).size(), Reliquias.TOTAL]
	_etiqueta_caixote.size = Vector2.ZERO
	_etiqueta_caixote.size = _etiqueta_caixote.get_combined_minimum_size()
	_etiqueta_caixote.position = Vector2(
		ArteGranja.CAIXOTE_POSICAO.x - _etiqueta_caixote.size.x / 2.0, ArteGranja.CAIXOTE_POSICAO.y - 4.0
	).round()


# Alvos de debug (`TelaDebug`): camera no mato, ficha aberta, tesouro parado no meio da subida, album ou o passo do
# tutorial no primeiro lote.
func _aplicar_ajuste_de_debug(ajuste: Dictionary) -> void:
	if ajuste.is_empty():
		return
	if ajuste.has("album"):
		abrir_album(int(ajuste["album"]))
		return
	if ajuste.has("rolagem"):
		rolagem.rolar_para(float(ajuste["rolagem"]))
		return
	if ajuste.has("tutorial"):
		if tutorial == null:
			_inicia_tutorial()
		var passo: int = int(ajuste.get("passo", TutorialGranja.Passo.ROCAR))
		while tutorial.passo != passo:
			tutorial.avanca(tutorial.passo)
		if tutorial.no_lote():
			_ir_ao_primeiro_lote()
		_mostra_passo_do_tutorial()
		return
	if ajuste.has("terreiro"):
		abrir_terreiro()
		return
	if ajuste.has("banho"):
		if bool(ajuste.get("ficha_banho", false)):
			abrir_banho()
		return
	rolagem.rolar_para(rolagem.maximo())
	if ajuste.has("ficha"):
		abrir_lote(str(ajuste["ficha"]))
	if ajuste.has("achado"):
		var subindo: AchadoSubindo = recolher_lote(str(ajuste["achado"]))
		if subindo != null:
			subindo.congelar()
