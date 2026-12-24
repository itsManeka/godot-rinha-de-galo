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

const SEM_CABECA: String = "sem_cabeca"
const LAG: String = "lag"
const FANTASIA: String = "fantasia"
const FANTASMA: String = "fantasma"
const CONTINUE: String = "continue"

## Emitido quando o truque muda de estado e a tela deve avisar (texto curto, em maiusculas).
signal avisou(texto: String)
## O chefe usou o continue: a tela congela um instante e mostra a contagem.
signal continuou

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
	return null


## O truque esconde a tontura do chefe (barra, numero, estrelas).
func esconde_tontura() -> bool:
	return false


## Onde o medidor da regra `torcida` comeca nesta luta (negativo = do lado do chefe).
func torcida_inicial() -> int:
	return 0


## Ajusta o galo do chefe na entrada da luta (antes do primeiro passo).
func preparar(_dono: Lutador) -> void:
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

	func _init() -> void:
		id = FANTASMA

	func ao_passo(dono: Lutador, delta: float) -> void:
		if dono.esta_golpeando() or dono.estado == Lutador.Estado.RECUPERANDO:
			cansaco = CANSACO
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
