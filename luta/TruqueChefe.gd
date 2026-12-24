class_name TruqueChefe
extends RefCounted

## Truque de um chefe da campanha (`LutaDef.truque`): uma regra a mais, so do Galo dele, com um sinal claro na tela.
## O `Lutador` consulta o truque em tres pontos: se o golpe que vem atravessa, o que muda ao levar um golpe e com que
## opacidade ele e desenhado. Truque novo = uma subclasse aqui dentro e uma linha em `criar`.
##
## `fantasia` (Rei dos Mendigos): um golpe carregado arranca a fantasia; sem ela o Galo fica mais rapido e mais facil de
##   empurrar. Ensina a guardar o golpe forte.
## `continue` (Wendel): o Galo luta em padrao fixo (`ControladorPadrao`) e, na primeira vez que sairia do ringue, o
##   Wendel poe uma ficha: ele volta ao centro, mais tonto. Ensina a ler o padrao e a vencer duas vezes.
## `fantasma` (Dona Lenora): so e solido enquanto ataca (do preparo a recuperacao do golpe) e por um instante de
##   cansaco depois; fora disso o golpe atravessa. Ensina a esquivar e bater na janela certa.
## `lag` (Viniboy): o e-Galo trava de tempos em tempos: o chiado avisa, ele some e reaparece um passo adiante. A luta
##   comeca com a torcida toda do lado dele (regra `torcida`). Ensina a virar a plateia.
## `sem_cabeca` (Wilk): o Galo-sem-cabeca nao mostra tontura (sem estrelas, barra escondida a luta toda) e nao tem
##   padrao (`ControladorSemCabeca`). Ensina a ler o empurrao, nao a barra.
## `turbo` (Ruan na semifinal): enorme, bate muito forte e nao obedece: nenhum golpe o empurra. Depois de um tempo ele
##   sai do ringue sozinho. Ensina a aguentar e esquivar.
## `manjado` (Tiao): conhece o golpe que voce mais usa e esquiva dele. Ensina a variar.
## `mascarado` (Mascarado Prateado): o `fantasma` com a janela de acerto mais curta.
## `quina` (Laerte): melhor de tres; a cada round o Galo 3D troca de temperamento. A prova de tudo.
## `notas` (Maneka): de tempos em tempos uma nota de atualizacao muda uma regra por poucos segundos, para os dois
##   lados. Sempre anunciada antes; a ordem sai da semente. Ensina a se adaptar.

const SEM_CABECA: String = "sem_cabeca"
const LAG: String = "lag"
const FANTASIA: String = "fantasia"
const FANTASMA: String = "fantasma"
const CONTINUE: String = "continue"
const NOTAS: String = "notas"
const TURBO: String = "turbo"
const MANJADO: String = "manjado"
const MASCARADO: String = "mascarado"
const QUINA: String = "quina"

## Emitido quando o truque muda de estado e a tela deve avisar (texto curto, em maiusculas).
signal avisou(texto: String)
## O chefe usou o continue: a tela congela um instante e mostra a contagem.
signal continuou
## Uma nota de atualizacao entrou na tela: a mudanca liga depois de `antes` s e vale por `duracao` s.
signal anunciou(texto: String, antes: float, duracao: float)

var id: String = ""


## Truque de id `qual`; null para "" ou id desconhecido.
static func criar(qual: String) -> TruqueChefe:
	match qual:
		FANTASIA:
			return Fantasia.new()
		FANTASMA:
			return Fantasma.new()
		CONTINUE:
			return Continue.new()
		LAG:
			return Lag.new()
		SEM_CABECA:
			return SemCabeca.new()
		NOTAS:
			return Notas.new()
		TURBO:
			return Turbo.new()
		MANJADO:
			return Manjado.new()
		MASCARADO:
			return Mascarado.new()
		QUINA:
			return Quina.new()
	return null


## Semente dos sorteios do truque (a mesma semente repete a luta).
func semear(_semente: int) -> void:
	pass


## O truque esconde a tontura do chefe (barra, numero, estrelas).
func esconde_tontura() -> bool:
	return false


