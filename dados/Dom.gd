class_name Dom
extends RefCounted

## Dom de luta da raca (game design, secao 6): uma passiva curta, uma linha de regra. Vale a partir da Conexao 2 e
## fica mais forte na Conexao 4. E dado: cada Dom e um conjunto de modificadores que o `Lutador` le por chave; raca
## nova ganha Dom acrescentando uma linha aqui, sem golpe novo. Raca fora da tabela nao tem Dom (os especiais usam
## o truque do chefe, `TruqueChefe`).

# Chaves dos modificadores (valor neutro: 1.0 nos multiplicadores, 0.0 nos demais)
## Multiplica o custo de folego da bicada.
const CUSTO_BICADA: String = "custo_bicada"
## Multiplica a recuperacao de folego a luta toda.
const REGEN: String = "regen"
## Multiplica a recuperacao de folego na segunda metade da luta.
const REGEN_SEGUNDA_METADE: String = "regen_segunda_metade"
## Multiplica o empurrao recebido.
const EMPURRAO_RECEBIDO: String = "empurrao_recebido"
## Multiplica o porte.
const PORTE: String = "porte"
## Multiplica o preparo da bicada dada logo depois de uma bicada que acertou.
const PREPARO_EM_SEQUENCIA: String = "preparo_em_sequencia"
## Soma a forca, em fracao, por derrota seguida para o mesmo adversario (ate `DERROTAS_QUE_CONTAM`).
const FORCA_POR_DERROTA: String = "forca_por_derrota"
## Parado, o primeiro golpe nao empurra; o valor e o intervalo em segundos para a postura voltar (0 = uma vez).
const POSTURA: String = "postura"
## Multiplica a tontura do golpe que acerta um rival preparando ou carregando.
const CORTA_A_CARGA: String = "corta_a_carga"
## Segundos a mais que o rival leva para ver o aviso do golpe.
const AVISO_ATRASADO: String = "aviso_atrasado"
## Segundos em que o rival perde a mira depois que o Galo esquiva.
const ESQUIVA_OCULTA: String = "esquiva_oculta"
## Multiplica a tontura do primeiro golpe que o Galo leva na luta.
const PRIMEIRO_GOLPE: String = "primeiro_golpe"
## Fracao do empurrao que volta para quem bateu.
const ARREPIO: String = "arrepio"
## Multiplica a Garra ganha ao apanhar.
const GARRA_AO_APANHAR: String = "garra_ao_apanhar"
## Multiplica o custo de folego da esquiva.
const CUSTO_ESQUIVA: String = "custo_esquiva"
## Multiplica o tamanho do Galo como alvo (alcance do golpe do rival).
const ALVO: String = "alvo"
## Multiplica o empurrao dado.
const EMPURRAO_DADO: String = "empurrao_dado"
## Multiplica a recuperacao de folego do rival que esta a ate `RAIO_DA_POMPA` px.
const REGEN_DO_RIVAL: String = "regen_do_rival"
## Multiplica o empurrao dado enquanto o Galo esta mais tonto que o rival.
const FORCA_PERDENDO: String = "forca_perdendo"
## Multiplica o empurrao do primeiro golpe que o Galo acerta na luta.
const PRIMEIRO_ATAQUE: String = "primeiro_ataque"
## Multiplica a velocidade do rival encostado no Galo (`RAIO_DO_COLO`).
const LENTIDAO_DO_RIVAL: String = "lentidao_do_rival"
## Segundos a menos para ver o golpe carregado do rival (a IA tambem decide esquivar mais).
const ANTECIPA_CARREGADO: String = "antecipa_carregado"
## Multiplica a duracao da esquiva e a parte dela sem levar golpe.
const ESQUIVA_LONGA: String = "esquiva_longa"
## Multiplica o alcance da bicada.
const ALCANCE: String = "alcance"
## Multiplica o freio de quem leva o golpe (menor que 1: desliza mais).
const ESCORREGA: String = "escorrega"
## Segundos em que o Galo some da vista (e o rival perde a mira) depois de esquivar.
const BREU: String = "breu"
## Multiplica a velocidade de andar (sorteio do Albany).
const VELOCIDADE: String = "velocidade"
## Multiplica a velocidade de andar perto da borda (alem de `BORDA_DO_SUETER` do raio).
const VELOCIDADE_NA_BORDA: String = "velocidade_na_borda"
## Multiplica o empurrao do golpe carregado.
const EMPURRAO_CARREGADO: String = "empurrao_carregado"
## Multiplica o empurrao do contra-ataque (rival no meio de um golpe) depois de `SEGUNDOS_DA_LEITURA` de luta.
const CONTRA_TARDE: String = "contra_tarde"
## Fracao a mais num atributo sorteado a cada luta (forca, velocidade ou resistencia: `aplicar_sorteio`).
const SORTEIO: String = "sorteio"
## Multiplica o tempo atordoado (menor que 1: volta a agir antes; o deslize continua).
const ATORDOAMENTO: String = "atordoamento"
## Multiplica a tontura recebida nos primeiros `SEGUNDOS_DO_COMECO` de luta.
const TONTURA_NO_COMECO: String = "tontura_no_comeco"
const SEGUNDOS_DO_COMECO: float = 20.0
## Pedacos da torcida que cada feito dele puxa (regra `torcida`).
const FEITO_TORCIDA: String = "feito_torcida"
## Multiplica a barra de folego.
const FOLEGO_MAXIMO: String = "folego_maximo"
## Vezes por luta em que um empurrao para na borda em vez de tirar o Galo do ringue.
const PARA_NA_BORDA: String = "para_na_borda"
## Garra com que o Galo (com Canto) comeca a luta.
const GARRA_INICIAL: String = "garra_inicial"
## Fracao da velocidade enquanto carrega o golpe (0 = a regra comum do `Balanceamento`).
const MOVIMENTO_NA_CARGA: String = "movimento_na_carga"
## Multiplica o empurrao recebido com o Galo parado perto do centro.
const FIRME_NO_CENTRO: String = "firme_no_centro"
## Maior que 0: o Galo luta com o Dom do adversario.
const COPIA_DO_RIVAL: String = "copia_do_rival"
## Multiplica a tontura quando o empurrao para na borda (`PARA_NA_BORDA`).
const TONTURA_NA_BORDA: String = "tontura_na_borda"
## Fracao a mais na duracao da esquiva por esquiva limpa ja feita na luta (ate `ESQUIVAS_QUE_CONTAM`).
const ESQUIVA_APRENDE: String = "esquiva_aprende"
## Ganho do efeito surpresa sorteado a cada luta e mostrado no comeco (`aplicar_surpresa`).
const OVO_AZUL: String = "ovo_azul"
const RAIO_DO_CENTRO: float = 0.4
const ESQUIVAS_QUE_CONTAM: int = 4
const SURPRESAS: PackedStringArray = ["empurra mais", "corre mais", "fôlego maior"]
const BORDA_DO_SUETER: float = 0.55
const SEGUNDOS_DA_LEITURA: float = 20.0
## Atributos que o sorteio pode escolher.
const ATRIBUTOS_DO_SORTEIO: int = 3
## Px do plano por unidade de porte somada em que o colo atrapalha.
const RAIO_DO_COLO: float = 15.0

