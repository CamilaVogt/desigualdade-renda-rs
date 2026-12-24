# Regressão: o Gini do pacote reproduz o da análise nacional anterior (codigo/R/funcoes_gini.R).

test_that("gini_ponderado = Gini da análise nacional (mesma definição por trapézios)", {
  arq <- testthat::test_path("..", "..", "codigo", "R", "funcoes_gini.R")
  skip_if_not(file.exists(arq), "codigo/R/funcoes_gini.R não encontrado")
  amb <- new.env()
  sys.source(arq, envir = amb)   # só define funções; não lê dados
  set.seed(20220731)
  for (i in 1:20) {
    n <- sample(50:3000, 1)
    y <- c(rep(0, sample(0:20, 1)), round(rlnorm(n, 7, runif(1, .5, 1.5)), 2))
    w <- runif(length(y), 1, 50)
    expect_equal(gini_ponderado(y, w), amb$gini_ponderado(y, w), tolerance = 1e-12)
  }
})
