# Resumo executivo: desigualdade de renda no Rio Grande do Sul (Censo 2022)

Autoria: Camila de Moura Vogt. Financiamento: Edital FAPERGS 10/2024 – ARD/ARC. Trabalho elaborado com apoio de
inteligência artificial (Claude, Anthropic), e cada fase foi aprovada pela autoria. Data: 22/12/2026.

Todos os números abaixo vêm de tabelas geradas por código: `docs/resultados_fase4.md` (script 14) e
`outputs/tabelas/v5_resumo_validacao.csv` (script 15). Os intervalos são de 95%.

## 1. Principais achados

### Estado

- **A desigualdade no RS é baixa para o padrão brasileiro, mas alta em termos absolutos.**
  - O Gini da renda domiciliar per capita é **0,484 [0,482; 0,487]**, contra 0,542 no Brasil.
  - O RS é a 25ª UF mais desigual entre 27. Só Santa Catarina é estatisticamente menos desigual.
- **A renda está concentrada no topo.**
  - Os 10% mais ricos ficam com 37,8% da renda.
  - O 1% mais rico fica com 9,7%, e os 40% mais pobres, com 12,9%.
  - A razão S80/S20 é 13,6 e o índice de Palma, 2,92.
  - A renda média é R$ 2.044 e a mediana, R$ 1.333.

### Território

- A desigualdade **entre municípios** explica só **7,3%** do Theil-T. Quase toda a desigualdade está dentro de
  cada município.
- **Porto Alegre** tem o maior Gini municipal (0,566). Os menores, entre 0,28 e 0,31, se concentram nos COREDEs
  Vale do Caí e Paranhana Encosta da Serra; o menor é o de Alto Feliz, 0,284.
- Pelo intervalo de confiança, 361 dos 497 municípios são menos desiguais que o estado, 16 são mais desiguais e
  120 não diferem.
- A Região Metropolitana de Porto Alegre tem Gini de 0,520, contra 0,459 no resto do estado.

### Grupos

- **A escolaridade é o corte que mais separa as rendas.**
  - Ela responde por **22,2%** da desigualdade, entre adultos de 25 anos ou mais.
  - Quem tem superior completo tem renda 3,0 vezes a de quem não completou o fundamental.
- **Cor ou raça:**
  - pessoas brancas têm renda 1,58 vez a de pessoas pretas e pardas;
  - a população indígena tem a menor média, R$ 866;
  - no nível municipal, o percentual de pretos e pardos é a característica mais associada ao Gini
    (Spearman 0,33), junto com o percentual em domicílios com renda zero (0,39) e o de ocupados, com sinal
    negativo (−0,33). Essas associações são ecológicas.
- **Sexo:**
  - Pelo sexo da própria pessoa, a renda domiciliar quase não difere: a razão é 1,03 e o sexo explica 0,03% da
    desigualdade.
  - Pelo sexo da pessoa responsável pelo domicílio, a renda é **21% menor** nos domicílios com responsável mulher
    (razão 1,27; 1,5% da desigualdade).
  - No rendimento do trabalho, as mulheres ganham **77%** do que ganham os homens.
- **Rendimento do trabalho** (ocupados com 14 anos ou mais): o Gini é 0,461 e a média, R$ 3.081.

## 2. Decisões críticas (detalhes em `docs/decisoes.md`)

