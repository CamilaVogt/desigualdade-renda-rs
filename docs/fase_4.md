# Fase 4 — Análises (entregue em 22/12/2026)

Os números abaixo foram copiados de `docs/resultados_fase4.md` e `outputs/tabelas/r4_evidencias_achados.csv`, ambos gerados
por `scripts/14_relatorio_fase4.R` a partir das tabelas salvas. No site, todos virão de inline R.

## O que foi feito

| Script | Conteúdo | Saídas principais | Tempo |
|---|---|---|---|
| `07_base_analitica.R` | Base analítica: universos, recortes, territórios, marcas de imputação, trabalho | `data/processed/base_analitica_43.parquet` (não publicar) | 19 s |
| `08_estimativas_rs.R` | 12 partições × 10 indicadores; Lorenz; decomposição do Theil (11 partições); EPs | `r4_estimativas_rs.csv`, `r4_lorenz_rs.csv`, `r4_decomposicao_theil*.csv`, `r4_theil_l_atk1_rs.csv` | 31 min |
| `09_municipios_ap.R` | 497 municípios (Gini com EP e fpc), município × cor, 1.065 APs, correlações | `r4_municipios.csv`, `r4_municipios_cor.csv`, `r4_ap.csv`, `r4_correlacoes_municipais.csv` | 0,3 min |
| `10_trabalho.R` | Medida secundária D14 (ocupados 14+) e robustez | `r4_trabalho_*.csv` | 25 min |
| `11_sensibilidade.R` | R1 a R6 no estado e nos municípios | `r4_sensibilidade_*.csv` | — |
| `12_contexto_nacional.R` | 27 UFs e Brasil no universo D10, com EP; regressão contra a análise nacional | `r4_uf_d10.csv`, `r4_brasil_d10.csv`, `r4_chk_uf_nacional.csv` | 6,7 min |
| `13_figuras.R` | 13 figuras PNG + texto alternativo | `outputs/figuras/` | — |
| `14_relatorio_fase4.R` | Relatório e tabela de evidências | `docs/resultados_fase4.md`, `r4_evidencias_achados.csv` | — |

Função nova no pacote: `ep_gini_linearizado()`. É uma linearização própria do Gini (estratos e conglomerados, sem fpc).
- Foi testada contra o `convey::svygini()` (184 testes passam).
- Nos dados do RS, o EP é 0,0013743 contra 0,0013746 do `convey`.
- Foi necessária porque o `convey` não terminou o Brasil (21,4 milhões de registros) em mais de 80 minutos (D23).

## Panorama (RS, 2022)

- Gini 0,484 [0,482; 0,487].
- Os 10% mais ricos ficam com 37,8% da renda; os 40% mais pobres, com 12,9%.
- S80/S20 13,6; Palma 2,92.
- Média R$ 2.044; mediana R$ 1.333.
- Brasil (mesmo universo): 0,542 [0,540; 0,543].
- Regressão com a análise nacional anterior: 27 de 27 UFs idênticas.

## 5 achados robustos

1. **O Gini do RS é cerca de 0,48 e quase não muda com as escolhas de método.**
   - IC [0,482; 0,487].
   - Entre as 8 versões (zeros, definição do morador, topo, improvisados, imputação), a amplitude é 0,012.
2. **O RS está entre as UFs menos desiguais.**
   - Só SC tem Gini estatisticamente menor.
   - Os ICs se sobrepõem com PR, RO e MT.
   - O Gini do RS fica 0,057 abaixo do Brasil.
3. **A escolaridade é, de longe, a dimensão que mais separa rendas.**
   - Responde por 22,2% [21,6%; 22,8%] do Theil-T entre grupos (23,9% no Theil-L).
   - A segunda dimensão são os 497 municípios, com 7,3%.
   - Cor responde por 3,3%, COREDEs por 2,7% e sexo por 0,03%.
   - A renda média de quem tem superior completo é 3,02 vezes a de quem não tem fundamental completo.
4. **Há um hiato racial claro e estável.**
   - A renda per capita média de brancos é 1,58 vez a de pretos e pardos (EP 0,008).
   - No trabalho, pretos e pardos ganham 0,67 do que ganham os brancos.
