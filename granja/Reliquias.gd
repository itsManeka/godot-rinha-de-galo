class_name Reliquias
extends RefCounted

## As doze relíquias da Lenora (game design, seção 7.3; roteiro, pós-jogo): enterradas nos lotes da granja, contam a
## história da primeira Rainha dos Galos e do Prata. Aqui só o texto; quem diz em que lote cada uma está é o
## `LotesRegras`, e quem guarda as achadas é o save (`granja.reliquias`).

const TOTAL: int = 12

const TITULOS: PackedStringArray = [
	"O primeiro ovo",
	"Coleira de barbante",
	"Cartaz da primeira rinha",
	"Pena prateada",
	"A primeira trena",
	"Faixa de Rainha, torta",
	"Lata de milho premiado",
	"Fotografia queimada na ponta",
	"Sino do último assalto",
	"O ninho que ficou vazio",
	"Pires do poleiro mais alto",
	"A segunda faixa",
]

const TEXTOS: PackedStringArray = [
	"Casca rachada, guardada num lenço. A Lenora tinha doze anos e nenhum juízo. O pinto que saiu bicou a canela dela antes de abrir os olhos.",
	"O Prata fugia toda noite para brigar com o espantalho. Voltava de manhã, vitorioso. O espantalho nunca reclamou.",
	"\"Menina e Galo sem nome contra o Campeão da Feira.\" Entraram como piada. O campeão saiu do ringue antes de a tinta do cartaz secar.",
	"Ninguém sabe quando as penas dele ficaram dessa cor. A Lenora diz que foi de tanto treinar na chuva. O Prata nunca desmentiu.",
	"Antes dos dois, empate se resolvia no olho. Depois deles, inventaram a trena. A Lenora ganhou por dois dedos e reclamou que eram três.",
	"A primeira faixa de Rainha dos Galos, costurada pela própria campeã na véspera. Está torta. Ninguém teve coragem de avisar.",
	"Prêmio da décima defesa. A Lenora dividiu o milho grão por grão, contando alto. O Prata comeu os dele e metade dos dela.",
	"A granja cheia: quarenta Galos, três chocadeiras e a placa de \"a melhor de Canto Alto\". A placa ainda existe. Está segurando a porta do paiol.",
	"Tocou uma vez só, na última luta dos dois. O Prata venceu e deitou no meio do ringue. A Lenora esperou a plateia sair para chamar por ele.",
	"Galo que parte volta ao ovo: todo mestre sabe. A Lenora arrumou o ninho e esperou. O ninho ficou vazio. O milharal começou a fazer barulho à noite.",
	"Toda noite ela deixa um pires de milho no poleiro mais alto. Toda manhã o pires está vazio. Ela diz que é rato. Não existe rato que brilhe.",
	"Sem nome bordado. A Lenora guardou para quem viesse depois. \"Todo mundo merece uma segunda chance\", ela diz. O Prata concorda. Dá para ouvir.",
]


static func titulo(indice: int) -> String:
	return TITULOS[clampi(indice, 0, TOTAL - 1)]


static func texto(indice: int) -> String:
	return TEXTOS[clampi(indice, 0, TOTAL - 1)]
