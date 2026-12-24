#' Desenho amostral aproximado do Censo 2022 (desenho D3)
#'
#' Monta o objeto `survey.design` aprovado em D15:
#' * domicílio (Controle, `P0100`) como unidade primária;
#' * área de ponderação (`P0090`) como estrato, no lugar do setor, que não está no arquivo;
#' * peso `P0111`;
#' * correção de população finita pela fração efetiva da AP: o número de domicílios da AP é
#'   estimado pela soma dos pesos de **todos** os domicílios amostrados nela.
#'
#' Os dados devem conter **todas** as pessoas da área analisada (inclusive as que ficam fora do
#' universo). O universo e os recortes se definem depois, com `subset()`, para que a variância
#' seja de domínio. A função chama `convey::convey_prep()`.
#'
#' @param dados `data.frame` com uma linha por pessoa.
#' @param n_dom_ap Coluna com o número de domicílios **da população** da AP (`N_h`), por
#'   exemplo, a soma de `D0111` na AP. Use `NULL` para não aplicar a correção (desenho D2).
#' @param id,estrato,peso Nomes das colunas de domicílio, estrato e peso.
#' @return Objeto `survey.design2` preparado pelo `convey`.
#' @export
desenho_censo <- function(dados, n_dom_ap = "N_dom_ap", id = "P0100", estrato = "P0090",
                          peso = "P0111") {
  for (pk in c("survey", "convey")) {
    if (!requireNamespace(pk, quietly = TRUE)) stop("desenho_censo: instale o pacote ", pk, ".", call. = FALSE)
  }
  faltam <- setdiff(c(id, estrato, peso, n_dom_ap), names(dados))
  if (length(faltam)) stop("desenho_censo: colunas ausentes: ", paste(faltam, collapse = ", "), call. = FALSE)
  des <- survey::svydesign(
    ids = stats::as.formula(paste0("~", id)),
    strata = stats::as.formula(paste0("~", estrato)),
    weights = stats::as.formula(paste0("~", peso)),
    fpc = if (is.null(n_dom_ap)) NULL else stats::as.formula(paste0("~", n_dom_ap)),
    nest = TRUE, data = dados)
  convey::convey_prep(des)
}

#' Multiplicadores do bootstrap de Rao-Wu (uma réplica)
#'
#' Em cada estrato com \eqn{n_h} domicílios, sorteia \eqn{n_h - 1} com reposição. O
#' multiplicador do peso de cada domicílio é \eqn{m_{hi} \cdot n_h/(n_h - 1)}, em que
#' \eqn{m_{hi}} é o número de vezes que ele foi sorteado. A média dos multiplicadores, em cada
#' estrato, é 1 em esperança. Não aplica correção de população finita (ver D15).
#'
#' @param estrato Vetor com o estrato de cada **domicílio** (um elemento por domicílio).
#' @return Vetor numérico de multiplicadores, na mesma ordem de `estrato`.
#' @details Estratos com um único domicílio não admitem o procedimento e geram erro. Fixe a
#'   semente com `set.seed()` antes (o projeto usa 20220731, D17), ou use [bootstrap_rao_wu()].
#' @export
multiplicadores_rao_wu <- function(estrato) {
  if (anyNA(estrato)) stop("multiplicadores_rao_wu: há NA em `estrato`.", call. = FALSE)
  idx <- split(seq_along(estrato), estrato)
  nh <- lengths(idx)
  if (any(nh < 2L)) stop("multiplicadores_rao_wu: há estrato com um só domicílio.", call. = FALSE)
  m <- numeric(length(estrato))
  for (h in seq_along(idx)) {
    i <- idx[[h]]
    n <- length(i)
    m[i] <- tabulate(sample.int(n, n - 1L, replace = TRUE), n) * n / (n - 1)
  }
  m
}

#' Bootstrap de Rao-Wu para estatísticas ponderadas
#'
#' Repete `R` vezes: sorteia os multiplicadores por domicílio ([multiplicadores_rao_wu()]),
#' multiplica os pesos das pessoas e recalcula a estatística. Devolve as réplicas e o
#' erro-padrão (desvio-padrão das réplicas).
#'
#' @param y Vetor de rendas das pessoas no universo.
#' @param w Pesos das pessoas no universo.
#' @param dom Identificador do domicílio de cada pessoa no universo.
#' @param dom_todos,estrato_todos Identificador e estrato de **todos** os domicílios amostrados
#'   (inclusive os de fora do universo), que definem \eqn{n_h}.
#' @param estatistica Função `function(y, w)` que devolve um número ou um vetor nomeado.
#' @param R Número de réplicas (o projeto usa 500, D15).
#' @param semente Semente (o projeto usa 20220731, D17).
#' @return Lista com `estimativa` (com os pesos originais), `replicas` (matriz R × k) e
#'   `erro_padrao`.
#' @examples
#' set.seed(1)
#' dom <- rep(1:40, each = 2)
#' est <- rep(1:4, each = 10)
#' y <- rexp(80); w <- rep(5, 80)
#' bootstrap_rao_wu(y, w, dom, dom_todos = 1:40, estrato_todos = est,
#'                  estatistica = gini_ponderado, R = 20)$erro_padrao
#' @export
bootstrap_rao_wu <- function(y, w, dom, dom_todos, estrato_todos, estatistica, R = 500L,
                             semente = 20220731L) {
  if (length(dom_todos) != length(estrato_todos)) {
    stop("bootstrap_rao_wu: `dom_todos` e `estrato_todos` têm comprimentos diferentes.", call. = FALSE)
  }
  if (anyDuplicated(dom_todos)) stop("bootstrap_rao_wu: `dom_todos` tem duplicatas.", call. = FALSE)
  pos <- match(dom, dom_todos)
  if (anyNA(pos)) stop("bootstrap_rao_wu: há domicílios do universo fora de `dom_todos`.", call. = FALSE)
  est0 <- estatistica(y, w)
  set.seed(semente)
  rep <- t(vapply(seq_len(R), function(r) {
    m <- multiplicadores_rao_wu(estrato_todos)
    estatistica(y, w * m[pos])
  }, numeric(length(est0))))
  if (length(est0) == 1L) rep <- matrix(rep, ncol = 1L)
  colnames(rep) <- names(est0)
  list(estimativa = est0, replicas = rep, erro_padrao = apply(rep, 2, stats::sd))
}
