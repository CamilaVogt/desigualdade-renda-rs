# Fase 2 — Piloto metodológico.
#   1. Tabelas de fluxo dos universos (medida principal e secundária): registros, domicílios e
#      população expandida removidos em cada passo.
#   2. Piloto de incerteza do Gini do RS sob desenhos alternativos (linearização via convey) e
#      bootstrap de Rao-Wu por domicílio dentro da área de ponderação.
#   3. Precisão do Gini por município e por área de ponderação (para calibrar os critérios de
#      instabilidade) e tamanho amostral das células de recorte (para a regra de divulgação).
#
# Saídas (somente agregados):
#   outputs/tabelas/m2_*.csv, docs/metodologia_piloto.md
# Semente: 20220731 (registrada em docs/decisoes.md, D17).
#
# Rodar da raiz:  Rscript -e "source('scripts/05_metodologia_piloto.R', encoding = 'UTF-8')"

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table); library(arrow); library(survey); library(convey); library(knitr)
})
options(survey.lonely.psu = "fail")   # não há estrato com 1 domicílio; falhar se houver
t0 <- Sys.time()
SEMENTE <- 20220731L
R_BOOT <- 200L

# ---------------------------------------------------------------- dados
p <- as.data.table(read_parquet(file.path(CFG$dir_processed, "pessoas_43.parquet"),
  col_select = c("P0080", "P0090", "P0100", "P0111", "P0130", "P0170", "P0181", "P0150",
                 "P0210", "P0140", "P0950", "P1070", "P1080")))
d <- as.data.table(read_parquet(file.path(CFG$dir_processed, "domicilios_43.parquet"),
  col_select = c("D0100", "D0090", "D0111", "D0360")))
p <- merge(p, d[, .(D0100, D0360)], by.x = "P0100", by.y = "D0100", all.x = TRUE)

# fpc aproximada: domicílios da população na AP = soma dos pesos de TODOS os domicílios
# amostrados na AP (todas as espécies); n_h = nº de domicílios amostrados.
fpc_ap <- d[, .(N_dom_ap = sum(D0111), n_dom_ap = .N), by = .(P0090 = D0090)]
p <- merge(p, fpc_ap, by = "P0090", all.x = TRUE)
stopifnot(!anyNA(p$N_dom_ap), all(p$N_dom_ap >= p$n_dom_ap))

# Fração amostral efetiva por município (n / soma dos pesos), agrupada nas 5 frações nominais
# descritas no texto metodológico do IBGE fornecido pelo usuário (5%, 10%, 20%, 33%, 50%).
d_mun <- as.data.table(read_parquet(file.path(CFG$dir_processed, "domicilios_43.parquet"),
  col_select = c("D0080", "D0090", "D0111")))
fr_mun <- d_mun[, .(n_dom = .N, N_dom = sum(D0111)), by = .(municipio = D0080)][, f := n_dom / N_dom]
fr_mun[, fracao_nominal := cut(f, c(0, .07, .15, .25, .40, 1),
                               labels = c("5%", "10%", "20%", "33%", "50%"))]
fr_res <- fr_mun[, .(municipios = .N, f_min = min(f), f_mediana = median(f), f_max = max(f),
                     domicilios_pop_min = min(N_dom), domicilios_pop_max = max(N_dom)),
                 keyby = fracao_nominal]
fwrite(fr_mun, file.path(CFG$dir_tabelas, "m2_fracao_amostral_municipio.csv"), bom = TRUE)
fwrite(fr_res, file.path(CFG$dir_tabelas, "m2_fracao_amostral_resumo.csv"), bom = TRUE)
fr_ap <- merge(d_mun[, .(f_ap = .N / sum(D0111), municipio = D0080[1]), by = D0090],
               fr_mun[, .(municipio, f_mun = f)], by = "municipio")[, razao := f_ap / f_mun]
fr_ap_q <- quantile(fr_ap$razao, c(0, .01, .5, .99, 1))
rm(d_mun)

# ---------------------------------------------------------------- 1. fluxos
passo <- function(dt, rotulo) dt[, .(passo = rotulo, registros = .N,
  domicilios = uniqueN(P0100), populacao = sum(P0111))]

