extends Control

## Tela da campanha, em dois modos. Antes de o mapa abrir e o CARTAZ da fase em curso: o lugar ao fundo, uma fileira
## com uma marca por luta e o cartao da proxima. Depois e o MAPA: um marcador por fase (vencida, atual, trancada), que
## o jogador toca para escolher a fase, e o botao da Cidade (loja, luta de rua, fliperama). Embaixo, sempre, o cartao
## da luta (adversario, galo, cache, fama, premio e a dica). "Lutar" leva a selecao de galo, ou direto as falas quando
## nao ha o que escolher; "Voltar" leva a base do jogador. Fases e pontos vem de `CampanhaDef`.

const MAPA: String = "res://assets/campanha/mapa_cidade.png"
const MARCADOR: String = "res://assets/campanha/marcador_%s.png"
const COR_MAPA: Color = Color("555c30")
## O mapa sobe este tanto para os marcadores ficarem acima do cartao.
const SUBIDA_DO_MAPA: float = 44.0
const ANCORA_MARCADOR: Vector2 = Vector2(12.0, 27.0)
const TAMANHO_MARCADOR: Vector2 = Vector2(24.0, 28.0)
const ALVO_MARCADOR: Vector2 = Vector2(36.0, 36.0)
## Duracao (s) de cada quadro do marcador atual (manifesto da arte).
const QUADROS_ATUAL: Array[float] = [0.26, 0.18]
const ESTADO_VENCIDO: String = "vencido"
const ESTADO_ATUAL: String = "atual"
const ESTADO_TRANCADO: String = "trancado"
const AREA_CARTAO: Rect2 = Rect2(4.0, 170.0, 472.0, 98.0)
const AREA_RETRATO: Rect2 = Rect2(8.0, 171.0, 96.0, 96.0)
const AREA_ETAPA: Rect2 = Rect2(112.0, 174.0, 256.0, 12.0)
const AREA_ADVERSARIO: Rect2 = Rect2(112.0, 184.0, 260.0, 22.0)
const AREA_GALO: Rect2 = Rect2(112.0, 207.0, 256.0, 12.0)
const PREMIOS_Y: float = 221.0
const AREA_DICA: Rect2 = Rect2(112.0, 235.0, 258.0, 30.0)
const AREA_LUTAR: Rect2 = Rect2(374.0, 175.0, 96.0, 46.0)
const AREA_VOLTAR: Rect2 = Rect2(374.0, 227.0, 96.0, 36.0)
const AREA_INFO: Rect2 = Rect2(96.0, 27.0, 378.0, 15.0)
const TEXTO_CHEFE: String = "CHEFE DA FASE"
## Cartaz: fileira de marcas das lutas da fase, centrada nesta altura, com este passo.
const FILEIRA_Y: float = 150.0
const FILEIRA_PASSO: float = 44.0
const COR_CARTAZ: Color = Color(0.62, 0.62, 0.68, 1.0)
const AREA_CIDADE: Rect2 = Rect2(8.0, 30.0, 84.0, 34.0)
const AREA_PAINEL_CIDADE: Rect2 = Rect2(8.0, 66.0, 132.0, 102.0)
## Altura de cada destino da Cidade e o passo entre eles (cabem tres no painel).
const CIDADE_BOTAO_ALTURA: float = 30.0
const CIDADE_BOTAO_PASSO: float = 32.0
const CENA_LOJA: String = "res://menus/Loja.tscn"
const CENA_SELECAO_REI: String = "res://menus/SelecionarGalo.tscn"
## Vencer esta luta abre o fliperama (o Rei dos Galos) na Cidade.
const LUTA_DO_FLIPERAMA: String = "vila_wendel"
const CENA_NINHAL: String = "res://menus/Ninhal.tscn"
const TEXTO_AJUDA: String = "Tião: respira. Desta vez ele vem mais devagar. "
const TEXTO_FIM: String = "Fim da história. O Galo cantou. A granja segue aberta."
## Onde o foguete do evento aparece no mapa depois do fim.
const AREA_MARCO_DO_EVENTO: Rect2 = Rect2(232.0, 27.0, 60.0, 60.0)
const TEXTO_MARCO_DO_EVENTO: String = "Galáctico"
const TEXTO_EM_BREVE: String = "em breve"
## Marco no mapa: a etiqueta da Arena depois do Laerte.
const TEXTO_CAMPEAO: String = "Alpha Zero: campeão"
const TEXTO_FASE_VENCIDA: String = "Você venceu todas as lutas desta fase. Toque outra fase no mapa."

