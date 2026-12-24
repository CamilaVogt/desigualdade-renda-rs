# Fase 3 — Funções e testes

**Status:** entregue em 22/12/2026, aguardando aprovação.

## 1. O que foi feito
- O projeto passou a ser também um **pacote R local** (`desigualdadeRS`):
  - `DESCRIPTION`, `NAMESPACE` e `man/` foram gerados pelo roxygen2;
  - o `.Rbuildignore` exclui os dados, os documentos e as saídas.
- Funções em `R/`, todas documentadas com roxygen e com tratamento explícito de `NA`, pesos,
  zeros e negativos:

| Arquivo | Funções |
|---|---|
| `validacao.R` | `preparar_renda()` (interna): `NA`, infinitos, pesos negativos ou zero, `negativos = "erro"/"permitir"`, `zeros = "manter"/"erro"/"excluir"` |
| `lorenz_gini.R` | `lorenz_ponderada()`, `gini_ponderado()` (trapézios, como na análise nacional) |
| `quantis.R` | `parcelas_quantis()` (divisão fracionária do peso nos cortes), `parcela_renda()`, `razao_s80_s20()`, `razao_palma()` |
| `entropia_atkinson.R` | `theil_t()`, `theil_l()`, `atkinson()` (ε qualquer; 0,5 e 1 no projeto) |
| `decomposicao.R` | `decompor_theil()`: Theil-T ou L, entre e dentro, com tabela por grupo |
| `desenho.R` | `desenho_censo()` (desenho D3), `multiplicadores_rao_wu()`, `bootstrap_rao_wu()` |

- **Zeros:** Gini, Lorenz, quantis, Theil-T e Atkinson 0,5 aceitam zeros. Theil-L e Atkinson
  com ε ≥ 1 param com erro, a menos que se use `zeros = "excluir"`, que dá um aviso.
  - S80/S20 e Palma param se a renda do grupo de baixo for zero.
- **Negativos:** todas as funções param com erro. Só o Gini aceita `negativos = "permitir"`.

## 2. Testes (`tests/testthat/`, `devtools::test()`): **153 aprovados, 0 falhas, 0 avisos**

| Requisito | Onde |
|---|---|
| Igualdade = 0 (todos os índices, com e sem pesos) | `test-propriedades.R` |
| Concentração ≈ 1 (Gini = 1 − 1/n, Theil-T = ln n, Atkinson 0,5 = 1 − 1/n) | idem |
| Exemplos à mão (Gini de 1 a 4 = 0,25; Theil, Atkinson, quintos, S80/S20, Palma) | idem |
| Divisão fracionária nos empates | idem |
| Invariância a escala (renda e pesos) | idem |
| Peso 2 = replicação (todos os índices, quantis e decomposição) | `test-propriedades.R`, `test-decomposicao.R` |
| Concordância com o convey (Gini, Theil-T, Theil-L, Atkinson 0,5 e 1, S80/S20, decomposição `svygeidec`) | `test-convey-desenho.R` |
| Entre + dentro = total (Theil-T e L, com pesos, casos extremos, zeros) | `test-decomposicao.R` |
| Zeros, negativos e entradas inválidas | `test-zeros-negativos-entradas.R` |
| Desenho D3 (a fpc reduz o EP) e bootstrap reprodutível com semente | `test-convey-desenho.R` |
| Regressão: Gini = o da análise nacional (`codigo/R/funcoes_gini.R`) | `test-regressao-nacional.R` |

## 3. Checagem nos dados reais (`scripts/06_checagem_funcoes_rs.R`, `f3_checagem_funcoes_rs.csv`)
Valores **preliminares, sem IC**, só para conferir as funções. As estimativas finais ficam para a
Fase 4.
- O Gini do universo principal coincide com o do `convey` e com o da Fase 2 (diferença de cerca de
  10⁻⁶). Cada índice leva menos de 0,3 s no universo completo, então o bootstrap com R = 500 é
  viável.
- Theil-T, Theil-L e Atkinson (só rendas positivas) coincidem com o `convey` até o arredondamento.
- **S80/S20:** 13,63 pela regra própria contra 13,46 pelo `convey` (D22).

## 4. Achados que viraram propostas
- **D21:** o `convey` não aceita zeros no Theil-T nem no Atkinson 0,5. O EP da versão principal
  desses índices virá do bootstrap.
- **D22:** a regra de quantis muda o S80/S20 em cerca de 1,2%. A proposta é a regra própria, com EP
  por bootstrap.

## 5. Pendências
- D14 (medida secundária): aguarda a resposta à explicação dada no chat.
- D21 e D22: aprovação.
- Ainda não rodei o `R CMD check` completo, só `document()` e `test()`. Ele fica para a Fase 7,
  junto com o `renv.lock`.

## 6. Como reproduzir
```bash
Rscript -e "devtools::document()"
Rscript -e "devtools::test()"
Rscript -e "source('scripts/06_checagem_funcoes_rs.R', encoding = 'UTF-8')"   # ~1 min
```
Nos scripts da Fase 4, as funções são carregadas com `pkgload::load_all(".")`.
