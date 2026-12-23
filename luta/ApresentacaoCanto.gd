class_name ApresentacaoCanto
extends RefCounted

## Apresentacao do Canto (so visual): nomes dos efeitos `fx_canto_*`, orientacao pela direcao do movimento, cor
## pulsante do botao/icone e a faixa do grito (cartao de corte). Nenhuma regra mora aqui: os numeros do golpe ficam em
## `Canto`, e quem dispara cada efeito e o `Lutador` pelos sinais de apresentacao.

const FX_RASANTE: String = "fx_canto_rasante"
const FX_PISAO: String = "fx_canto_pisao"
const FX_RAJADA: String = "fx_canto_rajada"
const FX_ESPELHO: String = "fx_canto_espelho"
const FX_DEVOLVE: String = "fx_canto_devolve"
const FX_PRONTO: String = "fx_canto_pronto"

## Corpo = 18 px acima do pe do galo (ponto de onde saem o rasante, o espelho e o pronto).
const ALTURA_CORPO: float = 18.0
## Rajada: cada bicada sai este tanto na frente do corpo, na direcao do galo.
const RECUO_RAJADA: float = 40.0
## Alfa dos lacos: o espelho e o rasante aparecem por inteiro; o pronto e discreto (so sinaliza que pode cantar).
const ALFA_RASANTE: float = 0.9
const ALFA_ESPELHO: float = 0.9
const ALFA_PRONTO: float = 0.45

## Cores do botao/icone do Canto: apagado quando nao pode, pulsando de branco a dourado quando pode.
const COR_APAGADA: Color = Color(0.5, 0.5, 0.5, 0.6)
const COR_BRILHO: Color = Color(1.0, 0.9, 0.35, 1.0)

## Cartao do grito (corte de cena): faixa de altura fixa no terco de cima ou de baixo, retrato de 96x96 ao lado.
const FAIXA_ALTURA: float = 72.0
const FAIXA_MARGEM: float = 8.0
const RETRATO_LADO: float = 96.0
const CARTAO_ENTRADA: float = 0.14
const TAMANHO_TEXTO_MAXIMO: int = 22
const TAMANHO_TEXTO_MINIMO: int = 10
const MARGEM_TEXTO: float = 10.0
const COR_FAIXA: Color = Color(0.07, 0.03, 0.02, 0.92)
const COR_TEXTO: Color = Color("fffdf5")
const COR_CONTORNO_TEXTO: Color = Color("26100c")
const CONTORNO_TEXTO: int = 4

const CAMINHO_RETRATO_JOGADOR: String = "res://assets/retratos/tiao_marmita.png"
const NOME_FISCAL: String = "FISCAL GALDINO"
## Quadro da folha 192x96 que fala (quadro 0 e o parado).
const QUADRO_FALANDO: int = 1
## Tempo (s) do cartao da trena: sai antes do clipe de vitoria/derrota (o `tempo_ko` da cena e 1,5 s).
const DURACAO_CARTAO_TRENA: float = 1.2
## Tempo (s) que o cartao do grito fica na tela para ser lido. Maior que o congelamento da regra (`Canto.CONGELA`): a luta
## volta enquanto o cartao ainda sai de cena.
const DURACAO_CARTAO_GRITO: float = 1.0
## Rival que usa os gritos proprios de `Canto.GRITOS_DA_LENORA`.
const RIVAL_QUE_RESMUNGA: String = "DONA LENORA"


## Nome do arquivo de efeito do Canto `id` (`rasante`, `pisao`, ...): `fx_canto_<id>`, o mesmo do manifesto.
static func fx_do_canto(id: String) -> String:
	return "fx_canto_" + id


## Orientacao de um efeito que aponta para a direita (rasante, rajada): espelhado quando a direcao vai para a esquerda,
## e girado para o angulo da direcao. Sem direcao (galo parado), fica como esta.
static func orientacao(direcao: Vector2) -> Dictionary:
	if direcao.is_zero_approx():
		return {"rotacao": 0.0, "espelhado": false}
	if direcao.x < 0.0:
		# Espelhado, o desenho aponta para a esquerda: o giro precisa levar (-1, 0) ate a direcao
		return {"rotacao": atan2(-direcao.y, -direcao.x), "espelhado": true}
	return {"rotacao": direcao.angle(), "espelhado": false}