const NEUTROS: Dictionary = {
	LENTIDAO_DO_RIVAL: 1.0, ANTECIPA_CARREGADO: 0.0, ESQUIVA_LONGA: 1.0, ALCANCE: 1.0, ESCORREGA: 1.0, BREU: 0.0,
	CUSTO_BICADA: 1.0, REGEN: 1.0, REGEN_SEGUNDA_METADE: 1.0, EMPURRAO_RECEBIDO: 1.0, PORTE: 1.0,
	PREPARO_EM_SEQUENCIA: 1.0, FORCA_POR_DERROTA: 0.0, POSTURA: -1.0, CORTA_A_CARGA: 1.0, AVISO_ATRASADO: 0.0,
	ESQUIVA_OCULTA: 0.0, PRIMEIRO_GOLPE: 1.0, ARREPIO: 0.0, GARRA_AO_APANHAR: 1.0,
	CUSTO_ESQUIVA: 1.0, ALVO: 1.0, EMPURRAO_DADO: 1.0, REGEN_DO_RIVAL: 1.0, FORCA_PERDENDO: 1.0, PRIMEIRO_ATAQUE: 1.0,
	VELOCIDADE: 1.0, VELOCIDADE_NA_BORDA: 1.0, EMPURRAO_CARREGADO: 1.0, CONTRA_TARDE: 1.0, SORTEIO: 0.0, ATORDOAMENTO: 1.0,
	TONTURA_NO_COMECO: 1.0, FEITO_TORCIDA: 1.0, FOLEGO_MAXIMO: 1.0, PARA_NA_BORDA: 0.0, GARRA_INICIAL: 0.0,
	MOVIMENTO_NA_CARGA: 0.0, FIRME_NO_CENTRO: 1.0, COPIA_DO_RIVAL: 0.0, TONTURA_NA_BORDA: 1.0, ESQUIVA_APRENDE: 0.0,
	OVO_AZUL: 0.0,
}
const DERROTAS_QUE_CONTAM: int = 3
## Janela, depois de uma bicada que acertou, em que a proxima conta como "em sequencia".
const JANELA_DA_SEQUENCIA: float = 0.6
## Distancia (px do plano) em que a pompa do Sultan atrapalha a respiracao do rival.
const RAIO_DA_POMPA: float = 60.0