var luta: LutaDef = null
## Fase mostrada no cartao (a em curso ao abrir; no mapa, a que o jogador tocou).
var bairro: BairroDef = null
var modo_cartaz: bool = false
var botao_lutar: Button = null
var botao_voltar: Button = null
var botao_cidade: Button = null
var painel_cidade: Control = null
var rotulo_adversario: Label = null
var rotulo_etapa: Label = null
var rotulo_dica: Label = null
var rotulo_premio: Label = null
## Explicacao do bairro tocado no mapa.
var rotulo_info: Label = null
var rotulo_bairro: Label = null
## Plaquinha da Classe; null antes do registro no Sindicato.
var rotulo_cracha: Label = null
## Um por ponto do mapa (ou por luta, no cartaz): {nome, estado, imagem: TextureRect, alvo: Button}.
var marcadores: Array[Dictionary] = []
## Injetavel no teste; vazio troca a cena de verdade.
var trocar_cena: Callable = Callable()

var _campanha: CampanhaDef = null
var _tempo: float = 0.0
var _cartao: Control = null


func _ready() -> void:
	_campanha = CampanhaDef.padrao()
	var feitas: PackedStringArray = Dados.lutas_feitas()
	luta = Campanha.proxima_luta(_campanha, feitas)
	bairro = Campanha.bairro_da_luta(_campanha, luta)
	if bairro == null:
		bairro = _campanha.bairros[_campanha.bairros.size() - 1]
	modo_cartaz = not Dados.mapa_aberto()
	if modo_cartaz:
		_monta_cartaz()
	else:
		PecasUI.fundo(self, COR_MAPA)
		PecasUI.imagem(self, load(MAPA) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, -SUBIDA_DO_MAPA))
		_monta_marcadores()
	_monta_barra()
	PecasUI.placa(self, AREA_CARTAO).name = "Cartao"
	botao_voltar = PecasUI.botao(self, "Voltar", AREA_VOLTAR)
	botao_voltar.name = "Voltar"
	botao_voltar.pressed.connect(_ao_voltar)
	botao_lutar = PecasUI.botao(self, "Lutar", AREA_LUTAR, true)
	botao_lutar.name = "Lutar"
	PecasUI.texto_escuro(botao_lutar)
	botao_lutar.pressed.connect(_ao_lutar)
	_monta_cartao()
	rotulo_info = PecasUI.rotulo(self, "", AREA_INFO, HORIZONTAL_ALIGNMENT_CENTER)
	rotulo_info.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
	rotulo_info.visible = false
	if not modo_cartaz:
		if Dados.pos_jogo_aberto():
			_monta_marco_do_evento()
		_monta_cidade()
	var foco: Button = botao_voltar if luta == null else botao_lutar
	foco.grab_focus.call_deferred()
	GameState.publicar(PonteEstado.FASE_CAMPANHA)


func _monta_barra() -> void:
	PecasUI.faixa(self, Rect2(6.0, 4.0, 468.0, 20.0))
	rotulo_bairro = PecasUI.rotulo(self, bairro.nome, Rect2(14.0, 7.0, 220.0, 14.0))
	rotulo_bairro.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
	_monta_cracha()
	PecasUI.icone(self, "moeda", Vector2(300.0, 8.0))
	var saldo: Label = PecasUI.rotulo(self, "R$ " + Formato.dinheiro(Dados.get_dinheiro()), Rect2(315.0, 7.0, 90.0, 14.0))
	saldo.add_theme_color_override("font_color", PecasUI.COR_DINHEIRO)
	PecasUI.icone(self, "fama", Vector2(420.0, 8.0))
	PecasUI.rotulo(self, str(Dados.fama), Rect2(435.0, 7.0, 36.0, 14.0))