## Onde o medidor da regra `torcida` comeca nesta luta (negativo = do lado do chefe).
func torcida_inicial() -> int:
	return 0


## Ajusta o galo do chefe na entrada da luta (antes do primeiro passo).
func preparar(_dono: Lutador) -> void:
	pass


## O que se le quando um golpe nao faz efeito.
func texto_do_atravessar() -> String:
	return "ATRAVESSOU!"


## A luta e em melhor de tres rounds.
func em_rounds() -> bool:
	return false


## Comeca o round `indice` (0 = o primeiro) do chefe.
func comecar_round(_dono: Lutador, _indice: int) -> void:
	pass


## Controlador proprio do chefe (padrao fixo); null = a `ControladorIA` de sempre.
func criar_controlador(_temperamento: Temperamento, _nivel: NivelIA) -> ControladorIA:
	return null


## `dono` ia sair do ringue: true = o truque o segura (ja reposicionado no `centro`) e a luta continua.
func segura_saida(_dono: Lutador, _centro: Vector2) -> bool:
	return false


## O golpe que chega em `dono` passa direto, sem efeito.
func atravessa(_dono: Lutador) -> bool:
	return false


## `dono` levou um golpe (ja aplicado).
func ao_levar_golpe(_dono: Lutador, _pesado: bool) -> void:
	pass


## Um tick da luta de `dono` (antes do comando).
func ao_passo(_dono: Lutador, _delta: float) -> void:
	pass


## Carga (0 a 1) do golpe carregado do rival a cada tick da luta: o truque pode avisar antes do golpe que o afeta.
func ao_carga_do_rival(_fracao: float) -> void:
	pass


## Opacidade com que `dono` e desenhado (1 = normal).
func opacidade(_dono: Lutador) -> float:
	return 1.0


## Modelo 3D que `dono` deve mostrar agora ("" = o da raca).
func modelo(_dono: Lutador) -> String:
	return ""


class SemCabeca:
	extends TruqueChefe

	const TEXTO: String = "SEM CABEÇA! LEIA O EMPURRÃO"
	## O aviso entra depois do da regra do ringue, para um nao apagar o outro.
	const AVISA_EM: float = 2.4
	## O Galo do Wilk e calibrado abaixo do que sai do ovo: a Conexao do jogador ainda esta rachada.
	const FATOR_VELOCIDADE: float = 0.95
	const FATOR_FORCA: float = 0.85

	var relogio: float = 0.0
	var avisado: bool = false

	func _init() -> void:
		id = SEM_CABECA

	func preparar(dono: Lutador) -> void:
		dono.turbinar(FATOR_VELOCIDADE, FATOR_FORCA)

	func criar_controlador(temperamento: Temperamento, nivel: NivelIA) -> ControladorIA:
		return ControladorSemCabeca.new(temperamento, nivel)

	func ao_passo(_dono: Lutador, delta: float) -> void:
		relogio += delta
		if not avisado and relogio >= AVISA_EM:
			avisado = true
			avisou.emit(TEXTO)

	func esconde_tontura() -> bool:
		return true


