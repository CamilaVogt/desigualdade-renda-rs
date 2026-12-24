# CLAUDE.md — Desigualdade de renda no RS (Censo 2022, amostra)

Projeto em fases, cada uma com aprovação explícita do usuário. Status: **Fases 1 a 6 aprovadas (22/12/2026).
Fase 7 aprovada (22/12/2026); resumo executivo em `docs/resumo_executivo.md`.** **Publicado em 24/12/2026** em
https://github.com/CamilaVogt/desigualdade-renda-rs (site: https://camilavogt.github.io/desigualdade-renda-rs/).
Novos envios exigem confirmação do usuário.

## Convenções
- Todo texto para o leitor em português do Brasil.
- R 4.4.3; scripts numerados em `scripts/`, sempre executados a partir da raiz com
  `Rscript -e "source('scripts/NN_nome.R', encoding = 'UTF-8')"` (o `Rscript arquivo.R`
  direto pode corromper acentos neste Windows).
- Configuração comum: `scripts/00_config.R`.
- Funções de desigualdade = pacote local `desigualdadeRS` (raiz: `DESCRIPTION`, `R/`, `tests/testthat/`).
  Nos scripts, usar `pkgload::load_all(".")`; testes com `devtools::test()` (devem passar antes de cada fase).
  Não usar as funções do `convey` para estimativas pontuais; ele fornece EPs (D19, D21, D22).
- Microdados originais (zips na raiz) = `data/raw` lógico, **somente leitura**. Não mover, copiar
  para dentro do projeto publicável nem alterar.
- `data/processed/` contém dados em nível de pessoa (Parquet): **nunca** publicar nem versionar.
  Arquivos com prefixo `NAO_PUBLICAR_` também ficam ali.
- `outputs/` e `docs/` recebem **somente agregados**.
- Todo número citado em texto vem de código (tabela salva ou inline R).
- `set.seed()` em qualquer procedimento aleatório, com a semente registrada em `docs/decisoes.md`.
- Valores de referência externos (população oficial, Gini publicado, salário mínimo, linhas de
  pobreza) só com fonte fornecida ou verificada; nunca de memória.
- `codigo/` + `gini_*.csv` na raiz = análise nacional anterior (definição: permanentes + improvisados,
  sem IC). **Integrada ao projeto (D09):** só leitura; `scripts/03_estimativas_nacionais.R` importa
  os agregados para `outputs/tabelas/nac_*.csv` e faz a checagem cruzada com os Parquet (deve dar
  diferença zero; usar como teste de regressão). Não importar os valores do IBGE daquela análise.
- Ordem de reprodução: `codigo/main.R` → `scripts/01` → ... → `06` → `07` (base analítica) → `08` → `09` → `10` → `11` → `12` → `13` (figuras) → `14` (relatório) → `15` e `16` (validação externa) → `17` (tabelas do site) → renderizar `site/` → `18` (verificação do site).

## Base de dados
- Fonte: zip de **acesso controlado** (posicional), único com município (P0080) e área de
  ponderação (P0090). Os CSVs públicos não têm município.
- Chave do domicílio: P0100 = D0100 (Controle). Pessoa: P0100 + P0101.
- Menor unidade geográfica: área de ponderação. Não há código de setor.

## Achados da Fase 1 que afetam decisões
- D0360 = D0350 / moradores fora das condições 17 a 19 (verificado em 100% dos casos no RS).
- Não há estrato, conglomerado nem réplicas; peso calibrado por AP.

## Decisões aprovadas
- Público do site: **geral** (linguagem acessível).
- D02: originais na raiz, somente leitura; não há `data/raw` físico nem junção.
- D05/D10: renda principal **D0360**; universo = moradores de **domicílios particulares permanentes**
  (P0130 = 1), excluídas as condições 17 a 19; peso P0111. Coletivos e improvisados saem.
- D08: os máximos individuais de renda podem aparecer em `docs/`; o top 10 fica em `data/processed/`.
- D11: pacotes instalados na biblioteca do usuário; Quarto do RStudio via `QUARTO_PATH` em `.Renviron`.
- D12: territórios em `dados_auxiliares/territorio_rs.csv` (regiões imediatas e intermediárias,
  COREDE por ligação espacial, RM de POA segundo o geobr de 2018); malhas em `dados_auxiliares/geo/`.
- D09 (escopo, 21/12/2026): integrar as estimativas nacionais ao site, como contexto, e manter a
  checagem cruzada.
- D13 (22/12/2026): a validação externa da Fase 5 usa os valores publicados pelo IBGE (SIDRA 4709,
  população; SIDRA 10301, Gini), em `dados_auxiliares/`. Os municípios exigem baixar a 4709 municipal.
- D15 a D20 aprovadas (22/12/2026): desenho D3 com fpc pela fração efetiva da AP; limites de
  supressão D16; semente 20220731; recortes D18 (escolaridade própria 25+, branca × preta+parda nos
  municípios); robustez R1 a R6, sem escala de equivalência.
- D14 aprovada (22/12/2026): medida secundária = rendimento do trabalho dos ocupados com 14 anos ou mais (inclui 17 a 19).
- D21 (EP bootstrap para Theil-T e Atkinson 0,5 com zeros) e D22 (regra própria do S80/S20) aprovadas (22/12/2026).
- EP do Gini para bases grandes (Brasil): `ep_gini_linearizado()` do pacote; o `convey` não escala (D23, aprovada).
- D13: a SIDRA 4709 municipal está em `dados_auxiliares/populacao_oficial_municipios_rs_2022.csv`. O IBGE não publica Gini municipal do Censo 2022 (a 10301 só vai até UF).
- Site (Fase 6): projeto Quarto em `site/`, com páginas que leem só `site/dados/` (gerado pelo script 17, com supressão aplicada).
  Renderizar a partir de `site/` com o Quarto do RStudio (`QUARTO_R` apontando para o R 4.4.3), depois rodar o script 18.
  Ao mudar `site/R/utilidades.R` ou as tabelas, apagar `site/_freeze/` antes de renderizar (o `freeze: auto` só olha o `.qmd`).
- D26 aprovada (22/12/2026): recorte adicional pelo sexo da pessoa responsável pelo domicílio (P0170 = 01), no estado e por
  município, sem substituir o sexo da própria pessoa. O trabalho continua pelo sexo da própria pessoa.
- Atenção: não renderizar o site com o `quarto preview` rodando. Ele regravou o `_site` e o `_freeze` com uma versão antiga
  (22/12/2026). Pare o preview, apague `site/_freeze`, `site/.quarto` e `site/_site`, renderize e só então reabra o preview.
- D25 aprovada (22/12/2026). D27: licença MIT (código e dados derivados); crédito com autoria, apoio de IA (Claude, Anthropic)
  e financiamento FAPERGS. Autoria: Camila de Moura Vogt; financiamento: Edital FAPERGS 10/2024 – ARD/ARC.
- Publicação (Fase 7): `.gitignore` exclui `*.zip`, `data/`, `Documentacao/`, `outputs/tabelas/`, os Gini nacionais municipal e
  por AP e `docs/metodologia_piloto.md` (D28, aprovada). Os comandos estão em `docs/publicacao.md`. **Não executar sem confirmação.**
  O git local usa o e-mail noreply do GitHub, para não expor o e-mail pessoal.
  Pacotes em `renv.lock` (gerado com `renv::lockfile_create`, sem ativar o renv no projeto).

