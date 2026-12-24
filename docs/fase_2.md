# Fase 2 — Metodologia

**Status:** entregue em 22/12/2026, aguardando aprovação. O documento principal é
`docs/metodologia.md`. Os números do piloto estão em `docs/metodologia_piloto.md`, gerado por
código, e em `outputs/tabelas/m2_*.csv`.

## 1. O que foi feito
- Registrei as respostas de 22/12/2026: D13 = opção (b), com as fontes SIDRA 4709 e 10301; COREDE
  e RM aceitos; Fase 2 aprovada.
- `scripts/05_metodologia_piloto.R` (cerca de 7 min) produz:
  - as tabelas de fluxo do universo principal e do secundário;
  - o piloto de incerteza do Gini do RS em 4 métodos (3 desenhos linearizados e o bootstrap de
    Rao-Wu, com R = 200 e semente 20220731);
  - a precisão do Gini nos 497 municípios e nas 1.065 APs, com e sem fpc;
  - o Gini por cor ou raça, sexo e situação no estado;
  - o tamanho das células município × grupo.
- Escrevi `docs/metodologia.md`: medidas, universo, exclusões, versões de robustez, indicadores,
  zeros e negativos, desenho de variância, recortes, critérios de divulgação e precisão, sementes e
  uma tabela com 11 pontos de divergência.

## 2. Principais achados
- Universo principal: 1.388.687 registros, 541.173 domicílios e 10.814.575 pessoas. Zeros: 28.597
  registros, 240.438 pessoas.
- Medida secundária: 617.246 ocupados de 16 a 64 anos com P1080. Os ocupados sem P1080 com P1070 em
  branco (5.780) são exatamente os trabalhadores não remunerados (P0990 = 9), um achado empírico.
  Ninguém tem P1080 = 0.
- Variância: ignorar o domicílio como conglomerado subestima o EP em cerca de 30%. A fpc reduz o EP
  municipal em cerca de 18% (razão mediana 0,82). O bootstrap dá um EP cerca de 15% maior que a
  linearização sem fpc.
- Precisão: com o desenho D3, a semiamplitude do IC 95% do Gini municipal vai até 0,075, e todos os
  municípios são publicáveis (23 "com cautela"). Nas APs, 82 ficam "com cautela" e 6 seriam
  suprimidas.
- Recortes municipais por cor ou raça: a categoria preta tem menos de 50 pessoas em 272 dos 497
  municípios. Daí a proposta de agregar preta e parda.

## 3. Decisões (todas propostas; ver `decisoes.md`)
D14 medida secundária · D15 desenho de variância · D16 divulgação e precisão · D17 semente ·
D18 recortes · D19 indicadores, zeros e quantis · D20 versões de robustez.

## 4. Pendências
- A aprovação das decisões D14 a D20, sobretudo dos itens marcados com [DIVERGE].
- Fase 5: baixar a SIDRA 4709 por município do RS, porque os arquivos arquivados só têm UFs.
- Não foi possível verificar o método de variância oficial do IBGE nem o desenho de seleção. O
  desenho D3 é uma aproximação declarada.

## 5. Como reproduzir
```bash
Rscript -e "source('scripts/05_metodologia_piloto.R', encoding = 'UTF-8')"   # ~7 min
```
