# Log de decisões

Formato: data · decisão · status · alternativas · justificativa · citação do dicionário
(*Dicionário de Variáveis – Microdados CD2022*, pasta `Documentacao/`).

Status: **proposta** (aguarda aprovação), **aprovada** ou **rejeitada**.

---

## 2026-12-21 · D01 · Base de dados: arquivos de acesso controlado · proposta (Fase 1)
- **Decisão:** usar `microdados_censo_amostra_2022_posicional_...zip` (acesso controlado, largura fixa).
- **Alternativas:** CSVs de acesso público (`Todas_as_UFs.zip`).
- **Justificativa:** o layout público não tem município (P0080) nem área de ponderação
  (P0090), e a análise territorial depende dos dois. Os pesos P0110 (público) e P0111 (controlado)
  coincidiram nos registros conferidos em Rondônia, numa análise anterior.
- **Dicionário:** "P0090 – Área de Ponderação [...] É, também, a menor unidade geográfica para
  identificação dos microdados da amostra, de maneira a preservar o sigilo em relação aos
  informantes da pesquisa."

## 2026-12-21 · D02 · Originais no lugar, tratados como `data/raw` lógico · **aprovada** 21/12/2026 (sem junção)
- **Decisão:** não mover nem copiar os zips; os scripts os leem na raiz em modo somente leitura
  (`scripts/00_config.R`).
- **Alternativas:** (a) copiar os zips para `data/raw/`, o que duplica 2,4 GB; (b) criar uma
  junção do Windows em `data/raw` apontando para os originais.
- **Justificativa:** a regra "não altere, mova nem sobrescreva arquivos originais" exclui mover. A
  cópia é redundante. **Pergunta ao usuário:** prefere (b)?

## 2026-12-21 · D03 · Leitura em blocos e tipos no Parquet · proposta (Fase 1)
- **Decisão:** ler o TXT do zip em fluxo (`unzip -p`), em blocos de 200 mil linhas. Variáveis do
  tipo N viram numéricas com os decimais implícitos do layout; tipos C/A ficam como texto
  (preservam zeros à esquerda e códigos como 9/99). Brancos viram NA. Os identificadores D0100,
  P0100 e P0101 ficam como texto.
- **Observação técnica:** o layout xlsx grava o tipo com um espaço não separável (U+00A0) em
  parte das linhas. O script o remove antes de classificar.

## 2026-12-21 · D04 · Setor censitário indisponível; menor unidade = área de ponderação · proposta (Fase 1)
- **Decisão:** a análise sub-municipal, se houver, usa a área de ponderação (P0090).
- **Alternativas:** agregados por setor do IBGE (só permitem desigualdade *entre* setores);
  acesso restrito (Sala de Acesso a Dados Restritos do IBGE).
- **Dicionário:** "P0099 – Setor [...] É a unidade territorial de coleta dos Censos
  Demográficos." A variável **não consta** do layout controlado. Existe apenas "P0120 – Situação do
  Setor", que indica a situação urbana ou rural.

## 2026-12-21 · D05 · Variável de renda principal: D0360 · **aprovada** 21/12/2026
- **Proposta:** D0360 (renda domiciliar per capita do IBGE), atribuída a cada morador elegível.
- **Alternativas:** (a) recalcular a partir de P1110 com outra definição de morador elegível;
  (b) D0350 / D0150 (todos os moradores no denominador); (c) P1080 para a renda do trabalho
  (medida secundária).
- **Dicionário:** "D0360 – [...] calculado pela soma dos rendimentos mensais de todos os moradores
  do domicílio, excluindo-se os rendimentos de pensionistas, empregados domésticos e parentes de
  empregados domésticos. A informação é calculada apenas para domicílios particulares."
- Ver detalhes e verificação empírica em `docs/fase_1.md`.

## 2026-12-21 · D06 · Famílias em domicílios coletivos: EXCLUIR · **aprovada** 21/12/2026
- **Achado:** 170 unidades familiares (428 pessoas) em domicílios coletivos (P0130 = 6) têm
  D0350/D0360 preenchidos; as 5.520 pessoas sós (P0170 = 20) estão em branco.
