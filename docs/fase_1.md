# Fase 1 — Inventário e validação

**Status:** entregue em 21/12/2026, aguardando aprovação. Os números do diagnóstico estão em
`docs/qualidade_dados.md`, gerado por código, e nas tabelas `outputs/tabelas/q1_*.csv`.

## 1. Ambiente

| Item | Versão / situação |
|---|---|
| Sistema operacional | Windows 10 Pro x64, build 19045 |
| R | 4.4.3 (2025-02-28 ucrt) |
| Quarto CLI | 1.9.38, **só a cópia embutida no RStudio** (`C:/Program Files/RStudio/resources/app/bin/quarto/bin/quarto.exe`), fora do PATH |
| Pacote R `quarto` | 1.5.1 |
| tidyverse 2.0.0, survey 4.4-2, arrow 23.0.1.2, sf 1.0-21, geobr 1.9.1, reactable 0.4.4, leaflet 2.2.2, data.table 1.17.0, knitr 1.50 | instalados e carregam |
| testthat 3.3.2 | instalado, **mas não carrega**: exige rlang ≥ 1.1.6 e a versão instalada é 1.1.5 |
| convey, renv, devtools, roxygen2, duckdb | **ausentes** (duckdb é dispensável: o arrow cobre o uso) |

Nada foi instalado. Ver as perguntas no fim.

## 2. Inventário de arquivos

| Arquivo | Tamanho | Formato | Encoding | Conteúdo |
|---|---|---|---|---|
| `microdados_censo_amostra_2022_posicional_20260922_152534.zip` | 1,28 GB (11,3 GB descompactado) | TXT de **largura fixa**, um por UF e tipo de registro (Pessoas, Domicílios, Família, Mortalidade) | ASCII, fim de linha CRLF | **Acesso controlado**: tem município e área de ponderação |
| `Todas_as_UFs.zip` | 1,09 GB (8,8 GB) | CSV **delimitado** por `;`, decimal `.` | ASCII, CRLF | **Acesso público**: sem município e sem AP |
| `Documentacao/Layout ... acesso Controlado.xlsx` | 42 KB | xlsx | — | Posições: PESS com 211 variáveis (registro de 429 caracteres) e DOMI com 64 (161 caracteres) |
| `Documentacao/Layout ... acesso Publico.xlsx` | 37 KB | xlsx | — | Layout público |
| `Documentacao/Dicionario de Variaveis - Microdados CD2022.pdf` | 544 KB, 78 páginas | PDF | — | Definições e categorias |
| `Documentacao/variaveis_censo_2022.html` | 91 KB | HTML (UTF-8) | — | Página de apoio sobre as variáveis |

**Conversão (somente RS):** `data/processed/pessoas_43.parquet`, com 1.396.115 linhas lidas e
1.396.115 mantidas, e `domicilios_43.parquet`, com 547.278 lidas e 547.278 mantidas. A leitura foi
feita em fluxo, em blocos de 200 mil linhas. Nenhuma linha teve largura diferente da esperada. O log
está em `data/processed/log_conversao.csv`. Os tipos seguem o layout (D03 em `decisoes.md`). Como
o layout xlsx grava o tipo "N" com um espaço não separável, a primeira conversão deixou as
numéricas como texto; o erro foi corrigido e a conversão, refeita.

## 3. Dicionário: definições citadas

Citações literais do *Dicionário de Variáveis – Microdados CD2022*.

### 3.1 Renda