class Lag:
	extends TruqueChefe

	const TEXTO: String = "BZZZT! LAG!"
	## Um salto a cada PERIODO s; o chiado avisa AVISO s antes.
	const PERIODO: float = 3.5
	const AVISO: float = 0.6
	## Quanto ele fica sumido (o golpe atravessa) antes de reaparecer.
	const SUMIDO: float = 0.25
	## Px do plano que reaparece adiante.
	const PASSO_ADIANTE: float = 30.0

	var relogio: float = 0.0
	var chiando: bool = false
	var sumido: float = 0.0

	func _init() -> void:
		id = LAG

	func torcida_inicial() -> int:
		return -ApoioDaTorcida.PEDACOS

	func ao_passo(dono: Lutador, delta: float) -> void:
		if sumido > 0.0:
			sumido -= delta
			if sumido <= 0.0:
				_reaparecer(dono)
			return
		relogio += delta
		if not chiando and relogio >= PERIODO - AVISO:
			chiando = true
			avisou.emit(TEXTO)
		# So trava parado e livre: no meio de um golpe ou do empurrao o salto espera
		if relogio >= PERIODO and dono.estado == Lutador.Estado.LIVRE:
			sumido = SUMIDO

	func atravessa(_dono: Lutador) -> bool:
		return sumido > 0.0

	func opacidade(_dono: Lutador) -> float:
		return 0.0 if sumido > 0.0 else 1.0

	## Um passo na direcao em que olha, sem entrar no rival nem passar da folga da borda.
	func _reaparecer(dono: Lutador) -> void:
		sumido = 0.0
		relogio = 0.0
		chiando = false
		if dono.estado != Lutador.Estado.LIVRE:
			return
		var passo: float = PASSO_ADIANTE
		var rival: Lutador = dono.oponente
		if rival != null:
			var contato: float = (dono.tamanho + rival.tamanho) * SimuladorLuta.CONTATO
			passo = clampf(dono.position.distance_to(rival.position) - contato, 0.0, PASSO_ADIANTE)
		var centro: Vector2 = dono.centro_do_ringue if dono.centro_do_ringue != null else GeometriaRingue.centro()
		var do_centro: Vector2 = dono.position + Vector2.from_angle(dono.rotation) * passo - centro
		var limite: float = maxf(
			GeometriaRingue.raio_colisao() - Lutador.FOLGA_DA_BORDA, dono.position.distance_to(centro)
		)
		dono.position = centro + do_centro.limit_length(limite)


class Fantasia:
	extends TruqueChefe

	const TEXTO: String = "A FANTASIA CAIU!"
	const TEXTO_BALANCA: String = "A FANTASIA BALANÇA!"
	## A carga do rival passa deste ponto: falta 25% para o golpe carregado, o que pode derrubar a fantasia.
	const LIMIAR_BALANCA: float = 0.75
	## Sem a fantasia: mais rapido, e a resistencia cai (voa mais longe com o mesmo golpe).
	const FATOR_VELOCIDADE: float = 1.25
	const FATOR_RESISTENCIA: float = 0.5
	## O modelo sem fantasia fica na pasta de mesmo nome com este sufixo.
	const SUFIXO_SEM: String = "_sem"

	var caiu: bool = false
	var balancou: bool = false

	func _init() -> void:
		id = FANTASIA

	func ao_carga_do_rival(fracao: float) -> void:
		if caiu:
			return
		if fracao < LIMIAR_BALANCA:
			balancou = false
		elif not balancou:
			balancou = true
			avisou.emit(TEXTO_BALANCA)

	func ao_levar_golpe(dono: Lutador, pesado: bool) -> void:
		if caiu or not pesado:
			return
		caiu = true
		dono.velocidade_maxima *= FATOR_VELOCIDADE
		dono.resistencia = int(float(dono.resistencia) * FATOR_RESISTENCIA)
		avisou.emit(TEXTO)

	func modelo(dono: Lutador) -> String:
		if not caiu or dono.dados_galo == null:
			return ""
		return modelo_sem_fantasia(dono.dados_galo.modelo)

	## `res://.../galo_esquisito/galo_esquisito.glb` -> `res://.../galo_esquisito_sem/galo_esquisito_sem.glb`.
	static func modelo_sem_fantasia(caminho: String) -> String:
		var nome: String = caminho.get_file().get_basename() + SUFIXO_SEM
		return caminho.get_base_dir().get_base_dir().path_join(nome).path_join(nome + ".glb")


