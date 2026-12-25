class_name TruqueChefe
extends RefCounted

## Truque de um chefe da campanha (`LutaDef.truque`): uma regra a mais, so do Galo dele, com um sinal claro na tela.
## O `Lutador` consulta o truque em tres pontos: se o golpe que vem atravessa, o que muda ao levar um golpe e com que
## opacidade ele e desenhado. Truque novo = uma subclasse aqui dentro e uma linha em `criar`.
##
## `fantasia` (Rei dos Mendigos): um golpe carregado arranca a fantasia; sem ela o Galo fica mais rapido e mais facil de
##   empurrar. Ensina a guardar o golpe forte.
## `fantasma` (Dona Lenora): so e solido enquanto ataca (do preparo a recuperacao do golpe) e por um instante de
##   cansaco depois; fora disso o golpe atravessa. Ensina a esquivar e bater na janela certa.

const FANTASIA: String = "fantasia"
const FANTASMA: String = "fantasma"

## Emitido quando o truque muda de estado e a tela deve avisar (texto curto, em maiusculas).
signal avisou(texto: String)

var id: String = ""


## Truque de id `qual`; null para "" ou id desconhecido.
static func criar(qual: String) -> TruqueChefe:
	match qual:
		FANTASIA:
			return Fantasia.new()
		FANTASMA:
			return Fantasma.new()
	return null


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
