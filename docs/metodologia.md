# Metodologia — Desigualdade de renda no RS (Censo 2022, amostra)

**Fase 2 · versão de 22/12/2026 · proposta, aguarda aprovação.** Os números citados aqui vêm de
tabelas geradas por `scripts/05_metodologia_piloto.R` (`outputs/tabelas/m2_*.csv`) e estão
reunidos em `docs/metodologia_piloto.md`, também gerado por código. Cada item marcado como
**[DIVERGE]** é um ponto em que escolhas razoáveis levam a resultados diferentes. Esses pontos
estão resumidos na seção 9.

---

## 1. Medida principal

| Item | Definição |
|---|---|
| Variável | **D0360**, rendimento domiciliar per capita (D05, aprovada) |
| Dicionário | "calculado pela soma dos rendimentos mensais de todos os moradores do domicílio, excluindo-se os rendimentos de pensionistas, empregados domésticos e parentes de empregados domésticos. A informação é calculada apenas para domicílios particulares." |
| Unidade de análise | **Pessoa**: cada morador elegível recebe a D0360 do seu domicílio |
| Peso | **P0111**, "fator de expansão da amostra [...] também atribuído a cada um de seus moradores" |
| Universo | Moradores de domicílios particulares **permanentes** (P0130 = 1), exceto as condições 17 a 19 de P0170 (D10, aprovada) |
| Valores | Reais correntes de 2022, mensais, brutos. Como há um único corte no tempo, **não há deflação** |
| Zeros | **Incluídos** na versão principal. A versão de robustez os exclui (seção 3) |
| Negativos | Não há nenhum no RS (Fase 1). As funções da Fase 3 tratam o caso de forma explícita (seção 4.2) |

O "per capita" do IBGE divide pelo número de moradores **elegíveis**, e não por D0150: a Fase 1
conferiu isso em 100% dos domicílios.

### 1.1 Tabela de fluxo (`m2_fluxo_universo_principal.csv`)

| Passo | Registros | Domicílios | População expandida | Registros removidos | População removida |
|---|---:|---:|---:|---:|---:|
| Pessoas no arquivo do RS | 1.396.115 | 547.278 | 10.882.965 | — | — |
| Exclui coletivos (P0130 = 6) | 1.390.167 | 541.588 | 10.823.504 | 5.948 | 59.461 |
| Exclui improvisados (P0130 = 5) | 1.389.179 | 541.173 | 10.818.427 | 988 | 5.078 |
| Exclui condições 17 a 19 (P0170) | 1.388.687 | 541.173 | 10.814.575 | 492 | 3.851 |
| Exclui D0360 em branco | 1.388.687 | 541.173 | 10.814.575 | 0 | 0 |
| *Robustez: exclui D0360 = 0* | *1.360.090* | *527.630* | *10.574.137* | *28.597* | *240.438* |

**Universo principal: 1.388.687 registros, 541.173 domicílios e 10.814.575 pessoas
(expandido).** Nenhum registro do universo tem D0360 em branco.

## 2. Medida secundária: rendimento individual do trabalho

| Item | Proposta |
|---|---|
| Variável | **P1080**: "Valor de rendimento bruto mensal habitual de todos os trabalhos para pessoas de 10 anos ou mais. Considera apenas para pessoas que receberam em dinheiro, produtos ou mercadorias." |
| População | Ocupados (P0950 = 1, "Pessoas de 14 anos ou mais ocupada": "1 – Ocupada") de **16 a 64 anos** (P0181), com P1070 = 1 ("Valor em dinheiro, produtos ou mercadorias"), em domicílios particulares permanentes |
| Peso | P0111 |
| Condições 17 a 19 | **Incluídas** (proposta). É uma medida individual, que não depende da soma da renda do domicílio, e os empregados domésticos que moram no emprego são trabalhadores. **[DIVERGE]** |
| Limitação | Não há rendimento do trabalho **principal**, só o de todos os trabalhos. O valor é habitual, e não efetivo |

### 2.1 Fluxo (`m2_fluxo_universo_secundaria.csv`)

