# ADRs — Super Galo Fighter Alpha Zero

Uma decisao por arquivo (`NNNN-titulo.md`), com contexto, decisao, consequencias e alternativas.

| ADR | Decisao | Status |
|---|---|---|
| [0001](0001-migrar-para-godot-4.md) | Migrar de Godot 3 para Godot 4.7.2 a partir do commit da jam | aceito |
| [0002](0002-nome-provisorio-e-risco-de-loja.md) | Nome final "Super Galo Fighter Alpha Zero" (antes "Rinha de Galo", provisorio; adendo de 2026-12-16); risco de loja aceito ate a Publicacao | aceito |
| [0003](0003-escopo-do-multiplayer.md) | Multiplayer = versus local + online assincrono; sem tempo real | aceito |
| [0004](0004-oraculo-de-jogo-em-3-camadas.md) | Gate de "pronto" em 3 camadas (GUT, smoke/bot, dono joga) | aceito |
| [0005](0005-eventos-por-atualizacao-como-dados.md) | Eventos por atualizacao como pacotes de dados | aceito |
| [0006](0006-orientacao-e-resolucao-logica.md) | Paisagem, 320x180 logicos em escala inteira (x2 no celular); UI independente do mundo | aceito; parcialmente superado pelo 0011 (decisoes 2 e 4 e adendos de HiDPI, 3D e pixel art) |
| [0007](0007-esquema-de-toque-da-luta.md) | Toque da luta: stick flutuante/fixo alternavel, ataque a direita, espelho para canhoto | aceito; controles semitransparentes por codigo (adendo do 0008, mantido pelo 0010); decisao 9 (visibilidade) superada pelo 0012 |
| [0008](0008-direcao-visual-3d-low-poly.md) | Jogo inteiro em 3D low-poly pintado a mao, num estilo so; menus e HUD como cena 3D | superado pelo 0010 (ficam: um estilo so, piso de FPS, adendo dos controles) |
| [0009](0009-rota-de-modelagem-3d-e-licenca.md) | Rota image-to-3D + Blender batch; licenca dos insumos de IA e risco da textura aceito ate monetizar | superado pelo 0010 |
| [0010](0010-direcao-visual-toon-pixel-da-esteira.md) | Jogo inteiro em pixel art de traco limpo; galos da luta = modelo 3D da esteira de sprites desenhado como sprite; toda arte nasce de spec | aceito |
| [0011](0011-resolucao-logica-480x270-e-mundo-em-subviewport.md) | Resolucao logica 480x270, mundo 3D em `SubViewport` e UI em fator inteiro; plateia refeita; alvos, margens e separacao em runtime | aceito |
| [0012](0012-controles-de-toque-visiveis-desde-a-abertura-da-luta.md) | Controles de toque e pausa visiveis desde a abertura da luta em dispositivo de toque; filtro NEAREST; supera a decisao 9 do 0007 | aceito |
| [0013](0013-campanha-como-espinha-e-granja-como-base.md) | Campanha como modo principal e granja como base; o jogador nunca aposta; fantasia de esporte | proposto |
