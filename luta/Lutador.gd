class_name Lutador
extends CharacterBody2D

## Um galo na luta. Jogador e adversario sao o mesmo script: muda so o `Controlador` que o dirige e a origem do galo.
##
## Maquina de estados (tempos em `Balanceamento`):
##   LIVRE -> PREPARANDO -> ATIVO -> RECUPERANDO -> LIVRE          golpe leve (aperto curto)
##   LIVRE -> PREPARANDO -> CARREGANDO -> PREPARANDO -> ATIVO ...  golpe carregado (segurar alem do preparo e soltar)
##   LIVRE -> ESQUIVANDO -> LIVRE                                   esquiva (invulneravel no comeco)
##   LIVRE -> CANTANDO -> (execucao do Canto) -> RECUPERANDO        Canto (Garra cheia; `Canto`)
##   qualquer -> ATORDOADO -> LIVRE                                 levou golpe: desliza ate parar
## O golpe acerta no maximo uma vez, na janela ATIVO, se o alvo estiver no alcance e no cone da direcao travada no inicio
## do golpe (andar de lado ou esquivar faz errar). Tontura acumulada multiplica o empurrao; folego paga golpe e esquiva.
## Conexao (`aplicar_conexao`): Dom (`Dom.modificadores`) mexe nos pontos marcados com `mods`; a Garra soma nos feitos,
## acertos e apanhadas; sem vinculo, todos os modificadores valem o neutro e nada muda.
##
## Visual (`GaloVisual`): `top_level`, desenhado na posicao projetada do chao; o tamanho da raca vai so nos shapes.
## `sem_visual` (estatico) desliga o visual para simulacao e teste de regra; `fisica_manual` troca o `move_and_slide` por
## integracao simples (lutador fora da arvore).

signal foi_atacado
signal ataque_acabou
## Emitido no atacante quando o golpe acerta. `empurrao` em px/s.
signal golpe_acertou(alvo: Lutador, pesado: bool, empurrao: float)
signal golpe_errou(pesado: bool)
signal esquivou_de_golpe
## A esquiva começou (com ou sem golpe para evitar).
signal esquiva_iniciada
## O comando pedia golpe ou esquiva e não havia fôlego (repete enquanto o pedido dura).
signal faltou_folego
## O golpe de `de` passou por este galo sem efeito (truque do chefe).
signal golpe_atravessou(de: Lutador)
## Um feito do gosto do temperamento aconteceu (`Gosto`: esquiva, carregado, sequencia, revide).
signal fez_do_gosto(id: String)
## O Canto começou (`id` = `Canto.RASANTE`...): o `Ringue` congela a luta e grita o nome.
signal cantou(id: String)
## Apresentacao do Canto (so visual, a regra nao depende deles): o pisao no instante do pisao, cada bicada da rajada e a
## devolucao do espelho (`alvo` = quem levou o golpe de volta).
signal canto_pisou
signal canto_bicou(indice: int)
signal canto_devolveu(alvo: Lutador)
## Dom Ainda nao acabou: o empurrao parou na borda.
signal parou_na_borda
## O golpe de `de` foi previsto (truque da Torre) e este galo saiu da frente.
signal previu_o_golpe(de: Lutador)

enum Estado { LIVRE, PREPARANDO, CARREGANDO, ATIVO, RECUPERANDO, ESQUIVANDO, ATORDOADO, CANTANDO }

const CLIPE_PARADO: String = "idle"
const CLIPE_ANDANDO: String = "walk"
const CLIPE_ATAQUE: String = "attack"
const CLIPE_CARREGANDO: String = "charge"
const CLIPE_PESADO: String = "heavy"
const CLIPE_ESQUIVA: String = "dodge"
const CLIPE_TONTO: String = "dizzy"
const CLIPE_ATACADO: String = "hurt"
## Abaixo disto o galo conta como parado para escolher entre `idle` e `walk`.
const VELOCIDADE_PARADO: float = 4.0
## Tempo minimo atordoado, mesmo com empurrao curto.
const ATORDOADO_MINIMO: float = 0.12

## Distancia (px do plano) que o movimento proprio guarda da borda do ringue.
const FOLGA_DA_BORDA: float = 8.0
## Forma desperta (a Conexao chega ao 5): o Galo empurra mais, corre mais e aguenta mais.
const DESPERTO_FORCA: float = 1.25
const DESPERTO_VELOCIDADE: float = 1.12
const DESPERTO_RESISTENCIA: float = 1.25
## Opacidade do Galo enquanto o Dom Breu o esconde (quem joga ainda acha o proprio).
const BREU_OPACIDADE: float = 0.3
## Marca de "nunca" para os relogios de feito (longe o bastante para nao contar como recente).
const NUNCA: float = -1000.0

## Simulacao e testes de regra: nenhum lutador monta `GaloVisual`.
static var sem_visual: bool = false

var dados_galo: Galo = null
var controlador: Controlador = null
## Atribuido depois da Conexao: o Dom Avo de todos so sabe o que copiar quando o rival chega.
var oponente: Lutador = null:
	set(valor):
		oponente = valor
		_copiar_dom_do_rival()
var ringue: Ringue = null
var bal: Balanceamento = null

var forca: int = 0
var resistencia: int = 0
var tamanho: float = 1.0
var velocidade_maxima: float = 80.0

var estado: Estado = Estado.LIVRE
var velocidade: Vector2 = Vector2.ZERO
var tontura: float = 0.0
var folego: float = 0.0
## Folego maximo desta luta: o do balanceamento, menos o cansaco do torneio.
var folego_teto: float = 0.0
## Golpes em que este galo entrou em carga nesta luta (a IA que manja o rival le).
var golpes_carregados: int = 0
## Truque Turbo na saida: o movimento proprio deixa de parar na borda.
var sem_borda: bool = false
var terminou: bool = false
## Integra a posicao sem o motor de fisica (lutador fora da arvore: simulacao).
var fisica_manual: bool = false
## Centro do ringue no plano; vazio usa `GeometriaRingue`. A simulacao injeta o dela.
var centro_do_ringue: Variant = null

# Contadores lidos pela ponte de estado, pela gorjeta e pela simulacao
var ataques_iniciados: int = 0
var golpes_acertados: int = 0
var pesados_acertados: int = 0
var golpes_errados: int = 0
var esquivas_boas: int = 0
var maior_tontura: float = 0.0
## Gosto (`Gosto`): sequencias de tres bicadas limpas e revides contados nesta luta.
var sequencias: int = 0
var revides: int = 0

# Conexao (`aplicar_conexao`): nivel 1..5, Dom ativo, Garra e Canto liberados para este galo
var conexao_nivel: int = Conexao.NIVEL_MINIMO
var com_dom: bool = false
var garra_ativa: bool = false
var garra: float = 0.0
var canto_usado: bool = false
var canto_id: String = ""
var gosto: String = Gosto.PADRAO
var temperamento_id: String = ""
## Modificadores do Dom em vigor (`Dom.modificadores`); neutros sem vinculo.
var mods: Dictionary = Dom.NEUTROS.duplicate()
## Fracao (0 a 1) da luta que ja passou; o `Ringue` e o simulador informam a cada tick (regen da segunda metade).
var fracao_da_luta: float = 0.0
## Recuperacao de folego pelo apoio da plateia (`ApoioDaTorcida`); 1 sem a regra.
var fator_folego_torcida: float = 1.0
## O Canto deste galo esta travado pela Conexao rachada (historia): a HUD mostra a Garra rachada.
var canto_rachado: bool = false