class Fantasma:
	extends TruqueChefe

	const OPACIDADE_ETEREO: float = 0.4
	## Depois de um golpe (acertando ou nao) ele cansa: segue solido por este tempo. E a hora de bater.
	const CANSACO: float = 0.9

	var cansaco: float = 0.0
	var duracao_do_cansaco: float = CANSACO

	func _init() -> void:
		id = FANTASMA

	func ao_passo(dono: Lutador, delta: float) -> void:
		if dono.esta_golpeando() or dono.estado == Lutador.Estado.RECUPERANDO:
			cansaco = duracao_do_cansaco
		elif cansaco > 0.0:
			cansaco = maxf(cansaco - delta, 0.0)

	## Solido do preparo a recuperacao do golpe (e enquanto carrega); atordoado segue solido ate parar, senao o
	## empurrao de um acerto nunca terminaria em saida.
	static func solido(dono: Lutador) -> bool:
		return dono.estado != Lutador.Estado.LIVRE and dono.estado != Lutador.Estado.ESQUIVANDO

	func atravessa(dono: Lutador) -> bool:
		return not solido(dono) and cansaco <= 0.0

	func opacidade(dono: Lutador) -> float:
		return OPACIDADE_ETEREO if atravessa(dono) else 1.0


class Continue:
	extends TruqueChefe

	const TEXTO: String = "CONTINUE?"
	## Quanto de tontura o Galo ganha ao voltar: a segunda saida vem mais facil.
	const TONTURA_EXTRA: float = 15.0
	## O Galo de fliperama do Wendel e mais rapido e mais forte que o 16 Bits que sai do ovo.
	const FATOR_VELOCIDADE: float = 1.23
	const FATOR_FORCA: float = 1.11

	var usado: bool = false

	func _init() -> void:
		id = CONTINUE

	func preparar(dono: Lutador) -> void:
		dono.turbinar(FATOR_VELOCIDADE, FATOR_FORCA)

	func criar_controlador(temperamento: Temperamento, nivel: NivelIA) -> ControladorIA:
		return ControladorPadrao.new(temperamento, nivel)

	func segura_saida(dono: Lutador, centro: Vector2) -> bool:
		if usado:
			return false
		usado = true
		dono.voltar_ao_centro(centro, TONTURA_EXTRA)
		# O adversario parado em cima do centro volta para a marca de entrada, para os dois nao nascerem colados
		var rival: Lutador = dono.oponente
		if rival != null and rival.global_position.distance_to(centro) < GeometriaRingue.DISTANCIA_ENTRADA:
			rival.voltar_ao_centro(centro - Vector2(GeometriaRingue.DISTANCIA_ENTRADA, 0.0), 0.0)
		continuou.emit()
		return true