| Decisão | O que foi decidido |
|---|---|
| D05/D10 | A renda é a D0360 (domiciliar per capita do IBGE). O universo são os moradores de domicílios particulares permanentes, sem pensionistas e sem empregados domésticos e seus parentes. O peso é a P0111. |
| D09 | A análise nacional anterior foi integrada, com uma checagem cruzada que deu diferença zero. |
| D13/D24 | A validação externa usa só valores publicados pelo IBGE (SIDRA 4709, 10301 e 10302). |
| D14 | Medida secundária: o rendimento do trabalho dos ocupados com 14 anos ou mais. |
| D15/D19 | O desenho amostral usa a área de ponderação como estrato, o domicílio como unidade e correção de população finita. O EP do Gini sai por linearização; os demais, por bootstrap de Rao-Wu (R = 500, semente 20220731). |
| D16 | Regras de supressão: menos de 50 pessoas ou 20 domicílios; para índices, menos de 100 pessoas ou semiamplitude acima de 0,08; razões com CV acima de 30%. |
| D18/D26 | Os recortes são escolaridade própria (25+), branca × preta e parda nos municípios e sexo do responsável, que se soma ao sexo da pessoa. |
| D23 | Para o Brasil, o EP do Gini sai de uma linearização própria, porque o `convey` não escala. |
| D25/D27/D28 | O site só lê tabelas já suprimidas. A licença é MIT, com crédito à autoria, à IA e à FAPERGS. O repositório público não leva microdados nem tabelas sem supressão. |

## 3. Limitações

- **Validação contra o IBGE:**
  - a população bate exatamente, no estado e nos 497 municípios;
  - o Gini publicado cai dentro do nosso IC em 28 de 28 unidades, mas só 17 coincidem depois do arredondamento;
  - nas outras 11, a diferença chega a 0,0018 e sua causa não foi identificada.
- **Municípios:** o IBGE não publica Gini municipal do Censo 2022, então não há validação externa nesse nível.
  - Há 23 municípios com classe "cautela".
  - Os recortes municipais por cor e por sexo do responsável têm supressões: 101 e 24 Gini, respectivamente.
- **Renda declarada:** os dados captam mal as rendas muito altas e as de capital. A desigualdade tende a ser
  subestimada em relação a dados tributários.
  - Sem os 0,1% de maior renda, o Gini cai 0,010.
  - Sem as rendas imputadas, cai 0,002.
- **Desenho amostral:**
  - não há estrato, conglomerado nem réplicas oficiais, então o desenho foi aproximado (D15);
  - a menor unidade geográfica é a área de ponderação, porque não há setor censitário.
- **Comparações entre grupos são descritivas**, não causais. A renda domiciliar per capita não mede a renda
  individual de cada pessoa.

## 4. Pendências

1. **Publicação no GitHub + GitHub Pages** (escolhida). Os comandos estão prontos em `docs/publicacao.md` e
   esperam sua confirmação para:
   - criar o repositório remoto, com o nome do usuário e do repositório e a visibilidade;
   - fazer o push;
   - rodar o `quarto publish gh-pages`.
2. **Teste do `quarto publish gh-pages` com o projeto em `site/`.** Ele só pode ser feito publicando; há uma
   alternativa por GitHub Action, se for preciso.
3. **Procedimento de acesso aos microdados controlados.** Não foi verificado; o README remete à página do IBGE.

## 5. Checklist de reprodutibilidade

- [x] Os microdados originais são só lidos; nada foi movido nem alterado.
- [x] Os dados de pessoas ficam em `data/processed/`, que o `.gitignore` exclui.
- [x] Os scripts são numerados de `00` a `18`, e a ordem está no `README.md` e no `CLAUDE.md`.
- [x] O pacote `desigualdadeRS` passa nos 184 testes. As funções foram conferidas contra o `convey` e a
      linearização própria contra o `convey` no RS.
- [x] Há uma única semente, 20220731, registrada em `docs/decisoes.md`.
- [x] As versões estão no `renv.lock`: 111 pacotes e o R 4.4.3.
- [x] Todo número do site vem de tabela ou de R inline. Os parâmetros (semente, R, limites D16) são lidos do
      código.
- [x] A supressão D16 é aplicada antes do site, em `site/dados/`. O script 18 confere 9 itens, e todos passam.
- [x] Checagens de regressão: análise nacional × Parquet (diferença zero); script 08 × script 12 (diferença
      zero); SIDRA 10301 arquivada × API (0 diferenças).
- [x] Os valores de referência externos têm fonte registrada em `dados_auxiliares/` e no `README.md`.
- [ ] A publicação aguarda sua confirmação.
