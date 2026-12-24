# Decomposição do Theil: entre + dentro = total.

test_that("Theil-T e Theil-L: entre + dentro = total (dados simulados com pesos)", {
  set.seed(20220731)
  n <- 3000
  g <- sample(c("A", "B", "C", "D"), n, replace = TRUE, prob = c(.4, .3, .2, .1))
  y <- rlnorm(n, meanlog = c(A = 6.5, B = 7, C = 7.5, D = 8.5)[g], sdlog = 0.8)
  w <- runif(n, 1, 30)
  for (ind in c("T", "L")) {
    d <- decompor_theil(y, w, g, indice = ind)
    expect_equal(d$entre + d$dentro, d$total, tolerance = 1e-12, label = ind)
    expect_equal(d$total, if (ind == "T") theil_t(y, w) else theil_l(y, w), tolerance = 1e-12)
    expect_equal(sum(d$grupos$parcela_populacao), 1)
    expect_equal(sum(d$grupos$parcela_renda), 1)
    expect_gt(d$entre, 0)
    expect_gt(d$dentro, 0)
  }
})

test_that("casos extremos: grupos iguais (entre = 0) e grupos internamente iguais (dentro = 0)", {
  y <- c(1, 2, 3, 1, 2, 3); g <- c(1, 1, 1, 2, 2, 2)
  expect_equal(decompor_theil(y, grupo = g)$entre, 0, tolerance = 1e-14)
  y2 <- c(1, 1, 1, 5, 5, 5)
  d2 <- decompor_theil(y2, grupo = g, indice = "L")
  expect_equal(d2$dentro, 0, tolerance = 1e-14)
  expect_equal(d2$entre, theil_l(y2), tolerance = 1e-14)
})

test_that("Theil-T com zeros e Theil-L com exclusão explícita", {
  y <- c(0, 2, 4, 0, 10, 30); g <- c("a", "a", "a", "b", "b", "b")
  d <- decompor_theil(y, grupo = g, indice = "T")
  expect_equal(d$entre + d$dentro, d$total, tolerance = 1e-12)
  expect_error(decompor_theil(y, grupo = g, indice = "L"), "zero")
  expect_warning(dl <- decompor_theil(y, grupo = g, indice = "L", zeros = "excluir"), "excluída")
  expect_equal(dl$entre + dl$dentro, dl$total, tolerance = 1e-12)
})

test_that("pesos 2 = replicação também na decomposição", {
  y <- c(1, 4, 9, 2, 30); g <- c("x", "x", "y", "y", "y"); w <- c(2, 1, 1, 3, 1)
  a <- decompor_theil(y, w, g); b <- decompor_theil(rep(y, w), grupo = rep(g, w))
  expect_equal(a$entre, b$entre, tolerance = 1e-12)
  expect_equal(a$dentro, b$dentro, tolerance = 1e-12)
})