| Passo | Registros | População expandida | Removidos (registros) |
|---|---:|---:|---:|
| Moradores de domicílios particulares permanentes | 1.389.179 | 10.818.427 | — |
| 16 a 64 anos | 922.086 | 7.273.609 | 467.093 |
| Ocupados (P0950 = 1) | 623.408 | 5.012.753 | 298.678 |
| P1070 = 1 (rendimento em dinheiro, produtos ou mercadorias) | 617.246 | 4.974.519 | 6.162 |
| P1080 preenchido | 617.246 | 4.974.519 | 0 |
| *Variante: exclui condições 17 a 19* | *616.931* | *4.972.170* | *315* |

Os 6.162 ocupados removidos no passo de P1070 se dividem em dois grupos
(`m2_fluxo_secundaria_detalhe.csv`):
- **5.780 com P1070 em branco.** Nos dados, coincidem exatamente com P0990 = 9, "Trabalhador não
  remunerado em ajuda a morador do domicílio ou parente". O dicionário só define o branco de P1070
  "para as pessoas fora da força de trabalho ou desocupadas", então essa correspondência é um
  **achado empírico**, e não uma regra do dicionário.
- **382 com P1070 = 2**, "Outra forma (Moradia, Alimentação, Treinamento, etc.)".

Nenhum selecionado tem P1080 = 0.

**[DIVERGE]** Tratar os não remunerados como renda zero, em vez de excluí-los, aumentaria a
desigualdade do trabalho. A proposta é **excluir** na versão principal e incluí-los com zero na
robustez. **[DIVERGE]** A faixa etária: 16 a 64 anos (a sugestão do pedido) ou 14 anos ou mais (o
universo de P0950). A proposta é **16 a 64**, com 14+ na robustez.

## 3. Regras de exclusão e versões de robustez

| Versão | Mudança em relação à principal | Uso |
|---|---|---|
| **Principal** | Universo D10, D0360, zeros incluídos | Todos os resultados |
| R1 · sem zeros | Exclui D0360 = 0 (28.597 registros, 240.438 pessoas) | Sensibilidade; também é a base das medidas que não admitem zero (seção 4.2) |
| R2 · morador elegível, denominador | D0350 / D0150 (todos os moradores no denominador) | Sensibilidade à definição do IBGE |
| R3 · morador elegível, completo | Renda recalculada pela soma de P1110 **incluindo** as condições 17 a 19, dividida por todos os moradores | Sensibilidade |
| R4 · topo | (a) exclui os 0,1% com maior D0360; (b) *winsorização*: substitui os valores acima do percentil 99,9 pelo próprio percentil | Peso dos valores extremos (o máximo, 1.003.000, está em `qualidade_dados.md`) |
| R5 · espécie | Inclui os improvisados (= a definição da análise nacional, D09) | Ponte com as tabelas `nac_*` |

A escala de equivalência (alternativa C da Fase 1) **fica de fora**, a menos que você peça.

## 4. Indicadores

### 4.1 Definições (todas ponderadas por P0111, com a pessoa como unidade)

| Indicador | Definição |
|---|---|
| Gini | 1 − Σ (p_i − p_{i−1})(L_i + L_{i−1}): área sob a curva de Lorenz, pela regra dos trapézios, como na análise nacional |
| Curva de Lorenz | Parcela acumulada da renda × parcela acumulada da população, ordenada pela renda |
| Parcelas por décimo | Parcela da renda de cada décimo da população |
| S80/S20 | Renda dos 20% mais ricos / renda dos 20% mais pobres |
| Palma | Renda dos 10% mais ricos / renda dos 40% mais pobres |
| Theil-T (GE(1)) | (1/N) Σ (y_i/μ) ln(y_i/μ), ponderado |
| Theil-L (GE(0), MLD) | (1/N) Σ ln(μ/y_i), ponderado |
| Atkinson ε = 0,5 e ε = 1 | 1 − (média generalizada de ordem 1−ε)/μ; para ε = 1, 1 − (média geométrica)/μ |
| Decomposição | Theil-T e Theil-L = entre grupos + dentro dos grupos (seção 6) |

