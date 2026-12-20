# 0012 — Controles de toque e pausa visiveis desde a abertura da luta em dispositivo de toque

- **Status:** aceito
- **Data:** 2026-12-20
- **Decisores:** dono do projeto
- **Supera em parte:** [ADR 0007](0007-esquema-de-toque-da-luta.md) (decisao 9, Visibilidade)

## Contexto

A decisao 9 do ADR 0007 escondia os controles e o botao de pausa ate o primeiro toque real: o jogador de celular abria a
luta sem ver onde tocar. O dono revisou a decisao no refino visual geral e pediu os controles visiveis desde o inicio.
`DisplayServer.is_touchscreen_available()` sozinho nao serve para decidir: com `emulate_touch_from_mouse` ligado
(`project.godot`) o motor responde `true` no desktop, e o computador ganharia controles.

## Decisao

1. Em dispositivo de toque, os controles (stick, ataque) e o botao de pausa ficam visiveis desde a abertura da luta, antes
   do primeiro toque. Dispositivo de toque = web com `navigator.maxTouchPoints > 0`; nativo mobile com
   `DisplayServer.is_touchscreen_available()`.
2. A flag de debug (`?toque=1` na web, `-- --toque` no nativo, so build debug) continua mostrando os controles em qualquer
   maquina.
3. Teclado e controle fisico em desktop sem tela de toque continuam sem controles. O toque real visto numa luta
   (o emulado pelo mouse nao conta) segue revelando os controles para o aparelho que nao se declara de toque.
4. Filtro de textura dos controles: `NEAREST` (arte pixel do projeto), no lugar de `LINEAR_WITH_MIPMAPS`. A medida no
   aparelho fica para a feature de medicao em dispositivo.

O restante do ADR 0007 (decisoes 1 a 8) nao muda.

## Consequencias

- **Positivas:** o jogador de celular ve onde tocar e como pausar desde o primeiro frame.
- **Negativas / trade-offs:** notebook com tela de toque tambem mostra os controles com opacidade padrao.
- **Riscos aceitos:** `navigator.maxTouchPoints` pode ser `> 0` em navegador de desktop com tela de toque.

## Alternativas consideradas

- **Manter o 0007 §9 (so apos o primeiro toque):** o jogador nao descobre os controles.
- **Usar so `is_touchscreen_available()`:** verdadeiro no desktop pelo mouse emulado.