f <- list()
f[[1]] <- passo(p, "Pessoas no arquivo do RS")
x <- p[P0130 != "06"];               f[[2]] <- passo(x, "Exclui domicílios coletivos (P0130 = 6)")
x <- x[P0130 != "05"];               f[[3]] <- passo(x, "Exclui domicílios improvisados (P0130 = 5)")
x <- x[!P0170 %chin% c("17","18","19")]; f[[4]] <- passo(x, "Exclui pensionistas, empregados domésticos e parentes (P0170 = 17 a 19)")
x <- x[!is.na(D0360)];               f[[5]] <- passo(x, "Exclui renda domiciliar per capita em branco (D0360)")
univ <- x
f[[6]] <- passo(univ[D0360 > 0], "Robustez: exclui renda domiciliar per capita zero")
fluxo_p <- rbindlist(f)
fluxo_p[, `:=`(registros_removidos = shift(registros) - registros,
               domicilios_removidos = shift(domicilios) - domicilios,
               populacao_removida = round(shift(populacao) - populacao))]
fluxo_p[, populacao := round(populacao)]
fwrite(fluxo_p, file.path(CFG$dir_tabelas, "m2_fluxo_universo_principal.csv"), bom = TRUE)

# Medida secundária: rendimento de todos os trabalhos (P1080), ocupados de 16 a 64 anos,
# em domicílios particulares permanentes. Duas variantes quanto às condições 17-19.
g <- list()
y <- p[P0130 == "01"];             g[[1]] <- passo(y, "Moradores de domicílios particulares permanentes (P0130 = 1)")
y <- y[P0181 >= 16 & P0181 <= 64]; g[[2]] <- passo(y, "Idade de 16 a 64 anos (P0181)")
y <- y[P0950 %chin% "1"];          g[[3]] <- passo(y, "Ocupados na semana de referência (P0950 = 1)")
y <- y[P1070 %chin% "1"];          g[[4]] <- passo(y, "Rendimento do trabalho em dinheiro, produtos ou mercadorias (P1070 = 1)")
y <- y[!is.na(P1080)];             g[[5]] <- passo(y, "Rendimento de todos os trabalhos preenchido (P1080)")
sec <- y
g[[6]] <- passo(sec[!P0170 %chin% c("17","18","19")], "Variante: exclui condições 17 a 19, como na medida principal")
fluxo_s <- rbindlist(g)
fluxo_s[, `:=`(registros_removidos = shift(registros) - registros,
               domicilios_removidos = shift(domicilios) - domicilios,
               populacao_removida = round(shift(populacao) - populacao))]
fluxo_s[, populacao := round(populacao)]
fwrite(fluxo_s, file.path(CFG$dir_tabelas, "m2_fluxo_universo_secundaria.csv"), bom = TRUE)
detalhe_sec <- data.table(
  item = c("Ocupados 16-64 com P1070 em branco (sem P1080)", "Ocupados 16-64 com P1070 = 2 (outra forma)",
           "P1080 = 0 entre os selecionados", "Condições 17 a 19 entre os selecionados"),
  registros = c(p[P0130 == "01" & P0181 %between% c(16, 64) & P0950 %chin% "1" & is.na(P1070), .N],
                p[P0130 == "01" & P0181 %between% c(16, 64) & P0950 %chin% "1" & P1070 %chin% "2", .N],
                sec[P1080 == 0, .N], sec[P0170 %chin% c("17","18","19"), .N]))
fwrite(detalhe_sec, file.path(CFG$dir_tabelas, "m2_fluxo_secundaria_detalhe.csv"), bom = TRUE)

# ---------------------------------------------------------------- 2. piloto de incerteza (RS)
p[, renda := fifelse(is.na(D0360), 0, D0360)]
p[, no_universo := P0130 == "01" & !P0170 %chin% c("17","18","19") & !is.na(D0360)]

des_def <- list(
  D1_so_pesos        = list(ids = ~1,     strata = NULL,   fpc = NULL),
  D2_dom_estrato_ap  = list(ids = ~P0100, strata = ~P0090, fpc = NULL),
  D3_d2_com_fpc      = list(ids = ~P0100, strata = ~P0090, fpc = ~N_dom_ap)
)
mk_des <- function(dt, def) {
  convey_prep(svydesign(ids = def$ids, strata = def$strata, fpc = def$fpc,
                        weights = ~P0111, data = dt, nest = TRUE))
}
gini_lin <- function(dt, def) {
  ds <- subset(mk_des(dt, def), no_universo)
  r <- svygini(~renda, ds)
  c(gini = unname(coef(r)), ep = unname(SE(r)))
}
pil <- rbindlist(lapply(names(des_def), function(nm) {
  r <- gini_lin(p, des_def[[nm]]); data.table(metodo = nm, gini = r["gini"], ep = r["ep"])
}))

