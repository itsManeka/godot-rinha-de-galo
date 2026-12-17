# 0002 — Nome provisorio e risco de loja

- **Status:** aceito
- **Data:** 2026-11-29
- **Decisores:** itsManeka + Claude

## Contexto

Rinha de galo e crime no Brasil (Lei 9.605/98, art. 32) e as lojas restringem conteudo de crueldade animal. A Play
Store tambem avalia simulacao de apostas na classificacao (IARC). O dono prefere manter o nome e o tema por ora e
decidir um nome melhor depois.

## Decisao

1. **"Rinha de Galo" e nome provisorio.** O nome final precisa estar decidido **antes do epic de Publicacao**: o
   `applicationId` do Android e a URL do itch.io sao dificeis de trocar depois de publicados.
   Decidido em 2026-12-16: o nome final e "Super Galo Fighter Alpha Zero"; o `applicationId` do Android fica para a
   Publicacao, quando o preset Android existir (hoje so ha o preset `Web`). Ver o adendo abaixo.
2. **Risco de loja aceito ate la.** O epic de Publicacao revisa as politicas da Play Store (violencia contra animais,
   simulacao de jogo de azar) antes de investir no envio.
3. **Aposta so com moeda ganha jogando.** Sem compra com dinheiro real e sem saque, em nenhuma fase (inclusive online),
   para nao ser enquadrada como jogo de azar.
4. Ate a decisao, nada de sangue ou morte: a luta e de empurrao (sumo), com a fantasia absurda que os galos especiais
   ja tem (HellGalo, e-Galo, Galo 3D).

## Consequencias

- **Positivas:** o nome nao trava o desenvolvimento; o risco fica visivel com prazo.
- **Negativas:** renomear depois toca titulo, textos e assets de marca (barato se feito antes da Publicacao).
- **Riscos aceitos:** rejeicao na Play Store se o tema nao for ajustado; o itch.io e menos restritivo.

## Alternativas consideradas

- **Reenquadrar ja como "sumo de galos" esportivo:** reduz o risco cedo, mas o dono quer decidir o nome com calma.

## Adendo 2026-12-16

- **Nome final decidido:** "Super Galo Fighter Alpha Zero". O nome "Rinha de Galo" passa a ser o nome antigo, mantido
  apenas em textos historicos (como este ADR e a analise de origem da jam).
- **Pasta `user://` do desktop:** muda com o nome novo (`app_userdata/Super Galo Fighter Alpha Zero`); o save da
  pasta antiga nao e migrado. Detalhes em `docs/save-usuario.md`.
- **`applicationId` (Android):** definido na etapa de Publicacao, quando o preset Android for criado. Hoje o export
  so tem o preset `Web`; nenhum `applicationId` existe ainda.
- **Itch.io:** a pagina ja usa o nome novo.
- **Risco de loja:** a decisao 2 segue valendo sem mudanca; a revisao de politicas continua na Publicacao.