## raca -> {nome, texto, mods (Conexao 2), reforco (Conexao 4)}
const TABELA: Dictionary = {
	"Índio Combatente": {
		"nome": "Teimosia", "texto": "Mais forte a cada derrota.",
		"mods": {FORCA_POR_DERROTA: 0.04}, "reforco": {FORCA_POR_DERROTA: 0.06},
	},
	"Canela-Preta": {
		"nome": "Sol do Sertão", "texto": "Recupera fôlego mais rápido na segunda metade da luta.",
		"mods": {REGEN_SEGUNDA_METADE: 1.3}, "reforco": {REGEN_SEGUNDA_METADE: 1.35},
	},
	"Rhode Island Red": {
		"nome": "Não cansa", "texto": "A bicada custa menos fôlego.",
		"mods": {CUSTO_BICADA: 0.75}, "reforco": {CUSTO_BICADA: 0.6},
	},
	"Plymouth Rock": {
		"nome": "Listras", "texto": "O rival vê o aviso do seu golpe mais tarde.",
		"mods": {AVISO_ATRASADO: 0.1}, "reforco": {AVISO_ATRASADO: 0.32},
	},
	"Leghorn": {
		"nome": "Linha de produção", "texto": "Bicadas em sequência saem mais rápido.",
		"mods": {PREPARO_EM_SEQUENCIA: 0.75}, "reforco": {PREPARO_EM_SEQUENCIA: 0.6},
	},
	"Brahma": {
		"nome": "Rei das aves", "texto": "É empurrado menos.",
		"mods": {EMPURRAO_RECEBIDO: 0.88}, "reforco": {EMPURRAO_RECEBIDO: 0.86},
	},
	"Índio Gigante": {
		"nome": "Vale ouro", "texto": "Corpo maior: ocupa mais ringue e alcança mais longe.",
		"mods": {PORTE: 1.08}, "reforco": {PORTE: 1.12},
	},
	"Shamo": {
		"nome": "Postura", "texto": "Parado, o primeiro golpe não o empurra.",
		"mods": {POSTURA: 0.0}, "reforco": {POSTURA: 12.0},
	},
	"Asil": {
		"nome": "Canto cortado", "texto": "Acertar o rival que prepara ou carrega um golpe deixa mais tonto.",
		"mods": {CORTA_A_CARGA: 1.4}, "reforco": {CORTA_A_CARGA: 1.5},
	},
	"American Game": {
		"nome": "Chão de academia", "texto": "Recupera fôlego mais rápido.",
		"mods": {REGEN: 1.08}, "reforco": {REGEN: 1.12},
	},
	"Polonesa": {
		"nome": "Franja", "texto": "O rival perde a mira quando ela esquiva.",
		"mods": {ESQUIVA_OCULTA: 0.25}, "reforco": {ESQUIVA_OCULTA: 0.4},
	},
	"Silkie": {
		"nome": "Pelúcia", "texto": "O primeiro golpe da luta quase não soma tontura.",
		"mods": {PRIMEIRO_GOLPE: 0.3}, "reforco": {PRIMEIRO_GOLPE: 0.1},
	},
	"Frizzle": {
		"nome": "Arrepio", "texto": "Quem bate nele também é empurrado um pouco.",
		"mods": {ARREPIO: 0.25}, "reforco": {ARREPIO: 0.36},
	},
	"Peloco": {
		"nome": "Orgulho", "texto": "Cada golpe levado enche mais a Garra.",
		"mods": {GARRA_AO_APANHAR: 2.8}, "reforco": {GARRA_AO_APANHAR: 3.4},
	},
	"Modern Game": {
		"nome": "Passarela", "texto": "A esquiva custa menos fôlego.",
		"mods": {CUSTO_ESQUIVA: 0.7}, "reforco": {CUSTO_ESQUIVA: 0.55},
	},
	"Serama": {
		"nome": "Peito estufado", "texto": "Alvo pequeno: o golpe do rival alcança menos.",
		"mods": {ALVO: 0.65}, "reforco": {ALVO: 0.5},
	},
	"Cochin": {
		"nome": "Pastel de vento", "texto": "É empurrado mais fácil, mas empurra mais forte.",
		"mods": {EMPURRAO_RECEBIDO: 1.1, EMPURRAO_DADO: 1.1}, "reforco": {EMPURRAO_RECEBIDO: 1.08, EMPURRAO_DADO: 1.14},
	},
	"Sultan": {
		"nome": "Edição limitada", "texto": "Perto dele, o rival recupera o fôlego mais devagar.",
		"mods": {REGEN_DO_RIVAL: 0.9}, "reforco": {REGEN_DO_RIVAL: 0.85},
	},
	"Sussex": {
		"nome": "Festa cancelada", "texto": "Empurra mais forte quando está mais tonto que o rival.",
		"mods": {FORCA_PERDENDO: 1.12}, "reforco": {FORCA_PERDENDO: 1.18},
	},
	"Old English Game": {
		"nome": "Fidalgo", "texto": "O primeiro golpe que acerta é bem mais forte.",
		"mods": {PRIMEIRO_ATAQUE: 1.6}, "reforco": {PRIMEIRO_ATAQUE: 1.9},
	},
	"Gigante Negro de Jersey": {
		"nome": "Colo", "texto": "Quem encosta nele anda mais devagar.",
		"mods": {LENTIDAO_DO_RIVAL: 0.82}, "reforco": {LENTIDAO_DO_RIVAL: 0.75},
	},
	"Barbuda": {
		"nome": "Barba de Mestre", "texto": "Vê antes o golpe carregado do rival.",
		"mods": {ANTECIPA_CARREGADO: 0.12}, "reforco": {ANTECIPA_CARREGADO: 0.2},
	},
	"Sumatra": {
		"nome": "Elevador", "texto": "A esquiva dura um pouco mais.",
		"mods": {ESQUIVA_LONGA: 1.25}, "reforco": {ESQUIVA_LONGA: 1.4},
	},
	"Onagadori": {
		"nome": "Tapete", "texto": "A cauda alcança longe, e quem leva o golpe escorrega.",
		"mods": {ALCANCE: 1.03, ESCORREGA: 0.92}, "reforco": {ALCANCE: 1.05, ESCORREGA: 0.9},
	},
	"Ayam Cemani": {
		"nome": "Breu", "texto": "Depois de esquivar, some da vista por um instante.",
		"mods": {BREU: 0.25}, "reforco": {BREU: 0.4},
	},
	"Sweater": {
		"nome": "Suéter da sorte", "texto": "Anda mais rápido perto da borda.",
		"mods": {VELOCIDADE_NA_BORDA: 1.12}, "reforco": {VELOCIDADE_NA_BORDA: 1.16},
	},
	"Hatch": {
		"nome": "Peso no peito", "texto": "O golpe carregado empurra mais.",
		"mods": {EMPURRAO_CARREGADO: 1.14}, "reforco": {EMPURRAO_CARREGADO: 1.22},
	},
	"Kelso": {
		"nome": "Leitura de jogo", "texto": "Depois de 20 s, o contra-ataque empurra mais.",
		"mods": {CONTRA_TARDE: 1.3}, "reforco": {CONTRA_TARDE: 1.45},
	},
	"Albany": {
		"nome": "Árvore confusa", "texto": "A cada luta, um atributo sorteado fica melhor.",
		"mods": {SORTEIO: 0.08}, "reforco": {SORTEIO: 0.12},
	},
	"Roundhead": {
		"nome": "Cabeça dura", "texto": "Fica atordoado por menos tempo.",
		"mods": {ATORDOAMENTO: 0.75}, "reforco": {ATORDOAMENTO: 0.65},
	},
	"Orpington": {
		"nome": "Galo de feira", "texto": "No começo da luta, fica tonto mais devagar.",
		"mods": {TONTURA_NO_COMECO: 0.75}, "reforco": {TONTURA_NO_COMECO: 0.65},
	},
	"New Hampshire": {
		"nome": "Abaixo-assinado", "texto": "Ganha a torcida mais fácil.",
		"mods": {FEITO_TORCIDA: 2.0}, "reforco": {FEITO_TORCIDA: 3.0},
	},
	"Australorp": {
		"nome": "364 de 365", "texto": "A barra de fôlego é maior.",
		"mods": {FOLEGO_MAXIMO: 1.15}, "reforco": {FOLEGO_MAXIMO: 1.25},
	},
	"Wyandotte": {
		"nome": "Ainda não acabou", "texto": "Uma vez por luta, para na borda em vez de sair.",
		"mods": {PARA_NA_BORDA: 1.0}, "reforco": {PARA_NA_BORDA: 1.0},
	},
	"Marans": {
		"nome": "Chocolate", "texto": "Começa a luta com a Garra um quarto cheia.",
		"mods": {GARRA_INICIAL: 25.0}, "reforco": {GARRA_INICIAL: 35.0},
	},
	"Malaio": {
		"nome": "Come na mesa", "texto": "A bicada alcança mais longe.",
		"mods": {ALCANCE: 1.1}, "reforco": {ALCANCE: 1.15},
	},
	"Caneludo do Catolé": {
		"nome": "Passada", "texto": "Anda sem perder velocidade enquanto carrega o golpe.",
		"mods": {MOVIMENTO_NA_CARGA: 1.0}, "reforco": {MOVIMENTO_NA_CARGA: 1.15},
	},
	"Cornish": {
		"nome": "Vocação errada", "texto": "Parado no centro, é quase impossível de empurrar.",
		"mods": {FIRME_NO_CENTRO: 0.35}, "reforco": {FIRME_NO_CENTRO: 0.25},
	},
	"Bankiva": {
		"nome": "Avô de todos", "texto": "Usa o Dom de luta do adversário.",
		"mods": {COPIA_DO_RIVAL: 1.0}, "reforco": {COPIA_DO_RIVAL: 1.0},
	},
	"Phoenix": {
		"nome": "Fênix", "texto": "Uma vez por luta, volta da borda com a tontura pela metade.",
		"mods": {PARA_NA_BORDA: 1.0, TONTURA_NA_BORDA: 0.5}, "reforco": {PARA_NA_BORDA: 1.0, TONTURA_NA_BORDA: 0.4},
	},
	"Sebright": {
		"nome": "Citado por Darwin", "texto": "A esquiva melhora a cada esquiva limpa.",
		"mods": {ESQUIVA_APRENDE: 0.1}, "reforco": {ESQUIVA_APRENDE: 0.14},
	},
	"Araucana": {
		"nome": "Ovo azul", "texto": "Cada luta começa com um efeito surpresa pequeno, mostrado antes.",
		"mods": {OVO_AZUL: 0.1}, "reforco": {OVO_AZUL: 0.14},
	},
	"Ameraucana": {
		"nome": "Remasterizado", "texto": "Copia o Dom da Araucana e diz que é melhor.",
		"mods": {OVO_AZUL: 0.1}, "reforco": {OVO_AZUL: 0.14},
	},
}