# A Classe do Sindicato, depois do registro: plaquinha com a letra grega e o numero da ficha.
func _monta_cracha() -> void:
	var classe: int = Dados.classe()
	if classe < Classe.DELTA:
		return
	var placa: Panel = PecasUI.faixa(self, Rect2(188.0, 5.0, 104.0, 18.0), PecasUI.COR_DESTAQUE)
	placa.name = "Cracha"
	rotulo_cracha = PecasUI.rotulo_placa(self, Classe.cracha(classe), Rect2(188.0, 7.0, 104.0, 14.0))
	rotulo_cracha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Fase do ponto `indice` do mapa: pelo `mapa_ids`; sem ele, a fase de mesmo indice. null = ainda nao existe.
static func bairro_do_ponto(campanha: CampanhaDef, indice: int) -> BairroDef:
	if indice < campanha.mapa_ids.size():
		return Campanha.bairro_por_id(campanha, campanha.mapa_ids[indice])
	if campanha.mapa_ids.is_empty() and indice < campanha.bairros.size():
		return campanha.bairros[indice]
	return null


## Estado da fase do ponto `indice`: sem dado ainda ou fechada = trancado; com luta por fazer = atual. `vencidas`
## recebe as lutas feitas (`Dados.lutas_feitas`).
static func estado_do_marcador(campanha: CampanhaDef, indice: int, vencidas: PackedStringArray) -> String:
	var do_ponto: BairroDef = bairro_do_ponto(campanha, indice)
	if do_ponto == null or not Campanha.bairro_aberto(campanha, do_ponto, vencidas):
		return ESTADO_TRANCADO
	return ESTADO_VENCIDO if Campanha.bairro_concluido(do_ponto, vencidas) else ESTADO_ATUAL


## O ponto e a Arena e o torneio foi vencido: o jogador e o Alpha Zero.
static func campeao_no_ponto(campanha: CampanhaDef, indice: int, vencidas: PackedStringArray) -> bool:
	return (
		indice < campanha.mapa_ids.size()
		and campanha.mapa_ids[indice] == Campanha.PONTO_DA_ARENA
		and estado_do_marcador(campanha, indice, vencidas) == ESTADO_VENCIDO
	)


## O que se diz ao tocar o ponto `indice` do mapa.
static func texto_do_bairro(campanha: CampanhaDef, indice: int, vencidas: PackedStringArray) -> String:
	var nome: String = campanha.mapa_nomes[indice]
	var do_ponto: BairroDef = bairro_do_ponto(campanha, indice)
	if campeao_no_ponto(campanha, indice, vencidas):
		return "%s: o cinturão Alpha Zero é seu." % nome
	if do_ponto == null:
		return "%s: %s, numa atualização." % [nome, TEXTO_EM_BREVE]
	match estado_do_marcador(campanha, indice, vencidas):
		ESTADO_TRANCADO:
			var anterior: BairroDef = null
			for candidato: BairroDef in campanha.bairros:
				if candidato.id == do_ponto.id:
					break
				anterior = candidato
			return "%s: vença o chefe de %s para abrir." % [nome, anterior.nome if anterior != null else "antes"]
		ESTADO_VENCIDO:
			return "%s: todas as lutas feitas." % nome
	return do_ponto.descricao


func _monta_marcadores() -> void:
	var feitas: PackedStringArray = Dados.lutas_feitas()
	for i: int in mini(_campanha.mapa_nomes.size(), _campanha.mapa_pontos.size()):
		var ponto: Vector2 = _campanha.mapa_pontos[i] - Vector2(0.0, SUBIDA_DO_MAPA)
		var estado: String = estado_do_marcador(_campanha, i, feitas)
		var texto: String = ""
		if estado == ESTADO_ATUAL:
			texto = _campanha.mapa_nomes[i]
		elif bairro_do_ponto(_campanha, i) == null:
			texto = TEXTO_EM_BREVE
		if campeao_no_ponto(_campanha, i, feitas):
			texto = TEXTO_CAMPEAO
		var marcador: Dictionary = _marcador(ponto, estado, texto, "Marcador%d" % i, "Bairro%d" % i)
		if texto == TEXTO_CAMPEAO:
			(marcador["etiqueta"] as Label).add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
		marcador["nome"] = _campanha.mapa_nomes[i]
		(marcador["alvo"] as Button).pressed.connect(_ao_tocar_bairro.bind(i))
		marcadores.append(marcador)


