#' Erro-padrão linearizado do Gini (estratos e conglomerados, sem fpc)
#'
#' Calcula a variável linearizada do Gini (Binder e Kovacevic) e a variância pelo estimador usual
#' de desenho estratificado com conglomerados, tratando as unidades primárias como sorteadas com
#' reposição dentro de cada estrato (sem fpc):
#' \deqn{V = \sum_h \frac{n_h}{n_h - 1} \sum_i (t_{hi} - \bar t_h)^2,\quad t_{hi} = \sum_{k \in i} w_k z_k.}
#' Para \eqn{G = \sum_k w_k (2F_k - 1) y_k / Y}, a variável linearizada é
#' \deqn{z_j = \frac{1}{Y}\left[y_j (2F_j - 1) + \frac{2}{N}\left(\tilde Y_j - \sum_k w_k y_k F_k\right) - G\,y_j\right],}
#' em que \eqn{F_j} é a função de distribuição no ponto médio do degrau de `j` e \eqn{\tilde Y_j} é a
#' renda de quem tem renda maior que \eqn{y_j} mais metade da renda do bloco empatado com `j`. É o mesmo tipo de
#' cálculo do `convey::svygini()` com `survey::svydesign(ids, strata)`, mas sem montar o objeto de
#' desenho, o que o torna viável para o Brasil inteiro (dezenas de milhões de registros).
#'
#' @inheritParams lorenz_ponderada
#' @param psu Identificador da unidade primária (domicílio) de cada pessoa.
#' @param estrato Estrato (área de ponderação) de cada pessoa.
#' @return Lista com `gini` (estimativa pontual por trapézios, [gini_ponderado()]), `ep` e `z`
#'   (variável linearizada).
#' @export
ep_gini_linearizado <- function(y, w, psu, estrato) {
  n <- length(y)
  if (length(w) != n || length(psu) != n || length(estrato) != n) {
    stop("ep_gini_linearizado: vetores com comprimentos diferentes.", call. = FALSE)
  }
  d <- preparar_renda(y, w, indicador = "ep_gini_linearizado")
  if (length(d$y) != n) stop("ep_gini_linearizado: remova pesos zero antes.", call. = FALSE)
  o <- order(y)
  ys <- y[o]; ws <- w[o]
  N <- sum(ws); Y <- sum(ws * ys)
  # F no ponto médio dos degraus, com empates tratados em bloco
  cw <- cumsum(ws)
  grp <- cumsum(c(TRUE, diff(ys) != 0))
  fim <- cw[!duplicated(grp, fromLast = TRUE)][grp]
  ini <- fim - stats::ave(ws, grp, FUN = sum)
  Fm <- (ini + fim) / (2 * N)
  # renda de quem tem renda maior que y_j mais metade do bloco empatado (coerente com F no ponto
  # médio; garante soma ponderada de z igual a zero)
  cy <- cumsum(ws * ys)
  antes <- c(0, cy)[!duplicated(grp)][grp]
  bloco <- stats::ave(ws * ys, grp, FUN = sum)
  Yge <- Y - antes - bloco / 2
  B <- sum(ws * ys * Fm)
  G <- sum(ws * (2 * Fm - 1) * ys) / Y
  zs <- (ys * (2 * Fm - 1) + (2 / N) * (Yge - B) - G * ys) / Y
  z <- numeric(n); z[o] <- zs
  t_psu <- rowsum(w * z, psu, reorder = FALSE)
  est_psu <- estrato[!duplicated(psu)]
  if (length(est_psu) != nrow(t_psu)) stop("ep_gini_linearizado: PSU em mais de um estrato.", call. = FALSE)
  nh <- stats::ave(rep(1, length(est_psu)), est_psu, FUN = length)
  mh <- stats::ave(t_psu[, 1], est_psu, FUN = mean)
  if (any(nh < 2)) stop("ep_gini_linearizado: estrato com uma só unidade primária.", call. = FALSE)
  v <- sum(nh / (nh - 1) * (t_psu[, 1] - mh)^2)
  list(gini = gini_ponderado(y, w), ep = sqrt(v), z = z)
}