# Bootstrap de Rao-Wu (reamostra n_h - 1 domicílios com reposição em cada AP), sem fpc.
gini_ord <- function(y, w) {          # y já ordenado; Lorenz por trapézios
  pw <- w / sum(w); L <- cumsum(y * w) / sum(y * w)
  1 - sum(pw * (L + c(0, L[-length(L)])))
}
u <- p[no_universo == TRUE][order(renda)]
dom <- unique(u[, .(P0100, P0090)])
dom_all <- unique(p[, .(P0100, P0090)])          # todos os domicílios da AP contam para n_h
dom_all[, idx := seq_len(.N), by = P0090]
dom_all[, n_h := .N, by = P0090]
u[, pos := match(P0100, dom_all$P0100)]
set.seed(SEMENTE)
boot <- numeric(R_BOOT)
for (r in seq_len(R_BOOT)) {
  m <- dom_all[, .(m = tabulate(sample.int(.N, .N - 1L, replace = TRUE), .N)), by = P0090]$m
  # a ordem de dom_all é por P0090 após o agrupamento; garantir alinhamento
  if (r == 1L) ordem_m <- dom_all[, .(P0100), by = P0090]$P0100
  mult <- m[match(dom_all$P0100, ordem_m)] * dom_all$n_h / (dom_all$n_h - 1)
  boot[r] <- gini_ord(u$renda, u$P0111 * mult[u$pos])
}
g_pt <- gini_ord(u$renda, u$P0111)
pil <- rbind(pil, data.table(metodo = sprintf("B1_bootstrap_rao_wu_R%d", R_BOOT), gini = g_pt, ep = sd(boot)))
pil[, `:=`(cv_pct = 100 * ep / gini, ic95_inf = gini - 1.96 * ep, ic95_sup = gini + 1.96 * ep,
           razao_ep_vs_D2 = ep / ep[metodo == "D2_dom_estrato_ap"])]
fwrite(pil, file.path(CFG$dir_tabelas, "m2_piloto_incerteza_rs.csv"), bom = TRUE)
print(pil)

# Gini por grupo no RS (domínios), desenho D3
des3 <- subset(mk_des(p, des_def$D3_d2_com_fpc), no_universo)
grp <- function(var, rotulo) {
  r <- svyby(as.formula("~renda"), as.formula(paste0("~", var)), des3, svygini)
  n <- p[no_universo == TRUE, .(n_pessoas = .N, n_domicilios = uniqueN(P0100)), by = var]
  out <- data.table(recorte = rotulo, categoria = as.character(r[[var]]),
                    gini = r$renda, ep = SE(r))
  merge(out, n[, .(categoria = as.character(get(var)), n_pessoas, n_domicilios)], by = "categoria")
}
pil_grp <- rbind(grp("P0210", "Cor ou raça (P0210)"), grp("P0150", "Sexo (P0150)"),
                 grp("P0140", "Situação do domicílio (P0140)"))
pil_grp[, `:=`(cv_pct = 100 * ep / gini, semi_ic95 = 1.96 * ep)]
fwrite(pil_grp, file.path(CFG$dir_tabelas, "m2_piloto_incerteza_grupos_rs.csv"), bom = TRUE)

# ---------------------------------------------------------------- 3. precisão por unidade
# AP aninhada no município => a variância de domínio do município é a do desenho restrito a ele.
unid <- function(chave) {
  rbindlist(lapply(split(p, by = chave), function(dt) {
    r2 <- gini_lin(dt, des_def$D2_dom_estrato_ap)
    r3 <- gini_lin(dt, des_def$D3_d2_com_fpc)
    du <- dt[no_universo == TRUE]
    data.table(codigo = dt[[chave]][1], n_pessoas = nrow(du), n_domicilios = uniqueN(du$P0100),
               fracao_amostral_dom = uniqueN(dt$P0100) / sum(unique(dt[, .(P0090, N_dom_ap)])$N_dom_ap),
               gini = r3["gini"], ep_sem_fpc = r2["ep"], ep_com_fpc = r3["ep"])
  }))
}
prec_mun <- unid("P0080"); prec_ap <- unid("P0090")
for (x in list(prec_mun, prec_ap)) {
  x[, `:=`(cv_pct = 100 * ep_com_fpc / gini, semi_ic95 = 1.96 * ep_com_fpc,
           cv_pct_sem_fpc = 100 * ep_sem_fpc / gini, semi_ic95_sem_fpc = 1.96 * ep_sem_fpc)]
}
fwrite(prec_mun, file.path(CFG$dir_tabelas, "m2_precisao_gini_municipio.csv"), bom = TRUE)
fwrite(prec_ap, file.path(CFG$dir_tabelas, "m2_precisao_gini_ap.csv"), bom = TRUE)