var visual: GaloVisual = null
## Truque do chefe (`TruqueChefe`); null na luta comum.
var truque: TruqueChefe = null
## Opacidade pedida pela regra do ringue (borda de mato): multiplica a do truque.
var opacidade_regra: float = 1.0
## Regra `escuro`: o galo esta fora da luz do lampiao (quem informa e o `Ringue` ou o simulador, a cada tick).
var na_sombra: bool = false
## Regra `amplificadores`: segundos para o tranco ja anunciado no chao (INF sem aviso). Le a IA.
var tranco_em: float = INF
## Dom Arvore confusa: atributo sorteado desta luta (-1 = sorteia ao ligar a Conexao; o simulador informa o seu).
var atributo_sorteado: int = -1
## Quanto do atordoamento atual corta o Dom Cabeca dura (s; 0 = o deslize decide).
var _fim_do_atordoado: float = 0.0
## Mudancas temporarias de regra (truque `notas`, valem para os dois lados): empurrao recebido, velocidade, folego que
## nao gasta e esquiva que nao custa.
var fator_empurrao_da_regra: float = 1.0
var fator_velocidade_da_regra: float = 1.0
var folego_infinito: bool = false
var esquiva_gratis: bool = false
## Trapaca da Torre (`Cupom`): multiplica a recuperacao de folego.
var fator_folego_da_trapaca: float = 1.0
## O Galo despertou no meio desta luta (`despertar`).
var despertou: bool = false
## Vezes que o Dom Ainda nao acabou ja segurou o galo na borda.
var bordas_usadas: int = 0
## Cansaco e derrotas desta luta, para refazer o Dom quando o rival chega.
var _cansaco: int = 0
var _derrotas: int = 0
var _breu_ate: float = 0.0
## Freio do deslize do ultimo golpe levado (Dom Tapete de quem bateu).
var _freio_do_golpe: float = 1.0
var _modelo_mostrado: String = ""

var _t_estado: float = 0.0
var _pesado: bool = false
var _carga: float = 0.0
var _acertou: bool = false
var _direcao_golpe: float = 0.0
var _direcao_esquiva: Vector2 = Vector2.ZERO
var _atacar_antes: bool = false
var _buffer_ataque: float = 0.0
var _pausa_folego: float = 0.0
var _clipe: String = ""
var _clipe_fim: String = ""
var _forca_base: int = 0
var _tamanho_base: float = 1.0
var _tempo_total: float = 0.0
var _ultimo_acerto: float = NUNCA
var _ultima_esquiva: float = NUNCA
var _bicadas_limpas: int = 0
var _preparo_atual: float = 0.0
var _mira_perdida_ate: float = 0.0
var _postura_volta_em: float = 0.0
var _expostura: float = -1.0
var _execucao_iniciada: bool = false
var _espelho_ativo: bool = false
var _acertou_canto: bool = false
var _canto_bicadas: int = 0
var _t_canto: float = 0.0
## Golpes que este galo ja levou nesta luta (Dom Pelucia).
var _golpes_levados: int = 0
## Recuo de quem bateu num Frizzle (Dom Arrepio): some com o mesmo freio do atordoado, sem atordoar.
var _recuo: Vector2 = Vector2.ZERO

@onready var corpo: CollisionShape2D = get_node_or_null("Corpo") as CollisionShape2D
@onready var area_limite: Area2D = get_node_or_null("AreaLimite") as Area2D


func _ready() -> void:
	if dados_galo == null:
		dados_galo = _galo_da_luta()
	if controlador == null:
		controlador = _controlador_padrao()
	configurar(dados_galo, controlador, bal)
	_aplicar_vinculo()
	if corpo != null:
		corpo.scale = Vector2(tamanho, tamanho)
	if area_limite != null:
		area_limite.scale = Vector2(tamanho, tamanho)
	if not sem_visual:
		var novo: GaloVisual = GaloVisual.new()
		novo.configurar(dados_galo)
		injetar_visual(novo)


## Galo deste lutador quando ninguem o definiu antes do `_ready` (subclasse decide).
func _galo_da_luta() -> Galo:
	return null


## Controlador quando ninguem o definiu antes do `_ready` (subclasse decide).
func _controlador_padrao() -> Controlador:
	return Controlador.new()


## Vinculo (Conexao) deste lutador na luta: o `Jogador` le o galo; o `Inimigo`, a `LutaDef`. Base: sem vinculo.
func _aplicar_vinculo() -> void:
	pass


## Pontos de derrota seguida contra o adversario da luta (Dom de forca por derrota); so a campanha conta.
func _derrotas_da_luta() -> int:
	if Global.get_tipo_luta_iniciado() != Global.tipo_luta.CAMPANHA:
		return 0
	return Dados.derrotas_na_luta(Global.luta_campanha)


## Flag `bool` de um recurso (LutaDef, Galo) que pode ainda nao ter o campo: ausente ou nulo = false.
static func flag_do_recurso(recurso: Object, nome: String) -> bool:
	if recurso == null:
		return false
	var valor: Variant = recurso.get(nome)
	return valor is bool and bool(valor)


## Liga galo, controlador e balanceamento e zera o estado da luta. Vale fora da arvore (simulacao).
func configurar(galo: Galo, quem_dirige: Controlador, balanceamento: Balanceamento = null) -> void:
	dados_galo = galo
	controlador = quem_dirige
	bal = balanceamento if balanceamento != null else Balanceamento.padrao()
	# Treino do terreiro (so o Galo do jogador tem grau; no rival e no catalogo, zero)
	_forca_base = Treino.aplica(galo.get_forca(), galo.treino_forca)
	forca = _forca_base
	resistencia = Treino.aplica(galo.get_resistencia(), galo.treino_resistencia)
	_tamanho_base = galo.get_tamanho()
	tamanho = _tamanho_base
	velocidade_maxima = float(Treino.aplica(galo.get_velocidade_maxima(), galo.treino_velocidade))
	_golpes_levados = 0
	_recuo = Vector2.ZERO
	temperamento_id = galo.temperamento
	gosto = _gosto_do_galo(galo)
	conexao_nivel = Conexao.NIVEL_MINIMO
	com_dom = false
	garra_ativa = false
	garra = 0.0
	canto_usado = false
	canto_id = ""
	mods = Dom.modificadores(galo.raca, false)
	fracao_da_luta = 0.0
	fator_folego_torcida = 1.0
	na_sombra = false
	tranco_em = INF
	atributo_sorteado = -1
	_fim_do_atordoado = 0.0
	restaurar_regras()
	fator_folego_da_trapaca = 1.0
	despertou = false
	bordas_usadas = 0
	_cansaco = 0
	_derrotas = 0
	esquivas_boas = 0
	_breu_ate = 0.0
	_freio_do_golpe = 1.0
	canto_rachado = false
	sequencias = 0
	revides = 0
	_bicadas_limpas = 0
	_ultimo_acerto = NUNCA
	_ultima_esquiva = NUNCA
	_mira_perdida_ate = 0.0
	_postura_volta_em = 0.0
	_expostura = -1.0
	_execucao_iniciada = false
	_espelho_ativo = false
	_tempo_total = 0.0
	_preparo_atual = bal.golpe_preparo
	tontura = 0.0
	folego_teto = bal.folego_max
	folego = folego_teto
	sem_borda = false
	golpes_carregados = 0
	estado = Estado.LIVRE
	velocidade = Vector2.ZERO
	terminou = false