**Empates e cortes de quantis [DIVERGE].** A renda tem forte amontoamento em valores redondos
(Fase 1). Quando um valor de renda atravessa o corte de um décimo, a proposta é **dividir o peso
da pessoa entre os dois décimos** na proporção exata, para que cada décimo tenha exatamente 10% da
população. A alternativa, atribuir o grupo de empatados inteiro a um décimo, muda as parcelas e,
com elas, o S80/S20 e o Palma.

**Diferença numérica entre estimadores.** O Gini por trapézios e o do `convey` diferem em menos de
10⁻⁵ no RS (`metodologia_piloto.md`, seção 5). A estimativa pontual oficial do projeto será a das
funções próprias (Fase 3), e o `convey` fornece os erros-padrão. Os testes da Fase 3 vão exigir que
os dois concordem com tolerância declarada.

### 4.2 Zeros e negativos

| Indicador | Zeros | Negativos |
|---|---|---|
| Gini, Lorenz, décimos, S80/S20, Palma, Theil-T, Atkinson 0,5 | Admitem zeros (no Theil-T, y·ln y → 0) | O Gini admite negativos (podendo passar de 1); os demais não. As funções **param com erro** se houver negativos, salvo se um argumento explícito pedir outro tratamento |
| Theil-L, Atkinson 1 | **Indefinidos com zero** (ln 0). Calculados só com renda positiva (versão R1), **com aviso explícito** em tabela e figura | Não admitem |

S80/S20 e Palma ficam indefinidos se a renda do grupo de baixo for zero. Isso não ocorre no RS,
pois só 2,23% das pessoas têm renda zero, mas pode ocorrer em células pequenas, e nesse caso a
célula é suprimida.

## 5. Incerteza

### 5.1 O que se sabe do desenho
O layout e o dicionário **não têm** estrato, conglomerado, fração amostral nem pesos replicados
(Fase 1, 3.4). O dicionário diz apenas que a expansão "foi realizada em cada Área de Ponderação
[...] onde os pesos iniciais foram ajustados, usando as informações conhecidas para a população
como um todo".

**Texto metodológico do IBGE fornecido pelo usuário (22/12/2026)**, seção "Amostragem". Ainda falta
a referência exata (título e endereço). Segundo esse texto:
- a amostra é "estratificada, considerando como estrato o setor censitário";
- "A seleção de domicílios é feita de forma sistemática, independentemente em cada setor e com
  equiprobabilidade";
- em 2010, a fração dependia do tamanho do município (50%, 33%, 20%, 10% e 5%), e em 2022
  "seguiu-se a mesma lógica";
- a seleção foi feita no dispositivo de coleta, "de forma que seja espalhada geograficamente por
  toda a extensão do setor censitário".

O texto não informa os limites populacionais de 2022 nem o método de variância do IBGE. Esses dois
pontos continuam **não verificados**.

**Conferência empírica** (`m2_fracao_amostral_resumo.csv`). A fração efetiva por município (domicílios
na amostra ÷ soma dos pesos) se concentra exatamente nos 5 níveis do texto:

| Fração nominal | Municípios | Mediana da fração efetiva |
|---|---:|---:|
| 5% | 2 | 5,0% |
| 10% | 107 | 9,9% |
| 20% | 75 | 20,0% |
| 33% | 231 | 33,2% |
| 50% | 82 | 49,9% |

Dentro de cada município, a fração efetiva das APs varia de 0,69 a 1,75 vezes a do município, com
mediana 1,00. A variação vem do ajuste dos pesos (não resposta e calibração).

**Imputação.** Pelo mesmo texto, as não respostas foram imputadas pelo CANCEIS, com "registros
doadores, selecionados aleatoriamente entre os registros sem erros" (método de doadores, na
linha de Fellegi & Holt). Nas rendas, as marcas de imputação MP1080 e MP1100 atingem 1,78% e 0,19%
dos registros (Fase 1).

### 5.2 Desenho proposto (D3)

```r
svydesign(ids = ~P0100,      # domicílio (Controle) como unidade primária
          strata = ~P0090,   # área de ponderação como estrato
          weights = ~P0111,  # peso calibrado
          fpc = ~N_dom_ap,   # nº de domicílios da AP estimado pela soma dos pesos de TODOS os
                             # domicílios amostrados na AP (todas as espécies)
          nest = TRUE, data = <todas as pessoas do RS>)
# réplicas: não há; universo e recortes por subset() (estimação por domínio), sem filtrar a base
```