# Um marcador com o alvo de toque e, se houver, a etiqueta embaixo.
func _marcador(ponto: Vector2, estado: String, texto: String, nome_imagem: String, nome_alvo: String) -> Dictionary:
	var textura: Texture2D = load(MARCADOR % estado) as Texture2D
	if estado == ESTADO_ATUAL:
		textura = RecorteFolha.recorte(textura, Rect2(Vector2.ZERO, TAMANHO_MARCADOR))
	var imagem: TextureRect = PecasUI.imagem(self, textura, ponto - ANCORA_MARCADOR, TAMANHO_MARCADOR)
	imagem.name = nome_imagem
	var alvo: Button = PecasUI.alvo(self, Rect2(ponto - Vector2(ALVO_MARCADOR.x / 2.0, 30.0), ALVO_MARCADOR))
	alvo.name = nome_alvo
	var etiqueta: Label = null
	if texto != "":
		etiqueta = PecasUI.rotulo(self, texto, Rect2(), HORIZONTAL_ALIGNMENT_CENTER)
		etiqueta.add_theme_stylebox_override("normal", PecasUI.caixa_escura())
		if estado == ESTADO_ATUAL:
			etiqueta.add_theme_color_override("font_color", PecasUI.COR_DESTAQUE)
		etiqueta.size = etiqueta.get_combined_minimum_size()
		etiqueta.position = Vector2(
			clampf(ponto.x - etiqueta.size.x / 2.0, 2.0, PecasUI.QUADRO.x - etiqueta.size.x - 2.0), ponto.y - 2.0
		).round()
	return {"nome": texto, "estado": estado, "imagem": imagem, "alvo": alvo, "etiqueta": etiqueta}


## Estado da marca de cada luta da fase, no cartaz: vencida, a atual (a primeira por fazer) ou trancada.
static func estados_das_lutas(da_fase: BairroDef, feitas: PackedStringArray) -> PackedStringArray:
	var estados: PackedStringArray = []
	var achou_atual: bool = false
	for da_vez: LutaDef in da_fase.lutas:
		if feitas.has(da_vez.id):
			estados.append(ESTADO_VENCIDO)
		elif not achou_atual:
			achou_atual = true
			estados.append(ESTADO_ATUAL)
		else:
			estados.append(ESTADO_TRANCADO)
	return estados


# Cartaz da fase em curso: o lugar ao fundo, escurecido, e uma marca por luta (a ultima e o chefe).
func _monta_cartaz() -> void:
	PecasUI.fundo(self, Color("17090a"))
	if bairro.fundo != "":
		var lugar: TextureRect = PecasUI.imagem(
			self, load(Campanha.caminho_do_fundo(bairro.fundo)) as Texture2D, Vector2(-PecasUI.SOBRA_DO_CENARIO, 0.0)
		)
		lugar.name = "Lugar"
		lugar.modulate = COR_CARTAZ
	var estados: PackedStringArray = estados_das_lutas(bairro, Dados.lutas_feitas())
	var largura: float = FILEIRA_PASSO * float(estados.size() - 1)
	for i: int in estados.size():
		var ponto: Vector2 = Vector2(PecasUI.QUADRO.x / 2.0 - largura / 2.0 + FILEIRA_PASSO * float(i), FILEIRA_Y)
		var texto: String = ""
		if bairro.lutas[i].chefe:
			texto = "chefe"
		var marcador: Dictionary = _marcador(ponto, estados[i], texto, "Marcador%d" % i, "Luta%d" % i)
		(marcador["alvo"] as Button).focus_mode = Control.FOCUS_NONE
		(marcador["alvo"] as Button).mouse_filter = Control.MOUSE_FILTER_IGNORE
		marcadores.append(marcador)


func _ao_tocar_bairro(indice: int) -> void:
	var feitas: PackedStringArray = Dados.lutas_feitas()
	rotulo_info.text = texto_do_bairro(_campanha, indice, feitas)
	rotulo_info.visible = true
	var tocado: BairroDef = bairro_do_ponto(_campanha, indice)
	if tocado == null or not Campanha.bairro_aberto(_campanha, tocado, feitas):
		return
	bairro = tocado
	luta = luta_da_fase(_campanha, tocado, Dados.lutas_vencidas, feitas)
	rotulo_bairro.text = bairro.nome
	_monta_cartao()


