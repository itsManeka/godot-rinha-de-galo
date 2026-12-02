# ADRs — Rinha de Galo

Uma decisao por arquivo (`NNNN-titulo.md`), com contexto, decisao, consequencias e alternativas.

| ADR | Decisao | Status |
|---|---|---|
| [0001](0001-migrar-para-godot-4.md) | Migrar de Godot 3 para Godot 4.7.2 a partir do commit da jam | aceito |
| [0002](0002-nome-provisorio-e-risco-de-loja.md) | Nome "Rinha de Galo" provisorio; risco de loja aceito ate a Publicacao | aceito |
| [0003](0003-escopo-do-multiplayer.md) | Multiplayer = versus local + online assincrono; sem tempo real | aceito |
| [0004](0004-oraculo-de-jogo-em-3-camadas.md) | Gate de "pronto" em 3 camadas (GUT, smoke/bot, dono joga) | aceito |
| [0005](0005-eventos-por-atualizacao-como-dados.md) | Eventos por atualizacao como pacotes de dados | aceito |
| [0006](0006-orientacao-e-resolucao-logica.md) | Paisagem, 320x180 logicos em escala inteira (x2 no celular); UI independente do mundo | aceito; decisao 2 emendada pelo 0008 (mundo 3D em `SubViewport` proprio) |
| [0007](0007-esquema-de-toque-da-luta.md) | Toque da luta: stick flutuante/fixo alternavel, ataque a direita, espelho para canhoto | aceito; aparencia emendada pelo 0008 (comportamento mantido) |
| [0008](0008-direcao-visual-3d-low-poly.md) | Jogo inteiro em 3D low-poly pintado a mao, num estilo so; menus e HUD como cena 3D | aceito; excecao dos controles de toque (adendo) |
| [0009](0009-rota-de-modelagem-3d-e-licenca.md) | Rota image-to-3D + Blender batch; licenca dos insumos de IA e risco da textura aceito ate monetizar | aceito |