## Direcao do movimento do galo; parado, a direcao que ele encara.
static func direcao_do_galo(velocidade: Vector2, rotacao: float) -> Vector2:
	if velocidade.is_zero_approx():
		return Vector2.from_angle(rotacao)
	return velocidade.normalized()


## Ponto da arte do galo: `pe` (px na tela) subido ate o corpo.
static func ponto_do_corpo(pe: Vector2, tamanho: float) -> Vector2:
	return pe - Vector2(0.0, roundf(ALTURA_CORPO * tamanho))


## Cor do botao/icone do Canto: apagada sem poder cantar; quando pode, pulsa de branco ao dourado (`fase` 0..1).
static func cor_do_canto(pode_cantar: bool, fase: float) -> Color:
	if not pode_cantar:
		return COR_APAGADA
	if fase >= 1.0:
		return COR_BRILHO
	return Color.WHITE.lerp(COR_BRILHO, maxf(fase, 0.0))


## Faixa do cartao: `jogador_canta` vai para o terco de baixo, do lado do retrato da esquerda; o rival vai para o de cima,
## com o retrato a direita. Sempre dentro do quadro e sem cobrir o meio, onde ficam os dois galos.
## Faixa sempre embaixo (round 2): no topo ela cobria a barra do HUD e a cabeca dos galos. Quem canta so muda o retrato.
static func faixa_do_cartao(_jogador_canta: bool, quadro: Vector2) -> Rect2:
	var y: float = quadro.y - FAIXA_ALTURA - FAIXA_MARGEM
	return Rect2(0.0, y, quadro.x, FAIXA_ALTURA)


## Retrato do cartao: x do lado de quem canta, y centrado na faixa e preso ao quadro (a faixa no fundo deixa o retrato
## mais alto que ela, e nunca pode passar da borda).
static func retrato_do_cartao(jogador_canta: bool, quadro: Vector2, faixa: Rect2) -> Rect2:
	var x: float = FAIXA_MARGEM if jogador_canta else quadro.x - FAIXA_MARGEM - RETRATO_LADO
	var centrado: float = roundf(faixa.position.y + (FAIXA_ALTURA - RETRATO_LADO) / 2.0)
	var y: float = clampf(centrado, FAIXA_MARGEM, quadro.y - RETRATO_LADO - FAIXA_MARGEM)
	return Rect2(x, y, RETRATO_LADO, RETRATO_LADO)


## Progresso da entrada (0 a 1) em `tempo` s: a faixa e o retrato entram ate `CARTAO_ENTRADA`.
static func progresso_da_entrada(tempo: float) -> float:
	return clampf(tempo / CARTAO_ENTRADA, 0.0, 1.0)


## Deslocamento horizontal da faixa: vem de fora da tela (`-largura`) e encosta na posicao final.
static func deslocamento_da_faixa(tempo: float, largura: float) -> float:
	return -largura * (1.0 - progresso_da_entrada(tempo))


## Deslocamento do retrato: entra pela lateral dele, de `-RETRATO_LADO` (ou `largura` se vier da direita) ate 0.
static func deslocamento_do_retrato(tempo: float, jogador_canta: bool) -> float:
	var distancia: float = RETRATO_LADO + FAIXA_MARGEM
	var sentido: float = -1.0 if jogador_canta else 1.0
	return sentido * distancia * (1.0 - progresso_da_entrada(tempo))


## Maior tamanho de fonte (entre `TAMANHO_TEXTO_MAXIMO` e `TAMANHO_TEXTO_MINIMO`) em que `texto` cabe em `largura`.
static func tamanho_do_texto(fonte: Font, texto: String, largura: float) -> int:
	for tamanho: int in range(TAMANHO_TEXTO_MAXIMO, TAMANHO_TEXTO_MINIMO - 1, -1):
		var medida: Vector2 = fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho)
		if medida.x + CONTORNO_TEXTO * 2.0 <= largura:
			return tamanho
	return TAMANHO_TEXTO_MINIMO


## Largura disponivel do texto: o que sobra do quadro ao lado do retrato.
static func largura_do_texto(quadro: Vector2) -> float:
	return quadro.x - RETRATO_LADO - FAIXA_MARGEM * 2.0 - MARGEM_TEXTO * 2.0