## Luta que o cartao mostra para a fase: a proxima da historia, se e dela; senao a primeira que o jogador ainda nao
## venceu de verdade (revanche de luta passada); null = tudo vencido.
static func luta_da_fase(
	campanha: CampanhaDef, da_fase: BairroDef, vencidas: PackedStringArray, feitas: PackedStringArray
) -> LutaDef:
	var proxima: LutaDef = Campanha.proxima_luta(campanha, feitas)
	var da_proxima: BairroDef = Campanha.bairro_da_luta(campanha, proxima)
	if da_proxima != null and da_proxima.id == da_fase.id:
		return proxima
	return Campanha.pendente_do_bairro(da_fase, vencidas)


# Botao da Cidade e o painel dela (loja, luta de rua e, depois do Wendel, o fliperama).
func _monta_cidade() -> void:
	botao_cidade = PecasUI.botao(self, "Cidade", AREA_CIDADE)
	botao_cidade.name = "Cidade"
	botao_cidade.pressed.connect(_alternar_cidade)
	painel_cidade = Control.new()
	painel_cidade.name = "PainelCidade"
	painel_cidade.visible = false
	add_child(painel_cidade)
	var placa: Panel = PecasUI.placa(painel_cidade, AREA_PAINEL_CIDADE)
	var destinos: Array[Array] = [["Loja", "Loja"], ["LutaDeRua", "Luta de rua"]]
	if Dados.lutas_vencidas.has(LUTA_DO_FLIPERAMA):
		destinos.append(["Fliperama", "Fliperama"])
	var reparo: BairroDef = Campanha.bairro_por_id(CampanhaDef.padrao(), Campanha.FASE_DO_REPARO)
	if reparo != null and Campanha.bairro_concluido(reparo, Dados.lutas_feitas()):
		destinos.append(["Ninhal", "Ninhal"])
	if Dados.pos_jogo_aberto():
		destinos.append([CartaoPosJogo.SINDICATO, CartaoPosJogo.SINDICATO])
	var area: Rect2 = AREA_PAINEL_CIDADE
	# Ate tres destinos em coluna; o quarto abre uma segunda coluna sem mexer no lugar dos tres primeiros (a coluna unica
	# cairia sobre o cartao da luta)
	const POR_COLUNA: int = 3
	placa.size = Vector2(area.size.x * float(ceili(float(destinos.size()) / float(POR_COLUNA))), area.size.y)
	for i: int in destinos.size():
		var botao: Button = PecasUI.botao(
			painel_cidade,
			str(destinos[i][1]),
			Rect2(
				area.position.x + 6.0 + area.size.x * float(i / POR_COLUNA),
				area.position.y + 4.0 + CIDADE_BOTAO_PASSO * float(i % POR_COLUNA),
				area.size.x - 12.0, CIDADE_BOTAO_ALTURA
			)
		)
		botao.name = str(destinos[i][0])
		botao.pressed.connect(_ao_escolher_da_cidade.bind(botao.name))


func _alternar_cidade() -> void:
	painel_cidade.visible = not painel_cidade.visible
	rotulo_info.visible = false


func _ao_escolher_da_cidade(nome_no: String) -> void:
	Global.sair_de(Global.CENA_CAMPANHA)
	match nome_no:
		"Loja":
			_trocar(CENA_LOJA)
		"LutaDeRua":
			Global.prepara_luta_de_rua()
			_trocar(Global.CENA_SELECAO)
		"Fliperama":
			# Depois do fim da historia o Rei dos Galos vira a Defesa do cinturao
			if Dados.pos_jogo_aberto():
				_trocar(Global.CENA_DEFESA)
				return
			Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
			Global.reseta_campeao()
			_trocar(CENA_SELECAO_REI)
		"Ninhal":
			_trocar(CENA_NINHAL)
		CartaoPosJogo.SINDICATO:
			_trocar(Global.CENA_ALBUM)
		CartaoPosJogo.EVENTO:
			_trocar(Global.CENA_EVENTO)


