# Relatório de qualidade dos dados — Censo 2022, amostra, Rio Grande do Sul

*Gerado por `scripts/02_qualidade_dados.R` em 21/12/2026 12:52. Todos os números abaixo vêm do código.*

Fonte: microdados da amostra do Censo Demográfico 2022, **acesso controlado** (arquivos posicionais).
Somente agregados aparecem neste documento.

## 1. Conversão para Parquet

|arquivo_origem                                                                                |arquivo_destino                      | n_variaveis| linhas_lidas| linhas_largura_diferente| linhas_mantidas_uf43| blocos| tamanho_parquet_mb|
|:---------------------------------------------------------------------------------------------|:------------------------------------|-----------:|------------:|------------------------:|--------------------:|------:|------------------:|
|microdados_censo_amostra_2022_posicional_20260922_152534.zip::43/Domicilios_43_controlado.txt |data/processed/domicilios_43.parquet |          64|       547278|                        0|               547278|      3|               10.9|
|microdados_censo_amostra_2022_posicional_20260922_152534.zip::43/Pessoas_43_controlado.txt    |data/processed/pessoas_43.parquet    |         211|      1396115|                        0|              1396115|      7|               48.9|

Os arquivos do zip controlado já vêm separados por UF. Por isso, as linhas lidas são iguais às mantidas.

## 2. Desenho amostral e pesos

|item                                                       |valor                                                                                              |
|:----------------------------------------------------------|:--------------------------------------------------------------------------------------------------|
|Variáveis de estrato/conglomerado/fração/réplica no layout |nenhuma                                                                                            |
|Variáveis de peso no layout controlado                     |P0111 (Peso Amostral (Versão acesso Controlado)); D0111 (Peso Amostral (Versão acesso Controlado)) |
|Áreas de ponderação (AP) no RS                             |1.065                                                                                              |
|APs com peso constante entre domicílios                    |0                                                                                                  |
|Peso de domicílio: mínimo / mediana / máximo               |1,000 / 7,389 / 97,500                                                                             |
|Pessoas com peso diferente do peso do seu domicílio        |0                                                                                                  |

Busca no layout por estrato, conglomerado, fração amostral, réplica, PSU e UPA (palavras inteiras).

**Não há variáveis de estrato, conglomerado, fração amostral nem pesos replicados** nos microdados. Segundo o dicionário, o peso resulta de calibração dentro de cada área de ponderação. A AP é, portanto, a candidata natural a estrato (ver a proposta na Fase 2).

## 3. Duplicatas e consistência pessoas × domicílios

|verificacao                                                         |n         |
|:-------------------------------------------------------------------|:---------|
|Domicílios (registros)                                              |547.278   |
|Pessoas (registros)                                                 |1.396.115 |
|Domicílios duplicados (D0100)                                       |0         |
|Pessoas duplicadas (P0100 + P0101)                                  |0         |
|Registros de pessoa idênticos em todas as colunas                   |0         |
|Pessoas sem registro de domicílio                                   |0         |
|Domicílios sem nenhuma pessoa                                       |0         |
|Domicílios em que D0150 ≠ nº de registros de pessoa                 |0         |
|Particulares: D0350 ≠ soma de P1110 dos elegíveis (tolerância R$ 1) |0         |
|Particulares: D0360 ≠ D0350 / nº de elegíveis (tolerância R$ 0,01)  |0         |
|Particulares com D0360 ausente                                      |0         |
|Coletivos com D0360 preenchido                                      |170       |

### 3.1 Domicílios coletivos

|tem_renda_domiciliar | unidades| pessoas| pessoas_condicao_20|
|:--------------------|--------:|-------:|-------------------:|
|FALSE                |     5520|    5520|                5520|
|TRUE                 |      170|     428|                   0|