| Variável | Definição (dicionário) | Unidade / período | Branco, ignorado e não se aplica |
|---|---|---|---|
| **D0350** Rendimento domiciliar | "rendimento bruto domiciliar, em reais, calculado pela soma dos rendimentos mensais de todos os moradores do domicílio, excluindo-se os rendimentos de pensionistas, empregados domésticos e parentes de empregados domésticos. A informação é calculada apenas para domicílios particulares." | R$, mensal, bruto | "Branco: para Domicílios Coletivos com Morador." Não há código de ignorado. |
| **D0360** Rendimento domiciliar per capita | "calculado pela soma dos rendimentos mensais de todos os moradores do domicílio, excluindo-se os rendimentos de pensionistas, empregados domésticos e parentes de empregados domésticos. A informação é calculada apenas para domicílios particulares." | R$ (2 decimais), mensal | Igual à D0350 |
| **P1110** Rendimento recebido em todas as fontes | "Rendimento recebido em todas as fontes (habitual de todos os trabalhos e efetivo de outras fontes)." | R$, mensal | O dicionário não define o branco. Nos dados, fica em branco para todos os menores de 10 anos e para nenhum dos que têm 10 anos ou mais. |
| **P1080** Rendimento do trabalho | "Valor de rendimento bruto mensal habitual de todos os trabalhos para pessoas de 10 anos ou mais. Considera apenas para pessoas que receberam em dinheiro, produtos ou mercadorias." | R$, mensal, habitual | Ver P1070: "Branco: para todas as pessoas com menos de 10 anos de idade e para as pessoas fora da força de trabalho ou desocupadas." Marca de imputação: MP1080. |
| **P1070** Tipo de rendimento do trabalho | "1 – Valor em dinheiro, produtos ou mercadorias. 2 – Outra forma (Moradia, Alimentação, Treinamento, etc.)" | — | Branco como acima |
| **P1090** Existência de outras fontes | "aposentadoria, pensão, Bolsa Família, Benefício de Prestação Continuada (BPC), aluguel ou outra fonte de renda"; categorias "1 – Sim, 2 – Não, 9 – Ignorado" | — | "Branco: para todas as pessoas com menos de 10 anos de idade." |
| **P1100** Rendimento de outras fontes | "Valor que a pessoa recebeu como rendimento bruto mensal de aposentadoria, pensão, Bolsa Família, BPC, aluguel ou outra origem." | R$, mensal, efetivo | Marca de imputação: MP1100 |

**Período de referência.** O dicionário não diz explicitamente a que mês o rendimento se refere.
Para o trabalho, a referência é "a semana de 25 a 31 de julho de 2022"; para os moradores, "31 de
julho de 2022" (D0160). **Não foi possível verificar o mês de referência do rendimento** no
material local.

**Verificações empíricas (RS):** P1110 = P1080 + P1100 em 100% dos casos. D0350 = soma de P1110
dos moradores fora das condições 17, 18 e 19 em 100% dos domicílios particulares. D0360 = D0350 /
nº desses moradores em 100% dos casos. Ou seja, o "per capita" do IBGE divide pelos moradores
elegíveis, não por D0150.

**Inexistentes ou parcialmente existentes:**
- Não há renda do **trabalho principal** separada, apenas "todos os trabalhos" (P1080).
- Não há fontes discriminadas (aposentadoria, Bolsa Família, aluguel etc. vêm somadas em P1100).
- Não há código numérico de ignorado ou sem declaração nos valores de renda: os valores faltantes
  foram imputados, como indicam as marcas MP1080 e MP1100.

### 3.2 Identificação, pesos e domicílio

| Variável | Definição (dicionário) |
|---|---|
| P0100 / D0100 Controle | "identificador numérico único atribuído a cada domicílio, utilizado para realizar o relacionamento (linkagem) entre as diferentes bases" |
| P0101 Número de ordem do morador | "identificador sequencial atribuído a cada pessoa residente em um domicílio recenseado" |
| P0111 / D0111 Peso (acesso controlado) | "fator de expansão da amostra [...] Este peso também foi atribuído a cada um de seus moradores [...] Este processo de expansão foi realizado em cada Área de Ponderação [...] onde os pesos iniciais foram ajustados, usando as informações conhecidas para a população como um todo." Também existem P0110 (público) e P0112 (restrito); só o P0111 está neste arquivo. |
| D0150 Moradores | "Número total de moradores residentes no domicílio particular e em cada unidade com morador em domicílio coletivo." |
| P0170 Condição no domicílio | 1 Responsável; 2 e 3 Cônjuge; 4 e 5 Filho(a); 6 Enteado(a); 7 Genro/nora; 8 Pai/mãe; 9 Sogro(a); 10 Neto(a); 11 Bisneto(a); 12 Irmão(ã); 13 Avô/avó; 14 Outro parente; 15 Agregado(a); 16 Convivente; **17 "Pensionista: [...] sem ser parente, pagava hospedagem"**; **18 "Empregado(a) doméstico(a): [...] prestava serviços domésticos remunerados"**; **19 Parente do(a) empregado(a) doméstico(a)**; 20 "Individual em domicílio coletivo" |
| P0130 Espécie | "1 – Domicílio particular permanente ocupado"; "5 – Domicílio particular improvisado ocupado"; "6 – Domicílio coletivo com morador" |
| P0080 Município | Código de 7 dígitos; a lista "Municipios_BR_Recortes_Territoriais_2022.xlsx" **não está na pasta** (os nomes vêm de `dados_auxiliares/municipios_ibge.csv`, da API do IBGE) |
| P0090 Área de ponderação | "agrupamento de setores censitários para a aplicação dos procedimentos de calibração [...] a menor unidade geográfica para identificação dos microdados da amostra" |
| P0099 Setor | Definida no dicionário, **ausente do layout controlado**. Existe apenas P0120 (situação do setor: 01 a 03 urbana; 05 a 08 rural). |
| P0050 / P0060 | Região geográfica intermediária e imediata (só os códigos; os nomes não estão na pasta) |

