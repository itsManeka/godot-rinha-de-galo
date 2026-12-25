extends RefCounted

class_name PagamentoLuta

## Quanto a luta paga ao jogador. O jogador nunca aposta (ADR 0013): vitoria paga cache fixo mais a gorjeta da torcida,
## que e uma fracao do pote que a plateia apostou entre si, maior quanto mais estilo a luta teve
## (`RegrasLuta.fracao_gorjeta`). Empate paga so o cache de empate; derrota nao paga.


## Detalhe do pagamento da luta de rua: {cache, gorjeta, total}. `pote` = total apostado pela plateia.
static func luta_de_rua(resultado: Variant, pote: float, feitos: Dictionary, balanceamento: Balanceamento) -> Dictionary:
	var cache: float = 0.0
	var gorjeta: float = 0.0
	if resultado == Global.resultado.GANHOU:
		var com_vitoria: Dictionary = feitos.duplicate()
		com_vitoria["vitoria"] = true
		cache = balanceamento.cache_vitoria
		gorjeta = pote * RegrasLuta.fracao_gorjeta(com_vitoria, balanceamento)
	elif resultado == Global.resultado.EMPATE:
		cache = balanceamento.cache_empate
	return {"cache": cache, "gorjeta": gorjeta, "total": cache + gorjeta}


## Feitos de estilo que a torcida premiou, em texto curto para a tela de resultado (vazio sem vitoria).
static func feitos_em_texto(feitos: Dictionary, balanceamento: Balanceamento) -> PackedStringArray:
	var lista: PackedStringArray = []
	if not bool(feitos.get("vitoria", false)):
		return lista
	if float(feitos.get("duracao", INF)) <= balanceamento.tempo_vitoria_rapida:
		lista.append("vitória relâmpago")
	if bool(feitos.get("virada", false)):
		lista.append("virada")
	if bool(feitos.get("saiu_do_ringue", false)):
		lista.append("saída do ringue")
	if bool(feitos.get("pela_trena", false)):
		lista.append("pela trena")
	if int(feitos.get("pesados", 0)) > 0:
		lista.append("%d golpe(s) carregado(s)" % int(feitos.get("pesados", 0)))
	if int(feitos.get("esquivas", 0)) > 0:
		lista.append("%d esquiva(s)" % int(feitos.get("esquivas", 0)))
	return lista


static func rei_dos_galos(balanceamento: Balanceamento) -> float:
	return balanceamento.premio_rei_dos_galos
