#' Curva de Lorenz ponderada
#'
#' Ordena as pessoas pela renda e acumula as parcelas de população (pelos pesos) e de renda.
#' A curva começa em (0, 0) e termina em (1, 1). Entre pontos consecutivos ela é linear, o que
#' equivale a supor que a renda de cada pessoa (ou grupo de empatados) se distribui
#' uniformemente pelo seu peso.
#'
#' @param y Vetor numérico de rendas (sem `NA`, sem negativos; zeros são aceitos).
#' @param w Vetor de pesos amostrais (por exemplo, P0111). `NULL` = pesos iguais.
#' @param pontos Opcional. Vetor de parcelas acumuladas de população (entre 0 e 1) em que a
#'   curva deve ser avaliada, por interpolação linear. Se `NULL`, devolve todos os vértices.
#' @return `data.frame` com as colunas `p` (parcela acumulada da população) e `L` (parcela
#'   acumulada da renda).
#' @examples
#' lorenz_ponderada(c(1, 2, 3, 4))
#' lorenz_ponderada(c(1, 2, 3, 4), pontos = c(0.5, 0.9))
#' @export
lorenz_ponderada <- function(y, w = NULL, pontos = NULL) {
  d <- preparar_renda(y, w, indicador = "lorenz_ponderada")
  if (sum(d$y * d$w) <= 0) stop("lorenz_ponderada: renda total igual a zero.", call. = FALSE)
  o <- order(d$y)
  y <- d$y[o]
  w <- d$w[o]
  p <- c(0, cumsum(w) / sum(w))
  L <- c(0, cumsum(y * w) / sum(y * w))
  p[length(p)] <- 1
  L[length(L)] <- 1
  if (is.null(pontos)) return(data.frame(p = p, L = L))
  if (any(pontos < 0 | pontos > 1)) stop("lorenz_ponderada: `pontos` deve estar entre 0 e 1.", call. = FALSE)
  # ties = "ordered" + valores repetidos de p (pesos zero já removidos) não ocorrem
  data.frame(p = pontos, L = stats::approx(p, L, xout = pontos, ties = "ordered")$y)
}

#' Coeficiente de Gini ponderado
#'
#' Calcula o Gini como um menos o dobro da área sob a curva de Lorenz, pela regra dos trapézios:
#' \deqn{G = 1 - \sum_i (p_i - p_{i-1})(L_i + L_{i-1})}{G = 1 - sum (p_i - p_(i-1)) (L_i + L_(i-1))}
#' É a mesma definição da análise nacional anterior (`codigo/R/funcoes_gini.R`). A ordem entre
#' rendas empatadas não altera o resultado.
#'
#' @inheritParams lorenz_ponderada
#' @param negativos `"erro"` (padrão) interrompe se houver renda negativa; `"permitir"` calcula
#'   mesmo assim. Com negativos, o Gini pode passar de 1 e perde a interpretação usual.
#' @return Número entre 0 (igualdade perfeita) e 1 - 1/n (uma única pessoa com toda a renda,
#'   pesos iguais).
#' @examples
#' gini_ponderado(c(1, 2, 3, 4))            # 0,25
#' gini_ponderado(c(1, 2, 3, 4), w = c(1, 1, 1, 3))
#' @export
gini_ponderado <- function(y, w = NULL, negativos = c("erro", "permitir")) {
  negativos <- match.arg(negativos)
  d <- preparar_renda(y, w, negativos = negativos, indicador = "gini_ponderado")
  total <- sum(d$y * d$w)
  if (total == 0) stop("gini_ponderado: renda total igual a zero; o Gini não está definido.", call. = FALSE)
  o <- order(d$y)
  y <- d$y[o]
  w <- d$w[o]
  pw <- w / sum(w)
  L <- cumsum(y * w) / total
  1 - sum(pw * (L + c(0, L[-length(L)])))
}
