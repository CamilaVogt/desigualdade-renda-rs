#' Parcelas da renda por quantil da população
#'
#' Divide a população ordenada pela renda em `k` grupos de igual tamanho (por exemplo, décimos)
#' e calcula a parcela da renda total de cada grupo. **Empates e cortes:** quando uma pessoa (ou
#' um grupo de rendas iguais) atravessa o corte entre dois quantis, o seu peso é dividido entre
#' os dois na proporção exata (D19). Assim cada grupo tem exatamente `1/k` da população, e as
#' parcelas são diferenças da curva de Lorenz nos pontos `j/k`.
#'
#' @inheritParams lorenz_ponderada
#' @param k Número de grupos (10 = décimos, 5 = quintos, 100 = centésimos).
#' @return `data.frame` com `grupo` (1 = mais pobres), `p_inicio`, `p_fim` e `parcela_renda`
#'   (soma 1).
#' @examples
#' parcelas_quantis(1:10, k = 5)
#' @export
parcelas_quantis <- function(y, w = NULL, k = 10L) {
  if (length(k) != 1L || k < 2 || k != round(k)) stop("parcelas_quantis: `k` deve ser inteiro >= 2.", call. = FALSE)
  cortes <- seq(0, 1, length.out = k + 1L)
  L <- lorenz_ponderada(y, w, pontos = cortes)$L
  data.frame(grupo = seq_len(k), p_inicio = cortes[-(k + 1L)], p_fim = cortes[-1L],
             parcela_renda = diff(L))
}

#' Parcela da renda entre duas parcelas acumuladas da população
#'
#' Função de apoio: renda apropriada pela fatia da população entre `p_de` e `p_ate`
#' (ordenada pela renda), com a mesma regra de divisão fracionária de [parcelas_quantis()].
#'
#' @inheritParams lorenz_ponderada
#' @param p_de,p_ate Limites da fatia (entre 0 e 1, `p_de < p_ate`).
#' @return Número entre 0 e 1.
#' @examples
#' parcela_renda(1:10, p_de = 0.9, p_ate = 1)   # parcela dos 10% mais ricos
#' @export
parcela_renda <- function(y, w = NULL, p_de, p_ate) {
  if (!(p_de >= 0 && p_ate <= 1 && p_de < p_ate)) stop("parcela_renda: limites inválidos.", call. = FALSE)
  L <- lorenz_ponderada(y, w, pontos = c(p_de, p_ate))$L
  L[2] - L[1]
}

#' Razão S80/S20
#'
#' Renda apropriada pelos 20% mais ricos dividida pela renda dos 20% mais pobres.
#'
#' @inheritParams lorenz_ponderada
#' @return Número maior ou igual a 1. Interrompe com erro se a renda dos 20% mais pobres for
#'   zero (a razão não está definida).
#' @examples
#' razao_s80_s20(1:10)
#' @export
razao_s80_s20 <- function(y, w = NULL) {
  razao_parcelas(y, w, topo = 0.2, base = 0.2, nome = "razao_s80_s20")
}

#' Razão de Palma
#'
#' Renda apropriada pelos 10% mais ricos dividida pela renda dos 40% mais pobres.
#'
#' @inheritParams lorenz_ponderada
#' @return Número positivo. Interrompe com erro se a renda dos 40% mais pobres for zero.
#' @examples
#' razao_palma(1:10)
#' @export
razao_palma <- function(y, w = NULL) {
  razao_parcelas(y, w, topo = 0.1, base = 0.4, nome = "razao_palma")
}

razao_parcelas <- function(y, w, topo, base, nome) {
  L <- lorenz_ponderada(y, w, pontos = c(base, 1 - topo))$L
  if (L[1] <= 0) {
    stop(nome, ": a renda dos ", 100 * base, "% mais pobres é zero; a razão não está definida.",
         call. = FALSE)
  }
  (1 - L[2]) / L[1]
}
