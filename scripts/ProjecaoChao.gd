class_name ProjecaoChao
extends RefCounted

# Projecao do chao (f685 T4). Modulo puro, sem no. A elipse do chao e desenhada com o eixo vertical
# multiplicado por sin(angulo da camera); a fisica segue no plano. Unica constante do angulo no jogo.
# O mesmo valor alimenta o pitch do kit esteira3d e a arte do ringue (gerada a 50 graus).

const ANGULO_CAMERA_GRAUS: float = 50.0
const CENTRO: Vector2 = Vector2(160, 88)


static func fator_vertical() -> float:
	return sin(deg_to_rad(ANGULO_CAMERA_GRAUS))


static func plano_para_tela(ponto: Vector2) -> Vector2:
	return CENTRO + (ponto - CENTRO) * Vector2(1.0, fator_vertical())


static func tela_para_plano(ponto: Vector2) -> Vector2:
	return CENTRO + (ponto - CENTRO) * Vector2(1.0, 1.0 / fator_vertical())
