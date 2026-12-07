class_name Formato
extends RefCounted

# Formatacao de exibicao. So texto para a tela: `Dados`, o save e a economia seguem em float.

# Dinheiro com 2 casas e virgula decimal, sem separador de milhar (160.0 -> "160,00").
static func dinheiro(valor: float) -> String:
	return ("%.2f" % valor).replace(".", ",")


# Numero com virgula decimal e ao menos 1 casa, sem arredondar (0.8 -> "0,8", 1.0 -> "1,0"); atributo do galo na ficha.
static func decimal(valor: float) -> String:
	return str(valor).replace(".", ",")