- **Dicionário:** D0350/D0360: "A informação é calculada apenas para domicílios particulares.
  Branco: para Domicílios Coletivos com Morador." A nota contradiz parcialmente os dados.
- **Alternativas:** (a) excluir todo o P0130 = 6; (b) incluir as 170 famílias.
- **Recomendação:** (a), que coincide com o universo do IBGE ("domicílios particulares").

## 2026-12-21 · D07 · Domicílios improvisados: EXCLUIR (só permanentes, P0130 = 1) · **aprovada** 21/12/2026
- 988 pessoas na amostra (P0130 = 5). O Gini oficial do IBGE (SIDRA 10301, consultada numa
  análise anterior) se refere a "domicílios particulares permanentes ocupados". A comparação
  oficial, porém, será feita só com os valores que o usuário fornecer na Fase 5.
- **Alternativas:** (a) somente permanentes (P0130 = 1), comparável ao IBGE; (b) permanentes e
  improvisados.

## 2026-12-21 · D08 · Valores individuais extremos · **aprovada** 21/12/2026: os máximos podem aparecer em `docs/`; o top 10 continua em `data/processed/`
- O top 10 de rendas é um dado de nível individual. Está apenas em
  `data/processed/NAO_PUBLICAR_top10_rendas.csv`; `docs/` mostra só percentis e máximos.
  **Pergunta:** os máximos individuais podem aparecer em `docs/` ou devem ser ocultados também?

## 2026-12-21 · D09 · Integrar as estimativas nacionais anteriores · aprovada pelo usuário (escopo)
- **Pedido do usuário (21/12/2026):** "Inclua a checagem e aproveite as estimativas já feitas para
  adicioná-las ao projeto do Quarto."
- **Feito:** `scripts/03_estimativas_nacionais.R` lê, sem alterar, os `gini_*.csv` da raiz (gerados
  por `codigo/main.R`) e:
  1. **Checagem cruzada:** recalcula o RS a partir dos Parquet com a mesma definição e a mesma
     função da análise nacional. Resultado: diferença zero em 24 de 24 combinações de nível
     (estado, 497 municípios, 1.065 APs) e métrica, e universo idêntico (1.389.675 pessoas). As
     duas leituras dos microdados são independentes (vroom e leitura em blocos), o que valida a
     conversão para Parquet.
  2. **Importação para o site:** grava `outputs/tabelas/nac_*.csv` (Brasil, 27 UFs com posição no
     ranking, municípios e APs do RS) e `nac_PROCEDENCIA.md`, com a definição, as ressalvas e os MD5
     dos arquivos de origem.
- **Ressalvas** (valem para o uso no site):
  - O universo nacional inclui os domicílios improvisados (D07 em aberto).
  - As estimativas nacionais **não têm IC**. Servem como contexto ("o RS entre as UFs") e não
    devem ser lidas como diferenças estatisticamente significativas.
  - Os valores oficiais do IBGE (SIDRA 10301 e 4709) que a análise nacional consultou **não** foram
    importados. Seguem a regra de entrar só na Fase 5, com fonte fornecida pelo usuário.
- **Pendente (Fase 2):** se a definição deste projeto mudar (por exemplo, só permanentes), as
  tabelas `nac_*` continuam com a definição nacional. Proposta: na Fase 4, recalcular as UFs com a
  definição aprovada, para que o contexto nacional seja comparável, e repetir esta checagem como
  teste de regressão.
- **Reprodução:** `codigo/main.R` passa a ser etapa do projeto, antes de `scripts/03_*`.

## 2026-12-21 · D10 · Universo principal consolidado · **aprovada** (respostas 1 a 3 do usuário)
- Moradores de **domicílios particulares permanentes** (P0130 = 1), excluídas as condições 17, 18 e
  19 (P0170); renda D0360; peso P0111. Saem os coletivos (P0130 = 6), inclusive as 170 famílias, e
  os improvisados (P0130 = 5).
