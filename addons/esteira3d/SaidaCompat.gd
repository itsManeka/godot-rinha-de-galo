class_name SaidaCompat
extends RefCounted
## Calibracao do renderer Compatibility (gl_compatibility, WebGL2) para o codigo da faixa do tom. Medida com a sonda de
## cor (LEIAME.md, secao Renderer), no viewport do kit (transparent_bg = true).
##   MAPA_LUZ: a luz (light() atribui DIFFUSE_LIGHT). MAPA_LUZ[k] = byte que sai quando a luz recebe k/255 cru. E a
##     codificacao sRGB do viewport (k = 128 sai 188) com a deformacao dos bytes escuros (k = 1 sai 13).
## A cor do modelo NAO passa por estas curvas: o passe de cor grava so o codigo da faixa (Modelo3D._codigo_da_faixa) e
## o pos-processo pinta a cor na paleta. `entrada_para` acha o k cuja saida e o alvo da faixa (ALVOS_FAIXA). Refazer a
## medida se o Godot mudar.
## O passo de ids e o canvas 2D nao usam estas curvas: saem identidade no Compatibility (ids = identidade em 64..255).

const MAPA_LUZ: PackedInt32Array = [
	0, 13, 22, 28, 34, 38, 42, 46, 50, 53, 56, 59, 61, 64, 66, 69,
	71, 73, 75, 77, 79, 81, 83, 85, 86, 88, 90, 92, 93, 95, 96, 98,
	99, 101, 102, 104, 105, 106, 108, 109, 110, 112, 113, 114, 115, 117, 118, 119,
	120, 121, 122, 124, 125, 126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 136,
	137, 138, 139, 140, 141, 142, 143, 144, 145, 146, 147, 147, 148, 149, 150, 151,
	152, 153, 154, 154, 155, 156, 157, 158, 159, 159, 160, 161, 162, 163, 163, 164,
	165, 166, 167, 167, 168, 169, 170, 170, 171, 172, 173, 173, 174, 175, 175, 176,
	177, 178, 178, 179, 180, 180, 181, 182, 182, 183, 184, 184, 185, 186, 187, 187,
	188, 188, 189, 190, 190, 191, 192, 192, 193, 194, 194, 195, 195, 196, 197, 197,
	198, 199, 199, 200, 200, 201, 202, 202, 203, 203, 204, 205, 205, 206, 206, 207,
	207, 208, 209, 209, 210, 210, 211, 211, 212, 213, 213, 214, 214, 215, 216, 216,
	216, 217, 218, 218, 219, 219, 220, 220, 221, 221, 222, 222, 223, 223, 224, 224,
	225, 225, 226, 226, 227, 228, 228, 229, 229, 230, 230, 231, 231, 232, 232, 233,
	233, 234, 234, 235, 235, 236, 236, 237, 237, 238, 238, 238, 239, 239, 240, 240,
	241, 241, 242, 242, 243, 243, 244, 244, 245, 245, 245, 246, 246, 247, 247, 248,
	248, 249, 249, 250, 250, 251, 251, 251, 252, 252, 253, 253, 254, 254, 255, 255,
]

## Valor de entrada k (0..255) cuja saida na `tabela` e `byte_saida`: o mais proximo; no empate, o menor k.
static func entrada_para(byte_saida: int, tabela: PackedInt32Array) -> int:
	var melhor: int = 0
	var erro_melhor: int = 1000000
	for k: int in tabela.size():
		var erro: int = absi(tabela[k] - byte_saida)
		if erro < erro_melhor:
			erro_melhor = erro
			melhor = k
	return melhor
