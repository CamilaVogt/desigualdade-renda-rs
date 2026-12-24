#' Decomposição do Theil entre e dentro de grupos
#'
#' Separa a desigualdade total em uma parte **entre** grupos (diferenças de renda média) e uma
#' parte **dentro** dos grupos.
#'
#' * Theil-T: \eqn{T = \sum_g s_g T_g + \sum_g s_g \ln(\mu_g/\mu)}, em que \eqn{s_g} é a
#'   **parcela da renda** do grupo.
#' * Theil-L: \eqn{L = \sum_g \pi_g L_g + \sum_g \pi_g \ln(\mu/\mu_g)}, em que \eqn{\pi_g} é a
#'   **parcela da população** do grupo.
#'
#' A identidade entre + dentro = total é exata (até o arredondamento numérico).
#'
#' @inheritParams lorenz_ponderada
#' @param grupo Vetor (fator, texto ou número) com o grupo de cada pessoa, sem `NA`.
#' @param indice `"T"` (Theil-T, padrão) ou `"L"` (Theil-L).
#' @param zeros Para o Theil-L: `"erro"` (padrão) ou `"excluir"`. Ignorado no Theil-T.
#' @return Lista com `total`, `entre`, `dentro`, `parcela_entre` (= entre / total) e `grupos`
#'   (`data.frame` com população, parcela de população, parcela de renda, média, índice do grupo
#'   e contribuição para o termo de dentro).
#' @examples
#' decompor_theil(c(1, 2, 3, 10, 20, 30), grupo = c("a", "a", "a", "b", "b", "b"))
#' @export
decompor_theil <- function(y, w = NULL, grupo, indice = c("T", "L"), zeros = c("erro", "excluir")) {
  indice <- match.arg(indice)
  zeros <- match.arg(zeros)
  if (is.null(w)) w <- rep(1, length(y))
  if (length(grupo) != length(y)) stop("decompor_theil: `grupo` tem comprimento diferente de `y`.", call. = FALSE)
  if (anyNA(grupo)) stop("decompor_theil: há NA em `grupo`.", call. = FALSE)
  if (indice == "L" && zeros == "excluir" && any(y == 0)) {
    warning("decompor_theil: ", sum(y == 0), " renda(s) zero excluída(s) do Theil-L.", call. = FALSE)
    manter <- y != 0
    y <- y[manter]; w <- w[manter]; grupo <- grupo[manter]
  }
  d <- preparar_renda(y, w, zeros = if (indice == "L") "erro" else "manter",
                      indicador = "decompor_theil")
  # preparar_renda remove pesos zero; alinhar o grupo
  g <- if (any(w == 0)) grupo[w > 0] else grupo
  g <- as.character(g)
  f_idx <- if (indice == "T") theil_t else function(y, w) theil_l(y, w)
  total <- f_idx(d$y, d$w)
  N <- sum(d$w)
  mu <- sum(d$w * d$y) / N
  tab <- do.call(rbind, lapply(split(seq_along(g), g), function(i) {
    wg <- d$w[i]; yg <- d$y[i]
    mug <- sum(wg * yg) / sum(wg)
    data.frame(populacao = sum(wg), media = mug,
               indice_grupo = if (mug > 0) f_idx(yg, wg) else 0)
  }))
  tab$grupo <- rownames(tab)
  rownames(tab) <- NULL
  tab$parcela_populacao <- tab$populacao / N
  tab$parcela_renda <- tab$parcela_populacao * tab$media / mu
  if (indice == "T") {
    tab$peso_dentro <- tab$parcela_renda
    entre <- sum(ifelse(tab$media > 0, tab$parcela_renda * log(tab$media / mu), 0))
  } else {
    tab$peso_dentro <- tab$parcela_populacao
    entre <- sum(tab$parcela_populacao * log(mu / tab$media))
  }
  tab$contribuicao_dentro <- tab$peso_dentro * tab$indice_grupo
  dentro <- sum(tab$contribuicao_dentro)
  list(indice = paste0("Theil-", indice), total = total, entre = entre, dentro = dentro,
       parcela_entre = entre / total,
       grupos = tab[, c("grupo", "populacao", "parcela_populacao", "parcela_renda", "media",
                        "indice_grupo", "contribuicao_dentro")])
}