- **Consequência:** as tabelas `nac_*` (D09) incluem os improvisados e **não** são idênticas a
  este universo. Para o contexto nacional no site, as UFs serão recalculadas na Fase 4 com o
  universo D10, como já previsto em D09.

## 2026-12-21 · D11 · Ambiente · **aprovada**
- Instalados na biblioteca do usuário (`C:/Users/User/AppData/Local/R/win-library/4.4`), em
  binários do CRAN: rlang 1.2.0 (atualizado de 1.1.5), convey 1.0.1, renv 1.2.2, devtools 2.5.1 e
  roxygen2 7.3.3. Agora o testthat 3.3.2 carrega.
- Quarto: a cópia do RStudio (1.9.38), apontada por `QUARTO_PATH` em `.Renviron` na raiz do projeto.

## 2026-12-21 · D12 · Tabelas territoriais · **aprovada** (download autorizado)
- `scripts/04_dados_auxiliares_rs.R` baixa, guarda em cache e valida:
  - malha municipal de 2022 (geobr);
  - regiões imediatas e intermediárias (API de localidades do IBGE);
  - COREDEs (IEDE-RS, serviço "Coredes atual" da SEPLAG; licença CC BY-NC 4.0 BR);
  - RMs (geobr).
- **COREDE por município:** o serviço do IEDE traz só os polígonos dos 28 COREDEs, sem tabela de
  municípios. A ligação é espacial (ponto interior do município dentro do polígono). Resultado:
  497 de 497 municípios em exatamente um COREDE e 28 COREDEs atribuídos. Segundo o próprio
  serviço, os polígonos foram montados conforme o Decreto nº 47.543/2010. **Não conferi** a ligação
  contra a lista do decreto.
- **RM de Porto Alegre:** 34 municípios, segundo a base de RMs do geobr, cujo ano mais recente
  disponível é **2018**. **Não verifiquei** se a composição mudou até 2022.
- **Áreas de ponderação:** o geobr só tem a malha de 2010, então não há mapa de AP de 2022.

## 2026-12-21 · D13 · Referências da Fase 5 · **aprovada** 22/12/2026: opção (b), valores publicados pelo IBGE (SIDRA 4709 e 10301)
- Resposta do usuário: "os valores oficiais a partir dos cálculos feitos com os arquivos dos
  microdados do censo 2022".
- **Problema:** comparar a soma dos pesos e o Gini com cálculos feitos sobre os **mesmos**
  microdados é uma checagem interna (já feita em D09), não uma validação externa.
- **Opções levadas ao usuário:** (a) aceitar a Fase 5 como validação interna apenas; (b) usar os
  valores publicados pelo IBGE que a análise nacional consultou (SIDRA 4709, população; SIDRA
  10301, Gini, cujo universo é de domicílios permanentes, como D10), arquivados em
  `dados_auxiliares/`, com o usuário confirmando que essa é a fonte; (c) o usuário indicar outra
  fonte.
- **Resposta do usuário (22/12/2026):** opção (b). A Fase 5 compara com os valores publicados pelo
  IBGE já arquivados em `dados_auxiliares/`: `populacao_oficial_uf_2022.csv` (SIDRA 4709) e
  `gini_ibge_sidra10301.csv` (SIDRA 10301). **Lacuna:** os dois arquivos têm só Brasil e UFs.
  Para comparar os municípios, será preciso baixar a SIDRA 4709 por município do RS na Fase 5
  (download a confirmar na hora).
- Também em 22/12/2026, o usuário aceitou a ligação espacial dos COREDEs e a RM de Porto Alegre
  da base de 2018 (D12), e aprovou o início da Fase 2.