5. **A maioria dos municípios é menos desigual que o estado como um todo.**
   - Pelo IC 95%, 361 de 497 municípios estão abaixo do Gini estadual e só 16 acima.
   - Pela estimativa pontual, de 445 a 452 municípios ficam abaixo em todas as versões de sensibilidade.
   - Grande parte da desigualdade estadual vem da diferença entre municípios e dentro dos maiores (Porto Alegre: 0,566).

Achado complementar, também robusto: o hiato por sexo **some** na renda domiciliar per capita.
- A razão de médias é 1,03 e a parcela entre sexos é de 0,03%, porque homens e mulheres dividem domicílios.
- No rendimento do trabalho o hiato aparece: mulheres ganham 0,77 do que ganham os homens.
- A mensagem para o site é que a medida importa.

## 3 achados frágeis

1. **O ranking dos municípios mais desiguais.**
   - Exceto Porto Alegre, os primeiros colocados são municípios pequenos com IC largo (por exemplo, Água Santa [0,510; 0,596]).
   - Sem os 0,1% de maior renda (R4a), só 6 dos 10 primeiros se mantêm; sem domicílios imputados (R6), 7.
   - Sem renda zero (R1), o Gini municipal muda até 0,115, e 39 municípios mudam mais que a margem de erro.
   - O site mostrará faixas e ICs, não um ranking.
2. **Recortes pequenos: APs, cor dentro do município e grupos raros.**
   - Das APs, 76 ficam "cautela" e 6 são suprimidas.
   - Em município × cor, preta ou parda tem 101 células suprimidas e 123 em cautela.
   - O Gini da população amarela (0,565 [0,511; 0,619], n = 838) é instável.
3. **Medidas que dependem dos extremos.**
   - S80/S20 cai de 13,6 para 11,7 sem os zeros e depende da regra de quantil: 13,63 com a nossa e 13,46 com o `convey` (D22).
   - A parcela do 1% mais rico (9,7%) é sensível ao topo: o Gini cai 0,010 sem os 0,1% mais ricos.
   - O Theil-T tem IC largo: [0,447; 0,485].

## Outros resultados

- **Território:**
  - RM de Porto Alegre 0,520 contra 0,459 no resto do estado.
  - COREDEs de 0,377 (Paranhana Encosta da Serra) a 0,552 (Metropolitano Delta do Jacuí).
  - Os municípios menos desiguais estão no Vale do Caí e no Paranhana (Gini de cerca de 0,29).
- **Correlações municipais** (n = 497; associação ecológica):
  - o Gini é maior onde há mais pessoas em domicílios com renda zero (Spearman 0,39), mais pretos e pardos (0,33) e menos ocupados com rendimento (−0,33);
  - **não** se associa à renda média (0,04).
- **Trabalho:** Gini 0,461 [0,458; 0,463], menor que o da renda domiciliar per capita.

## Decisões desta fase

Detalhes em `docs/decisoes.md`, D23 (proposta, aguardando aprovação):
- décimos e Lorenz só para o estado;
- populações de município × cor não são publicadas (supressão secundária);
- EP bootstrap sem fpc nos indicadores municipais além do Gini;
- EP do Brasil sem fpc, pela função própria;
- correlações sem peso.

## Pendências

- Fase 5 (validação externa):
  - comparar com o IBGE (SIDRA 4709, população; SIDRA 10301, Gini);
  - **baixar a tabela 4709 por município** (D13), o que exige sua confirmação.
- Os títulos das figuras são gerados pelos dados; a revisão do texto final fica para a Fase 6.
- A saída `NAO_PUBLICAR_replicas_bootstrap_*.csv` fica em `data/processed/`.

## Como reproduzir

```
Rscript -e "source('scripts/07_base_analitica.R', encoding = 'UTF-8')"
Rscript -e "source('scripts/08_estimativas_rs.R', encoding = 'UTF-8')"      # R_BOOT=500 (padrão)
Rscript -e "source('scripts/09_municipios_ap.R', encoding = 'UTF-8')"
Rscript -e "source('scripts/10_trabalho.R', encoding = 'UTF-8')"
Rscript -e "source('scripts/11_sensibilidade.R', encoding = 'UTF-8')"
Rscript -e "source('scripts/12_contexto_nacional.R', encoding = 'UTF-8')"
Rscript -e "source('scripts/13_figuras.R', encoding = 'UTF-8')"
Rscript -e "source('scripts/14_relatorio_fase4.R', encoding = 'UTF-8')"
Rscript -e "devtools::test()"
```
Semente: 20220731 (bootstrap Rao-Wu, R = 500).
