test_that("indicadores_resumo reproduz as funções individuais", {
  set.seed(20220731)
  y <- c(rep(0, 30), round(rlnorm(3000, 7, 1.1), 2), rep(1212, 200))
  w <- runif(length(y), 1, 40)
  r <- indicadores_resumo(y, w)
  expect_equal(r[["gini"]], gini_ponderado(y, w), tolerance = 1e-12)
  expect_equal(r[["theil_t"]], theil_t(y, w), tolerance = 1e-12)
  expect_equal(r[["atkinson_05"]], atkinson(y, w, 0.5), tolerance = 1e-12)
  expect_equal(r[["s80_s20"]], razao_s80_s20(y, w), tolerance = 1e-12)
  expect_equal(r[["palma"]], razao_palma(y, w), tolerance = 1e-12)
  expect_equal(unname(r[sprintf("d%02d", 1:10)]), parcelas_quantis(y, w)$parcela_renda, tolerance = 1e-12)
  expect_equal(r[["parcela_1_mais_ricos"]], parcela_renda(y, w, 0.99, 1), tolerance = 1e-12)
  expect_equal(r[["media"]], sum(y * w) / sum(w))
  expect_equal(r[["mediana"]], quantil_ponderado(y, w, 0.5))
  expect_equal(r[["populacao"]], sum(w))
})

test_that("indicadores_resumo: razões indefinidas viram NA, sem erro", {
  r <- indicadores_resumo(c(rep(0, 50), 1:50), decimos = FALSE)
  expect_true(is.na(r[["s80_s20"]]))
  expect_true(is.na(r[["palma"]]))
  expect_false(is.na(r[["gini"]]))
})

test_that("quantil_ponderado: exemplos e equivalência com replicação", {
  expect_equal(quantil_ponderado(1:10, prob = c(0.1, 0.5, 1)), c(1, 5, 10))
  expect_equal(quantil_ponderado(c(1, 100), w = c(3, 1), prob = 0.5), 1)
  y <- c(5, 1, 9, 3); w <- c(2, 1, 3, 1)
  expect_equal(quantil_ponderado(y, w, c(.25, .5, .9)), quantil_ponderado(rep(y, w), prob = c(.25, .5, .9)))
})

test_that("classificar_divulgacao aplica as regras de D16", {
  expect_equal(classificar_divulgacao(1000, 400, 0.45, 0.01), "normal")
  expect_equal(classificar_divulgacao(1000, 400, 0.45, 0.03), "cautela")     # semi 0,059
  expect_equal(classificar_divulgacao(1000, 400, 0.45, 0.05), "suprimir")    # semi 0,098
  expect_equal(classificar_divulgacao(49, 400, 0.45, 0.001), "suprimir")     # sigilo
  expect_equal(classificar_divulgacao(500, 19, 0.45, 0.001), "suprimir")     # sigilo
  expect_equal(classificar_divulgacao(80, 60, 0.45, 0.001), "suprimir")      # n < 100
  expect_equal(classificar_divulgacao(1000, 400, 10, 1, "razao"), "normal")  # CV 10%
  expect_equal(classificar_divulgacao(1000, 400, 10, 2, "razao"), "cautela") # CV 20%
  expect_equal(classificar_divulgacao(1000, 400, 10, 4, "razao"), "suprimir")
  expect_equal(classificar_divulgacao(1000, 400, 0.45, NA), "suprimir")
  expect_length(classificar_divulgacao(c(1, 1000), c(1, 400), c(1, 1), c(0, 0)), 2)
})