## Cansaco do torneio: corta o folego maximo desta luta.
func cansar(pontos: int) -> void:
	_cansaco = pontos
	folego_teto = bal.folego_max * valor_do_dom(Dom.FOLEGO_MAXIMO) * Cansaco.fator_folego(pontos)
	folego = minf(folego, folego_teto)


## Truque Turbo: o corpo (e o alcance) cresce.
func agigantar(fator: float) -> void:
	_tamanho_base *= fator
	tamanho *= fator
	if corpo != null:
		corpo.scale = Vector2(tamanho, tamanho)
	if area_limite != null:
		area_limite.scale = Vector2(tamanho, tamanho)
	if visual != null and dados_galo != null:
		var maior: Galo = dados_galo.duplicate() as Galo
		maior.tamanho = tamanho
		visual.configurar(maior)


## Entre um round e outro: volta ao ponto de entrada, inteiro. A Garra e o Canto gasto continuam.
func novo_round(posicao: Vector2) -> void:
	position = posicao
	velocidade = Vector2.ZERO
	_recuo = Vector2.ZERO
	tontura = 0.0
	folego = folego_teto
	_pausa_folego = 0.0
	terminou = false
	_clipe = ""
	_clipe_fim = ""
	_buffer_ataque = 0.0
	restaurar_regras()
	_cancelar_canto()
	_trocar(Estado.LIVRE)
	sincronizar_visual()


## Gosto do galo: o campo `gosto` (quando existir) ou o do temperamento.
static func _gosto_do_galo(galo: Galo) -> String:
	var escolhido: Variant = galo.get("gosto")
	if escolhido is String and escolhido != "":
		return escolhido
	return Gosto.do_temperamento(galo.temperamento)


## Reforco de chefe (`TruqueChefe.preparar`): o Galo desta luta corre e empurra mais que o da raca. A forca base sobe
## junto, para a Conexao nao apagar o reforco.
func turbinar(fator_velocidade: float, fator_forca: float) -> void:
	velocidade_maxima *= fator_velocidade
	_forca_base = roundi(float(_forca_base) * fator_forca)
	forca = roundi(float(forca) * fator_forca)


## Liga a Conexao deste galo nesta luta. `dom_permitido`/`garra_permitida` dizem o que o vinculo libera (o rival so
## tem o que a `LutaDef` der); o nivel decide o resto (Dom a partir de 2, Garra a partir de 3, reforco a partir de 4).
## `derrotas` = derrotas seguidas contra o adversario (Dom de forca). Sem chamada, o lutador segue neutro.
func aplicar_conexao(nivel: int, dom_permitido: bool, garra_permitida: bool, derrotas: int = 0) -> void:
	conexao_nivel = clampi(nivel, Conexao.NIVEL_MINIMO, Conexao.NIVEL_DESPERTAR)
	com_dom = dom_permitido and Conexao.tem_dom(conexao_nivel)
	garra_ativa = garra_permitida and Conexao.tem_garra(conexao_nivel)
	if not garra_ativa:
		garra = 0.0
	_derrotas = derrotas
	mods = Dom.modificadores(_raca_do_dom(), com_dom, Conexao.reforcado(conexao_nivel))
	if float(mods[Dom.SORTEIO]) > 0.0 or float(mods[Dom.OVO_AZUL]) > 0.0:
		if atributo_sorteado < 0:
			atributo_sorteado = randi() % Dom.ATRIBUTOS_DO_SORTEIO
		Dom.aplicar_sorteio(mods, atributo_sorteado)
		Dom.aplicar_surpresa(mods, atributo_sorteado)
	forca = Dom.forca_com_derrotas(_forca_base, mods, derrotas)
	tamanho = _tamanho_base * float(mods[Dom.PORTE])
	folego_teto = bal.folego_max * valor_do_dom(Dom.FOLEGO_MAXIMO) * Cansaco.fator_folego(_cansaco)
	folego = folego_teto
	if garra_ativa:
		garra = maxf(garra, valor_do_dom(Dom.GARRA_INICIAL))


## Raca cujo Dom vale nesta luta: a propria ou, no Avo de todos, a do rival.
func _raca_do_dom() -> String:
	var raca: String = dados_galo.raca if dados_galo != null else ""
	if Dom.copia_o_rival(raca) and oponente != null and oponente.dados_galo != null:
		return oponente.dados_galo.raca
	return raca


func _copiar_dom_do_rival() -> void:
	if not com_dom or dados_galo == null or oponente == null or not Dom.copia_o_rival(dados_galo.raca):
		return
	aplicar_conexao(conexao_nivel, true, garra_ativa, _derrotas)
	if corpo != null:
		corpo.scale = Vector2(tamanho, tamanho)
	if area_limite != null:
		area_limite.scale = Vector2(tamanho, tamanho)


## A Conexao chega ao 5 no meio da luta: Dom reforcado, Garra cheia (o unico segundo Canto do jogo), folego e tontura
## zerados, mais forte.
func despertar() -> void:
	if despertou:
		return
	despertou = true
	canto_rachado = false
	aplicar_conexao(Conexao.NIVEL_DESPERTAR, true, true)
	forca = roundi(float(forca) * DESPERTO_FORCA)
	resistencia = roundi(float(resistencia) * DESPERTO_RESISTENCIA)
	velocidade_maxima *= DESPERTO_VELOCIDADE
	garra = Canto.GARRA_MAXIMA
	canto_usado = false
	canto_id = ""
	tontura = 0.0
	_pausa_folego = 0.0
	_cancelar_canto()
	_trocar(Estado.LIVRE)


## Poe o galo parado em `posicao`, sem mexer na tontura nem no folego (cashback, segundo tempo).
func reposicionar(posicao: Vector2) -> void:
	position = posicao
	velocidade = Vector2.ZERO
	_recuo = Vector2.ZERO
	_cancelar_canto()
	_trocar(Estado.LIVRE)
	sincronizar_visual()


## Golpe previsto: sai da frente de lado, sem gastar folego.
func esquivar_previsto(de: Lutador) -> void:
	var frente: Vector2 = (de.global_position - global_position).normalized()
	var lado: Vector2 = frente.orthogonal()
	if (global_position + lado).distance_to(_centro_do_ringue()) > (global_position - lado).distance_to(_centro_do_ringue()):
		lado = -lado
	_cancelar_canto()
	_iniciar_esquiva(lado)
	previu_o_golpe.emit(de)


