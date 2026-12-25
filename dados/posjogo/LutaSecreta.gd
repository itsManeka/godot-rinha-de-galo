class_name LutaSecreta
extends RefCounted

## A luta secreta: o Prata no auge, aberta pelas 12 reliquias depois do fim da historia. Vence-la poe o Fantasma
## Prateado no plantel (sem ovo: ele nunca volta ao ovo).

const RACA: String = "Fantasma Prateado"
const NOME_DO_GALO: String = "Prata"
const FALAS_ANTES: PackedStringArray = [
	"DONA LENORA: Doze relíquias. Ninguém juntou. Nem eu quis juntar.",
	"DONA LENORA: O Prata desceu do poleiro. No auge, como na primeira noite.",
	"GALO: CÓ.",
	"DONA LENORA: Ele quer saber se você aguenta. Mostre.",
]
const FALAS_DEPOIS: PackedStringArray = [
	"DONA LENORA: Ele nunca escolheu ninguém depois de mim.",
	"DONA LENORA: Leve o Prata. Ele não volta ao ovo. Fica.",
]


static func luta() -> LutaPosJogo:
	var nova: LutaPosJogo = LutaPosJogo.new()
	nova.id = "secreta_prata"
	nova.modo = LutaPosJogo.MODO_SECRETA
	nova.chave = "prata"
	nova.adversario = "Dona Lenora"
	nova.nome_curto = "O Prata"
	nova.raca = RACA
	nova.nivel_ia = 3
	nova.cache = 500.0
	nova.chefe = true
	nova.truque = "fantasma_auge"
	nova.truque_nome = "O auge"
	nova.aviso = "O PRATA NO AUGE!"
	nova.dica = "Ele fica sólido por pouco tempo. Esquive, puna e não desperdice fôlego."
	nova.ringue = "terreiro"
	nova.regra_ringue = "mato"
	nova.fundo = "granja_noite"
	nova.rival_com_dom = true
	nova.rival_com_canto = true
	nova.fator_forca = 1.04
	nova.fator_velocidade = 1.0
	nova.fator_resistencia = 1.04
	nova.falas_antes = FALAS_ANTES.duplicate()
	nova.falas_depois = FALAS_DEPOIS.duplicate()
	return nova
