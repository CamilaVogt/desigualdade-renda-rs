# Concordância com o convey (estimativas pontuais) e utilitários de desenho e bootstrap.

skip_if_not_installed("survey")
skip_if_not_installed("convey")

simular <- function(n = 4000, semente = 20220731) {
  set.seed(semente)
  dom <- rep(seq_len(n / 2), each = 2)
  ap <- rep(seq_len(20), length.out = n / 2)[dom]
  data.frame(dom = dom, ap = ap,
             y = c(rep(0, 40), rlnorm(n - 40, 7, 1)),
             w = rep(runif(n / 2, 2, 40), each = 2))
}

test_that("Gini, Theil-T, Theil-L, Atkinson e S80/S20 concordam com o convey", {
  df <- simular()
  des <- convey::convey_prep(survey::svydesign(ids = ~dom, strata = ~ap, weights = ~w, data = df))
  dpos <- subset(des, y > 0)
  pos <- df$y > 0
  # Gini: o convey usa um estimador por postos; diferença da ordem de 1/n
  expect_equal(gini_ponderado(df$y, df$w), unname(coef(convey::svygini(~y, des))), tolerance = 1e-3)
  # O convey (1.0.1) recusa zeros em svygei e svyatk, inclusive no Theil-T e no Atkinson 0,5,
  # que os admitem. Por isso a comparação desses índices é feita só com rendas positivas.
  expect_error(convey::svygei(~y, des, epsilon = 1), "positive")
  expect_error(convey::svyatk(~y, des, epsilon = 0.5), "positive")
  expect_equal(theil_t(df$y[pos], df$w[pos]), unname(coef(convey::svygei(~y, dpos, epsilon = 1))), tolerance = 1e-8)
  expect_equal(theil_l(df$y[pos], df$w[pos]), unname(coef(convey::svygei(~y, dpos, epsilon = 0))), tolerance = 1e-8)
  expect_equal(atkinson(df$y[pos], df$w[pos], 0.5), unname(coef(convey::svyatk(~y, dpos, epsilon = 0.5))), tolerance = 1e-8)
  expect_equal(atkinson(df$y[pos], df$w[pos], 1), unname(coef(convey::svyatk(~y, dpos, epsilon = 1))), tolerance = 1e-8)
  # decomposição do Theil-T contra o convey (só positivos)
  df$g <- df$ap %% 3
  dpos <- subset(convey::convey_prep(survey::svydesign(ids = ~dom, strata = ~ap, weights = ~w, data = df)), y > 0)
  cd <- coef(convey::svygeidec(~y, ~g, dpos, epsilon = 1))
  dd <- decompor_theil(df$y[pos], df$w[pos], df$g[pos], indice = "T")
  expect_equal(unname(cd[c("total", "within", "between")]), c(dd$total, dd$dentro, dd$entre), tolerance = 1e-8)
  # S80/S20: o convey usa outra regra para os quantis (sem divisão fracionária); tolerância relativa
  expect_equal(razao_s80_s20(df$y, df$w), unname(coef(convey::svyqsr(~y, des))), tolerance = 1e-2)
})

test_that("Gini próprio e do convey convergem com n grande", {
  d1 <- simular(n = 2000); d2 <- simular(n = 40000)
  dif <- function(df) {
    des <- convey::convey_prep(survey::svydesign(ids = ~1, weights = ~w, data = df))
    abs(gini_ponderado(df$y, df$w) - unname(coef(convey::svygini(~y, des))))
  }
  expect_lt(dif(d2), dif(d1))
  expect_lt(dif(d2), 1e-4)
})

test_that("desenho_censo monta o desenho D3 e reproduz o Gini pontual", {
  df <- simular()
  df$N_dom_ap <- ave(df$w, df$ap, FUN = function(x) sum(x) / 2)   # soma dos pesos por domicílio
  names(df)[names(df) == "dom"] <- "P0100"
  names(df)[names(df) == "ap"] <- "P0090"
  names(df)[names(df) == "w"] <- "P0111"
  des3 <- desenho_censo(df)
  des2 <- desenho_censo(df, n_dom_ap = NULL)
  expect_s3_class(des3, "survey.design2")
  g3 <- convey::svygini(~y, des3); g2 <- convey::svygini(~y, des2)
  expect_equal(unname(coef(g3)), unname(coef(g2)))
  expect_lt(as.numeric(survey::SE(g3)), as.numeric(survey::SE(g2)))        # a fpc reduz o EP
  expect_error(desenho_censo(df[, -1]), "ausentes")
})

test_that("multiplicadores de Rao-Wu: soma n_h por estrato, reprodutíveis com a semente", {
  est <- rep(c("a", "b", "c"), times = c(5, 8, 3))
  set.seed(20220731); m1 <- multiplicadores_rao_wu(est)
  set.seed(20220731); m2 <- multiplicadores_rao_wu(est)
  expect_identical(m1, m2)
  expect_equal(as.numeric(tapply(m1, est, sum)), c(5, 8, 3))   # (n_h - 1) * n_h / (n_h - 1)
  expect_true(all(m1 >= 0))
  expect_error(multiplicadores_rao_wu(c("a", "b", "b")), "um só")
})

test_that("bootstrap de Rao-Wu: reprodutível e próximo do EP linearizado", {
  df <- simular()
  doms <- unique(df[, c("dom", "ap")])
  b1 <- bootstrap_rao_wu(df$y, df$w, df$dom, doms$dom, doms$ap, gini_ponderado, R = 200)
  b2 <- bootstrap_rao_wu(df$y, df$w, df$dom, doms$dom, doms$ap, gini_ponderado, R = 200)
  expect_identical(b1$replicas, b2$replicas)
  expect_equal(b1$estimativa, gini_ponderado(df$y, df$w))
  des <- convey::convey_prep(survey::svydesign(ids = ~dom, strata = ~ap, weights = ~w, data = df))
  ep_lin <- as.numeric(survey::SE(convey::svygini(~y, des)))
  expect_equal(unname(b1$erro_padrao), ep_lin, tolerance = 0.25)   # mesma ordem de grandeza
  # estatística vetorial
  bv <- bootstrap_rao_wu(df$y, df$w, df$dom, doms$dom, doms$ap,
                         function(y, w) c(gini = gini_ponderado(y, w), palma = razao_palma(y, w)), R = 30)
  expect_equal(dim(bv$replicas), c(30L, 2L))
  expect_named(bv$erro_padrao, c("gini", "palma"))
})

test_that("ep_gini_linearizado concorda com convey::svygini (estratos e conglomerados, sem fpc)", {
  df <- simular()
  des <- convey::convey_prep(survey::svydesign(ids = ~dom, strata = ~ap, weights = ~w, data = df))
  ep_c <- as.numeric(survey::SE(convey::svygini(~y, des)))
  r <- ep_gini_linearizado(df$y, df$w, df$dom, df$ap)
  expect_equal(r$ep, ep_c, tolerance = 0.01)
  expect_equal(sum(df$w * r$z), 0, tolerance = 1e-10)
  expect_equal(r$gini, gini_ponderado(df$y, df$w))
  # com empates fortes (amontoamento)
  df$y <- round(df$y / 500) * 500
  des <- convey::convey_prep(survey::svydesign(ids = ~dom, strata = ~ap, weights = ~w, data = df))
  expect_equal(ep_gini_linearizado(df$y, df$w, df$dom, df$ap)$ep,
               as.numeric(survey::SE(convey::svygini(~y, des))), tolerance = 0.01)
})
