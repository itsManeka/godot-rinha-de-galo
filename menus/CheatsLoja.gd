class_name CheatsLoja
extends RefCounted

# Cheat codes da Loja, so em build debug. A flag e injetada (`is_debug`) para ser testavel: `OS.is_debug_build()` nao
# se simula. Em release `aplica` rejeita sem tocar `Dados`.

const MSG_INVALIDO: String = "Código inválido."


static func habilitado(is_debug: bool) -> bool:
	return is_debug


## Os campos de cheat so aparecem se pedidos: `?cheats=1` (web) ou `-- --cheats=1` (nativo).
static func pedido(raw: Variant) -> bool:
	return raw is String and raw == "1"


static func aplica(codigo: String, is_debug: bool) -> String:
	if not habilitado(is_debug):
		return MSG_INVALIDO
	match codigo.to_lower():
		"macacoagiota":
			var valor: float = Balanceamento.padrao().cheat_dinheiro
			Dados.soma_dinheiro(valor)
			return "Adicionou R$ %s." % Formato.dinheiro(valor)
		"anungunrama":
			return _compra_galo("HellGalo")
		"packdogalinho":
			return _compra_galo("e-Galo")
		"cuidadocomacuca":
			return _compra_galo("Galo-sem-cabeça")
		"ourobouros":
			return _compra_galo("Galo 16 Bits")
		"etreal":
			return _compra_galo("Galo 3D")
		"birl!":
			Dados.add_racao()
			return "Comprou ração especial."
		_:
			return MSG_INVALIDO


static func _compra_galo(raca: String) -> String:
	Dados.adiciona_galo(GaloManager.get_galo_por_raca(raca))
	return "Comprou um %s." % raca
