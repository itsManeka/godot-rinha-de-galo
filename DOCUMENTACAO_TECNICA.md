# Documentação Técnica - Rinha de Galo

## Arquitetura do Jogo

### Autoloads (Singletons)
- **Global.gd**: Gerencia estado global das lutas e progresso do campeonato
- **Dados.gd**: Gerencia dados persistentes do jogador (dinheiro, galos, itens)
- **GaloManager**: Fornece instâncias de galos para o jogo

### Sistema de Galos
- **Galo.gd**: Classe base que define atributos e comportamentos dos galos
- Atributos: velocidade_maxima, força, resistência, tamanho
- Galos podem ser normais ou especiais (mais raros e poderosos)
- Ração especial melhora todos os atributos em 10%

### Lógica de Combate
- **Jogador.gd**: Controlador do jogador com input manual
- **Inimigo.gd**: IA com múltiplos comportamentos (buscar, perambular, parado)
- **Ringue.gd**: Gerencia lutas, tempo, apostas e condições de vitória

### Estados de Combate
#### Jogador
- MOVIMENTO: controle normal
- ATAQUE: executando ataque
- ATACADO: sendo empurrado após receber dano

#### Inimigo
- BUSCAR: persegue o jogador
- PERAMBULAR: move-se aleatoriamente
- PARADO: fica imóvel
- ATAQUE: executando ataque
- ATACADO: sendo empurrado após receber dano

### Sistema de Apostas
- Simulação de apostas da plateia baseada no desempenho
- Maior probabilidade de apostar no lutador que está vencendo
- Valores aleatórios entre R$ 2,00 e R$ 20,00

## Fluxo do Jogo

### Menu Principal
1. **Rinha**: Luta normal com aposta fixa de R$ 20,00
2. **Rei dos Galos**: Campeonato contra 5 campeões
3. **Aviário**: Gerenciamento e melhoria de galos
4. **Loja**: Compra de galos e ração

### Tipos de Luta
#### Rinha Normal
- Tempo limite: 60 segundos
- Aposta inicial: R$ 20,00
- Vitória: 25% das apostas totais
- Empate: 10% das apostas totais

#### Rei dos Galos
- Sem tempo limite
- Sem apostas
- Enfrentar 5 campeões sequenciais
- Cada campeão tem um galo especial único

### Condições de Vitória
1. **Empurrar o oponente para fora do ringue**
2. **Tempo esgotado** (apenas rinha normal = empate)

## Balanceamento

### Preços
- Galo Normal: R$ 200,00
- Galo Especial: R$ 500,00
- Ração Especial: R$ 100,00

### Dinheiro Inicial
- R$ 160,00
- Galo inicial: Rhode Island Red

### Códigos de Cheat
- `macacoagiota`: +R$ 500,00
- `anungunrama`: HellGalo
- `packdogalinho`: e-Galo
- `cuidadocomacuca`: Galo-sem-cabeça
- `ourobouros`: Galo 16 Bits
- `etreal`: Galo 3D
- `birl!`: Ração especial

## Estrutura de Arquivos

```
├── Global.gd              # Estado global do jogo
├── Dados.gd               # Dados persistentes do jogador
├── Ringue.gd              # Lógica principal das lutas
├── dados/
│   ├── Galo.gd           # Classe base dos galos
│   ├── GaloManager.gd    # Gerenciador de galos
│   └── GaloManager.tscn  # Cena com instâncias dos galos
├── jogador/
│   ├── Jogador.gd        # Controlador do jogador
│   └── Jogador.tscn      # Cena do jogador
├── inimigo/
│   ├── Inimigo.gd        # IA do inimigo
│   └── Inimigo.tscn      # Cena do inimigo
└── menus/
    ├── MenuIniciar.gd    # Menu principal
    ├── Loja.gd           # Sistema de compras
    ├── Aviario.gd        # Gerenciamento de galos
    └── [outros menus]
```

## Padrões de Código

### Nomenclatura
- **Variáveis**: snake_case
- **Funções**: snake_case
- **Constantes**: UPPER_CASE
- **Classes**: PascalCase

### Comentários
- Comentários de cabeçalho para cada arquivo
- Documentação de função com @param e @return
- Comentários inline para lógica complexa

### Tipagem
- Uso de tipagem estática sempre que possível
- Declaração explícita de tipos de retorno
- Validação de parâmetros de entrada

## Melhorias Implementadas

### Código
1. Adicionada tipagem estática em todas as funções
2. Comentários detalhados em português
3. Separação de responsabilidades
4. Validação de entrada e tratamento de erros
5. Constantes para valores mágicos
6. Melhor estruturação dos enums

### Funcionalidades
1. Sistema de cheats melhorado e centralizado
2. Validações de estado antes de executar ações
3. Mensagens de erro mais informativas
4. Melhor organização da lógica de negócio

### Performance
1. Redução de cálculos desnecessários
2. Otimização da IA do inimigo
3. Melhor gerenciamento de memória com verificações null
