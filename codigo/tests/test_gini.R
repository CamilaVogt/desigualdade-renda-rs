# Testes unitários das funções de Gini e mediana ponderadas.
# Sem dependências externas (mini-harness em R base). Uso (a partir da pasta "Censo 2022"):
#   Rscript codigo/tests/test_gini.R
.falhas <- 0L
test_that <- function(desc, code) {
  ok <- tryCatch({ code; TRUE }, error = function(e) { message("  ", conditionMessage(e)); FALSE })
  cat(if (ok) "[OK]   " else "[FALHA]", desc, "\n")
  if (!ok) .falhas <<- .falhas + 1L
}
.chk <- function(cond, msg) if (!isTRUE(cond)) stop(msg, call. = FALSE)
expect_equal <- function(a, b, tol = 1e-10) .chk(isTRUE(all.equal(a, b, tolerance = tol)), sprintf("esperado %s, obtido %s", format(b), format(a)))
expect_true <- function(x) .chk(x, "esperado TRUE")
expect_false <- function(x) .chk(identical(x, FALSE), "esperado FALSE")
expect_gt <- function(a, b) .chk(a > b, sprintf("%s não é > %s", a, b))
source(file.path("codigo", "R", "funcoes_gini.R"))

test_that("igualdade perfeita dá Gini = 0", {
  expect_equal(gini_ponderado(rep(1000, 50)), 0)
  expect_equal(gini_ponderado(rep(7, 4), c(1, 2, 3, 4)), 0)
})

test_that("concentração extrema: Gini = 1 - 1/n, tendendo a 1", {
  n <- 1000
  x <- c(rep(0, n - 1), 1e6)
  expect_equal(gini_ponderado(x), 1 - 1 / n)
  expect_gt(gini_ponderado(x), 0.99)
  # Com pesos: quem detém toda a renda representa 0,1% da população
  expect_equal(gini_ponderado(c(0, 100), c(999, 1)), 1 - 1 / 1000)
})

test_that("exemplo calculado à mão", {
  # Rendas 1, 2, 3, 4 (pesos iguais). Total = 10.
  # p = .25 .5 .75 1 ; L = .1 .3 .6 1
  # área sob Lorenz = .25 * [(0+.1) + (.1+.3) + (.3+.6) + (.6+1)] / 2 = .25 * 3 / 2 = .375
  # G = 1 - 2 * .375 = 0.25
  expect_equal(gini_ponderado(c(4, 1, 3, 2)), 0.25)
  # Fórmula da diferença média absoluta: sum|xi-xj| / (2 n^2 mu) = 20 / (2*16*2.5) = 0.25
  x <- c(1, 2, 3, 4)
  expect_equal(sum(abs(outer(x, x, "-"))) / (2 * length(x)^2 * mean(x)), 0.25)
})

test_that("peso inteiro equivale a replicar observações", {
  x <- c(5, 1, 9, 3); w <- c(2, 3, 1, 4)
  expect_equal(gini_ponderado(x, w), gini_ponderado(rep(x, w)))
  # e é invariante à escala dos pesos e da renda
  expect_equal(gini_ponderado(x, w * 3.7), gini_ponderado(x, w))
  expect_equal(gini_ponderado(x * 100, w), gini_ponderado(x, w))
})

test_that("ordem dos dados e empates não alteram o resultado", {
  set.seed(1)
  x <- round(rexp(500, 1 / 1000), -2); w <- runif(500, 1, 20)
  o <- sample(500)
  expect_equal(gini_ponderado(x[o], w[o]), gini_ponderado(x, w))
})

test_that("casos indefinidos retornam NA", {
  expect_true(is.na(gini_ponderado(numeric(0))))
  expect_true(is.na(gini_ponderado(c(0, 0, 0))))
  expect_true(is.na(gini_ponderado(c(1, NA))))
  expect_true(is.na(gini_ponderado(c(1, -2))))
})

test_that("mediana ponderada", {
  expect_equal(mediana_ponderada(c(1, 2, 3), c(1, 1, 1)), 2)
  expect_equal(mediana_ponderada(c(10, 20), c(1, 3)), 20)
  expect_equal(mediana_ponderada(c(10, 20, 30), c(5, 1, 1)), 10)
})

test_that("resumir_gini aplica NA para amostra pequena e renda zero", {
  dt <- data.table(
    grp = c(rep("a", 40), rep("b", 10), rep("c", 35)),
    id_dom = seq_len(85),
    peso = 1,
    renda = c(1:40, 1:10, rep(0, 35))
  )
  r <- resumir_gini(dt, by = "grp", n_min = 30)
  setkey(r, grp)
  expect_false(is.na(r["a", gini]))
  expect_true(is.na(r["b", gini]))
  expect_equal(r["b", motivo_na], "amostra_pequena(<30)")
  expect_true(is.na(r["c", gini]))
  expect_equal(r["c", motivo_na], "renda_total_zero")
  expect_equal(r["a", renda_mediana_pc], 20)
})

if (.falhas > 0L) stop(.falhas, " teste(s) falharam") else cat("Todos os testes passaram.\n")
