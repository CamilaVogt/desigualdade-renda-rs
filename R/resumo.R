#' Quantil ponderado
#'
#' Menor renda \eqn{y} tal que a parcela acumulada da população (pelos pesos) com renda menor ou
#' igual a \eqn{y} seja pelo menos `prob` (inversa da função de distribuição empírica ponderada).
#'
#' @inheritParams lorenz_ponderada
#' @param prob Vetor de probabilidades entre 0 e 1.
#' @return Vetor de quantis, um por `prob`.
#' @examples
#' quantil_ponderado(1:10, prob = 0.5)    # 5
#' quantil_ponderado(c(1, 100), w = c(3, 1), prob = 0.5)   # 1
#' @export
quantil_ponderado <- function(y, w = NULL, prob = 0.5) {
  if (any(prob < 0 | prob > 1)) stop("quantil_ponderado: `prob` deve estar entre 0 e 1.", call. = FALSE)
  d <- preparar_renda(y, w, negativos = "permitir", indicador = "quantil_ponderado")
  o <- order(d$y)
  y <- d$y[o]
  P <- cumsum(d$w[o]) / sum(d$w)
  vapply(prob, function(p) y[min(which(P >= p - 1e-12))], numeric(1))
}

#' Resumo dos indicadores de desigualdade numa única passada
#'
#' Calcula de uma vez, com uma só ordenação, os indicadores usados nas tabelas do projeto. Os
#' resultados são idênticos aos das funções individuais (ver os testes). É a função usada no
#' bootstrap, em que a velocidade importa.
#'
#' @inheritParams lorenz_ponderada
#' @param decimos Se `TRUE`, inclui as parcelas da renda de cada décimo (`d01` a `d10`).
#' @return Vetor nomeado: `populacao` (soma dos pesos), `media`, `mediana`, `gini`, `theil_t`,
#'   `atkinson_05`, `s80_s20`, `palma`, `parcela_10_mais_ricos`, `parcela_40_mais_pobres`,
#'   `parcela_1_mais_ricos` e, opcionalmente, `d01`…`d10`. Razões indefinidas (renda zero na
#'   base) viram `NA`.
#' @examples
#' indicadores_resumo(c(1, 2, 3, 4, 10), decimos = FALSE)
#' @export
indicadores_resumo <- function(y, w = NULL, decimos = TRUE) {
  d <- preparar_renda(y, w, indicador = "indicadores_resumo")
  o <- order(d$y)
  y <- d$y[o]
  w <- d$w[o]
  W <- sum(w)
  Y <- sum(y * w)
  if (Y <= 0) stop("indicadores_resumo: renda total igual a zero.", call. = FALSE)
  pw <- w / W
  mu <- Y / W
  P <- cumsum(pw)
  L <- cumsum(y * w) / Y
  gini <- 1 - sum(pw * (L + c(0, L[-length(L)])))
  r <- y / mu
  theil <- sum(pw[r > 0] * r[r > 0] * log(r[r > 0]))
  atk <- 1 - sum(pw * sqrt(y))^2 / mu
  pp <- c(0, P); pp[length(pp)] <- 1
  LL <- c(0, L); LL[length(LL)] <- 1
  cortes <- c(seq(0, 1, by = 0.1), 0.99)   # posições 1..11 = 0, 0,1, ..., 1; 12 = 0,99
  Lc <- stats::approx(pp, LL, xout = cortes, ties = "ordered")$y
  Lc <- unname(Lc)
  L20 <- Lc[3]; L80 <- Lc[9]; L40 <- Lc[5]; L90 <- Lc[10]; L99 <- Lc[12]
  mediana <- y[min(which(P >= 0.5 - 1e-12))]
  out <- c(populacao = W, media = mu, mediana = mediana, gini = gini, theil_t = theil,
           atkinson_05 = atk,
           s80_s20 = if (L20 > 0) (1 - L80) / L20 else NA_real_,
           palma = if (L40 > 0) (1 - L90) / L40 else NA_real_,
           parcela_10_mais_ricos = 1 - L90, parcela_40_mais_pobres = L40,
           parcela_1_mais_ricos = 1 - L99)
  if (decimos) {
    dec <- diff(Lc[1:11])
    names(dec) <- sprintf("d%02d", 1:10)
    out <- c(out, dec)
  }
  out
}

#' Limites de divulgação aprovados em D16
#'
#' Lista usada por [classificar_divulgacao()] e publicada no site (metodologia).
#' @format Lista nomeada: `min_pessoas`, `min_domicilios` (sigilo), `min_pessoas_indice`,
#'   `semi_ic_suprimir`, `semi_ic_cautela` (índices de 0 a 1), `cv_suprimir`, `cv_cautela` (razões, em %).
#' @export
LIMITES_D16 <- list(min_pessoas = 50, min_domicilios = 20, min_pessoas_indice = 100,
                    semi_ic_suprimir = 0.08, semi_ic_cautela = 0.05, cv_suprimir = 30, cv_cautela = 15)

#' Classificação de divulgação e precisão (D16)
#'
#' Aplica as regras aprovadas em D16:
#' * **sigilo:** suprimir se houver menos de 50 pessoas ou menos de 20 domicílios na amostra;
#' * **índices de 0 a 1** (`tipo = "indice"`): suprimir se n < 100 pessoas ou semiamplitude do
#'   IC 95% > 0,08; "cautela" se a semiamplitude estiver entre 0,05 e 0,08;
#' * **razões, médias, proporções** (`tipo = "razao"`): suprimir se CV > 30%; "cautela" se
#'   15% < CV ≤ 30%.
#'
#' @param n_pessoas,n_domicilios Tamanho da amostra (registros) na célula.
#' @param estimativa,ep Estimativa e erro-padrão.
#' @param tipo `"indice"` ou `"razao"`.
#' @return Vetor de texto: `"normal"`, `"cautela"` ou `"suprimir"`.
#' @examples
#' classificar_divulgacao(c(500, 40), c(200, 30), c(0.45, 0.5), c(0.01, 0.01))
#' @export
classificar_divulgacao <- function(n_pessoas, n_domicilios, estimativa, ep,
                                   tipo = c("indice", "razao")) {
  tipo <- match.arg(tipo)
  semi <- 1.96 * ep
  cv <- 100 * ep / abs(estimativa)
  L <- LIMITES_D16
  sigilo <- n_pessoas < L$min_pessoas | n_domicilios < L$min_domicilios
  if (tipo == "indice") {
    sup <- sigilo | n_pessoas < L$min_pessoas_indice | is.na(semi) | semi > L$semi_ic_suprimir
    cau <- !sup & semi > L$semi_ic_cautela
  } else {
    sup <- sigilo | is.na(cv) | cv > L$cv_suprimir
    cau <- !sup & cv > L$cv_cautela
  }
  ifelse(sup, "suprimir", ifelse(cau, "cautela", "normal"))
}