class Notas:
	extends TruqueChefe

	const EMPURRAO: String = "empurrao"
	const FOLEGO: String = "folego"
	const VELOCIDADE: String = "velocidade"
	const ESQUIVA: String = "esquiva"
	const NADA: String = ""
	## As tres do roteiro saem primeiro, nesta ordem (a 1.0.5 so faz sentido depois da 1.0.3).
	const FIXAS: Array[Dictionary] = [
		{"texto": "Versão 1.0.3: o empurrão agora é o dobro", "efeito": EMPURRAO, "fator": 2.0},
		{"texto": "Versão 1.0.4: fôlego infinito para os dois", "efeito": FOLEGO, "fator": 1.0},
		{"texto": "Versão 1.0.5: revertendo a 1.0.3, desculpa", "efeito": NADA, "fator": 1.0},
	]
	## As demais saem em ordem sorteada; o numero da versao e dado na hora, sempre crescente.
	const EXTRAS: Array[Dictionary] = [
		{"texto": "os controles NÃO foram invertidos. Juro.", "efeito": NADA, "fator": 1.0},
		{"texto": "todo mundo 20% mais rápido", "efeito": VELOCIDADE, "fator": 1.2},
		{"texto": "esquiva de graça. Foi sem querer.", "efeito": ESQUIVA, "fator": 1.0},
		{"texto": "empurrão pela metade. Era um teste.", "efeito": EMPURRAO, "fator": 0.5},
	]
	const VERSAO_DA_PRIMEIRA_EXTRA: int = 6
	## A primeira nota sai depois do primeiro tranco, para os dois avisos nao se cruzarem.
	const PRIMEIRA: float = 8.0
	const PERIODO: float = 10.0
	const ANTECEDENCIA: float = 1.0
	const DURACAO: float = 5.0
	## O HellGalo do chefe entra um pouco mais rapido e mais forte que o da raca.
	const FATOR_VELOCIDADE: float = 1.18
	const FATOR_FORCA: float = 1.18

	var relogio: float = 0.0
	var anunciadas: int = 0
	## Nota anunciada ou valendo ({} = nenhuma) e se a regra dela ja ligou.
	var nota: Dictionary = {}
	var ligada: bool = false
	var _ordem: Array[int] = [0, 1, 2, 3]

	func _init() -> void:
		id = NOTAS

	func preparar(dono: Lutador) -> void:
		dono.turbinar(FATOR_VELOCIDADE, FATOR_FORCA)

	func semear(semente: int) -> void:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = semente
		for i: int in range(_ordem.size() - 1, 0, -1):
			var outro: int = rng.randi_range(0, i)
			var guardado: int = _ordem[i]
			_ordem[i] = _ordem[outro]
			_ordem[outro] = guardado

	## A nota de numero `indice` (0 = a primeira da luta): {texto, efeito, fator}.
	func nota_de_numero(indice: int) -> Dictionary:
		if indice < FIXAS.size():
			return FIXAS[indice]
		var extra: Dictionary = EXTRAS[_ordem[(indice - FIXAS.size()) % _ordem.size()]]
		var versao: int = VERSAO_DA_PRIMEIRA_EXTRA + indice - FIXAS.size()
		return {"texto": "Versão 1.0.%d: %s" % [versao, extra["texto"]], "efeito": extra["efeito"], "fator": extra["fator"]}

	func ao_passo(dono: Lutador, delta: float) -> void:
		relogio += delta
		if relogio >= PRIMEIRA + PERIODO * float(anunciadas):
			_desligar(dono)
			nota = nota_de_numero(anunciadas)
			anunciadas += 1
			anunciou.emit(str(nota["texto"]), ANTECEDENCIA, DURACAO)
			return
		if nota.is_empty():
			return
		var comecou: float = PRIMEIRA + PERIODO * float(anunciadas - 1)
		if not ligada and relogio >= comecou + ANTECEDENCIA:
			_ligar(dono)
		elif ligada and relogio >= comecou + ANTECEDENCIA + DURACAO:
			_desligar(dono)

	func _ligar(dono: Lutador) -> void:
		ligada = true
		var fator: float = float(nota["fator"])
		for galo: Lutador in _os_dois(dono):
			match str(nota["efeito"]):
				EMPURRAO:
					galo.fator_empurrao_da_regra = fator
				FOLEGO:
					galo.folego_infinito = true
				VELOCIDADE:
					galo.fator_velocidade_da_regra = fator
				ESQUIVA:
					galo.esquiva_gratis = true

	func _desligar(dono: Lutador) -> void:
		ligada = false
		nota = {}
		for galo: Lutador in _os_dois(dono):
			galo.restaurar_regras()

	func _os_dois(dono: Lutador) -> Array[Lutador]:
		var galos: Array[Lutador] = [dono]
		if dono.oponente != null:
			galos.append(dono.oponente)
		return galos


class Mascarado:
	extends Fantasma

	const JANELA_CURTA: float = 0.75

	func _init() -> void:
		id = MASCARADO
		duracao_do_cansaco = JANELA_CURTA


class Manjado:
	extends TruqueChefe

	const TEXTO: String = "O TIÃO MANJA O SEU GOLPE: VARIE!"
	const AVISA_EM: float = 1.2

	var relogio: float = 0.0
	var avisado: bool = false

	func _init() -> void:
		id = MANJADO

	func criar_controlador(temperamento: Temperamento, nivel: NivelIA) -> ControladorIA:
		var ia: ControladorIA = ControladorIA.new(temperamento, nivel)
		ia.estuda_o_rival = true
		return ia

	func ao_passo(_dono: Lutador, delta: float) -> void:
		relogio += delta
		if not avisado and relogio >= AVISA_EM:
			avisado = true
			avisou.emit(TEXTO)


