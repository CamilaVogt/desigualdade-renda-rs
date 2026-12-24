# Desigualdade de renda no Rio Grande do Sul — Censo Demográfico 2022

Análise da desigualdade da renda domiciliar per capita no Rio Grande do Sul, feita com a amostra do Censo
Demográfico 2022 do IBGE. Ela mede quanto a renda é desigual no estado, em que lugares e entre quais grupos, e
publica os resultados em um site Quarto com intervalos de confiança e regras de supressão.
O Brasil e as 27 UFs entram como contexto.

- **Site:** `site/`, com 8 páginas. O endereço público será definido na publicação.
- **Método:** [`docs/metodologia.md`](docs/metodologia.md).
- **Decisões:** [`docs/decisoes.md`](docs/decisoes.md), com cada decisão, as alternativas consideradas e o trecho do dicionário do IBGE.
- **Relatórios de cada fase:** `docs/fase_1.md` a `docs/fase_7.md`.

Os números não estão escritos neste README. Todos vêm de código, nas tabelas de `site/dados/` e nas páginas do site.

## O que há no repositório

| Pasta ou arquivo | Conteúdo |
|---|---|
| `R/`, `DESCRIPTION`, `NAMESPACE`, `man/`, `tests/` | Pacote local `desigualdadeRS`, com as medidas de desigualdade (Gini, Theil, Atkinson, Palma, S80/S20, decomposição) e o desenho amostral. Tem testes em `testthat`. |
| `scripts/` | Pipeline numerado de `00` a `18`. |
| `codigo/` | Análise nacional anterior: Gini por UF, município e área de ponderação. Detalhes em [`codigo/README.md`](codigo/README.md). |
| `dados_auxiliares/` | Tabelas públicas usadas na validação e na geografia (fontes abaixo). |
| `site/` | Projeto Quarto. As páginas leem só `site/dados/`, já com a supressão aplicada. O `_freeze/` guarda o resultado da execução. |
| `outputs/figuras/` | Figuras da análise. |
| `docs/` | Relatórios de fase, método, decisões e qualidade dos dados. |
| `gini_brasil.csv`, `gini_uf.csv`, `log_filtros.csv`, `validacao_*.csv` | Agregados nacionais da análise anterior. |
| `renv.lock` | Versões exatas dos pacotes R. |

## O que não está no repositório, e por quê

O `.gitignore` exclui os arquivos abaixo. **Dados de pessoas ou de domicílios nunca são versionados.**

- **Microdados do IBGE** (`*.zip`). A análise usa a versão de **acesso controlado**, a única que traz o município
  (P0080) e a área de ponderação (P0090). Os arquivos originais ficam na raiz e são só lidos, nunca alterados.
- **`data/processed/`**, com as bases em Parquet no nível de pessoa, as réplicas bootstrap e os valores extremos de renda.
- **`outputs/tabelas/`**, com as tabelas de trabalho ainda sem a supressão. O público recebe as versões
  suprimidas em `site/dados/`. Saem também `gini_municipio.csv` e `gini_area_ponderacao.csv` (sem erro-padrão)
  e `docs/metodologia_piloto.md`, que lista a maior renda de áreas de ponderação específicas.
- **`Documentacao/`**, com o dicionário e os layouts do IBGE, que devem ser obtidos no próprio IBGE.
- Arquivos locais: `.Renviron`, `site/_site/` (o site gerado) e `site/.quarto/`.

## Como reproduzir

### 1. Requisitos

- R 4.4.3. Os scripts foram rodados no Windows 10.
- Quarto 1.9.38. Foi usado o que vem com o RStudio, indicado pela variável `QUARTO_PATH` no `.Renviron`.

```r
install.packages("renv")
renv::restore()          # instala as versões de renv.lock
```

### 2. Dados de entrada

Coloque na raiz do projeto, sem renomear nem extrair:

| Arquivo | Onde obter |
|---|---|
| `microdados_censo_amostra_2022_posicional_20260922_152534.zip` | IBGE, microdados da amostra do Censo 2022, **acesso controlado**. A versão pública não serve, porque não tem município. O pedido de acesso segue as regras do IBGE; veja a página da operação em <https://metadados.ibge.gov.br/consulta/estatisticos/operacoes-estatisticas/CD>. Se o nome do arquivo mudar, ajuste `scripts/00_config.R` e `codigo/main.R`. |
| `Todas_as_UFs.zip` | Microdados públicos da amostra. Usados só no inventário da Fase 1. |
| `Documentacao/Layout Microdados CD2022 - acesso Controlado.xlsx`, `Documentacao/Layout Microdados CD2022 - acesso Publico.xlsx` e `Documentacao/Dicionario de Variaveis - Microdados CD2022.pdf` | Documentação dos microdados, no IBGE. As posições das variáveis são lidas do layout, sem nada fixado no código. |

