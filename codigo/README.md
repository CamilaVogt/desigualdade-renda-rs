# Índice de Gini da renda domiciliar per capita — Censo Demográfico 2022

Gini ponderado da distribuição do **rendimento domiciliar per capita** para Brasil, Unidades da
Federação, municípios e áreas de ponderação. Os dados são os microdados da amostra do Censo
2022, versão de **acesso controlado**.

## Resultado principal

| Nível | Unidades | Gini NA | Arquivo |
|---|---|---|---|
| Brasil | 1 | 0 | `gini_brasil.csv` |
| UF | 27 | 0 | `gini_uf.csv` |
| Município | 5.570 | 0 | `gini_municipio.csv` |
| Área de ponderação (proxy sub-municipal) | 14.270 | 0 | `gini_area_ponderacao.csv` |
| Setor censitário | — | — | **não gerado** (ver Limitações) |

**Brasil: Gini = 0,5417.** Excluindo as rendas zero, o Gini é 0,5282. A renda média per capita é
R$ 1.638,01 e a mediana, R$ 1.000,00. O IBGE publica 0,542 e R$ 1.638 (SIDRA, tabela 10301).

## Dados de entrada

| Arquivo | Uso |
|---|---|
| `microdados_censo_amostra_2022_posicional_...zip` | **Fonte do cálculo.** Arquivos TXT de largura fixa por UF (`<UF>/Pessoas_<UF>_controlado.txt`, `<UF>/Domicilios_<UF>_controlado.txt`), lidos direto do zip. |
| `Todas_as_UFs.zip` | CSVs de acesso público. **Não usados**: não têm código de município nem área de ponderação, só a UF. |
| `Documentacao/Layout Microdados CD2022 - acesso Controlado.xlsx` | As posições das variáveis são lidas daqui pelo script, sem nada fixado no código. |
| `dados_auxiliares/municipios_ibge.csv` | Nomes dos municípios, da API de localidades do IBGE (`codigo/baixar_nomes_municipios.R`). |
| `dados_auxiliares/populacao_oficial_uf_2022.csv` | População residente oficial por UF (SIDRA, tabela 4709). Usada para validação. |
| `dados_auxiliares/gini_ibge_sidra10301.csv` | Gini oficial do IBGE por UF (SIDRA, tabela 10301). Usado para validação. |

Os arquivos originais não são extraídos nem alterados.

### Variáveis usadas

| Conceito | Variável |
|---|---|
| UF / município / área de ponderação | P0020 / P0080 / P0090 |
| Identificador do domicílio | P0100 = D0100 (Controle), dentro da UF |
| Peso amostral da pessoa | P0111 (acesso controlado; 13 casas decimais implícitas) |
| Espécie do domicílio | P0130 (01 permanente, 05 improvisado, 06 coletivo) |
| Condição no domicílio | P0170 (17 pensionista, 18 empregado doméstico, 19 parente do empregado doméstico) |
| Renda domiciliar per capita | D0360 (2 casas decimais implícitas) |

## Metodologia e decisões

1. **Medida de renda.** Usamos D0360, a renda domiciliar per capita calculada pelo IBGE, atribuída
   a cada morador elegível do domicílio. Conferimos em Rondônia que, em 100% dos domicílios
   particulares, D0350 é igual à soma de P1110 (renda de todas as fontes) dos moradores elegíveis
   e que D0360 = D0350 / nº de moradores elegíveis. Elegíveis são todos os moradores menos as
   condições 17, 18 e 19. P1110 em branco (menores de 10 anos) conta como zero.
2. **Universo.** Moradores de domicílios particulares (permanentes e improvisados), excluindo
   pensionistas, empregados domésticos e parentes de empregados domésticos. A convenção é a do
   IBGE, com uma diferença: o IBGE usa só domicílios **permanentes**. Os improvisados são uma
   parcela muito pequena da população: refazer o cálculo sem eles muda o Gini em no máximo 0,0004 (ver
   `validacao_gini_ibge.csv`, coluna `gini_permanentes`).
3. **Pesos.** Todos os cálculos usam o peso da pessoa (P0111). Ele é idêntico ao peso do domicílio.
4. **Valores especiais e ausentes.** Não existem códigos como 99999999 em D0360. O campo só fica em
   branco nos domicílios coletivos, que já saem pelo filtro 1. A renda zero é um valor válido.