- **Unidade primária = domicílio:** é a unidade sorteada, como **confirma o texto do IBGE**. O peso
  é repetido para os moradores, e as pessoas do mesmo domicílio partilham a mesma D0360.
- **Estrato = AP, e não setor:** o estrato real é o setor, mas o código do setor não está no
  arquivo. Usar a AP equivale a **juntar estratos** (cada AP é um grupo de setores). Esse
  procedimento costuma **superestimar** a variância quando os setores diferem entre si, portanto o
  erro sai do lado conservador. Como as APs ficam dentro dos municípios, a variância de um
  município é exatamente a do desenho restrito a ele.
- **Seleção sistemática ≈ aleatória simples sem reposição:** a seleção sistemática e espalhada pelo
  setor funciona como uma estratificação implícita adicional. Tratá-la como aleatória simples
  também tende a ser conservador.
- **fpc:** a conferência acima confirma frações de até 50%. Ignorá-las superestima o erro: a razão
  mediana entre o EP com e sem fpc é 0,82 nos municípios e 0,94 nas APs. A fração usada é a
  efetiva da AP (soma dos pesos). **[DIVERGE]** A alternativa é a fração nominal do município (5%
  a 50%); a diferença tende a ser pequena, porque a razão mediana entre AP e município é 1,00.

### 5.3 Piloto: Gini do RS (`m2_piloto_incerteza_rs.csv`)

| Método | Gini | EP | IC 95% | EP / EP de D2 |
|---|---:|---:|---|---:|
| D1: só pesos (pessoas independentes) | 0,4844 | 0,00097 | [0,4825; 0,4863] | 0,71 |
| D2: domicílio + estrato AP | 0,4844 | 0,00137 | [0,4817; 0,4871] | 1,00 |
| **D3: D2 + fpc (proposto)** | **0,4844** | **0,00133** | **[0,4818; 0,4870]** | **0,97** |
| B1: bootstrap de Rao-Wu, R = 200, sem fpc | 0,4844 | 0,00158 | [0,4813; 0,4875] | 1,15 |

Conclusões:
1. Ignorar o conglomerado (D1) subestima o EP em cerca de 30%. **Não usar.**
2. O bootstrap dá um EP cerca de 15% maior que a linearização. Parte disso vem de não haver fpc no
   bootstrap. Outra parte provavelmente vem dos valores extremos, que pesam mais em reamostragem
   (com R = 200, o erro de Monte Carlo do EP é de cerca de 5%). **[DIVERGE]**

### 5.4 Proposta de cálculo
- **Linearização (convey), desenho D3**, para Gini (`svygini`), Theil-T e Theil-L (`svygei`, ε = 1
  e 0), Atkinson (`svyatk`), S80/S20 (`svyqsr`) e decomposição do Theil (`svygeidec`).
- **Bootstrap de Rao-Wu** (reamostra n_h − 1 domicílios com reposição em cada AP), com **R = 500**
  e **semente 20220731**, para o que o `convey` não lineariza diretamente: Palma, parcelas por
  décimo e diferenças entre grupos. O bootstrap também serve como checagem do Gini estadual.
- **IC 95% = estimativa ± 1,96 × EP** (aproximação normal).
- **Limitações a declarar no site:**
  - o desenho é uma aproximação: o estrato real (o setor) não está no arquivo e foi substituído
    pela AP; a seleção sistemática foi tratada como aleatória simples. As duas simplificações
    tendem a deixar o EP **conservador** (maior);
  - a calibração não entra na variância, o que em geral também deixa o EP conservador;
  - a fpc é estimada pelos pesos (é coerente com as frações nominais; ver 5.1);
  - **a imputação por doadores não entra na variância:** os valores imputados são tratados como
    observados, o que **subestima** o EP. Nas rendas, o efeito deve ser pequeno, porque as marcas
    atingem 1,78% (P1080) e 0,19% (P1100) dos registros, mas não é quantificável sem as réplicas
    de imputação;
  - o bootstrap sem fpc superestima o erro nos municípios pequenos.