static func tem(raca: String) -> bool:
	return TABELA.has(raca)


static func nome(raca: String) -> String:
	return str((TABELA.get(raca, {}) as Dictionary).get("nome", ""))


static func texto(raca: String) -> String:
	return str((TABELA.get(raca, {}) as Dictionary).get("texto", ""))


## Modificadores em vigor para a raca: os neutros, mais os do Dom quando `ativo` (Conexao 2), trocados pelos do reforco
## quando `reforcado` (Conexao 4). Sempre devolve todas as chaves.
static func modificadores(raca: String, ativo: bool, reforcado: bool = false) -> Dictionary:
	var mods: Dictionary = NEUTROS.duplicate()
	if not ativo or not TABELA.has(raca):
		return mods
	var linha: Dictionary = TABELA[raca]
	mods.merge(linha["mods"] as Dictionary, true)
	if reforcado:
		mods.merge(linha["reforco"] as Dictionary, true)
	return mods


## Dom "Arvore confusa": troca o `SORTEIO` por ganho num atributo (0 forca no golpe, 1 velocidade, 2 resistencia como
## empurrao recebido menor). Muda `mods` no lugar.
static func aplicar_sorteio(mods: Dictionary, atributo: int) -> void:
	var ganho: float = float(mods.get(SORTEIO, 0.0))
	if ganho <= 0.0:
		return
	match posmod(atributo, ATRIBUTOS_DO_SORTEIO):
		0:
			mods[EMPURRAO_DADO] = float(mods[EMPURRAO_DADO]) * (1.0 + ganho)
		1:
			mods[VELOCIDADE] = float(mods[VELOCIDADE]) * (1.0 + ganho)
		2:
			mods[EMPURRAO_RECEBIDO] = float(mods[EMPURRAO_RECEBIDO]) * (1.0 - ganho)