5. **Rendas zero.** A versão principal (`gini`) inclui as pessoas em domicílios com renda zero
   (2,86% da população analisada). A versão de robustez (`gini_sem_zero`) exclui essas pessoas.
6. **Gini ponderado.** As pessoas são ordenadas por renda e se acumulam a população (p) e a renda
   (L) ponderadas. A área sob a curva de Lorenz é integrada pela regra do trapézio:
   `G = 1 − Σ (p_i − p_{i−1})(L_i + L_{i−1})`. Empates não alteram o resultado.
7. **Mediana ponderada.** É o menor valor de renda em que a fração acumulada de peso chega a 50%.
8. **Supressão (NA).** O Gini vira NA quando a unidade tem menos de 30 observações não ponderadas
   (`amostra_pequena`) ou renda total zero (`renda_total_zero`). O motivo fica nas colunas
   `motivo_na` e `motivo_na_sem_zero`. **Nenhuma unidade caiu nessas regras**: o menor município
   tem 408 pessoas na amostra e a menor área de ponderação também tem 408.

### Filtros aplicados (Brasil; o detalhe por UF está em `log_filtros.csv`)

| Passo | Registros restantes | Removidos | População ponderada removida |
|---|---:|---:|---:|
| 0. Pessoas lidas | 21.539.579 | — | — |
| 1. Excluir domicílios coletivos (P0130 = 06) | 21.456.121 | 83.458 | 819.583 |
| 2. Excluir condições 17, 18 e 19 | 21.449.434 | 6.687 | 77.878 |
| 3. Excluir pessoas sem registro de domicílio | 21.449.434 | 0 | 0 |
| 4. Excluir D0360 ausente | 21.449.434 | 0 | 0 |
| *Informativo: pessoas em domicílios com renda zero* | *526.741* | *(mantidas)* | *5.784.056* |

A população analisada é de 202.183.296 pessoas (ponderado).

## Validação

* **Testes unitários** (`codigo/tests/test_gini.R`): igualdade perfeita (G = 0); concentração
  extrema (G = 1 − 1/n, também com pesos); exemplo calculado à mão (rendas 1, 2, 3, 4 dão
  G = 0,25, conferido pela fórmula da diferença média absoluta); equivalência entre peso inteiro e
  replicação; invariância à escala e à ordem dos dados; casos indefinidos; mediana ponderada; regras
  de NA. Todos passam.
* **População** (`validacao_populacao.csv`): a soma de P0111 sobre todas as pessoas bate
  **exatamente** com a população oficial em todas as 27 UFs e no Brasil (203.080.756). Os pesos são
  calibrados para isso.
* **Gini contra o IBGE** (`validacao_gini_ibge.csv`, SIDRA 10301): no Brasil, 0,5417 contra 0,542.
  Nas UFs, a diferença absoluta máxima é de 0,0014 (RR; 0,0018 na versão só com permanentes) e a
  mediana das diferenças fica em torno de 0,0005. A ordenação das UFs é a mesma: DF, RJ, AM e RR
  são as mais desiguais; SC, PR, RS e RO, as menos desiguais. As divergências que sobram vêm de:
  1. **Resultados preliminares.** A tabela 10301 foi estimada com "Áreas de Ponderação
     preliminares", segundo nota do próprio IBGE. Os microdados trazem pesos finais.
  2. **Arredondamento.** O IBGE publica 3 casas decimais, enquanto D0360 vem arredondada em
     centavos.
  3. **Universo.** O IBGE usa só permanentes. Esse efeito é desprezível, como mostra a coluna
     `gini_permanentes`.

## Limitações

* **Setor censitário não está disponível.** O dicionário descreve uma variável `D0099/P0099 – Setor`,
  mas ela não aparece nos layouts público nem controlado. Ela só existe na versão de **acesso
  restrito**, que exige a Sala de Acesso a Dados Restritos do IBGE. `P0120` é apenas a *situação*
  do setor (urbano/rural), não o código. Por decisão do projeto, usamos a **área de ponderação**
  (agrupamento de setores, a menor unidade geográfica dos microdados) como proxy. Os Agregados por
  Setores do IBGE trazem apenas médias, que permitem medir a desigualdade *entre* setores, mas não
  um Gini *dentro* de cada setor.