O dicionário diz "Branco: para Domicílios Coletivos com Morador" em D0350/D0360. Nos dados, o branco vale para as pessoas sós (condição 20), mas as **famílias** que moram em domicílio coletivo têm renda domiciliar calculada. É preciso decidir se entram no universo (Fase 2).

### 3.2 Composição da renda individual

- P1110 = P1080 + P1100 (tolerância R$ 1) em 100,00% dos 1.232.353 registros com P1110 preenchido.
- Ocupados (P0960 = 1): 659.429; sem valor em P1080: 8.706 (1,32%), dos quais 602 recebem só "outra forma" (P1070 = 2) e 8.104 têm P1070 em branco.
- Coerência P1090 × P1100: "não" com valor > 0 = 0; "sim" com valor 0 = 0.

## 4. Missing e códigos especiais

### 4.1 Variáveis-chave de pessoas

|var   |descricao                                 |branco |codigos_especiais                       |codigo_especial |imputado  |
|:-----|:-----------------------------------------|:------|:---------------------------------------|:---------------|:---------|
|P0150 |Sexo (com ignorado)                       |0,00%  |9                                       |0,04%           |0,04%     |
|P0160 |Sexo                                      |0,00%  |—                                       |—               |sem marca |
|P0180 |Idade, categoria                          |0,00%  |99                                      |0,04%           |0,04%     |
|P0181 |Idade, número                             |0,00%  |—                                       |—               |0,00%     |
|P0210 |Cor ou raça                               |0,00%  |9                                       |0,00%           |0,00%     |
|P0760 |Nível de instrução                        |0,00%  |8, 9, 901, 902, 903, 911, 912, 913, 914 |0,00%           |sem marca |
|P0770 |Nível de instrução (compatível 2010)      |0,00%  |5                                       |0,00%           |sem marca |
|P0140 |Situação do domicílio                     |0,00%  |—                                       |—               |sem marca |
|P0170 |Condição no domicílio                     |0,00%  |—                                       |—               |0,12%     |
|P0950 |Ocupada (14+)                             |51,23% |—                                       |—               |sem marca |
|P0990 |Posição na ocupação                       |52,77% |99                                      |0,00%           |1,41%     |
|P1040 |Grupo ocupacional                         |52,77% |—                                       |—               |sem marca |
|P1070 |Tipo de rendimento do trabalho            |53,35% |—                                       |—               |1,07%     |
|P1080 |Rendimento habitual de todos os trabalhos |53,39% |—                                       |—               |1,78%     |
|P1090 |Existência de rendimento de outras fontes |11,73% |9                                       |0,00%           |0,24%     |
|P1100 |Rendimento de outras fontes               |11,73% |—                                       |—               |0,19%     |
|P1110 |Rendimento de todas as fontes             |11,73% |—                                       |—               |sem marca |

O "branco" tem significado definido no dicionário (por exemplo, "não se aplica" para menores de 10 anos nas variáveis de rendimento) e **não** equivale a falta de resposta.
A tabela completa, com todas as variáveis, está em `outputs/tabelas/q1_missing_todas_variaveis.csv`.

### 4.2 Variáveis de renda do domicílio

|var   |branco_total |branco_em_particulares |
|:-----|:------------|:----------------------|
|D0150 |0,00%        |0,00%                  |
|D0350 |1,01%        |0,00%                  |
|D0360 |1,01%        |0,00%                  |

### 4.3 Branco nas variáveis de renda, por idade

|faixa           |n         |P1080_branco |P1100_branco |P1110_branco |P1110_igual_a_zero |
|:---------------|:---------|:------------|:------------|:------------|:------------------|
|0 a 9 anos      |163.762   |100,00%      |100,00%      |100,00%      |NaN%               |
|10 anos ou mais |1.232.353 |47,20%       |0,00%        |0,00%        |21,71%             |

## 5. Valores extremos de renda (nada foi removido)

Percentis **ponderados** pelo peso amostral, em R$ correntes mensais.