## Marco do evento no mapa (depois do fim): o foguete e a placa dele.
func _monta_marco_do_evento() -> void:
	if EventoCatalogo.ativo(Time.get_date_string_from_system()) == null:
		return
	var marco: TextureRect = PecasUI.imagem(
		self, ArtePosJogo.textura("marco_circuito_galactico"), AREA_MARCO_DO_EVENTO.position + Vector2(13.0, 0.0)
	)
	marco.name = "Foguete"
	var placa: Rect2 = Rect2(AREA_MARCO_DO_EVENTO.position + Vector2(0.0, 47.0), Vector2(AREA_MARCO_DO_EVENTO.size.x, 13.0))
	PecasUI.faixa(self, placa)
	PecasUI.rotulo(self, TEXTO_MARCO_DO_EVENTO, placa, HORIZONTAL_ALIGNMENT_CENTER)
	var alvo: Button = PecasUI.alvo(self, AREA_MARCO_DO_EVENTO)
	alvo.name = "MarcoDoEvento"
	alvo.pressed.connect(_ao_escolher_da_cidade.bind(CartaoPosJogo.EVENTO))


func _process(delta: float) -> void:
	_tempo = fmod(_tempo + delta, QUADROS_ATUAL[0] + QUADROS_ATUAL[1])
	var quadro: int = 0 if _tempo < QUADROS_ATUAL[0] else 1
	for marcador: Dictionary in marcadores:
		if marcador["estado"] == ESTADO_ATUAL:
			var atlas: AtlasTexture = (marcador["imagem"] as TextureRect).texture as AtlasTexture
			atlas.region.position.x = TAMANHO_MARCADOR.x * float(quadro)


# Conteudo do cartao da luta mostrada; refeito quando o jogador escolhe outra fase no mapa.
func _monta_cartao() -> void:
	if _cartao != null:
		_cartao.free()
	_cartao = Control.new()
	_cartao.name = "CartaoConteudo"
	_cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cartao)
	rotulo_premio = null
	rotulo_etapa = PecasUI.rotulo_placa(_cartao, texto_etapa(bairro, Dados.lutas_vencidas, luta), AREA_ETAPA)
	rotulo_adversario = PecasUI.rotulo_placa(_cartao, "", AREA_ADVERSARIO)
	rotulo_adversario.add_theme_font_size_override("font_size", PecasUI.TAMANHO_TITULO)
	botao_lutar.disabled = luta == null
	# Depois do fim, o cartao sem luta vira o dos lugares do pos-jogo (e o "Lutar" sai)
	var pos_fim: bool = luta == null and Dados.pos_jogo_aberto()
	botao_lutar.visible = not pos_fim
	if pos_fim:
		rotulo_etapa.visible = false
		var lugares: CartaoPosJogo = CartaoPosJogo.new()
		_cartao.add_child(lugares)
		lugares.escolhido.connect(_ao_escolher_da_cidade)
		return
	if luta == null:
		var texto: String = TEXTO_FIM if Campanha.concluida(_campanha, Dados.lutas_feitas()) else TEXTO_FASE_VENCIDA
		rotulo_dica = PecasUI.rotulo_placa(_cartao, texto, Rect2(20.0, 194.0, 340.0, 60.0), true)
		return
	_mostrar_luta()


func _mostrar_luta() -> void:
	var galo: Galo = GaloManager.get_galo_por_raca(luta.raca)
	rotulo_adversario.text = luta.adversario
	PecasUI.rotulo_placa(_cartao, texto_galo(luta, galo), AREA_GALO)
	_monta_premios()
	var dica: String = luta.dica
	if Dados.derrotas_na_luta(luta) >= Campanha.DERROTAS_PARA_AJUDA:
		dica = TEXTO_AJUDA + dica
	rotulo_dica = PecasUI.rotulo_placa(_cartao, dica, AREA_DICA, true)
	PecasUI.faixa(_cartao, AREA_RETRATO, Color("3a2b40"))
	var folha: Texture2D = Retratos.folha_do_adversario(luta.adversario)
	var textura: Texture2D = Retratos.quadro(folha, 0) if folha != null else retrato_da_raca(luta.raca, galo)
	var retrato: TextureRect = PecasUI.imagem(_cartao, textura, AREA_RETRATO.position, AREA_RETRATO.size)
	retrato.name = "Retrato"
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED


# Cache, fama e premio em linha, cada um com o seu icone.
func _monta_premios() -> void:
	var x: float = AREA_ETAPA.position.x
	x = _premio("moeda", "R$ " + Formato.dinheiro(luta.cache), x)
	if luta.fama > 0:
		x = _premio("fama", "+%d" % luta.fama, x)
	if luta.premio_ovo != "" and not Dados.lutas_vencidas.has(luta.id):
		_premio("trofeu", Ovos.nome(luta.premio_ovo), x)
	elif luta.premio_raca != "" and not Dados.lutas_vencidas.has(luta.id):
		_premio("trofeu", luta.premio_raca, x)


func _premio(icone: String, texto: String, x: float) -> float:
	PecasUI.icone(_cartao, icone, Vector2(x, PREMIOS_Y + 1.0))
	var rotulo: Label = PecasUI.rotulo_placa(_cartao, texto, Rect2(x + 15.0, PREMIOS_Y, 0.0, 14.0))
	if icone == "trofeu":
		rotulo_premio = rotulo
	return x + 15.0 + rotulo.get_minimum_size().x + 12.0


## Retrato 96x96 do galo, para adversario sem retrato de pessoa; raca sem retrato cai no quadro de frente do sprite do
## jogo, ampliado (como no aviario).
static func retrato_da_raca(raca: String, galo: Galo) -> Texture2D:
	var composicao: Texture2D = RecorteFolha.retrato_composicao(raca)
	if composicao != null:
		return composicao
	if galo == null or galo.get_sprite() == null:
		return null
	return RecorteFolha.ampliado_no_quadro(RecorteFolha.quadro_frente(galo.get_sprite()), RecorteFolha.ESCALA_FALLBACK)


## "Luta 2 de 4" (ou a marca de chefe); bairro concluido mostra o total vencido.
static func texto_etapa(da_fase: BairroDef, vencidas: PackedStringArray, proxima: LutaDef) -> String:
	var progresso: Vector2i = Campanha.progresso_do_bairro(da_fase, vencidas)
	if proxima == null:
		return "%d de %d lutas vencidas" % [progresso.x, progresso.y]
	if proxima.chefe:
		return TEXTO_CHEFE
	var ordem: int = progresso.x + 1
	for i: int in da_fase.lutas.size():
		if da_fase.lutas[i].id == proxima.id:
			ordem = i + 1
	return "Luta %d de %d" % [ordem, progresso.y]


## Raca e jeito de lutar do galo adversario.
static func texto_galo(luta_mostrada: LutaDef, galo: Galo) -> String:
	var jeito: String = galo.temperamento.replace("_", "-") if galo != null else ""
	if jeito == "":
		return luta_mostrada.raca
	return "%s, %s" % [luta_mostrada.raca, jeito]


func _ao_lutar() -> void:
	if luta == null:
		return
	Global.prepara_luta_campanha(luta)
	# No meio do torneio quem chama a luta e o corner do ringue
	if no_intervalo_do_torneio(Campanha.bairro_da_luta(_campanha, luta), Dados.torneio):
		_trocar(Global.CENA_TORNEIO)
		return
	var galo: Galo = Global.galo_da_luta_campanha(luta)
	# Luta de historia com o Galo obrigatorio e mais de um no plantel: passa pela selecao, que tranca os outros
	if luta.galo_obrigatorio != "" and Dados.get_galos().size() > 1:
		galo = null
	_trocar(Global.cena_da_luta_campanha(galo) if galo != null else Global.CENA_SELECAO)


static func no_intervalo_do_torneio(da_luta: BairroDef, torneio: Dictionary) -> bool:
	return da_luta != null and da_luta.regra_ringue == RegraRingue.TORNEIO and not torneio.is_empty()


func _ao_voltar() -> void:
	_trocar(Global.cena_base())


func _trocar(destino: String) -> void:
	if trocar_cena.is_valid():
		trocar_cena.call(destino)
	elif is_inside_tree():
		get_tree().change_scene_to_file(destino)