## Dom "Ovo azul": troca o `OVO_AZUL` pelo efeito sorteado (0 empurra mais, 1 corre mais, 2 barra de folego maior).
## Muda `mods` no lugar.
static func aplicar_surpresa(mods: Dictionary, qual: int) -> void:
	var ganho: float = float(mods.get(OVO_AZUL, 0.0))
	if ganho <= 0.0:
		return
	var chave: String = [EMPURRAO_DADO, VELOCIDADE, FOLEGO_MAXIMO][posmod(qual, SURPRESAS.size())]
	mods[chave] = float(mods[chave]) * (1.0 + ganho)


static func texto_da_surpresa(qual: int) -> String:
	return SURPRESAS[posmod(qual, SURPRESAS.size())]


## O Galo desta raca luta com o Dom do adversario.
static func copia_o_rival(raca: String) -> bool:
	return float(modificadores(raca, true)[COPIA_DO_RIVAL]) > 0.0


## Forca com o Dom "Raca": `derrotas` seguidas para o adversario da luta.
static func forca_com_derrotas(forca: int, mods: Dictionary, derrotas: int) -> int:
	var ganho: float = float(mods.get(FORCA_POR_DERROTA, 0.0)) * float(clampi(derrotas, 0, DERROTAS_QUE_CONTAM))
	return roundi(float(forca) * (1.0 + ganho))
