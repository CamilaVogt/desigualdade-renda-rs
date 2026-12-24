# Propriedades exigidas na Fase 3: igualdade = 0, concentração ≈ 1, exemplos à mão,
# invariância a escala e peso 2 = replicação.

indices_com_zero <- list(
  gini = function(y, w = NULL) gini_ponderado(y, w),
  theil_t = function(y, w = NULL) theil_t(y, w),
  atk05 = function(y, w = NULL) atkinson(y, w, epsilon = 0.5)
)
indices_positivos <- list(
  theil_l = function(y, w = NULL) theil_l(y, w),
  atk1 = function(y, w = NULL) atkinson(y, w, epsilon = 1)
)
todos <- c(indices_com_zero, indices_positivos)

test_that("igualdade perfeita dá zero em todos os índices", {
  for (nm in names(todos)) {
    expect_equal(todos[[nm]](rep(1500, 50)), 0, tolerance = 1e-12, label = nm)
    expect_equal(todos[[nm]](rep(7, 9), w = 1:9), 0, tolerance = 1e-12, label = nm)
  }
  expect_equal(razao_s80_s20(rep(3, 100)), 1)
  expect_equal(razao_palma(rep(3, 100)), 0.25)       # 10% / 40% da renda
  expect_equal(parcelas_quantis(rep(2, 20))$parcela_renda, rep(0.1, 10))
})

test_that("concentração total: Gini tende a 1, Theil-T = ln(N), Atkinson 0,5 tende a 1", {
  n <- 10000
  y <- c(rep(0, n - 1), 1e6)
  expect_equal(gini_ponderado(y), 1 - 1 / n, tolerance = 1e-12)
  expect_gt(gini_ponderado(y), 0.999)
  expect_equal(theil_t(y), log(n), tolerance = 1e-10)
  expect_equal(atkinson(y, epsilon = 0.5), 1 - 1 / n, tolerance = 1e-10)
  expect_error(theil_l(y), "zero")
  expect_error(atkinson(y, epsilon = 1), "zero")
  expect_error(razao_s80_s20(y), "zero")
  expect_error(razao_palma(y), "zero")
})

test_that("exemplos calculados à mão", {
  # y = 1, 2, 3, 4: L = .1, .3, .6, 1; G = 1 - .25 * (.1 + .4 + .9 + 1.6) = 0,25
  expect_equal(gini_ponderado(c(4, 1, 3, 2)), 0.25)
  # diferença média absoluta: sum|xi - xj| / (2 n^2 mu) = 20 / (2 * 16 * 2,5)
  expect_equal(gini_ponderado(1:4), 20 / (2 * 16 * 2.5))
  # y = 1, 1, 4: mu = 2
  expect_equal(theil_t(c(1, 1, 4)), (2 * 0.5 * log(0.5) + 2 * log(2)) / 3)
  expect_equal(theil_l(c(1, 1, 4)), (2 * log(2) + log(0.5)) / 3)
  expect_equal(atkinson(c(1, 1, 4), epsilon = 0.5), 1 - (4 / 3)^2 / 2)
  expect_equal(atkinson(c(1, 1, 4), epsilon = 1), 1 - 4^(1 / 3) / 2)
  # quintos de 1..10: grupos de 2 pessoas, renda total 55
  expect_equal(parcelas_quantis(1:10, k = 5)$parcela_renda, c(3, 7, 11, 15, 19) / 55)
  expect_equal(razao_s80_s20(1:10), 19 / 3)
  expect_equal(razao_palma(1:10), 10 / 10)          # 10 / (1+2+3+4)
  # Lorenz nos vértices
  expect_equal(lorenz_ponderada(1:4)$L, c(0, .1, .3, .6, 1))
})

test_that("divisão fracionária do peso nos cortes de quantis (empates)", {
  # 3 pessoas de peso 1 e renda 1, 2, 3; metades: a pessoa do meio é dividida ao meio
  pq <- parcelas_quantis(c(1, 2, 3), k = 2)
  expect_equal(pq$parcela_renda, c((1 + 0.5 * 2) / 6, (0.5 * 2 + 3) / 6))
  # empates: renda 5 para todos e um rico; cada décimo tem 10% da população
  y <- c(rep(5, 95), rep(100, 5))
  pq <- parcelas_quantis(y)
  expect_equal(sum(pq$parcela_renda), 1)
  expect_equal(pq$parcela_renda[1:9], rep(50 / sum(y), 9))
  expect_equal(pq$parcela_renda[10], (5 * 5 + 5 * 100) / sum(y))
})

test_that("invariância a escala (multiplicar a renda não muda os índices)", {
  set.seed(20220731)
  y <- rlnorm(500, 7, 1); w <- runif(500, 1, 20)
  for (nm in names(todos)) {
    expect_equal(todos[[nm]](y * 3.7, w), todos[[nm]](y, w), tolerance = 1e-10, label = nm)
  }
  expect_equal(razao_palma(y * 10, w), razao_palma(y, w), tolerance = 1e-10)
  expect_equal(razao_s80_s20(y * 10, w), razao_s80_s20(y, w), tolerance = 1e-10)
  expect_equal(parcelas_quantis(y * 2, w), parcelas_quantis(y, w), tolerance = 1e-10)
  # multiplicar os pesos por uma constante também não muda
  expect_equal(gini_ponderado(y, w * 9), gini_ponderado(y, w), tolerance = 1e-12)
})

test_that("peso 2 equivale a replicar a observação", {
  set.seed(20220731)
  y <- round(rlnorm(200, 7, 1.2))
  w <- sample(1:3, 200, replace = TRUE)
  y_rep <- rep(y, w)
  for (nm in names(todos)) {
    expect_equal(todos[[nm]](y, w), todos[[nm]](y_rep), tolerance = 1e-10, label = nm)
  }
  expect_equal(parcelas_quantis(y, w), parcelas_quantis(y_rep), tolerance = 1e-10)
  expect_equal(razao_palma(y, w), razao_palma(y_rep), tolerance = 1e-10)
  expect_equal(razao_s80_s20(y, w), razao_s80_s20(y_rep), tolerance = 1e-10)
  # caso mínimo
  expect_equal(gini_ponderado(c(1, 3), w = c(2, 1)), gini_ponderado(c(1, 1, 3)))
})

test_that("ordem dos dados e empates não alteram o Gini", {
  y <- c(5, 1, 5, 3, 5, 0)
  w <- c(2, 1, 3, 1, 1, 2)
  o <- c(6, 3, 1, 5, 2, 4)
  expect_equal(gini_ponderado(y[o], w[o]), gini_ponderado(y, w))
})