### 3.3 Atributos individuais

| Variável | Categorias (dicionário) | Ignorado |
|---|---|---|
| P0150 Sexo | "Sexo biológico do morador (atribuído ao nascer). 1 – Masculino, 2 – Feminino" | "9 – Ignorado". Obs.: "Variável elaborada com restrições para atender aos critérios de controle estatístico de confidencialidade." P0160 é a mesma variável sem a categoria 9. |
| P0181 / P0180 Idade | "valor calculado entre 0 e 140 anos"; P0180 em faixas de 5 anos | P0180: "99 – Ignorado" (com a mesma observação de confidencialidade) |
| P0210 Cor ou raça | 1 Branca, 2 Preta, 3 Amarela, 4 Parda, 5 Indígena | "9 - Ignorada" |
| P0760 Nível de instrução | 1 "Sem instrução e menos de 1 ano" … 7 "Superior completo" | 8 "Não determinado"; 9 e 901 a 914 "Ignorado [...]" |
| P0770 Instrução compatível com 2010 | 1 a 4 | "5 - Não determinado" |
| P0140 Situação do domicílio | "1 – Urbana", "2 – Rural" | — |
| P0950 / P0960 Ocupada | P0950 (14+): "0 – Desocupada, 1 – Ocupada"; P0960 (10+): "0 – Não ocupada, 1 - Ocupada" | — |
| P0970 Ocupação | Código; a lista "Codificação_Ocupação CD2022.xls" **não está na pasta**. P1040 traz os grandes grupos (1 a 11). | — |
| P0990 / P1020 Posição na ocupação | P0990: 1 a 9; P1020: 10 categorias, incluindo empregado com e sem carteira, empregador e conta própria | P0990: "99 – Ignorado" |

### 3.4 Desenho amostral
**Não há** estrato, conglomerado, fração amostral nem pesos replicados no layout. A busca por
essas palavras não encontrou nada. O dicionário descreve apenas o peso calibrado por área de
ponderação. Candidatos equivalentes, sem escolha ainda:
- AP como estrato;
- domicílio (Controle) como unidade primária, já que o peso é por domicílio;
- fração amostral estimada pela razão entre amostra e população ponderada.

A escolha fica para a Fase 2.

## 4. Principais achados de qualidade
- Não há duplicatas, pessoas sem domicílio nem domicílios sem pessoas. D0150 bate com o número de
  registros de pessoa em todos os domicílios.
- O peso da pessoa é idêntico ao do domicílio. A soma dos pesos no RS é **10.882.965** (a comparação
  com o valor oficial fica para a Fase 5).
- **Coletivos:** 170 unidades familiares (428 pessoas) em domicílios coletivos **têm** D0360
  preenchido, ao contrário do que sugere o dicionário. As 5.520 pessoas sós (condição 20) estão em
  branco.
- Renda: nenhum valor negativo. 2,23% da população elegível vive em domicílios com renda zero
  (ponderado). Há forte amontoamento em valores redondos e no valor mais frequente de P1110 (1.212).
- **Extremos:** os máximos são P1080 = 1.000.000, P1100 = 2.000.000 e D0360 = 1.003.000, muito acima do
  p99,99 de cada variável. Não foram removidos. São candidatos ao teste de sensibilidade do topo na
  Fase 4.