- **Sensibilidade proposta (R6):** recalcular o Gini sem os registros com renda imputada (MP1080
  ou MP1100). É um diagnóstico, não uma estimativa, porque excluir imputados distorce a amostra.

## 6. Recortes e decomposição

O atributo usado é sempre o **da própria pessoa**, associado à renda domiciliar per capita dela.

| Recorte | Variável (dicionário) | Categorias propostas | Observações |
|---|---|---|---|
| Sexo | P0150: "1 – Masculino, 2 – Feminino", "9 – Ignorado" | 1, 2 | São 491 pessoas com código 9 no universo. Ficam nos totais, mas não são publicadas como grupo. A variável é "elaborada com restrições para atender aos critérios de controle estatístico de confidencialidade" |
| Sexo do responsável (D26, acrescentado em 22/12/2026) | P0150 do morador com P0170 = 1 "Responsável", atribuído a todos os moradores do domicílio | Responsável homem, Responsável mulher | Em 36 domicílios (491 registros), o sexo do responsável é ignorado. Também é feito por município, sem publicar as populações |
| Cor ou raça | P0210: 1 Branca, 2 Preta, 3 Amarela, 4 Parda, 5 Indígena, "9 - Ignorada" | Estado: as 5 categorias. Municípios: Branca e **Preta + Parda** **[DIVERGE]** | Amarela (838 pessoas) e indígena (10.541) são pequenas: só no estado e nas regiões, se passarem nos critérios. Ignorada (46) não é publicada |
| Idade | P0181 (anos, 0 a 140) | 0–14, 15–29, 30–44, 45–59, 60+ | — |
| Escolaridade | P0760: 1 "Sem instrução e menos de 1 ano" … 7 "Superior completo"; 8 e 9/901–914 = não determinado ou ignorado | Pessoas de **25 anos ou mais**: (1–2) sem instrução ou fundamental incompleto; (3–4) fundamental completo ou médio incompleto; (5–6) médio completo ou superior incompleto; (7) superior completo | No RS, ninguém do universo está nos códigos 8, 9 ou 901 a 914. **[DIVERGE]** Alternativa: a escolaridade do responsável, aplicada a todos os moradores |
| Urbano/rural | P0140: "1 – Urbana", "2 – Rural" | 1, 2 | — |
| Território | P0080, P0090 e `territorio_rs.csv` (D12) | Município (497), região imediata (43), região intermediária (8), COREDE (28), RM de Porto Alegre × resto do estado, AP (1.065) | A AP não tem mapa, porque a malha de 2022 não está disponível |

**Decomposição:** Theil-T e Theil-L em componentes entre grupos e dentro dos grupos, por território
(região intermediária, COREDE, município), cor ou raça, escolaridade, idade e situação. Ponderação
do termo de dentro:
- Theil-T: pelas **parcelas de renda** dos grupos;
- Theil-L: pelas **parcelas de população**.

Teste obrigatório na Fase 3: entre + dentro = total.

## 7. Critérios de divulgação e de instabilidade

São **propostas próprias** do projeto. Os limites abaixo são convenções usuais e **não** foram
verificados como norma do IBGE.

### 7.1 Divulgação (sigilo)
- **Suprimir** qualquer célula agregada com **menos de 50 pessoas ou menos de 20 domicílios** na
  amostra (no universo da medida).
- Também suprimir a célula complementar quando a supressão puder ser revertida por subtração
  (supressão secundária).
- Categorias de ignorado nunca são publicadas como grupo.

Impacto no recorte município × grupo (`m2_celulas_municipio_grupo.csv`):

| Grupo | Municípios com o grupo na amostra | Com menos de 50 pessoas |
|---|---:|---:|
| Cor ou raça: preta | 497 | 272 |
| Cor ou raça: parda | 497 | 32 |
| Cor ou raça: amarela | 187 | 186 |
| Cor ou raça: indígena | 263 | 234 |
| Situação rural | 492 | 8 |
| Sexo (cada um) | 497 | 0 |

É por isso que se propõe agregar preta e parda nos municípios.