## Feitos do gosto deste galo nesta luta (contagem pelo id do `Gosto`).
func feitos_do_gosto() -> int:
	match gosto:
		Gosto.ESQUIVA:
			return esquivas_boas
		Gosto.CARREGADO:
			return pesados_acertados
		Gosto.SEQUENCIA:
			return sequencias
		Gosto.REVIDE:
			return revides
	return 0


## Valor de um modificador do Dom (neutro quando sem vinculo).
func valor_do_dom(chave: String) -> float:
	return float(mods.get(chave, 0.0))


## Canto deste temperamento (`Canto.do_temperamento`).
func canto_do_temperamento() -> String:
	return Canto.do_temperamento(temperamento_id)


## Garra cheia, Canto ainda nao usado nesta luta e o galo livre para cantar.
func pode_cantar() -> bool:
	return garra_ativa and not canto_usado and not terminou and estado == Estado.LIVRE and Canto.garra_cheia(garra)


## Execucao do Canto em curso (ja passou do grito): so para a apresentacao ligar o laco do rasante e do espelho.
func canto_em_execucao() -> bool:
	return estado == Estado.CANTANDO and _execucao_iniciada


## O adversario perde a mira por `segundos` (Dom Franja, esquiva oculta): a IA dele fica sem decidir nada.
func perde_mira(segundos: float) -> void:
	_mira_perdida_ate = _tempo_total + segundos


func sem_mira() -> bool:
	return _tempo_total < _mira_perdida_ate


## Troca o visual (teste com espiao). Libera o anterior; o novo vira filho `top_level` se ainda nao tiver pai.
## Tremor curto do sprite, so visual (aviso do truque): `px` de amplitude por `segundos`. Sem visual, nao faz nada.
func tremer_visual(px: float, segundos: float) -> void:
	if visual != null:
		visual.tremer(px, segundos)


func injetar_visual(novo: GaloVisual) -> void:
	if visual != null and visual != novo:
		visual.queue_free()
	visual = novo
	visual.top_level = true
	if visual.get_parent() == null:
		add_child(visual)
	visual.posicionar(global_position)


func inicia(ringue_da_luta: Ringue) -> void:
	ringue = ringue_da_luta
	if visual != null:
		visual.posicionar(global_position)


## Poe o visual no pe do corpo agora. O visual so acompanha o corpo no `_physics_process`: quem congela a luta antes
## do primeiro quadro (debug de captura) chama isto, senao o galo fica desenhado no ponto de spawn.
func sincronizar_visual() -> void:
	if visual != null:
		visual.posicionar(global_position)


func get_forca() -> int:
	return forca


func get_resistencia() -> int:
	return resistencia


func set_terminou(valor: bool) -> void:
	terminou = valor


## Fim de luta: fixa o clipe de fim (`lose`, `powerup` ou `idle`); o visual segue avancando ate o ultimo quadro.
func fim_de_luta(clipe: String) -> void:
	_clipe_fim = clipe
	_tocar(clipe)


func esta_golpeando() -> bool:
	return estado == Estado.PREPARANDO or estado == Estado.ATIVO


func invulneravel() -> bool:
	return estado == Estado.ESQUIVANDO and _t_estado <= bal.esquiva_invulneravel * fator_da_esquiva()


## Quanto a esquiva dura (Dom Elevador; Citado por Darwin cresce a cada esquiva limpa).
func fator_da_esquiva() -> float:
	var aprendido: float = valor_do_dom(Dom.ESQUIVA_APRENDE) * float(mini(esquivas_boas, Dom.ESQUIVAS_QUE_CONTAM))
	return valor_do_dom(Dom.ESQUIVA_LONGA) * (1.0 + aprendido)


## O golpe em curso (ou carregando) e o carregado.
func golpe_pesado() -> bool:
	return estado == Estado.CARREGANDO or (_pesado and esta_golpeando())


## Ninguem le a tontura deste galo agora (no escuro, fora da luz, ou pelo truque do chefe).
func tontura_oculta() -> bool:
	return na_sombra or (truque != null and truque.esconde_tontura())


func pode_pagar(custo: float) -> bool:
	return folego_infinito or folego >= custo


## Tira as mudancas temporarias de regra (inicio da luta e fim de cada nota de atualizacao).
func restaurar_regras() -> void:
	fator_empurrao_da_regra = 1.0
	fator_velocidade_da_regra = 1.0
	folego_infinito = false
	esquiva_gratis = false


## Tranco dos amplificadores: empurra para fora do centro sem atordoar (o galo ainda pode andar contra).
func tranco(centro: Vector2) -> void:
	recuar(RegraRingue.impulso_do_tranco(global_position, centro, resistencia))


