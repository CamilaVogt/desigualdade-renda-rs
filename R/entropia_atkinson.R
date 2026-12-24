#' Índice de Theil-T (entropia generalizada, GE(1))
#'
#' \deqn{T = \sum_i \pi_i (y_i/\mu) \ln(y_i/\mu)}{T = sum pi_i (y_i/mu) ln(y_i/mu)}, com
#' \eqn{\pi_i = w_i / \sum w}. Admite rendas zero, pois \eqn{y \ln y \to 0}; o termo é tratado
#' como zero. Vai de 0 (igualdade) a \eqn{\ln(N)}, em que N é a população (soma dos pesos).
#'
#' @inheritParams lorenz_ponderada
#' @return Número maior ou igual a 0.
#' @examples
#' theil_t(c(1, 1, 4))   # 0,2310
#' @export
theil_t <- function(y, w = NULL) {
  d <- preparar_renda(y, w, indicador = "theil_t")
  pi <- d$w / sum(d$w)
  mu <- sum(pi * d$y)
  if (mu <= 0) stop("theil_t: renda média igual a zero.", call. = FALSE)
  r <- d$y / mu
  sum(pi[r > 0] * r[r > 0] * log(r[r > 0]))
}

#' Índice de Theil-L (desvio logarítmico médio, GE(0))
#'
#' \deqn{L = \sum_i \pi_i \ln(\mu / y_i)}{L = sum pi_i ln(mu / y_i)}. **Não está definido com
#' rendas zero** (ln 0). Por padrão a função interrompe; com `zeros = "excluir"`, calcula só com
#' rendas positivas e emite um aviso (D19, versão R1).
#'
#' @inheritParams lorenz_ponderada
#' @param zeros `"erro"` (padrão) ou `"excluir"`.
#' @return Número maior ou igual a 0.
#' @examples
#' theil_l(c(1, 1, 4))   # 0,2310
#' @export
theil_l <- function(y, w = NULL, zeros = c("erro", "excluir")) {
  zeros <- match.arg(zeros)
  d <- preparar_renda(y, w, zeros = zeros, indicador = "theil_l")
  pi <- d$w / sum(d$w)
  mu <- sum(pi * d$y)
  sum(pi * log(mu / d$y))
}

#' Índice de Atkinson
#'
#' \deqn{A_\epsilon = 1 - \frac{[\sum_i \pi_i y_i^{1-\epsilon}]^{1/(1-\epsilon)}}{\mu}}{A = 1 - (sum pi_i y_i^(1-e))^(1/(1-e)) / mu}
#' para \eqn{\epsilon \ne 1}, e \eqn{A_1 = 1 - \exp(\sum_i \pi_i \ln y_i)/\mu} (média
#' geométrica). Quanto maior \eqn{\epsilon}, mais peso para a base da distribuição.
#' Com \eqn{\epsilon < 1}, zeros são admitidos. Com \eqn{\epsilon \ge 1}, o índice **não está
#' definido com zeros**: o padrão é interromper; `zeros = "excluir"` calcula só com rendas
#' positivas, com aviso.
#'
#' @inheritParams lorenz_ponderada
#' @param epsilon Parâmetro de aversão à desigualdade (> 0). No projeto: 0,5 e 1.
#' @param zeros `"erro"` (padrão) ou `"excluir"`; só tem efeito se `epsilon >= 1`.
#' @return Número entre 0 e 1.
#' @examples
#' atkinson(c(1, 1, 4), epsilon = 0.5)   # 0,1111
#' atkinson(c(1, 1, 4), epsilon = 1)     # 0,2063
#' @export
atkinson <- function(y, w = NULL, epsilon = 0.5, zeros = c("erro", "excluir")) {
  zeros <- match.arg(zeros)
  if (length(epsilon) != 1L || !is.finite(epsilon) || epsilon <= 0) {
    stop("atkinson: `epsilon` deve ser um número positivo.", call. = FALSE)
  }
  d <- preparar_renda(y, w, zeros = if (epsilon >= 1) zeros else "manter", indicador = "atkinson")
  pi <- d$w / sum(d$w)
  mu <- sum(pi * d$y)
  if (mu <= 0) stop("atkinson: renda média igual a zero.", call. = FALSE)
  if (abs(epsilon - 1) < 1e-12) {
    ede <- exp(sum(pi * log(d$y)))
  } else {
    ede <- sum(pi * d$y^(1 - epsilon))^(1 / (1 - epsilon))
  }
  1 - ede / mu
}