class Turbo:
	extends TruqueChefe

	const TEXTO: String = "TURBO! NADA O EMPURRA: ESQUIVE"
	const TEXTO_FIM: String = "O XOGUM PAROU DE OBEDECER!"
	const TEXTO_IMOVEL: String = "NEM SE MEXEU!"
	const AVISA_EM: float = 0.8
	## Segundos ate ele sair do ringue sozinho.
	const SAI_EM: float = 20.0
	const PORTE: float = 1.35
	const FATOR_VELOCIDADE: float = 0.85
	const FATOR_FORCA: float = 1.15

	var relogio: float = 0.0
	var avisado: bool = false
	var saindo: bool = false

	func _init() -> void:
		id = TURBO

	func preparar(dono: Lutador) -> void:
		dono.turbinar(FATOR_VELOCIDADE, FATOR_FORCA)
		dono.agigantar(PORTE)

	func criar_controlador(temperamento: Temperamento, nivel: NivelIA) -> ControladorIA:
		var ia: ControladorTurbo = ControladorTurbo.new(temperamento, nivel)
		ia.turbo = self
		return ia

	func atravessa(_dono: Lutador) -> bool:
		return true

	func esconde_tontura() -> bool:
		return true

	func texto_do_atravessar() -> String:
		return TEXTO_IMOVEL

	func ao_passo(dono: Lutador, delta: float) -> void:
		relogio += delta
		if not avisado and relogio >= AVISA_EM:
			avisado = true
			avisou.emit(TEXTO)
		if not saindo and relogio >= SAI_EM:
			saindo = true
			dono.sem_borda = true
			avisou.emit(TEXTO_FIM)


class Quina:
	extends TruqueChefe

	## Temperamento de cada round (repete a partir do 4o) e os fatores de velocidade, forca e resistencia dele.
	const ROUNDS: Array[Dictionary] = [
		{"temperamento": "veloz", "nome": "VELOZ", "velocidade": 1.15, "forca": 0.95, "resistencia": 1.0},
		{"temperamento": "pesado", "nome": "PESADO", "velocidade": 0.85, "forca": 1.2, "resistencia": 1.3},
		{"temperamento": "contra_atacador", "nome": "CONTRA-ATACADOR", "velocidade": 1.0, "forca": 1.05, "resistencia": 1.1},
	]
	## O Galo 3D e muito forte para uma melhor de tres: entra contido.
	const FATOR_VELOCIDADE: float = 0.95
	const FATOR_FORCA: float = 0.55
	## A faixa do round entra depois de a luta (ou o round) comecar.
	const AVISA_EM: float = 0.8

	var indice_do_round: int = 0
	var relogio: float = 0.0
	var avisado: bool = false
	var _base: Array[float] = []

	func _init() -> void:
		id = QUINA

	func em_rounds() -> bool:
		return true

	func preparar(dono: Lutador) -> void:
		dono.turbinar(FATOR_VELOCIDADE, FATOR_FORCA)

	## "VIROU A QUINA: PESADO".
	func texto_do_round(indice: int) -> String:
		return "VIROU A QUINA: %s" % ROUNDS[indice % ROUNDS.size()]["nome"]

	func comecar_round(dono: Lutador, indice: int) -> void:
		indice_do_round = indice
		var jeito: Dictionary = ROUNDS[indice % ROUNDS.size()]
		if _base.is_empty():
			_base = [dono.velocidade_maxima, float(dono.forca), float(dono.resistencia)]
		dono.velocidade_maxima = _base[0] * float(jeito["velocidade"])
		dono.forca = roundi(_base[1] * float(jeito["forca"]))
		dono.resistencia = roundi(_base[2] * float(jeito["resistencia"]))
		dono.temperamento_id = str(jeito["temperamento"])
		if dono.controlador is ControladorIA:
			(dono.controlador as ControladorIA).temperamento = Temperamento.por_id(str(jeito["temperamento"]))
		avisado = false
		relogio = 0.0

	func ao_passo(_dono: Lutador, delta: float) -> void:
		relogio += delta
		if not avisado and relogio >= AVISA_EM:
			avisado = true
			avisou.emit(texto_do_round(indice_do_round))