### 7.2 Precisão
| Indicador | Publicar normalmente | "Use com cautela" (marcado) | Suprimir |
|---|---|---|---|
| Índices de desigualdade (Gini, Theil, Atkinson; escala de 0 a 1) | n ≥ 100 pessoas e semiamplitude do IC 95% ≤ 0,05 | semiamplitude entre 0,05 e 0,08 | semiamplitude > 0,08, ou n < 100 |
| Razões (S80/S20, Palma), médias, totais, proporções | CV ≤ 15% | 15% < CV ≤ 30% | CV > 30% |

**Por que não usar o CV para o Gini:** o Gini tem nível alto e EP pequeno, então o CV é sempre
baixo e não discrimina. Nos municípios, o CV do Gini vai de 0,71% a 8,56%.

Impacto do critério (`m2_precisao_gini_limiares.csv`, desenho D3):
- **Municípios:** a semiamplitude mediana é 0,028 e a máxima, 0,075. 23 dos 497 municípios ficam
  "com cautela" e nenhum é suprimido.
- **APs:** 82 das 1.065 ficam "com cautela" e 6 são suprimidas. A AP menos precisa tem
  semiamplitude de 0,175. Nas 3 APs menos precisas, as pessoas com a maior renda da AP respondem
  sozinhas por 22% a 24% da renda total da AP (`m2_precisao_gini_ap_menos_precisas.csv`). Ou
  seja, a instabilidade vem de **valores extremos isolados**, e não só do tamanho da amostra. Isso
  reforça o teste de robustez R4 (topo).

### 7.3 Comparações e rankings
- Toda tabela e todo mapa municipal mostra o IC.
- Rankings de municípios só com o IC visível. A posição ordinal **não** é tratada como achado
  quando os ICs se sobrepõem. **[DIVERGE]** A alternativa é apresentar faixas, por exemplo tercis
  de Gini.

## 8. Sementes e reprodutibilidade
- **Semente 20220731** (a data de referência do Censo) para todo bootstrap: R = 200 no piloto e R =
  500 nas análises. Fica registrada em D17.
- Pacotes: survey 4.4-2 e convey 1.0.1, fixados no `renv.lock` na Fase 7.
- Reproduzir: `Rscript -e "source('scripts/05_metodologia_piloto.R', encoding = 'UTF-8')"`, que leva
  cerca de 7 minutos.

## 9. Onde escolhas razoáveis divergem

| # | Escolha | Proposta | Alternativa | Efeito esperado ou medido |
|---|---|---|---|---|
| 1 | Desenho de variância | D3 (domicílio, estrato AP, fpc) | D2 sem fpc; bootstrap | EP de D2 cerca de 3% maior no estado e cerca de 22% maior nos municípios (razão 0,82); bootstrap cerca de 15% maior que D2 |
| 2 | Zeros | Incluídos | Excluídos (R1) | 240.438 pessoas; reduz a desigualdade medida (a quantificar na Fase 4) |
| 3 | Theil-L e Atkinson 1 | Só renda positiva, com aviso | Somar uma constante pequena | Valores não comparáveis com os índices que admitem zero |
| 4 | Empates nos cortes de quantis | Divisão fracionária do peso | Grupo inteiro em um décimo | Muda as parcelas, o S80/S20 e o Palma |
| 5 | Condições 17 a 19 na medida secundária | Incluídas | Excluídas (como na principal) | 315 registros |
| 6 | Não remunerados na medida secundária | Excluídos | Renda zero | 5.780 registros; aumenta a desigualdade do trabalho |
| 7 | Faixa etária da medida secundária | 16 a 64 | 14 anos ou mais | — |
| 8 | Escolaridade | A própria pessoa, 25 anos ou mais | O responsável, aplicado a todos | Muda a população do recorte |
| 9 | Cor ou raça nos municípios | Branca × preta + parda | 5 categorias com supressão | 272 municípios sem a categoria preta publicável |
| 10 | Rankings municipais | Com IC; sem ordinal quando há sobreposição | Faixas (tercis) | Comunicação |
| 11 | Limites de supressão | 50 pessoas e 20 domicílios; semiamplitude 0,05 e 0,08 | Outros limites | Ver as tabelas de impacto em 7.1 e 7.2 |
