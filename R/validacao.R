#' Valida e prepara renda e pesos
#'
#' Função interna usada por todos os indicadores. Verifica tipos, comprimentos, valores ausentes,
#' pesos e o tratamento explícito de rendas zero e negativas.
#'
#' @param y Vetor numérico de rendas.
#' @param w Vetor numérico de pesos (o mesmo comprimento de `y`). Se `NULL`, usa pesos iguais a 1.
#' @param negativos O que fazer com rendas negativas: `"erro"` (padrão) para interromper, ou
#'   `"permitir"` para mantê-las (só faz sentido para o Gini).
#' @param zeros O que fazer com rendas iguais a zero: `"manter"` (padrão), `"erro"` para
#'   interromper, ou `"excluir"` para removê-las com aviso.
#' @param indicador Nome do indicador, usado nas mensagens.
#' @return Lista com `y` e `w` já validados (e filtrados, se `zeros = "excluir"`).
#' @keywords internal
#' @noRd
preparar_renda <- function(y, w = NULL, negativos = c("erro", "permitir"),
                           zeros = c("manter", "erro", "excluir"), indicador = "indicador") {
  negativos <- match.arg(negativos)
  zeros <- match.arg(zeros)
  if (!is.numeric(y)) stop(indicador, ": a renda `y` precisa ser numérica.", call. = FALSE)
  if (is.null(w)) w <- rep(1, length(y))
  if (!is.numeric(w)) stop(indicador, ": os pesos `w` precisam ser numéricos.", call. = FALSE)
  if (length(y) != length(w)) {
    stop(indicador, ": `y` e `w` têm comprimentos diferentes.", call. = FALSE)
  }
  if (length(y) == 0L) stop(indicador, ": vetor de renda vazio.", call. = FALSE)
  if (anyNA(y) || anyNA(w)) {
    stop(indicador, ": há valores ausentes (NA) em `y` ou `w`; trate-os antes.", call. = FALSE)
  }
  if (any(!is.finite(y)) || any(!is.finite(w))) {
    stop(indicador, ": há valores infinitos em `y` ou `w`.", call. = FALSE)
  }
  if (any(w < 0)) stop(indicador, ": há pesos negativos.", call. = FALSE)
  if (any(y < 0) && negativos == "erro") {
    stop(indicador, ": há ", sum(y < 0), " renda(s) negativa(s). Este indicador não as admite ",
         "(ou use `negativos = \"permitir\"`, quando disponível).", call. = FALSE)
  }
  if (any(y == 0)) {
    if (zeros == "erro") {
      stop(indicador, ": há ", sum(y == 0), " renda(s) zero, e o indicador não está definido ",
           "com zeros. Use `zeros = \"excluir\"` para calcular só com rendas positivas.",
           call. = FALSE)
    }
    if (zeros == "excluir") {
      warning(indicador, ": ", sum(y == 0), " renda(s) zero excluída(s) (",
              format(100 * sum(w[y == 0]) / sum(w), digits = 3), "% do peso).", call. = FALSE)
      manter <- y != 0
      y <- y[manter]
      w <- w[manter]
    }
  }
  # pesos zero não contribuem
  if (any(w == 0)) {
    y <- y[w > 0]
    w <- w[w > 0]
  }
  if (length(y) == 0L || sum(w) <= 0) stop(indicador, ": soma dos pesos igual a zero.", call. = FALSE)
  list(y = y, w = w)
}