resumo_prec <- rbindlist(lapply(list(Municipio = prec_mun, AP = prec_ap), function(x) {
  data.table(estatistica = c("mínimo", "p10", "mediana", "p90", "máximo"),
    n_pessoas = quantile(x$n_pessoas, c(0, .1, .5, .9, 1), type = 1),
    cv_pct = quantile(x$cv_pct, c(0, .1, .5, .9, 1)),
    semi_ic95 = quantile(x$semi_ic95, c(0, .1, .5, .9, 1)),
    semi_ic95_sem_fpc = quantile(x$semi_ic95_sem_fpc, c(0, .1, .5, .9, 1)))
}), idcol = "nivel")
fwrite(resumo_prec, file.path(CFG$dir_tabelas, "m2_precisao_gini_resumo.csv"), bom = TRUE)

limiares <- CJ(nivel = c("Municipio", "AP"), semi_ic95_max = c(0.03, 0.05, 0.08))
limiares[, unidades_acima := mapply(function(nv, l) {
  x <- if (nv == "Municipio") prec_mun else prec_ap; sum(x$semi_ic95 > l) }, nivel, semi_ic95_max)]
limiares[, total := fifelse(nivel == "Municipio", nrow(prec_mun), nrow(prec_ap))]
fwrite(limiares, file.path(CFG$dir_tabelas, "m2_precisao_gini_limiares.csv"), bom = TRUE)

# APs menos precisas: peso do maior valor na renda total da AP (efeito de extremos)
top_ap <- prec_ap[order(-semi_ic95)][1:5]
ext <- univ[, .(d0360_max = max(D0360), parcela_max_pct = 100 * sum((D0360 * P0111)[D0360 == max(D0360)]) /
                  sum(D0360 * P0111)), by = .(codigo = P0090)]
top_ap <- merge(top_ap, ext, by = "codigo")[order(-semi_ic95)]
fwrite(top_ap, file.path(CFG$dir_tabelas, "m2_precisao_gini_ap_menos_precisas.csv"), bom = TRUE)

# Células de recorte município × grupo: quantas ficam abaixo de limites de n amostral
cel <- rbindlist(list(
  univ[, .(n = .N, n_dom = uniqueN(P0100)), by = .(P0080, g = paste("Cor ou raça", P0210))],
  univ[, .(n = .N, n_dom = uniqueN(P0100)), by = .(P0080, g = paste("Sexo", P0150))],
  univ[, .(n = .N, n_dom = uniqueN(P0100)), by = .(P0080, g = paste("Situação", P0140))]))
cel[, recorte := sub(" [^ ]+$", "", g)]
cel_res <- cel[, .(celulas_existentes = .N,
                   n_lt_30 = sum(n < 30), n_lt_50 = sum(n < 50), n_lt_100 = sum(n < 100),
                   dom_lt_20 = sum(n_dom < 20)), by = .(recorte, grupo = g)][order(recorte, grupo)]
fwrite(cel_res, file.path(CFG$dir_tabelas, "m2_celulas_municipio_grupo.csv"), bom = TRUE)

# ---------------------------------------------------------------- relatório gerado
fmt <- function(x, d = 0) formatC(x, format = "f", digits = d, big.mark = ".", decimal.mark = ",")
kt <- function(x, ...) paste(knitr::kable(x, format = "pipe", ...), collapse = "\n")
fp <- copy(fluxo_p)[, lapply(.SD, function(v) if (is.numeric(v)) fmt(v) else v)]
fs <- copy(fluxo_s)[, lapply(.SD, function(v) if (is.numeric(v)) fmt(v) else v)]
pi <- copy(pil)[, .(metodo, gini = fmt(gini, 4), ep = fmt(ep, 5), cv_pct = fmt(cv_pct, 2),
                    ic95 = paste0("[", fmt(ic95_inf, 4), "; ", fmt(ic95_sup, 4), "]"),
                    razao_ep_vs_D2 = fmt(razao_ep_vs_D2, 2))]
