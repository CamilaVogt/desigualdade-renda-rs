# Fase 5: validação externa (entregue em 22/12/2026)

Os números abaixo vêm de `outputs/tabelas/v5_*.csv`, gerados por `scripts/15_validacao_externa.R` e
`scripts/16_validacao_variantes.R`.

## Referências (D13)

| Arquivo em `dados_auxiliares/` | Fonte | Nível |
|---|---|---|
| `populacao_oficial_uf_2022.csv` | SIDRA 4709, variável 93 "População residente" (análise nacional) | UFs |
| `populacao_oficial_municipios_rs_2022.csv` | SIDRA 4709, variável 93, baixada em 22/12/2026 com autorização (`https://apisidra.ibge.gov.br/values/t/4709/n6/in%20n3%2043/v/93/p/2022`) | 497 municípios do RS |
| `gini_ibge_sidra10301.csv` | SIDRA 10301, variável 13418, com 3 casas decimais (análise nacional) | Brasil e UFs |

Pelos metadados da API do IBGE, o nome da tabela 10301 é "Índice de Gini da distribuição do rendimento domiciliar per capita mensal
dos moradores em domicílios particulares permanentes ocupados, exclusive os cuja condição no domicílio era pensionista,
empregado(a) doméstico(a) ou parente do(a) empregado(a) doméstico(a)". Esse é **exatamente o universo D10**. A tabela só tem os
níveis Brasil, grande região e UF. **Não há Gini municipal publicado** nessa tabela, nem em nenhuma outra tabela do Censo 2022
listada no catálogo de agregados do IBGE. Por isso, o Gini dos municípios não tem como ser validado externamente.

## Resultados

| Checagem | Resultado | Aprovada |
|---|---|---|
| População do RS (soma dos pesos de todos os moradores × SIDRA 4709) | 10.882.965 = 10.882.965 (diferença 0) | sim |
| População dos 497 municípios | 497 de 497 idênticos (diferença máxima de 2·10⁻⁸ pessoa, só arredondamento numérico) | sim |
| Gini publicado dentro do IC 95% (Brasil e 27 UFs) | 28 de 28 | sim |
| Gini igual ao publicado depois de arredondar para 3 casas | 17 de 28; **o RS bate (0,4844 → 0,484)** | parcial |
| Gini do RS: script 08 × script 12 | diferença 0 | sim |

- **Diferenças do Gini além do arredondamento:**
  - 11 das 28 unidades diferem do valor publicado mais do que o arredondamento explica.
  - As maiores diferenças são RR (−0,0018), ES (−0,0012) e RN (+0,0010).
  - O sinal varia; a média das diferenças é −0,00016.
  - A maior diferença equivale a 0,72 erro-padrão.
  - Ou seja, não há viés sistemático, e todas estão dentro da incerteza amostral.
- **Hipóteses testadas** (script 16, `v5_gini_variantes.csv`), sem que nenhuma explicasse as diferenças:
  - peso do domicílio (D0111) em vez do peso da pessoa (P0111): dá o mesmo resultado, porque os dois pesos coincidem;
  - renda truncada em reais inteiros;
  - D0350 dividido pelo número de moradores elegíveis;
  - excluir a renda zero, o que piora a concordância (de −0,009 a −0,030).
  - Causas prováveis, que não temos como verificar: diferença de versão dos microdados ou do estimador interno do IBGE.
  - O assunto fica registrado como limitação; o site usará os nossos valores e citará o publicado.
- **Cobertura do universo D10:**
  - O universo D10 cobre 99,4% da população oficial do RS (10.814.575 de 10.882.965).
  - Nos municípios, a mediana é 99,7%; o menor é Charqueadas, com 89,1%.
  - Quem fica fora mora em domicílios coletivos ou improvisados, ou é pensionista, empregado doméstico ou parente dele, ou não tem renda declarada.

## Decisões

D24 (proposta) em `docs/decisoes.md`:
- a validação do Gini é considerada **aprovada** quando o valor publicado cai no IC 95%;
- a igualdade após o arredondamento é tratada como informativa;
- o RS passa nos dois critérios.

## Complemento autorizado em 22/12/2026

- **Integridade da 10301:** consultei a API de novo e salvei o resultado em `gini_ibge_sidra10301_api_20261222.csv`. Comparado com o arquivo da análise nacional, ele tem **0 diferenças em 28 unidades**.
- **Medida secundária (D14) × SIDRA 10302**, variável 1442, "Índice de Gini da distribuição do rendimento nominal mensal de todos os trabalhos das pessoas de 14 anos ou mais de idade, ocupadas na semana de referência, com rendimento de trabalho":
  - O arquivo é `gini_trabalho_ibge_sidra10302.csv`.
  - No RS, o publicado é 0,460, e o nosso é 0,4608, IC [0,4584; 0,4631]. O valor publicado está dentro do IC, o que aprova a checagem pelo critério da D24.
  - A diferença é de 0,0008: arredondado, o nosso dá 0,461.
- Tabela: `v5_gini_trabalho_ibge.csv`; resumo: `v5_resumo_validacao.csv`.

## Como reproduzir

```
Rscript -e "source('scripts/15_validacao_externa.R', encoding = 'UTF-8')"
Rscript -e "source('scripts/16_validacao_variantes.R', encoding = 'UTF-8')"
```