## Fracao da carga do golpe carregado (0 a 1); 0 fora do estado CARREGANDO.
func fracao_carga() -> float:
	if estado != Estado.CARREGANDO:
		return 0.0
	return clampf(_carga / maxf(bal.carga_max, 0.001), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if terminou:
		# Fim de luta: so o visual segue (o clipe de fim toca ate o ultimo quadro)
		if _clipe_fim != "" and visual != null:
			visual.avancar(delta)
		return
	if ringue != null and ringue.em_pausa_de_impacto():
		return
	passo(controlador.comando(self, oponente, delta), delta)
	_sincronizar_visual(delta)


## Um tick da luta com o comando dado. Publico para a simulacao e os testes dirigirem o lutador sem `Input`.
func passo(cmd: Comando, delta: float) -> void:
	_t_estado += delta
	_tempo_total += delta
	if truque != null:
		truque.ao_passo(self, delta)
	_recuperar_folego(delta)
	var apertou: bool = cmd.atacar and not _atacar_antes
	_atacar_antes = cmd.atacar
	if apertou:
		_buffer_ataque = bal.buffer_ataque
	elif _buffer_ataque > 0.0:
		_buffer_ataque = maxf(_buffer_ataque - delta, 0.0)

	match estado:
		Estado.LIVRE:
			_encarar_oponente()
			_andar(cmd.direcao, 1.0, delta)
			if cmd.canto and pode_cantar():
				_iniciar_canto()
			elif cmd.esquivar and _gastar(custo_da_esquiva()):
				_iniciar_esquiva(cmd.direcao)
			elif _buffer_ataque > 0.0 and _gastar(bal.custo_leve * valor_do_dom(Dom.CUSTO_BICADA)):
				_iniciar_golpe()
		Estado.PREPARANDO:
			_andar(Vector2.ZERO, 1.0, delta)
			var preparo: float = bal.pesado_preparo if _pesado else _preparo_atual
			if _t_estado >= preparo:
				# Ainda segurando no fim do preparo do golpe leve: vira carga (paga a diferenca do golpe carregado)
				if not _pesado and cmd.atacar and _gastar(bal.custo_pesado - bal.custo_leve):
					_carga = 0.0
					golpes_carregados += 1
					_trocar(Estado.CARREGANDO)
				else:
					_acertou = false
					_trocar(Estado.ATIVO)
		Estado.CARREGANDO:
			_encarar_oponente()
			var na_carga: float = valor_do_dom(Dom.MOVIMENTO_NA_CARGA)
			_andar(cmd.direcao, na_carga if na_carga > 0.0 else bal.carga_movimento, delta)
			_carga += delta
			# Solta sozinho pouco depois da carga cheia: segurar para sempre nao e postura
			if not cmd.atacar or _carga >= bal.carga_max * 1.5:
				_pesado = true
				_direcao_golpe = rotation
				_trocar(Estado.PREPARANDO)
		Estado.ATIVO:
			velocidade = Vector2.from_angle(_direcao_golpe) * bal.golpe_avanco * (1.5 if _pesado else 1.0)
			_mover(delta)
			if not _acertou:
				_tentar_acertar()
			if _t_estado >= (bal.pesado_ativo if _pesado else bal.golpe_ativo):
				if not _acertou:
					golpes_errados += 1
					golpe_errou.emit(_pesado)
				_trocar(Estado.RECUPERANDO)
		Estado.RECUPERANDO:
			_andar(Vector2.ZERO, 1.0, delta)
			if _t_estado >= _duracao_recuperacao():
				_expostura = -1.0
				_trocar(Estado.LIVRE)
				ataque_acabou.emit()
		Estado.ESQUIVANDO:
			var duracao: float = bal.esquiva_duracao * fator_da_esquiva()
			if _t_estado <= duracao:
				velocidade = _direcao_esquiva * bal.esquiva_velocidade
				_mover(delta)
			else:
				_andar(Vector2.ZERO, 1.0, delta)
				if _t_estado >= duracao + bal.esquiva_recuperacao:
					_trocar(Estado.LIVRE)
		Estado.ATORDOADO:
			velocidade = velocidade.move_toward(Vector2.ZERO, bal.freio_ao_ser_atacado * _freio_do_golpe * delta)
			_mover(delta)
			if velocidade.is_zero_approx() and _t_estado >= ATORDOADO_MINIMO:
				_trocar(Estado.LIVRE)
			elif _fim_do_atordoado > 0.0 and _t_estado >= _fim_do_atordoado:
				recuar(velocidade)
				velocidade = Vector2.ZERO
				_trocar(Estado.LIVRE)
		Estado.CANTANDO:
			_passo_canto(delta)
	_passo_do_recuo(delta)


## Empurra o galo sem atordoar (Dom Arrepio do adversario).
func recuar(impulso: Vector2) -> void:
	_recuo += impulso


func _passo_do_recuo(delta: float) -> void:
	if _recuo.is_zero_approx():
		return
	if fisica_manual or not is_inside_tree():
		position += _recuo * delta
	else:
		move_and_collide(_recuo * delta)
	_recuo = _recuo.move_toward(Vector2.ZERO, bal.freio_ao_ser_atacado * delta)


## Continue do chefe: volta ao centro, mais tonto, parado por um instante.
func voltar_ao_centro(centro: Vector2, tontura_extra: float) -> void:
	position = centro
	velocidade = Vector2.ZERO
	_recuo = Vector2.ZERO
	tontura += tontura_extra
	maior_tontura = maxf(maior_tontura, tontura)
	_cancelar_canto()
	_trocar(Estado.ATORDOADO)
	sincronizar_visual()


## Leva um golpe de `de`. Devolve false se esquivou (invulneravel) ou se o Canto o devolveu/atravessou. `tontura_base`
## antes da resistencia.
func receber_golpe(de: Lutador, mult_golpe: float, tontura_base: float, pesado: bool = false) -> bool:
	if terminou:
		return false
	if truque != null and truque.atravessa(self):
		golpe_atravessou.emit(de)
		return false
	if _rebate_espelho(de):
		return false
	if _intocavel():
		return false
	if invulneravel():
		esquivas_boas += 1
		_ultima_esquiva = _tempo_total
		_ganhou_feito(Gosto.ESQUIVA)
		esquivou_de_golpe.emit()
		return false
	var ganho: float = RegrasLuta.ganho_tontura(tontura_base, float(resistencia), bal)
	if _tempo_total < Dom.SEGUNDOS_DO_COMECO:
		ganho *= valor_do_dom(Dom.TONTURA_NO_COMECO)
	if _golpes_levados == 0:
		ganho *= valor_do_dom(Dom.PRIMEIRO_GOLPE)
	_golpes_levados += 1
	tontura += ganho
	maior_tontura = maxf(maior_tontura, tontura)
	var direcao: Vector2 = (global_position - de.global_position).normalized()
	if direcao.is_zero_approx():
		direcao = Vector2.from_angle(de.rotation)
	var empurrao: float = RegrasLuta.empurrao(float(de.forca), float(resistencia), mult_golpe, tontura, bal)
	empurrao *= valor_do_dom(Dom.EMPURRAO_RECEBIDO) * de.fator_do_empurrao_dado() * fator_empurrao_da_regra
	if _parado_no_centro():
		empurrao *= valor_do_dom(Dom.FIRME_NO_CENTRO)
	if pesado:
		empurrao *= de.valor_do_dom(Dom.EMPURRAO_CARREGADO)
	# Dom Leitura de jogo: contra-ataque (pega o galo no meio do proprio golpe) depois de um tempo de luta
	if de._tempo_total >= Dom.SEGUNDOS_DA_LEITURA and (esta_golpeando() or estado == Estado.RECUPERANDO):
		empurrao *= de.valor_do_dom(Dom.CONTRA_TARDE)
	if _postura_ativa():
		var intervalo: float = valor_do_dom(Dom.POSTURA)
		_postura_volta_em = _tempo_total + intervalo if intervalo > 0.0 else INF
		empurrao = 0.0
	velocidade = direcao * empurrao
	_freio_do_golpe = de.valor_do_dom(Dom.ESCORREGA)
	var arrepio: float = valor_do_dom(Dom.ARREPIO)
	if arrepio > 0.0:
		de.recuar(-direcao * empurrao * arrepio)
	_bicadas_limpas = 0
	_ganhar_garra(Canto.GARRA_POR_APANHAR * valor_do_dom(Dom.GARRA_AO_APANHAR))
	_cancelar_canto()
	_trocar(Estado.ATORDOADO)
	# Dom Cabeca dura: corta parte do tempo atordoado (o que restar do deslize continua sem travar o galo)
	_fim_do_atordoado = 0.0
	var atordoamento: float = valor_do_dom(Dom.ATORDOAMENTO)
	if atordoamento < 1.0:
		var freio: float = maxf(bal.freio_ao_ser_atacado * _freio_do_golpe, 1.0)
		_fim_do_atordoado = maxf(empurrao / freio, ATORDOADO_MINIMO) * atordoamento
	if truque != null:
		truque.ao_levar_golpe(self, pesado)
	foi_atacado.emit()
	return true


## Fator do Dom sobre o empurrao que este galo da agora: o fixo (Cochin), o de quem esta perdendo (Sussex: mais tonto
## que o rival) e o do primeiro golpe que acerta (Old English Game).
func fator_do_empurrao_dado() -> float:
	var fator: float = valor_do_dom(Dom.EMPURRAO_DADO)
	if oponente != null and tontura > oponente.tontura:
		fator *= valor_do_dom(Dom.FORCA_PERDENDO)
	if golpes_acertados == 0:
		fator *= valor_do_dom(Dom.PRIMEIRO_ATAQUE)
	return fator


## Folego que a esquiva custa a este galo (Dom Passarela barateia).
func custo_da_esquiva() -> float:
	return 0.0 if esquiva_gratis else bal.custo_esquiva * valor_do_dom(Dom.CUSTO_ESQUIVA)


## Tamanho com que o rival mira neste galo (Dom Peito estufado encolhe o alvo).
func tamanho_como_alvo() -> float:
	return tamanho * valor_do_dom(Dom.ALVO)


## Postura do Dom Shamo: parado, o primeiro golpe nao empurra (o intervalo diz quando a postura volta; 0 = uma vez).
func _postura_ativa() -> bool:
	return (
		valor_do_dom(Dom.POSTURA) >= 0.0
		and estado == Estado.LIVRE
		and velocidade.is_zero_approx()
		and _tempo_total >= _postura_volta_em
	)


## Dom Vocacao errada: sem andar, sem esquivar, sem deslizar e perto do centro.
func _parado_no_centro() -> bool:
	return (
		estado != Estado.ATORDOADO
		and estado != Estado.ESQUIVANDO
		and velocidade.length() <= VELOCIDADE_PARADO
		and global_position.distance_to(_centro_do_ringue()) <= GeometriaRingue.raio_colisao() * Dom.RAIO_DO_CENTRO
	)


## Espelho do Canto: um golpe nessa postura nao atinge; volta ao atacante com o dobro do empurrao e tontura.
func _rebate_espelho(de: Lutador) -> bool:
	if not _espelho_ativo or estado != Estado.CANTANDO:
		return false
	var fator: float = Canto.fator(_reforcado())
	de.receber_golpe(self, Canto.ESPELHO_EMPURRAO * fator, Canto.ESPELHO_TONTURA * fator, false)
	golpes_acertados += 1
	_ganhar_garra(Canto.GARRA_POR_ACERTO)
	golpe_acertou.emit(de, false, de.velocidade.length())
	canto_devolveu.emit(de)
	_acertou_canto = true
	_encerrar_canto()
	return true


## Rasante: intocavel durante a execucao (o golpe passa pelo galo como se nao estivesse la).
func _intocavel() -> bool:
	return estado == Estado.CANTANDO and _execucao_iniciada and canto_id == Canto.RASANTE


func _iniciar_golpe() -> void:
	_buffer_ataque = 0.0
	_pesado = false
	_direcao_golpe = rotation
	ataques_iniciados += 1
	_expostura = -1.0
	_preparo_atual = bal.golpe_preparo
	if _tempo_total - _ultimo_acerto <= Dom.JANELA_DA_SEQUENCIA:
		_preparo_atual *= valor_do_dom(Dom.PREPARO_EM_SEQUENCIA)
	_trocar(Estado.PREPARANDO)


## Finta da IA: desfaz um golpe leve ainda no preparo (volta ao LIVRE, sem acerto). So vale no preparo leve.
func cancelar_preparo() -> bool:
	if estado != Estado.PREPARANDO or _pesado:
		return false
	_trocar(Estado.LIVRE)
	return true


func _iniciar_esquiva(direcao_pedida: Vector2) -> void:
	_direcao_esquiva = direcao_pedida.normalized()
	if _direcao_esquiva.is_zero_approx():
		# Sem direcao: para tras, afastando do adversario
		_direcao_esquiva = -Vector2.from_angle(rotation)
	_trocar(Estado.ESQUIVANDO)
	esquiva_iniciada.emit()
	# Polonesa (Dom Franja): o rival perde a mira por um instante depois da esquiva
	var oculta: float = valor_do_dom(Dom.ESQUIVA_OCULTA)
	if oculta > 0.0 and oponente != null:
		oponente.perde_mira(oculta)
	# Ayam Cemani (Dom Breu): some da vista e o rival perde a mira
	var breu: float = valor_do_dom(Dom.BREU)
	if breu > 0.0:
		_breu_ate = _tempo_total + breu
		if oponente != null:
			oponente.perde_mira(breu)


func _tentar_acertar() -> void:
	if oponente == null or oponente.terminou:
		return
	var alcance_px: float = RegrasLuta.alcance(tamanho, oponente.tamanho_como_alvo(), bal) * valor_do_dom(Dom.ALCANCE)
	if not RegrasLuta.acerta(global_position, _direcao_golpe, oponente.global_position, alcance_px, bal):
		return
	# Uma tentativa por golpe: acertou ou o alvo esquivou, a janela fecha
	_acertou = true
	if oponente.truque != null and oponente.estado != Estado.ATORDOADO and oponente.truque.preve(oponente, self, _pesado):
		oponente.esquivar_previsto(self)
		golpes_errados += 1
		golpe_errou.emit(_pesado)
		return
	var mult: float = RegrasLuta.mult_pesado(_carga, bal) if _pesado else 1.0
	var base: float = RegrasLuta.tontura_pesado(_carga, bal) if _pesado else bal.tontura_leve
	# Dom Asil: acertar o rival que prepara ou carrega deixa mais tonto (checado antes do golpe mudar o estado dele)
	if oponente.estado == Estado.PREPARANDO or oponente.estado == Estado.CARREGANDO:
		base *= valor_do_dom(Dom.CORTA_A_CARGA)
	if oponente.receber_golpe(self, mult, base, _pesado):
		golpes_acertados += 1
		if _pesado:
			pesados_acertados += 1
		_registrar_acerto(_pesado)
		golpe_acertou.emit(oponente, _pesado, oponente.velocidade.length())
	else:
		golpes_errados += 1
		golpe_errou.emit(_pesado)


## Contadores de gosto e Garra de um acerto da bicada (o Canto usa `_golpear_no_canto`, sem gosto).
func _registrar_acerto(pesado: bool) -> void:
	_ultimo_acerto = _tempo_total
	if _tempo_total - _ultima_esquiva <= Gosto.JANELA_DO_REVIDE:
		_ultima_esquiva = NUNCA
		revides += 1
		_ganhou_feito(Gosto.REVIDE)
	if pesado:
		_bicadas_limpas = 0
		_ganhou_feito(Gosto.CARREGADO)
	else:
		_bicadas_limpas += 1
		if _bicadas_limpas >= Gosto.BICADAS_DA_SEQUENCIA:
			_bicadas_limpas = 0
			sequencias += 1
			_ganhou_feito(Gosto.SEQUENCIA)
	_ganhar_garra(Canto.GARRA_POR_ACERTO)


## Feito do gosto deste galo: so o do temperamento conta (Garra e sinal `fez_do_gosto`).
func _ganhou_feito(id: String) -> void:
	if id != gosto:
		return
	_ganhar_garra(Canto.GARRA_POR_FEITO)
	fez_do_gosto.emit(id)


## Garra so existe com `garra_ativa`; sem ela fica em 0.
func _ganhar_garra(ganho: float) -> void:
	if garra_ativa:
		garra = Canto.soma_garra(garra, ganho)


func _iniciar_canto() -> void:
	canto_usado = true
	canto_id = canto_do_temperamento()
	_pesado = false
	_expostura = -1.0
	_execucao_iniciada = false
	_acertou_canto = false
	_espelho_ativo = false
	_canto_bicadas = 0
	_t_canto = 0.0
	_trocar(Estado.CANTANDO)
	cantou.emit(canto_id)


## Execucao do Canto depois do grito (o `Ringue` congela a luta enquanto ele aparece).
func _passo_canto(delta: float) -> void:
	if not _execucao_iniciada:
		_execucao_iniciada = true
		_direcao_golpe = rotation
		_espelho_ativo = canto_id == Canto.ESPELHO
	_t_canto += delta
	match canto_id:
		Canto.RASANTE:
			_canto_rasante(delta)
		Canto.PISAO:
			_canto_pisao(delta)
		Canto.RAJADA:
			_canto_rajada(delta)
		Canto.ESPELHO:
			_canto_espelho(delta)
		_:
			_encerrar_canto()


func _canto_rasante(delta: float) -> void:
	velocidade = Vector2.from_angle(_direcao_golpe) * Canto.RASANTE_VELOCIDADE
	_mover(delta)
	if not _acertou_canto and oponente != null and _no_corredor():
		var fator: float = Canto.fator(_reforcado())
		_acertou_canto = _golpear_no_canto(false, Canto.RASANTE_EMPURRAO * fator, Canto.RASANTE_TONTURA * fator)
	if _t_canto >= Canto.RASANTE_DURACAO:
		_encerrar_canto()


## O rival esta na frente do galo, dentro da largura do corredor do rasante (`Canto.RASANTE_LARGURA` alcances).
func _no_corredor() -> bool:
	var dir: Vector2 = Vector2.from_angle(_direcao_golpe)
	var ate: Vector2 = oponente.global_position - global_position
	var alcance: float = RegrasLuta.alcance(tamanho, oponente.tamanho, bal)
	return ate.dot(dir) >= 0.0 and absf(ate.dot(dir.orthogonal())) <= alcance * Canto.RASANTE_LARGURA


func _canto_pisao(delta: float) -> void:
	_andar(Vector2.ZERO, 1.0, delta)
	if _t_canto < Canto.PISAO_PREPARO:
		return
	canto_pisou.emit()
	if oponente != null and global_position.distance_to(oponente.global_position) <= Canto.PISAO_RAIO:
		var fator: float = Canto.fator(_reforcado())
		_acertou_canto = _golpear_no_canto(false, Canto.PISAO_EMPURRAO * fator, Canto.PISAO_TONTURA * fator)
	_encerrar_canto()


func _canto_rajada(delta: float) -> void:
	_andar(Vector2.ZERO, 1.0, delta)
	if _canto_bicadas >= Canto.RAJADA_BICADAS:
		_encerrar_canto()
		return
	if _t_canto < float(_canto_bicadas + 1) * Canto.RAJADA_INTERVALO:
		return
	_canto_bicadas += 1
	canto_bicou.emit(_canto_bicadas)
	var ultima: bool = _canto_bicadas == Canto.RAJADA_BICADAS
	var empurrao: float = Canto.RAJADA_EMPURRAO_FINAL if ultima else Canto.RAJADA_EMPURRAO
	var fator: float = Canto.fator(_reforcado())
	if oponente != null and RegrasLuta.acerta(
		global_position, _direcao_golpe, oponente.global_position,
		RegrasLuta.alcance(tamanho, oponente.tamanho, bal), bal
	):
		var acertou: bool = _golpear_no_canto(ultima, empurrao * fator, Canto.RAJADA_TONTURA * fator)
		_acertou_canto = _acertou_canto or acertou


func _canto_espelho(delta: float) -> void:
	_andar(Vector2.ZERO, 1.0, delta)
	if _t_canto >= Canto.ESPELHO_DURACAO:
		_encerrar_canto()


## Golpe do Canto (sem contar gosto nem o pesado do feito): empurra e tonteia, emite o acerto para o impacto e o FX.
func _golpear_no_canto(pesado: bool, mult: float, tontura_base: float) -> bool:
	if oponente == null or oponente.terminou:
		return false
	if not oponente.receber_golpe(self, mult, tontura_base, pesado):
		return false
	golpes_acertados += 1
	_ganhar_garra(Canto.GARRA_POR_ACERTO)
	golpe_acertou.emit(oponente, pesado, oponente.velocidade.length())
	return true


## Fim do Canto: quem acertou volta ao normal; quem errou (ou espelho sem golpe) fica exposto sem poder agir.
func _encerrar_canto() -> void:
	_espelho_ativo = false
	_execucao_iniciada = false
	_expostura = -1.0 if _acertou_canto else Canto.EXPOSTO
	_trocar(Estado.RECUPERANDO)


## Levar golpe no meio do Canto cancela a execucao (o galo fica atordoado).
func _cancelar_canto() -> void:
	_espelho_ativo = false
	_execucao_iniciada = false
	_expostura = -1.0


func _reforcado() -> bool:
	return Conexao.reforcado(conexao_nivel)


## Duracao da recuperacao: a da exposicao do Canto quando ela vale; senao a do golpe.
func _duracao_recuperacao() -> float:
	if _expostura > 0.0:
		return _expostura
	return bal.pesado_recuperacao if _pesado else bal.golpe_recuperacao


func _trocar(novo: Estado) -> void:
	estado = novo
	_t_estado = 0.0


func _gastar(custo: float) -> bool:
	if folego_infinito:
		return true
	if folego < custo:
		faltou_folego.emit()
		return false
	folego -= custo
	_pausa_folego = bal.folego_pausa
	return true


func _recuperar_folego(delta: float) -> void:
	if folego_infinito:
		folego = folego_teto
		return
	if _pausa_folego > 0.0:
		_pausa_folego = maxf(_pausa_folego - delta, 0.0)
		return
	var taxa: float = RegrasLuta.regen_folego(velocidade_maxima, bal) * valor_do_dom(Dom.REGEN)
	if fracao_da_luta >= 0.5:
		taxa *= valor_do_dom(Dom.REGEN_SEGUNDA_METADE)
	taxa *= fator_folego_torcida * fator_folego_da_trapaca
	# Dom Edicao limitada: a pompa do rival atrapalha quem esta perto
	if oponente != null and position.distance_to(oponente.position) <= Dom.RAIO_DA_POMPA:
		taxa *= oponente.valor_do_dom(Dom.REGEN_DO_RIVAL)
	folego = minf(folego + taxa * delta, folego_teto)


func _encarar_oponente() -> void:
	if oponente != null and not sem_mira():
		rotation = (oponente.global_position - global_position).angle()


func _andar(direcao: Vector2, fator: float, delta: float) -> void:
	if direcao.is_zero_approx():
		velocidade = velocidade.move_toward(Vector2.ZERO, bal.friccao * delta)
	else:
		var alvo: Vector2 = direcao.normalized() * velocidade_maxima * fator * _fator_do_colo() * fator_velocidade_da_regra * _fator_do_dom_na_velocidade()
		velocidade = velocidade.move_toward(alvo, bal.aceleracao * delta)
	_mover(delta)


## Dons de velocidade: o sorteio do Albany e o Sueter da sorte (so perto da borda).
func _fator_do_dom_na_velocidade() -> float:
	var fator: float = valor_do_dom(Dom.VELOCIDADE)
	var na_borda: float = GeometriaRingue.raio_colisao() * Dom.BORDA_DO_SUETER
	if position.distance_to(_centro_do_ringue()) > na_borda:
		fator *= valor_do_dom(Dom.VELOCIDADE_NA_BORDA)
	return fator


## Dom Colo do rival: quem encosta nele anda mais devagar.
func _fator_do_colo() -> float:
	if oponente == null:
		return 1.0
	var colo: float = oponente.valor_do_dom(Dom.LENTIDAO_DO_RIVAL)
	if colo >= 1.0 or position.distance_to(oponente.position) > (tamanho + oponente.tamanho) * Dom.RAIO_DO_COLO:
		return 1.0
	return colo


func _mover(delta: float) -> void:
	var distancia_antes: float = global_position.distance_to(_centro_do_ringue())
	if fisica_manual or not is_inside_tree():
		position += velocidade * delta
	else:
		set_velocity(velocidade)
		move_and_slide()
		velocidade = velocity
	if estado != Estado.ATORDOADO and not sem_borda:
		_segurar_na_borda(distancia_antes)
	elif estado == Estado.ATORDOADO:
		_parar_na_borda()


## Dom Ainda nao acabou: o empurrao que tiraria o galo do ringue para na borda (uma vez por luta).
func _parar_na_borda() -> void:
	if bordas_usadas >= roundi(valor_do_dom(Dom.PARA_NA_BORDA)):
		return
	var centro: Vector2 = _centro_do_ringue()
	var do_centro: Vector2 = global_position - centro
	var limite: float = GeometriaRingue.raio_colisao() - FOLGA_DA_BORDA / 2.0
	if do_centro.length() <= limite:
		return
	bordas_usadas += 1
	global_position = centro + do_centro.normalized() * (GeometriaRingue.raio_colisao() - FOLGA_DA_BORDA)
	velocidade = Vector2.ZERO
	# Dom Fenix: volta da borda menos tonto
	tontura *= valor_do_dom(Dom.TONTURA_NA_BORDA)
	parou_na_borda.emit()


func _centro_do_ringue() -> Vector2:
	if centro_do_ringue != null:
		return centro_do_ringue as Vector2
	return GeometriaRingue.centro()


## Movimento proprio (andar, esquiva, avanco do golpe) nao cruza a borda: so o empurrao de um golpe tira do ringue.
## Quem ja passou da borda empurrado nao e puxado de volta, so nao se afasta mais.
func _segurar_na_borda(distancia_antes: float) -> void:
	var centro: Vector2 = _centro_do_ringue()
	var limite: float = maxf(GeometriaRingue.raio_colisao() - FOLGA_DA_BORDA, distancia_antes)
	var do_centro: Vector2 = global_position - centro
	if do_centro.length() <= limite:
		return
	var para_fora: Vector2 = do_centro.normalized()
	global_position = centro + para_fora * limite
	var saindo: float = velocidade.dot(para_fora)
	if saindo > 0.0:
		velocidade -= para_fora * saindo


## Clipe do kit para o estado atual.
func clipe_do_estado() -> String:
	match estado:
		Estado.PREPARANDO, Estado.ATIVO, Estado.RECUPERANDO:
			return CLIPE_PESADO if _pesado else CLIPE_ATAQUE
		Estado.CARREGANDO:
			return CLIPE_CARREGANDO
		Estado.ESQUIVANDO:
			return CLIPE_ESQUIVA
		Estado.ATORDOADO:
			return CLIPE_ATACADO
		Estado.CANTANDO:
			return _clipe_do_canto()
	if velocidade.length() > VELOCIDADE_PARADO:
		return CLIPE_ANDANDO
	return CLIPE_TONTO if tontura >= bal.tontura_perigo and not tontura_oculta() else CLIPE_PARADO


## Clipe do kit para cada Canto (reusa os de golpe e esquiva; arte propria ainda nao existe).
func _clipe_do_canto() -> String:
	match canto_id:
		Canto.RASANTE:
			return CLIPE_ESQUIVA
		Canto.PISAO:
			return CLIPE_PESADO
		Canto.RAJADA:
			return CLIPE_ATAQUE
		Canto.ESPELHO:
			return CLIPE_CARREGANDO
	return CLIPE_PARADO


## Duracao (s) em que o clipe de um tiro so deve caber; 0 = clipe em laco ou no tempo proprio.
func janela_do_clipe(clipe: String) -> float:
	match clipe:
		CLIPE_ATAQUE:
			var preparo_leve: float = _preparo_atual if _preparo_atual > 0.0 else bal.golpe_preparo
			return preparo_leve + bal.golpe_ativo + bal.golpe_recuperacao
		CLIPE_PESADO:
			return bal.pesado_preparo + bal.pesado_ativo + bal.pesado_recuperacao
		CLIPE_ESQUIVA:
			return bal.esquiva_duracao * fator_da_esquiva() + bal.esquiva_recuperacao
		CLIPE_CARREGANDO:
			return bal.carga_max
	return 0.0


func _tocar(clipe: String) -> void:
	_clipe = clipe
	if visual != null:
		visual.tocar(clipe)


func _sincronizar_visual(delta: float) -> void:
	if visual == null:
		return
	if _clipe_fim == "":
		_tocar(clipe_do_estado())
	var escala_do_tempo: float = 1.0
	var janela: float = janela_do_clipe(_clipe)
	if janela > 0.0:
		var duracao_clipe: float = visual.duracao(_clipe)
		if duracao_clipe > 0.0:
			escala_do_tempo = GaloVisual.escala_tempo_ataque(duracao_clipe, janela)
	visual.avancar(delta * escala_do_tempo)
	_aplicar_truque_no_visual()
	visual.girar(GaloVisual.yaw_do_angulo(global_rotation))
	visual.posicionar(global_position)


## Opacidade com que o galo e desenhado: a do truque do chefe vezes a da regra do ringue.
func opacidade() -> float:
	var breu: float = BREU_OPACIDADE if _tempo_total < _breu_ate else 1.0
	return (truque.opacidade(self) if truque != null else 1.0) * opacidade_regra * breu


func _aplicar_truque_no_visual() -> void:
	visual.modulate.a = opacidade()
	if truque == null:
		return
	var pedido: String = truque.modelo(self)
	if pedido == _modelo_mostrado or (pedido != "" and not ResourceLoader.exists(pedido)):
		return
	_modelo_mostrado = pedido
	visual.trocar_modelo(pedido if pedido != "" else dados_galo.modelo)