pg <- copy(pil_grp)[, .(recorte, categoria, n_pessoas = fmt(n_pessoas), gini = fmt(gini, 4),
                        ep = fmt(ep, 4), cv_pct = fmt(cv_pct, 2), semi_ic95 = fmt(semi_ic95, 3))]
rp <- copy(resumo_prec)[, .(nivel, estatistica, n_pessoas = fmt(n_pessoas), cv_pct = fmt(cv_pct, 2),
                            semi_ic95 = fmt(semi_ic95, 3), semi_ic95_sem_fpc = fmt(semi_ic95_sem_fpc, 3))]
razao_fpc <- c(mun = median(prec_mun$ep_com_fpc / prec_mun$ep_sem_fpc),
               ap = median(prec_ap$ep_com_fpc / prec_ap$ep_sem_fpc))
txt <- c(
  "# Fase 2 — Resultados do piloto metodológico (gerado por código)", "",
  sprintf("Gerado por `scripts/05_metodologia_piloto.R` em %s. Semente %d; %d réplicas bootstrap.",
          format(Sys.Date(), "%d/%m/%Y"), SEMENTE, R_BOOT), "",
  "## 0. Fração amostral efetiva por município (domicílios na amostra / soma dos pesos)", "",
  kt(copy(fr_res)[, .(fracao_nominal, municipios, f_min = fmt(100 * f_min, 1), f_mediana = fmt(100 * f_mediana, 1),
                      f_max = fmt(100 * f_max, 1), domicilios_pop_min = fmt(domicilios_pop_min),
                      domicilios_pop_max = fmt(domicilios_pop_max))]), "",
  sprintf("Frações em %%. Razão entre a fração da AP e a do município: mínimo %s, p1 %s, mediana %s, p99 %s, máximo %s.",
          fmt(fr_ap_q[1], 2), fmt(fr_ap_q[2], 2), fmt(fr_ap_q[3], 2), fmt(fr_ap_q[4], 2), fmt(fr_ap_q[5], 2)), "",
  "## 1. Fluxo do universo — medida principal (D0360)", "", kt(fp), "",
  "## 2. Fluxo do universo — medida secundária (P1080, ocupados de 16 a 64 anos)", "", kt(fs), "",
  kt(detalhe_sec), "",
  "## 3. Incerteza do Gini do RS sob desenhos alternativos", "", kt(pi), "",
  "D1: só pesos (trata pessoas como independentes). D2: domicílio como unidade primária, AP como",
  "estrato. D3: D2 com correção de população finita aproximada (domicílios da AP = soma dos pesos).",
  "B1: bootstrap de Rao-Wu por domicílio dentro da AP, sem correção de população finita.", "",
  "## 4. Gini do RS por grupo (desenho D3, estimação por domínio)", "", kt(pg), "",
  "## 5. Precisão do Gini por município e por área de ponderação (desenho D3)", "", kt(rp), "",
  sprintf("Razão mediana EP com fpc / EP sem fpc: municípios %s; APs %s.",
          fmt(razao_fpc["mun"], 2), fmt(razao_fpc["ap"], 2)), "",
  "Unidades com semiamplitude do IC 95% acima de cada limite:", "",
  kt(copy(limiares)[, semi_ic95_max := fmt(semi_ic95_max, 2)]), "",
  "As 5 APs menos precisas e a maior renda domiciliar per capita de cada uma (D08 permite máximos em `docs/`):", "",
  kt(top_ap[, .(codigo, n_pessoas = fmt(n_pessoas), gini = fmt(gini, 4), semi_ic95 = fmt(semi_ic95, 3),
                d0360_max = fmt(d0360_max), parcela_renda_do_maximo_pct = fmt(parcela_max_pct, 1))]), "",
  sprintf("Nota: o Gini por trapézios (bootstrap, análise nacional) e o do `convey` diferem em %s no RS.",
          formatC(abs(pil$gini[1] - g_pt), format = "e", digits = 1)), "",
  "## 6. Células município × grupo abaixo de limites de tamanho amostral (pessoas no universo)", "",
  kt(cel_res), "",
  sprintf("Tempo de execução: %s min.", fmt(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1)))
writeLines(enc2utf8(txt), file.path(CFG$dir_docs, "metodologia_piloto.md"), useBytes = TRUE)
cat("OK.", fmt(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1), "min\n")
