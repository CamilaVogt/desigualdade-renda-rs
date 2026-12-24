# Tratamento explícito de zeros, negativos e entradas inválidas (D19).

test_that("zeros: índices que os admitem calculam; Theil-L e Atkinson 1 exigem decisão", {
  y <- c(0, 0, 10, 20, 30)
  expect_silent(gini_ponderado(y))
  expect_silent(theil_t(y))
  expect_silent(atkinson(y, epsilon = 0.5))
  expect_error(theil_l(y), "zero")
  expect_error(atkinson(y, epsilon = 1), "zero")
  expect_error(atkinson(y, epsilon = 2), "zero")
  expect_warning(v <- theil_l(y, zeros = "excluir"), "excluída")
  expect_equal(v, theil_l(c(10, 20, 30)))
  expect_warning(a <- atkinson(y, epsilon = 1, zeros = "excluir"), "excluída")
  expect_equal(a, atkinson(c(10, 20, 30), epsilon = 1))
})

test_that("zeros entram no Gini como pessoas sem renda", {
  # 1 pessoa com tudo entre 2: G = 1 - 1/2
  expect_equal(gini_ponderado(c(0, 10)), 0.5)
  expect_equal(theil_t(c(0, 10)), log(2))
})

test_that("negativos: erro por padrão; o Gini aceita sob pedido explícito", {
  y <- c(-5, 0, 10, 20)
  for (f in list(gini_ponderado, theil_t, theil_l, function(y) atkinson(y, epsilon = 0.5),
                 razao_palma, razao_s80_s20, parcelas_quantis, lorenz_ponderada)) {
    expect_error(f(y), "negativ")
  }
  g <- gini_ponderado(y, negativos = "permitir")
  # média das diferenças absolutas: sum|xi-xj| = 2*(5+15+25+10+20+10) = 170; n^2 mu 2 = 16*6,25*2
  expect_equal(g, 170 / (2 * 16 * 6.25))
  expect_gt(gini_ponderado(c(-10, 0, 0, 11), negativos = "permitir"), 1)
})

test_that("entradas inválidas geram erros claros", {
  expect_error(gini_ponderado(c(1, NA, 3)), "NA")
  expect_error(gini_ponderado(1:3, w = c(1, NA, 1)), "NA")
  expect_error(gini_ponderado(1:3, w = 1:2), "comprimentos")
  expect_error(gini_ponderado(1:3, w = c(1, -1, 1)), "negativ")
  expect_error(gini_ponderado("a"), "numérica")
  expect_error(gini_ponderado(numeric(0)), "vazio")
  expect_error(gini_ponderado(c(0, 0)), "zero")
  expect_error(gini_ponderado(c(1, Inf)), "infinito")
  expect_error(atkinson(1:3, epsilon = 0), "positivo")
  expect_error(parcelas_quantis(1:3, k = 1), "inteiro")
})

test_that("pesos zero equivalem a remover a observação", {
  y <- c(1, 5, 9, 100); w <- c(1, 2, 3, 0)
  expect_equal(gini_ponderado(y, w), gini_ponderado(y[1:3], w[1:3]))
  expect_equal(theil_t(y, w), theil_t(y[1:3], w[1:3]))
})
