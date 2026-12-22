# Simulação de lutas

Mede o balanceamento sem janela: todas as raças contra todas, IA contra IA, com as regras e a IA do jogo
(`luta/SimuladorLuta.gd`).

```
<godot> --headless --path . -s test/simulacao/simular_lutas.gd -- --lutas=20 --nivel=2 --seed=42
```

| Argumento | Padrão | O que é |
|---|---|---|
| `--lutas=N` | 20 | Lutas por confronto (66 confrontos) |
| `--nivel=N` | 2 | Nível da IA dos dois lados (1 a 5) |
| `--seed=N` | 42 | Semente; a mesma semente dá o mesmo resultado |
| `--json=user://arquivo.json` | — | Grava o resumo por raça |

Saída: por raça, vitórias %, empates % e duração média; no total, empates %, lutas em que o perdedor saiu sozinho
(andando, esquivando ou no próprio golpe) e duração média, mínima e máxima.

Alvos de referência (2026-12-22): duração média entre 20 e 35 s, empate abaixo de 5%, saída sozinho abaixo de 2%.
Medido nessa data, nível 3: 29,6 s, 0,5% de empate, 0% de saída sozinho. As raças ainda não estão equilibradas entre
si (Galo-sem-cabeça acima de 90%, Asil abaixo de 25%): os atributos vêm do protótipo e o ajuste é do epic de economia.
