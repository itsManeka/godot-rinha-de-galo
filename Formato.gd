class_name Formato
extends RefCounted

# Formatacao de exibicao. So texto para a tela: `Dados`, o save e a economia seguem em float.

# Dinheiro com 2 casas e virgula decimal, sem separador de milhar (160.0 -> "160,00").
static func dinheiro(valor: float) -> String:
	return ("%.2f" % valor).replace(".", ",")