|variavel      |n_validos |negativos |zeros_pond |p50   |p90    |p99    |p99_9  |p99_99  |maximo    |n_acima_p99_9 |parcela_top1 |
|:-------------|:---------|:---------|:----------|:-----|:------|:------|:------|:-------|:---------|:-------------|:------------|
|P1080         |650.723   |0         |0,00%      |2.000 |5.800  |20.000 |50.000 |100.000 |1.000.000 |324           |9,3%         |
|P1100         |1.232.353 |0         |69,10%     |0     |1.700  |7.000  |20.000 |38.000  |2.000.000 |686           |20,6%        |
|P1110         |1.232.353 |0         |22,43%     |1.420 |5.000  |18.000 |40.000 |86.000  |2.000.000 |1.029         |11,9%        |
|D0350         |541.758   |0         |2,78%      |3.500 |10.212 |31.000 |67.680 |131.650 |2.006.000 |456           |9,3%         |
|D0360_pessoas |1.390.097 |0         |2,23%      |1.333 |4.000  |12.500 |28.500 |53.501  |1.003.000 |1.022         |9,7%         |

`D0360_pessoas` é a renda domiciliar per capita atribuída a cada morador elegível de domicílio particular. Os 10 maiores valores individuais de cada variável ficam **apenas** em `data/processed/NAO_PUBLICAR_top10_rendas.csv`, sem identificadores, por serem dados de nível individual.

Valores mais frequentes de P1110 (concentração em valores redondos e no salário mínimo):

|P1110 |n_registros |
|:-----|:-----------|
|1.212 |152.461     |
|1.200 |64.308      |
|2.000 |63.322      |
|1.500 |52.155      |
|3.000 |41.840      |
|2.500 |37.200      |
|600   |29.382      |
|1.800 |28.280      |
|5.000 |25.130      |
|4.000 |24.562      |

## 6. Geografia

A **menor unidade geográfica disponível é a área de ponderação** (P0090). O código de setor censitário (P0099) consta do dicionário, mas **não está** no layout de acesso controlado (apenas P0120, a situação do setor).

- Municípios do RS na amostra: 497 (sem nome na tabela do IBGE: 0)
- Áreas de ponderação: 1.065; pessoas por AP: mín. 543, mediana 1.204, máx. 3.179
- Municípios formados por uma única AP: 310 (neles, AP = município)

Distribuição dos registros amostrais por município:

|unidade    |  0%| 10%|  25%|  50%|  75%|  90%|  100%|
|:----------|---:|---:|----:|----:|----:|----:|-----:|
|pessoas    | 543| 886| 1051| 1708| 2486| 4423| 64246|
|domicílios | 215| 347|  407|  658|  975| 1715| 27535|

Os 10 municípios com menos registros amostrais:

|cod_municipio |nome_municipio     |n_pessoas_amostra |n_domicilios_amostra |pop_ponderada |fracao_amostral |
|:-------------|:------------------|:-----------------|:--------------------|:-------------|:---------------|
|4300661       |André da Rocha     |543               |215                  |1.135         |47,8%           |
|4322350       |União da Serra     |615               |223                  |1.170         |52,6%           |
|4305835       |Coqueiro Baixo     |636               |249                  |1.290         |49,3%           |
|4304853       |Carlos Gomes       |653               |252                  |1.368         |47,7%           |
|4322186       |Tupanci do Sul     |669               |275                  |1.374         |48,7%           |
|4310876       |Jacuizinho         |674               |264                  |2.040         |33,0%           |
|4306924       |Engenho Velho      |680               |222                  |1.296         |52,5%           |
|4309258       |Guabiju            |693               |279                  |1.417         |48,9%           |
|4317251       |Santa Tereza       |731               |293                  |1.505         |48,6%           |
|4302238       |Boa Vista do Incra |738               |272                  |2.271         |32,5%           |

A tabela completa está em `outputs/tabelas/q1_amostra_por_municipio.csv`.