Os arquivos de `dados_auxiliares/` já estão no repositório:

| Arquivo | Fonte |
|---|---|
| `populacao_oficial_uf_2022.csv` e `populacao_oficial_municipios_rs_2022.csv` | SIDRA, tabela 4709 (população residente) |
| `gini_ibge_sidra10301*.csv` | SIDRA, tabela 10301 (Gini da renda domiciliar per capita) |
| `gini_trabalho_ibge_sidra10302.csv` | SIDRA, tabela 10302 (Gini do rendimento do trabalho) |
| `municipios_ibge.csv` e `municipios_rs_regioes_ibge.csv` | API de localidades do IBGE |
| `geo/municipios_rs_2022.gpkg` e `geo/regioes_metropolitanas_rs.gpkg` | Pacote `geobr` (malha municipal de 2022; RMs) |
| `geo/coredes_iede.geojson` | IEDE-RS / SEPLAG (COREDEs) |
| `territorio_rs.csv` | Gerado por `scripts/04_dados_auxiliares_rs.R` a partir dos arquivos acima |

### 3. Ordem de execução

Rode tudo a partir da raiz do projeto. Use sempre `source(..., encoding = 'UTF-8')`: chamar `Rscript arquivo.R`
direto pode corromper os acentos no Windows.

```r
# testes do pacote (devem passar antes de qualquer etapa)
testthat::test_local()

source("codigo/main.R", encoding = "UTF-8")                    # análise nacional anterior
source("scripts/01_converter_rs_parquet.R", encoding = "UTF-8") # microdados do RS em Parquet
source("scripts/02_qualidade_dados.R", encoding = "UTF-8")
source("scripts/03_estimativas_nacionais.R", encoding = "UTF-8") # checagem cruzada: diferença zero
source("scripts/04_dados_auxiliares_rs.R", encoding = "UTF-8")
source("scripts/05_metodologia_piloto.R", encoding = "UTF-8")
source("scripts/06_checagem_funcoes_rs.R", encoding = "UTF-8")
source("scripts/07_base_analitica.R", encoding = "UTF-8")
source("scripts/08_estimativas_rs.R", encoding = "UTF-8")      # bootstrap, semente 20220731
source("scripts/09_municipios_ap.R", encoding = "UTF-8")
source("scripts/10_trabalho.R", encoding = "UTF-8")
source("scripts/11_sensibilidade.R", encoding = "UTF-8")
source("scripts/12_contexto_nacional.R", encoding = "UTF-8")
source("scripts/13_figuras.R", encoding = "UTF-8")
source("scripts/14_relatorio_fase4.R", encoding = "UTF-8")
source("scripts/15_validacao_externa.R", encoding = "UTF-8")
source("scripts/16_validacao_variantes.R", encoding = "UTF-8")
source("scripts/17_tabelas_site.R", encoding = "UTF-8")        # gera site/dados/ com supressão
```

Para renderizar o site, rode no terminal, a partir de `site/`. Se o `quarto preview` estiver aberto, feche-o antes.

```powershell
$env:QUARTO_R = "C:/Program Files/R/R-4.4.3/bin/R.exe"
Remove-Item -Recurse -Force _freeze, .quarto, _site -ErrorAction SilentlyContinue
quarto render
```

Por fim, a verificação, que deve terminar em "OK":

```r
source("scripts/18_verificar_site.R", encoding = "UTF-8")
```

O script 18 confere que o site gerado não tem microdados, arquivos `NAO_PUBLICAR`, identificadores, pesos
individuais nem rendas do top 10, e que nenhuma célula suprimida aparece com valor.

**Aleatoriedade:** há uma única semente, 20220731, usada no bootstrap de Rao-Wu com 500 réplicas. Ela está
registrada em `docs/decisoes.md`.

## Publicação

Os comandos para publicar no Quarto Pub ou no GitHub Pages estão em [`docs/publicacao.md`](docs/publicacao.md).
Eles ainda **não foram executados**.

## Licença, autoria e financiamento

- **Licença:** MIT para o código e os dados derivados ([`LICENSE.md`](LICENSE.md)). Os microdados e a
  documentação pertencem ao IBGE.
- **Autoria:** Camila de Moura Vogt.
- **Uso de inteligência artificial:** o código, as análises e os textos foram elaborados com apoio de um assistente
  de inteligência artificial (Claude, da Anthropic), sob orientação e revisão da autoria. As decisões de método
  foram aprovadas uma a uma e estão em `docs/decisoes.md`.
- **Financiamento:** Fundação de Amparo à Pesquisa do Estado do Rio Grande do Sul (FAPERGS), Edital FAPERGS 10/2024 – ARD/ARC.
