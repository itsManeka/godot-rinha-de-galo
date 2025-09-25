
# 🐓 Rinha de Galo

[![Godot Engine](https://img.shields.io/badge/Godot-3.x-blue.svg)](https://godotengine.org/)
[![Game Jam](https://img.shields.io/badge/Game%20Jam-JamSecreto-green.svg)](https://itch.io/jam/1jam-secreto/rate/867089)

> Um jogo de luta de galos desenvolvido em Godot onde você deve ganhar dinheiro nas rinhas e derrotar os 5 campeões para se tornar o Rei dos Galos.

## 📖 Sobre o Jogo

Rinha de Galo é um jogo de ação 2D em pixel art onde você controla galos em combates épicos. Gerencie seu dinheiro, compre novos galos, melhore seus atributos e enfrente desafios cada vez maiores até se tornar o lendário Rei dos Galos!

## 🎮 Como Jogar

### Controles
- **⬅️➡️⬆️⬇️ Setas direcionais**: Mover o galo
- **⎵ Espaço**: Atacar
- **🎯 Objetivo**: Ganhe lutas para acumular dinheiro e comprar galos mais fortes

## 🏆 Modos de Jogo

### 🥊 Rinha Normal
- 💰 Aposte R$ 20,00 para participar
- 🎲 Lute contra um galo aleatório
- 🏅 Ganhe 25% das apostas se vencer
- 🤝 Ganhe 10% das apostas em caso de empate

### 👑 Rei dos Galos
- ⚔️ Derrote 5 campeões consecutivos
- ⭐ Cada campeão possui um galo especial único
- 🎯 **Campeões**: Wendel, Viniboy, Wilk, Maneka e Laerte

## 🐓 Sistema de Galos

### 📊 Atributos dos Galos
- **⚡ Velocidade Máxima**: Determina quão rápido o galo se move
- **💪 Força**: Determina o dano causado nos ataques
- **🛡️ Resistência**: Reduz o dano recebido dos ataques
- **📏 Tamanho**: Afeta o tamanho visual do galo

### 🏪 Tipos de Galos
- **🐔 Galos Normais**: Podem ser comprados por R$ 200,00
- **✨ Galos Especiais**: Podem ser comprados por R$ 500,00 e possuem atributos superiores

### 🌾 Ração Especial
- 💰 Compre ração por R$ 100,00
- 📈 Use para melhorar os atributos de seus galos em 10%

## 🔧 Cheats (Códigos Secretos)

| Código | Efeito |
|--------|--------|
| `macacoagiota` | 💰 Adiciona R$ 500,00 |
| `anungunrama` | 🔥 Ganha um HellGalo |
| `packdogalinho` | ⚡ Ganha um e-Galo |
| `cuidadocomacuca` | 💀 Ganha um Galo-sem-cabeça |
| `ourobouros` | 🎮 Ganha um Galo 16 Bits |
| `etreal` | 🌟 Ganha um Galo 3D |
| `birl!` | 🌾 Ganha uma ração especial |

## 🛠️ Tecnologia

| Tecnologia | Versão | Descrição |
|------------|--------|-----------|
| **🎮 Engine** | Godot 3.x | Motor de jogo principal |
| **📝 Linguagem** | GDScript | Linguagem de script nativa do Godot |
| **🎨 Arte** | Pixel Art | Resolução 320x180 para estilo retrô |
| **🖥️ Plataforma** | Desktop | Windows, Linux, macOS |

## ℹ️ Informações Adicionais

- 📱 **Dispositivos móveis**: Não foi adaptado para mobile
- 🎪 **Game Jam**: Desenvolvido para a [#JamSecreto](https://itch.io/jam/1jam-secreto/rate/867089) da [@Jamtastic](https://twitter.com/jamtasticgd)
- 🎯 **Gênero**: Ação, Luta, Gerenciamento de Recursos

## 📁 Estrutura do Projeto
```
📦 godot-rinha-de-galo
├── 🎨 assets/                 # Sprites e recursos visuais
│   ├── 🐓 galos/             # Sprites dos galos
│   └── 🎵 fontes/            # Fontes do jogo
├── 📊 dados/                  # Sistema de dados dos galos
│   ├── Galo.gd              # Classe base dos galos
│   └── GaloManager.gd       # Gerenciador de galos
├── 🤖 inimigo/               # Lógica da IA inimiga
├── 🎮 jogador/               # Lógica do jogador
├── 🖼️ menus/                 # Interfaces e menus do jogo
├── 🌍 Global.gd              # Gerenciador global de estados
├── 💾 Dados.gd               # Gerenciador de dados persistentes
├── 🥊 Ringue.gd              # Lógica principal das lutas
└── 📋 project.godot          # Arquivo de projeto do Godot
```

## 🚀 Como Executar

### Pré-requisitos
- [Godot Engine 3.x](https://godotengine.org/download)

### Passos
1. **Clone o repositório**
   ```bash
   git clone https://github.com/itsManeka/godot-rinha-de-galo.git
   cd godot-rinha-de-galo
   ```

2. **Abra no Godot**
   - Abra o Godot Engine
   - Clique em "Import"
   - Navegue até a pasta do projeto
   - Selecione o arquivo `project.godot`
   - Clique em "Import & Edit"

3. **Execute o jogo**
   - Pressione `F5` ou clique no botão "Play"
   - Selecione a cena principal se solicitado

## 🤝 Contribuição

Contribuições são bem-vindas! Sinta-se à vontade para:

1. 🍴 Fazer um Fork do projeto
2. 🌟 Criar uma branch para sua feature (`git checkout -b feature/MinhaFeature`)
3. ✅ Commit suas mudanças (`git commit -m 'Adiciona MinhaFeature'`)
4. 📤 Push para a branch (`git push origin feature/MinhaFeature`)
5. 🔄 Abrir um Pull Request

## 👤 Autor
**Emanuel Ozorio**
- GitHub: [@itsManeka](https://github.com/itsManeka)
- Email: [emanuel.ozoriodias@gmail.com](mailto:emanuel.ozoriodias@gmail.com)

Desenvolvido com ❤️ para a **#JamSecreto** da [@Jamtastic](https://twitter.com/jamtasticgd)

---

⭐ Se você gostou do projeto, não se esqueça de dar uma estrela!