class_name EfeitosDaLuta
extends Node2D

## Liga os efeitos da esteira ao que acontece com os dois galos: impacto no acerto (e penas no pesado), poeira na
## esquiva e na saída do ringue, carga e tontura em laço enquanto o estado dura. Sem visual (`Lutador.sem_visual`),
## nada é criado.

const IMPACTO: String = "fx_impacto"
const IMPACTO_PESADO: String = "fx_impacto_pesado"
const PENAS: String = "fx_penas"
const POEIRA: String = "fx_poeira"
const SAIDA: String = "fx_saida"
const CARGA: String = "fx_carga"
const TONTO: String = "fx_tonto"
## Alturas (px na tela, para um galo de porte 1) acima do pé: meio do corpo (golpe) e cabeça (tontura).
const ALTURA_CORPO: float = 12.0
const ALTURA_CABECA: float = 30.0
## Transparencia dos laços: as estrelas e a carga cobriam a arte do galo opacas. Tontura acima do perigo (sem estar
## atordoado) usa a versao discreta.
const ALFA_TONTO: float = 0.6
const ALFA_TONTURA_DISCRETA: float = 0.35
const ALFA_CARGA: float = 0.75

var lutadores: Array[Lutador] = []
## Efeitos em laço vivos, por "<id do lutador>:<nome>".
var lacos: Dictionary = {}


static func efeitos_do_golpe(pesado: bool) -> PackedStringArray:
	return PackedStringArray([IMPACTO_PESADO, PENAS]) if pesado else PackedStringArray([IMPACTO])


static func quer_carga(estado: Lutador.Estado, terminou: bool) -> bool:
	return not terminou and estado == Lutador.Estado.CARREGANDO


## Estrelas sobre o galo atordoado e sobre o que passou da tontura de perigo.
static func quer_tonto(estado: Lutador.Estado, tontura: float, perigo: float, terminou: bool) -> bool:
	return not terminou and (estado == Lutador.Estado.ATORDOADO or tontura >= perigo)


## Atordoado (estrelas normais) e distinto de so tontura acima do perigo (versao discreta).
static func e_atordoado(estado: Lutador.Estado, terminou: bool) -> bool:
	return not terminou and estado == Lutador.Estado.ATORDOADO


static func alfa_do_laco(nome: String, atordoado: bool) -> float:
	if nome == CARGA:
		return ALFA_CARGA
	return ALFA_TONTO if atordoado else ALFA_TONTURA_DISCRETA


func ligar(galo_jogador: Lutador, galo_adversario: Lutador) -> void:
	lutadores = [galo_jogador, galo_adversario]
	for galo: Lutador in lutadores:
		galo.golpe_acertou.connect(_ao_acertar.bind(galo))
		galo.esquivou_de_golpe.connect(_poeira.bind(galo))
		galo.esquiva_iniciada.connect(_poeira.bind(galo))


func _process(_delta: float) -> void:
	atualizar()


## Cria, move e encerra os efeitos em laço conforme o estado de cada galo.
func atualizar() -> void:
	for galo: Lutador in lutadores:
		var atordoado: bool = e_atordoado(galo.estado, galo.terminou)
		_manter(galo, CARGA, quer_carga(galo.estado, galo.terminou), 0.0, alfa_do_laco(CARGA, atordoado))
		_manter(
			galo,
			TONTO,
			quer_tonto(galo.estado, galo.tontura, galo.bal.tontura_perigo, galo.terminou),
			ALTURA_CABECA,
			alfa_do_laco(TONTO, atordoado)
		)


## Poeira grande no lugar em que `galo` caiu.
func saiu(galo: Lutador) -> void:
	_soltar(SAIDA, _pe(galo), _pe(galo).y)


func _ao_acertar(alvo: Lutador, pesado: bool, _empurrao: float, atacante: Lutador) -> void:
	var meio: Vector2 = (_pe(alvo) + _pe(atacante)) / 2.0
	var ponto: Vector2 = meio.lerp(_pe(alvo), 0.5) - Vector2(0.0, ALTURA_CORPO * alvo.tamanho)
	for nome: String in efeitos_do_golpe(pesado):
		_soltar(nome, ponto, maxf(_pe(alvo).y, _pe(atacante).y))


func _poeira(galo: Lutador) -> void:
	_soltar(POEIRA, _pe(galo), _pe(galo).y)


func _pe(galo: Lutador) -> Vector2:
	return GeometriaRingue.plano_para_tela(galo.global_position).round()


## `profundidade` é o y do pé: o efeito desenha logo à frente do galo que está ali.
func _soltar(nome: String, ponto: Vector2, profundidade: float) -> EfeitoLuta:
	if Lutador.sem_visual:
		return null
	var efeito: EfeitoLuta = EfeitoLuta.criar(nome)
	if efeito == null:
		return null
	efeito.position = ponto
	efeito.z_index = roundi(profundidade) + 1
	add_child(efeito, true)
	return efeito


func _manter(galo: Lutador, nome: String, quer: bool, altura: float, alfa: float) -> void:
	var chave: String = "%d:%s" % [galo.get_instance_id(), nome]
	var vivo: EfeitoLuta = lacos.get(chave) as EfeitoLuta
	var ponto: Vector2 = _pe(galo) - Vector2(0.0, roundf(altura * galo.tamanho))
	if quer and vivo == null:
		vivo = _soltar(nome, ponto, _pe(galo).y)
		if vivo != null:
			lacos[chave] = vivo
	elif not quer and vivo != null:
		lacos.erase(chave)
		remove_child(vivo)
		vivo.queue_free()
	elif vivo != null:
		vivo.position = ponto
		vivo.z_index = roundi(_pe(galo).y) + 1
	if vivo != null:
		vivo.modulate = Color(1.0, 1.0, 1.0, alfa)