- 1,32% dos ocupados não têm P1080 (602 recebem em "outra forma" e 8.104 têm P1070 em branco).
- **Geografia:** a menor unidade é a área de ponderação (1.065 no RS; de 543 a 3.179 pessoas na
  amostra). Há 497 municípios; 310 deles são uma única AP. O menor município na amostra (André da
  Rocha) tem 543 pessoas e 215 domicílios, e a fração amostral chega a 52,6% (União da Serra) nos municípios
  pequenos. Portanto, **é viável estimar todos os municípios**, mas com ICs largos nos pequenos (a
  quantificar na Fase 2). Abaixo do município, só a AP.

## 5. Proposta de variável de renda

**Principal (proposta): D0360**, a renda domiciliar per capita do IBGE, atribuída a cada morador
elegível de domicílio particular. Motivos:
- é a medida padrão das publicações do IBGE;
- foi conferida contra P1110 com 100% de concordância;
- não tem valores ausentes nos domicílios particulares;
- não exige reconstrução.

**Alternativas** (para robustez na Fase 4, ou para substituir a principal se você preferir):

| Alternativa | O que muda | Quando faz sentido |
|---|---|---|
| A. D0350 / D0150 | Denominador com todos os moradores, inclusive pensionistas e empregados domésticos | Teste de definição de morador elegível |
| B. Recalcular a partir de P1110, **incluindo** a renda dos grupos 17 a 19 | Numerador e denominador com todos os moradores | Teste de definição |
| C. Escala de equivalência (por exemplo, OCDE modificada) sobre D0350 | Considera economias de escala no domicílio | Robustez; exige que você aprove a escala |
| D. P1080 (todos os trabalhos), para a **medida secundária** | Renda individual do trabalho | Ocupados com P1080 > 0, numa faixa etária a definir (por exemplo, 16 a 64) |

## 6. Pendências e perguntas
Ver o resumo no chat. As perguntas também estão registradas em `docs/decisoes.md`.

## 7. Como reproduzir
```bash
# a partir da pasta "Censo 2022"
Rscript -e "source('scripts/01_converter_rs_parquet.R', encoding = 'UTF-8')"   # cerca de 30 min
Rscript -e "source('scripts/02_qualidade_dados.R', encoding = 'UTF-8')"        # cerca de 1 min
```
Requisitos: R 4.4 com data.table, arrow, openxlsx, stringi e knitr; `unzip` do Git for Windows
(`C:/Program Files/Git/usr/bin/unzip.exe`).

## 8. Adendo: estimativas nacionais e checagem cruzada (pedido do usuário)
- `scripts/03_estimativas_nacionais.R` compara os Parquet do RS com as estimativas da análise
  nacional anterior, usando a mesma definição. Resultado: **24 de 24 combinações aprovadas, com
  diferença zero** (ver `outputs/tabelas/chk_nacional_vs_parquet_rs.csv`).
- Para o site, as estimativas nacionais foram copiadas para `outputs/tabelas/nac_*.csv`. A origem e
  as ressalvas estão em `outputs/tabelas/nac_PROCEDENCIA.md`, e a decisão em D09 (`decisoes.md`).
- A ordem de reprodução passa a ser: `codigo/main.R` → `scripts/01` → `scripts/02` → `scripts/03`.

```bash
Rscript -e "source('codigo/main.R', encoding = 'UTF-8')"                    # ~4 min, Brasil
Rscript -e "source('scripts/03_estimativas_nacionais.R', encoding = 'UTF-8')"  # ~1 min
```

## 9. Respostas do usuário (21/12/2026) e ações realizadas
- Aprovados: D0360; exclusão dos coletivos; somente domicílios permanentes; originais somente
  leitura; máximos visíveis em `docs/`; público geral (D02, D05, D06, D07, D08, D10 em `decisoes.md`).
- Instalados rlang 1.2.0, convey 1.0.1, renv 1.2.2, devtools 2.5.1 e roxygen2 7.3.3. O testthat 3.3.2
  agora carrega. O Quarto é o do RStudio (1.9.38), via `.Renviron` (D11).
- Tabelas territoriais baixadas e validadas por `scripts/04_dados_auxiliares_rs.R` (D12). As
  validações estão em `outputs/tabelas/q1_validacao_territorio.csv`.
- **Em aberto:** a fonte dos valores de referência da Fase 5 (D13).

```bash
Rscript -e "source('scripts/04_dados_auxiliares_rs.R', encoding = 'UTF-8')"   # downloads com cache
```