## 2026-12-22 · D14 · Medida secundária: rendimento de todos os trabalhos · **aprovada** 22/12/2026 com 14 anos ou mais
- P1080 ("Valor de rendimento bruto mensal habitual de todos os trabalhos para pessoas de 10 anos
  ou mais. Considera apenas para pessoas que receberam em dinheiro, produtos ou mercadorias.").
- População: ocupados (P0950 = 1) de 16 a 64 anos (P0181), com P1070 = 1, em domicílios
  particulares permanentes, **incluindo** as condições 17 a 19. Resultado: 617.246 registros e
  4.974.519 pessoas (expandido).
- Alternativas: excluir as condições 17 a 19 (−315 registros); 14 anos ou mais; incluir com renda
  zero os 5.780 não remunerados (P1070 em branco = P0990 = 9 nos dados) e os 382 com P1070 = 2.
- Justificativa: é uma medida individual, que não depende da soma da renda do domicílio. O
  dicionário não tem rendimento do trabalho principal.

## 2026-12-22 · D15 · Desenho para a variância · **aprovada** 22/12/2026
- Desenho D3: `ids = ~P0100` (domicílio), `strata = ~P0090` (AP), `weights = ~P0111` e
  `fpc = ~N_dom_ap` (domicílios da AP = soma dos pesos de todos os domicílios amostrados na AP).
  Não há réplicas. Linearização via `convey`; bootstrap de Rao-Wu (R = 500) para Palma, décimos e
  diferenças; IC 95% normal. Domínios sempre por `subset()`.
- Alternativas: só pesos (EP cerca de 30% menor, rejeitado); D2 sem fpc; bootstrap como método
  principal.
- Justificativa: o dicionário diz apenas que a expansão "foi realizada em cada Área de Ponderação".
  Não há variáveis de desenho, e **não foi possível verificar** o método do IBGE. Piloto em
  `m2_piloto_incerteza_rs.csv`.

## 2026-12-22 · D16 · Critérios de divulgação e de precisão · **aprovada** 22/12/2026
- Divulgação: suprimir células com menos de 50 pessoas ou menos de 20 domicílios na amostra, com
  supressão secundária; ignorados nunca publicados como grupo.
- Índices (de 0 a 1): normal se n ≥ 100 e semiamplitude do IC ≤ 0,05; "cautela" se a
  semiamplitude estiver entre 0,05 e 0,08; suprimir se for maior que 0,08 ou n < 100. Razões,
  médias e proporções: normal com CV ≤ 15%; cautela até 30%; suprimir acima de 30%.
- Alternativas: outros limites; CV também para o Gini (não discrimina: de 0,71% a 8,56% nos
  municípios).
- São convenções próprias, **não** verificadas como norma do IBGE. Impacto em
  `m2_precisao_gini_limiares.csv` e `m2_celulas_municipio_grupo.csv`.

## 2026-12-22 · D17 · Semente · **aprovada** 22/12/2026
- `set.seed(20220731)` para todo procedimento aleatório (bootstrap: R = 200 no piloto e R = 500
  nas análises).

## 2026-12-22 · D18 · Recortes · **aprovada** 22/12/2026
- Atributo da própria pessoa: sexo P0150 (1, 2); cor ou raça P0210 (5 categorias no estado;
  branca × preta + parda nos municípios); idade P0181 (0–14, 15–29, 30–44, 45–59, 60+);
  escolaridade P0760 para 25 anos ou mais, em 4 grupos (1–2, 3–4, 5–6, 7); situação P0140.
  Categorias de ignorado ficam nos totais, mas não são publicadas.
- Alternativas: escolaridade do responsável; 5 categorias de cor nos municípios, com supressão.

## 2026-12-22 · D19 · Indicadores, zeros e quantis · **aprovada** 22/12/2026
- Gini por trapézios (como na análise nacional) para a estimativa pontual; o `convey` fornece o EP.
  Os dois diferem em menos de 10⁻⁵ no RS.
- Theil-L e Atkinson ε = 1 só com renda positiva, com aviso. Negativos: as funções param com erro.
- Cortes de quantis com divisão fracionária do peso nos empates.

## 2026-12-22 · D20 · Versões de robustez · **aprovada** 22/12/2026
- R1: sem zeros. R2: D0350 / D0150. R3: P1110 de todos os moradores / todos os moradores. R4: topo
  (exclusão dos 0,1% maiores e winsorização no p99,9). R5: inclui os improvisados.
- A escala de equivalência fica de fora, salvo pedido.

## 2026-12-22 · D15 (adendo) · Desenho de variância à luz do texto metodológico do IBGE
- O usuário forneceu o texto metodológico do IBGE (seção "Amostragem"). A referência exata,
  título e endereço, ainda está pendente. Segundo o texto, a amostra é "estratificada,
  considerando como estrato o setor censitário", com seleção "sistemática, independentemente em
  cada setor e com equiprobabilidade", e frações por tamanho do município ("seguiu-se a mesma
  lógica" de 2010: 50%, 33%, 20%, 10%, 5%).
- Conferência empírica (`m2_fracao_amostral_resumo.csv`): as frações efetivas dos municípios
  formam exatamente os 5 níveis.
- Consequência: D3 mantido. O domicílio como unidade sorteada está confirmado. A AP substitui o
  setor (estratos agrupados, o que torna o EP conservador). A imputação por doadores (CANCEIS) não
  entra na variância e subestima o EP; isso entra nas limitações. Proposta de sensibilidade R6 em
  D20.
- Alternativa: fpc pela fração nominal do município, em vez da fração efetiva da AP.

## 2026-12-22 · D20 (adendo) · R6 · proposta
- R6: Gini sem os registros com renda imputada (MP1080 ou MP1100), como diagnóstico.

## 2026-12-22 · Respostas do usuário à Fase 2
- Fonte do texto metodológico: https://metadados.ibge.gov.br/consulta/estatisticos/operacoes-estatisticas/CD
  (endereço informado pelo usuário; não acessei a página).
- D15 aprovada, com a fpc pela **fração efetiva da AP**.
- D16 (limites) aprovada. D18 aprovada: escolaridade da própria pessoa, com 25 anos ou mais;
  branca × preta + parda nos municípios.
- Escala de equivalência: **fora** (D20 sem escala, com R1 a R6).
- D17, D19 e D20 aprovadas com o "aprovado" da Fase 2.
- **D14 (medida secundária) continua em aberto:** o usuário perguntou em que se baseiam as
  escolhas. A explicação foi dada no chat em 22/12/2026, e a resposta está pendente.
- Fase 3 aprovada em 22/12/2026.

## 2026-12-22 · D21 · Erro-padrão dos índices com zeros · **aprovada** 22/12/2026
- Achado: o `convey` 1.0.1 recusa rendas zero em `svygei` e `svyatk` ("defined for strictly
  positive variables only"), inclusive no Theil-T e no Atkinson 0,5, que matematicamente admitem
  zeros. `svygini` e `svyqsr` aceitam zeros.
- Proposta: na versão principal (com zeros), o EP do Theil-T, do Atkinson 0,5 e da decomposição do
  Theil-T vem do **bootstrap de Rao-Wu** (R = 500, semente 20220731). Na versão R1 (sem zeros), a
  linearização do `convey` fica como checagem.
- Alternativa: programar a linearização (função de influência) desses índices. Fica para depois, se
  necessário.

## 2026-12-22 · D22 · S80/S20: regra de quantis própria × convey · **aprovada** 22/12/2026
- No universo do RS, o S80/S20 é 13,63 com a divisão fracionária do peso nos cortes (D19) e 13,46
  com o `svyqsr` do `convey`, que usa outra regra de quantil (`f3_checagem_funcoes_rs.csv`). A
  diferença (cerca de 1,2%) vem do amontoamento de rendas em valores redondos.
- Proposta: publicar a estimativa própria (coerente com décimos e Palma) e usar o bootstrap para o
  EP. A diferença entra nas limitações.

## 2026-12-22 · Respostas do usuário à Fase 3
- D14 aprovada com **14 anos ou mais**, no lugar de 16 a 64. As demais escolhas ficam como
  propostas: condições 17 a 19 incluídas e não remunerados excluídos. Robustez: 16 a 64 anos e
  não remunerados com renda zero.
- D21 e D22 aprovadas. Fase 4 aprovada em 22/12/2026.

## 2026-12-22 · D23 · Escolhas de implementação da Fase 4 · **aprovada** 22/12/2026
- **R6:** exclui o domicílio se algum morador elegível tiver MP1080 = 1 ou MP1100 = 1. Pelo layout
  (aba PESS), "MARCA DE IMPUTAÇÃO NA P1080: 0 - Não Imputado, 1 - Imputado, 9 - Não aplicável";
  o mesmo vale para P1100. O dicionário em PDF não descreve as marcas.
- **R4:** o limiar é o percentil 99,9 ponderado da D0360 no estado (valor registrado em
  `r4_sensibilidade_estado.csv`); municípios usam o mesmo limiar estadual.
- **Municípios:**
  - o Gini e a renda média oficiais, com EP linearizado e fpc, estão em `r4_municipios.csv`;
  - os demais indicadores municipais (Theil, Palma, S80/S20, etc., em `r4_estimativas_rs.csv`)
    têm EP por bootstrap **sem fpc**, que é conservador;
  - a comparação com o RS usa o IC do município contra o ponto estadual;
  - as faixas são tercis do Gini municipal.
- **Cor ou raça por município:** a tabela publica o Gini, a média e o n amostral da célula, mas
  **não** as populações, para que a célula suprimida não possa ser recuperada por subtração
  (supressão secundária, D16).
- **Brasil (contexto):** EP linearizado pela função própria `ep_gini_linearizado()` (testada contra o `convey`: no RS a razão dos EPs foi 0,9998), com domicílio e AP, **sem fpc** e só com o universo D10. O `svygini` do `convey` sobre 21,4 milhões de registros não terminou em mais de 80 minutos; a função própria roda em segundos
  (a fpc exigiria todos os domicílios do país em memória). É conservador. As UFs usam o
  desenho D3 completo.
- **Correlações municipais:** sem pesos, entre municípios publicáveis. São associação ecológica, não
  causal. As variáveis explicativas vêm dos próprios microdados; não se usou nenhuma fonte externa.

## 2026-12-22 · Respostas do usuário à Fase 4
- "1. aprovado; 2. sim; 3. aprovado; 4. pode baixar"
- D23 **aprovada**. Ficam aprovados os 5 achados robustos e os 3 frágeis de `docs/fase_4.md`.
- Fase 4 **aprovada**; a Fase 5 está autorizada.
- O usuário autorizou o download da SIDRA 4709 por município (D13).

## 2026-12-22 · D24 · Critério de aprovação da validação externa do Gini · **aprovada** 22/12/2026
- **Contexto:** a SIDRA 10301 publica o Gini com 3 casas decimais, no universo idêntico ao D10. Pelos metadados, o nome da tabela é
  "...moradores em domicílios particulares permanentes ocupados, exclusive os cuja condição no domicílio era pensionista,
  empregado(a) doméstico(a) ou parente do(a) empregado(a) doméstico(a)". A tabela não tem municípios.
- **Alternativas:**
  - (a) exigir igualdade após arredondar, o que reprova 11 das 28 unidades;
  - (b) aprovar quando o valor publicado cai no IC 95%, com a igualdade após arredondar como informativa;
  - (c) diferença absoluta máxima fixa (por exemplo, 0,002).
- **Proposta:** (b).
- **Justificativa:**
  - as diferenças têm sinais mistos (média −0,00016) e são no máximo 0,72 erro-padrão;
  - nenhuma variante de peso ou de renda as explica (script 16);
  - o RS passa nos dois critérios.
- **População:** a soma dos pesos deve ser igual à SIDRA 4709, com tolerância de 0,5 pessoa. Passou no RS e nos 497 municípios.

## 2026-12-22 · Respostas do usuário à Fase 5
- "1. aprovado; 2. pode baixar; 3. sim; 4. aprovado"
- D24 **aprovada**. Foram baixadas a SIDRA 10302 e uma nova consulta à 10301; a 10301 não tem nenhuma diferença em relação ao arquivo.
- Fase 5 **aprovada**; a Fase 6 (site Quarto) está autorizada.

## 2026-12-22 · D25 · Estrutura e regras de divulgação do site · **aprovada** 22/12/2026
- **Projeto Quarto em `site/`**, separado de `docs/`, com `freeze: auto`. As páginas `.qmd` só leem `site/dados/`, gerado por
  `scripts/17_tabelas_site.R`. Toda célula "suprimir" chega ao site já vazia; a própria tabela não carrega o valor.
- **Alternativas:**
  - (a) ler `outputs/tabelas/` direto e suprimir na hora: rejeitada, porque os CSVs para download sairiam sem supressão;
  - (b) gerar tabelas próprias do site, já suprimidas: escolhida.
- **Mapas (leaflet) sem camada de fundo de terceiros:**
  - o mapa não faz requisições externas e só mostra os polígonos;
  - as malhas são simplificadas (250 m nos municípios, 400 m nos COREDEs) e têm coordenadas com 4 casas decimais;
  - a fonte e o ano da malha aparecem no mapa.
- **Limiar P99,9 (R4) não publicado:** é um valor de renda individual próximo ao topo, então sai da tabela de sensibilidade do site.
- **Parâmetros citados no texto vêm de código** (`site/dados/parametros.csv`):
  - a semente é lida de `scripts/08`;
  - o R do bootstrap é lido das estimativas;
  - os limites D16 vêm da constante `LIMITES_D16` do pacote, que passou a ser usada pela própria `classificar_divulgacao()`.
- **Verificação:** `scripts/18_verificar_site.R` roda depois de cada renderização e falha se encontrar qualquer um destes problemas:
  - arquivos binários ou `NAO_PUBLICAR`;
  - colunas de identificação;
  - CSV com 10.000 linhas ou mais;
  - estimativa com menos de 50 pessoas;
  - célula suprimida com valor;
  - renda individual do top 10 no site.

## 2026-12-22 · D26 · Recorte pelo sexo da pessoa responsável pelo domicílio · **aprovada** 22/12/2026
- **Pedido do usuário:** "é possível mudar a diferença entre homens e mulheres para domicílios chefiados por homens e domicílios
  chefiados por mulheres?"
- **Respostas:** "1. acrescentar; 2. sim; 3. depois".
  - O recorte novo entra **junto** do sexo da própria pessoa; nada é substituído.
  - O recorte também é feito por município.
- **Dicionário:**
  - P0170, "Condição no domicílio", código "1 Responsável";
  - P0150, "Sexo biológico do morador (atribuído ao nascer). 1 – Masculino, 2 – Feminino", "9 – Ignorado".
- **Definição:**
  - Cada morador recebe o sexo do morador com P0170 = 01 do mesmo domicílio (`sexo_responsavel`), com as categorias
    "Responsável homem" e "Responsável mulher".
  - No universo D10, os 541.173 domicílios têm exatamente um responsável.
  - Em 36 domicílios (491 registros), o sexo do responsável é ignorado. Esses moradores ficam nos totais, mas não são publicados como grupo.
  - O site usa o termo "responsável", e não "chefe", como o IBGE.
- **Alternativas:**
  - (a) substituir o sexo da pessoa: rejeitada pelo usuário;
  - (b) acrescentar: escolhida;
  - (c) usar o cônjuge ou a composição do domicílio: não proposta.
- **Implementação:**
  - **Script 07:** cria a coluna `sexo_responsavel`.
  - **Script 08:** nova partição com EP e decomposição do Theil.
  - **Script 09:** município × sexo do responsável, com as regras de município × cor.
    - As populações não são publicadas.
    - A razão das médias só é publicada quando as duas médias são publicáveis.
    - Nova característica municipal nas correlações: % em domicílios com responsável mulher.
  - **Scripts 13, 14, 17 e 18:** figuras, relatório, site e verificação.
  - **O rendimento do trabalho** continua pelo sexo da própria pessoa, por ser uma renda individual.

## 2026-12-22 · Respostas do usuário à Fase 6
- "sim; MIT; autoria citando IA e financialmento Fapergs; sim"
- D25 **aprovada**. Licença: MIT. Autoria com menção ao uso de IA e ao financiamento da FAPERGS (D27).
- Fase 6 **aprovada**; a Fase 7 (preparação da publicação, sem publicar) está autorizada.

## 2026-12-22 · D27 · Licença, autoria e financiamento · **aprovada** 22/12/2026
- **Licença:** MIT para o código e os dados derivados. O texto padrão está em `LICENSE.md`; o `LICENSE` segue o formato do R.
  A `DESCRIPTION` agora diz `License: MIT + file LICENSE`. Os microdados e a documentação continuam sendo do IBGE.
- **Alternativas:**
  - MIT para o código e CC BY 4.0 para os dados: sugerida, mas o usuário escolheu MIT;
  - MIT para tudo: escolhida.
- **Crédito:** no rodapé de todas as páginas, na página "Dados para baixar" e no `README.md`. O texto diz:
  - autoria;
  - que o trabalho foi "elaborado com apoio de inteligência artificial (Claude, Anthropic)";
  - "Financiamento: FAPERGS".
- **Pendente:**
  - o nome da autoria, por enquanto `[AUTORIA A CONFIRMAR]` em `site/_quarto.yml`, `site/dados.qmd`, `README.md`,
    `LICENSE` e `LICENSE.md`;
  - o número do processo da FAPERGS, se houver.

## 2026-12-22 · D28 · O que entra no repositório público · **aprovada** 22/12/2026
- **Fica fora (`.gitignore`):**
  - microdados (`*.zip`), `data/` (Parquet, réplicas, `NAO_PUBLICAR_*`) e `Documentacao/` do IBGE;
  - `outputs/tabelas/`: tabelas de trabalho que ainda têm valores das células que o site suprime (por exemplo,
    `r4_municipios_cor.csv` tem 102 linhas "suprimir");
  - `gini_municipio.csv` e `gini_area_ponderacao.csv` da análise nacional, que não têm EP e por isso não passam pela regra D16;
  - `docs/metodologia_piloto.md`, que lista a maior renda domiciliar per capita de APs específicas. A D08 permitia isso
    em `docs/`, mas o repositório público é outra situação.
- **Entra:**
  - código, pacote, testes e `docs/` (exceto o arquivo acima);
  - `dados_auxiliares/` (tabelas públicas do IBGE, geobr e IEDE-RS);
  - `outputs/figuras/`;
  - `site/` com `dados/` e `_freeze/`.
- **Conferência:** com um repositório git provisório fora do projeto, foram listados 205 arquivos (31 MB). Nenhum deles é Parquet, zip,
  `NAO_PUBLICAR`, `data/`, `outputs/tabelas/` ou `Documentacao/`.
- **Alternativa:** versionar `outputs/tabelas/` inteiro, para reproduzir sem os microdados. Foi rejeitada na proposta, porque
  publicaria células que o site suprime.
- **Pergunta ao usuário:** aprova esse recorte?


## 2026-12-22 · Respostas do usuário à Fase 7
- Autoria: "Camila de Moura Vogt". Financiamento: "Edital FAPERGS 10/2024 – ARD/ARC". O nome substituiu
  `[AUTORIA A CONFIRMAR]` em `site/_quarto.yml`, `site/dados.qmd`, `README.md`, `LICENSE` e `LICENSE.md`.
- D27 e D28 **aprovadas**.
- Publicação: **GitHub + GitHub Pages** (opção B de `docs/publicacao.md`). Ainda não foi executada: falta a confirmação
  explícita para criar o repositório remoto e fazer o push e o `quarto publish gh-pages`.
- Fase 7 **aprovada**; entrega final em `docs/resumo_executivo.md`.


## 2026-12-24 · Publicação executada
- O usuário confirmou: conta CamilaVogt, repositório `desigualdade-renda-rs`, público.
- Repositório: https://github.com/CamilaVogt/desigualdade-renda-rs. Site: https://camilavogt.github.io/desigualdade-renda-rs/.
- Os commits usam o e-mail noreply do GitHub, para não expor o e-mail pessoal.