* **Representatividade amostral.** O Gini municipal e por área de ponderação é uma estimativa
  amostral (a fração amostral do Censo 2022 varia por município). Não calculamos erros-padrão, que
  exigiriam replicação ou linearização com a estrutura do desenho. Mesmo com n ≥ 400, poucos
  domicílios de renda muito alta podem puxar o Gini de uma unidade pequena. Exemplo: em
  Petrolândia/SC, Gini de 0,656, média de R$ 3.309 e mediana de R$ 1.333. O limiar de 30
  observações segue o pedido do projeto, mas é um piso conservador; para comparações finas entre
  municípios pequenos, considere intervalos de confiança (por exemplo, bootstrap por domicílio).
* **Gini muito alto pode ser real.** Áreas com muita renda zero, como Alto Alegre/RR (Terra
  Indígena Yanomami, 39% com renda zero), têm Gini alto legítimo. A renda do Censo não capta
  produção para autoconsumo.
* **Renda declarada.** Inclui imputação do IBGE (marcas `MP1080` e `MP1100`) e capta mal as rendas
  muito altas e as de capital, o que tende a subestimar a desigualdade em comparação com dados
  tributários.
* **Municípios.** São 5.570 municípios, com a malha de 2022. A lista da API do IBGE tem 5.571, porque
  inclui um município criado depois do Censo; ele não aparece nos microdados.

## Como reproduzir

Requisitos: R ≥ 4.2 e os pacotes listados em `requirements.txt`.

```bash
# a partir da pasta "Censo 2022"
Rscript -e "install.packages(c('data.table','vroom','openxlsx','jsonlite'))"
Rscript codigo/baixar_nomes_municipios.R                 # opcional; o CSV já está em dados_auxiliares/
Rscript codigo/tests/test_gini.R                         # testes unitários
Rscript -e "source('codigo/main.R', encoding = 'UTF-8')" # cálculo completo (~4 min, ~3 GB de RAM)
```

Use `source(..., encoding = 'UTF-8')` para o script principal: no Windows, `Rscript arquivo.R`
pode quebrar caracteres acentuados ao ler arquivos longos.

### Estrutura

```
codigo/
  main.R                       script principal (leitura, filtros, cálculo, validação, saídas)
  R/funcoes_gini.R             funções: leitura do layout e do posicional, Gini e mediana ponderados, resumo
  tests/test_gini.R            testes unitários
  baixar_nomes_municipios.R    baixa os nomes dos municípios (API IBGE)
dados_auxiliares/              nomes de municípios, população oficial e Gini oficial (validação)
gini_brasil.csv, gini_uf.csv, gini_municipio.csv, gini_area_ponderacao.csv
log_filtros.csv, validacao_populacao.csv, validacao_gini_ibge.csv
```

### Colunas dos arquivos `gini_*.csv`

`n_obs` (pessoas na amostra, sem ponderação), `n_domicilios`, `pop_ponderada`, `renda_media_pc`,
`renda_mediana_pc` (R$ correntes de 2022), `prop_renda_zero` (fração ponderada de pessoas em
domicílios com renda zero), `gini`, `n_obs_renda_pos`, `gini_sem_zero`, `motivo_na`,
`motivo_na_sem_zero`, `amostra_pequena` (n_obs < 30).

## Fontes

* IBGE. Censo Demográfico 2022 — microdados da amostra, dicionário e layouts (pasta `Documentacao`).
* IBGE. *Censo Demográfico 2022: Trabalho e rendimento — resultados preliminares da amostra* (2025).
  https://biblioteca.ibge.gov.br/visualizacao/livros/liv102211.pdf
* IBGE/SIDRA, tabela 10301 (Índice de Gini, Censo 2022): https://sidra.ibge.gov.br/tabela/10301
* IBGE/SIDRA, tabela 4709 (população residente, Censo 2022): https://sidra.ibge.gov.br/tabela/4709
* IBGE, API de localidades: https://servicodados.ibge.gov.br/api/v1/localidades/municipios
