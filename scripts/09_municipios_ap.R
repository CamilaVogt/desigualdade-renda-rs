# Fase 4 — Municípios e áreas de ponderação.
#   * Gini e renda média por município (desenho D3 restrito ao município: exato, pois as APs
#     são aninhadas) e por município × cor ou raça (branca × preta ou parda, D18).
#   * Gini por área de ponderação.
#   * Características municipais calculadas dos próprios microdados e correlações com o Gini
#     (Pearson e Spearman, com n). Correlação ecológica, sem pesos, entre municípios.
#   Divulgação D16. Na tabela por cor, as populações não são publicadas (evita supressão
#   secundária por subtração).
#
# Saídas: outputs/tabelas/r4_municipios.csv, r4_municipios_cor.csv, r4_municipios_sexo_responsavel.csv, r4_ap.csv,
#         r4_correlacoes_municipais.csv
# Rodar da raiz:  Rscript -e "source('scripts/09_municipios_ap.R', encoding = 'UTF-8')"  (~5 min)

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table); library(arrow); library(parallel)
  pkgload::load_all(".", quiet = TRUE)
})
t0 <- Sys.time()
base <- as.data.table(read_parquet(file.path(CFG$dir_processed, "base_analitica_43.parquet"),
  col_select = c("P0080", "P0090", "P0100", "P0111", "N_dom_ap", "P0181", "univ_principal",
                 "renda", "cor_raca_2", "sexo_responsavel", "escolaridade", "situacao", "faixa_etaria",
                 "univ_trabalho", "nome_municipio", "nome_rgint", "nome_corede")))
base[, renda0 := fifelse(univ_principal, renda, 0)]

estimar_unidade <- function(dt, com_cor = TRUE) {
  des <- desenho_censo(dt)
  est <- function(mascara) {
    if (sum(mascara) < 2L) return(c(gini = NA, ep_gini = NA, media = NA, ep_media = NA))
    des$variables$dom_tmp <- mascara
    s <- subset(des, dom_tmp)
    g <- convey::svygini(~renda0, s); m <- survey::svymean(~renda0, s)
    # estimativa pontual pelas funções próprias (D19); o convey fornece só o EP
    c(gini = gini_ponderado(dt$renda0[mascara], dt$P0111[mascara]), ep_gini = as.numeric(survey::SE(g)),
      media = unname(coef(m)), ep_media = as.numeric(survey::SE(m)))
  }
  n_de <- function(mascara) c(n_pessoas = sum(mascara), n_domicilios = data.table::uniqueN(dt$P0100[mascara]))
  u <- dt$univ_principal
  out <- list(total = c(n_de(u), est(u)))
  if (com_cor) for (cr in c("Branca", "Preta ou parda")) {
    mk <- u & !is.na(dt$cor_raca_2) & dt$cor_raca_2 == cr
    out[[cr]] <- c(n_de(mk), est(mk))
  }
  if (com_cor) for (sr in c("Responsável homem", "Responsável mulher")) {   # D26
    mk <- u & !is.na(dt$sexo_responsavel) & dt$sexo_responsavel == sr
    out[[sr]] <- c(n_de(mk), est(mk))
  }
  out
}

cl <- makeCluster(min(12L, detectCores() - 2L))
invisible(clusterEvalQ(cl, { suppressPackageStartupMessages({ library(data.table); library(survey); library(convey) })
                            pkgload::load_all(".", quiet = TRUE); NULL }))
clusterExport(cl, "estimar_unidade")
por_mun <- split(base[, .(P0080, P0090, P0100, P0111, N_dom_ap, univ_principal, renda0, cor_raca_2, sexo_responsavel)], by = "P0080")
res_mun <- parLapply(cl, por_mun, estimar_unidade, com_cor = TRUE)
por_ap <- split(base[, .(P0080, P0090, P0100, P0111, N_dom_ap, univ_principal, renda0, cor_raca_2)], by = "P0090")
res_ap <- parLapply(cl, por_ap, estimar_unidade, com_cor = FALSE)
stopCluster(cl)

achatar <- function(res, chave) {
  rbindlist(lapply(names(res), function(k) rbindlist(lapply(names(res[[k]]), function(g)
    data.table(codigo = k, grupo = g, t(res[[k]][[g]]))))))[, nivel := chave]
}
mun <- achatar(res_mun, "municipio"); ap <- achatar(res_ap, "ap")

classificar <- function(x) {
  x[, `:=`(ic95_inf_gini = gini - 1.96 * ep_gini, ic95_sup_gini = gini + 1.96 * ep_gini,
           semi_ic95_gini = 1.96 * ep_gini,
           ic95_inf_media = media - 1.96 * ep_media, ic95_sup_media = media + 1.96 * ep_media,
           cv_media_pct = 100 * ep_media / media)]
  x[, classe_gini := classificar_divulgacao(n_pessoas, n_domicilios, gini, ep_gini, "indice")]
  x[, classe_media := classificar_divulgacao(n_pessoas, n_domicilios, media, ep_media, "razao")]
  x
}
mun <- classificar(mun); ap <- classificar(ap)

# Gini do RS (linearizado) da tabela do script 08, para comparar cada município
rs <- fread(file.path(CFG$dir_tabelas, "r4_estimativas_rs.csv"))[particao == "estado" & indicador == "gini"]
g_rs <- rs$estimativa
mun_tot <- mun[grupo == "total"]
mun_tot[, comparacao_rs := fifelse(classe_gini == "suprimir", NA_character_,
                            fifelse(ic95_inf_gini > g_rs, "acima do RS",
                            fifelse(ic95_sup_gini < g_rs, "abaixo do RS", "não difere do RS")))]
mun_tot[, faixa_gini := as.character(cut(gini, quantile(gini, c(0, 1/3, 2/3, 1)), include.lowest = TRUE,
                                         labels = c("terço menos desigual", "terço intermediário", "terço mais desigual")))]
nomes <- unique(base[, .(codigo = P0080, nome_municipio, nome_rgint, nome_corede)])
mun_tot <- merge(nomes, mun_tot, by = "codigo")
# populações: só para a tabela total (não há subtração possível sem os grupos)
pop_mun <- base[univ_principal == TRUE, .(populacao = sum(P0111)), by = .(codigo = P0080)]
mun_tot <- merge(mun_tot, pop_mun, by = "codigo")

# ---- características municipais (dos próprios microdados, universo principal, ponderadas)
u <- base[univ_principal == TRUE]
carac <- u[, .(
  log_populacao = log(sum(P0111)),
  pct_urbana = 100 * sum(P0111[situacao %chin% "Urbana"]) / sum(P0111),
  pct_preta_parda = 100 * sum(P0111[cor_raca_2 %chin% "Preta ou parda"]) / sum(P0111),
  pct_superior_25mais = 100 * sum(P0111[escolaridade %chin% "4 Superior completo"]) / sum(P0111[P0181 >= 25]),
  pct_60mais = 100 * sum(P0111[faixa_etaria %chin% "60 anos ou mais"]) / sum(P0111),
  pct_ocupados_com_renda_14mais = 100 * sum(P0111[univ_trabalho]) / sum(P0111[P0181 >= 14]),
  pct_renda_zero = 100 * sum(P0111[renda == 0]) / sum(P0111),
  pct_responsavel_mulher = 100 * sum(P0111[sexo_responsavel %chin% "Responsável mulher"]) / sum(P0111)), by = .(codigo = P0080)]
mun_tot <- merge(mun_tot, carac, by = "codigo")
mun_tot[, log_renda_media := log(media)]

vars <- c(log_renda_media = "Renda domiciliar per capita média (log)",
          log_populacao = "População (log)", pct_urbana = "% em situação urbana",
          pct_preta_parda = "% preta ou parda", pct_superior_25mais = "% com superior completo (25 anos ou mais)",
          pct_60mais = "% com 60 anos ou mais", pct_ocupados_com_renda_14mais = "% ocupados com rendimento (14 anos ou mais)",
          pct_renda_zero = "% em domicílios com renda zero",
          pct_responsavel_mulher = "% em domicílios com responsável mulher")
ok <- mun_tot[classe_gini != "suprimir"]
corr <- rbindlist(lapply(names(vars), function(v) {
  pe <- cor.test(ok$gini, ok[[v]], method = "pearson")
  sp <- suppressWarnings(cor.test(ok$gini, ok[[v]], method = "spearman", exact = FALSE))
  data.table(variavel = v, descricao = vars[[v]], n_municipios = nrow(ok),
             pearson = unname(pe$estimate), pearson_ic95_inf = pe$conf.int[1], pearson_ic95_sup = pe$conf.int[2],
             pearson_p = pe$p.value, spearman = unname(sp$estimate), spearman_p = sp$p.value)
}))
fwrite(corr, file.path(CFG$dir_tabelas, "r4_correlacoes_municipais.csv"), bom = TRUE)

setcolorder(mun_tot, c("codigo", "nome_municipio", "nome_rgint", "nome_corede", "n_pessoas", "n_domicilios", "populacao"))
fwrite(mun_tot[, !c("grupo", "nivel")], file.path(CFG$dir_tabelas, "r4_municipios.csv"), bom = TRUE)

mc <- merge(nomes, mun[grupo %chin% c("Branca", "Preta ou parda")], by = "codigo")
cols_est <- c("gini", "ep_gini", "media", "ep_media", "ic95_inf_gini", "ic95_sup_gini", "semi_ic95_gini",
              "ic95_inf_media", "ic95_sup_media", "cv_media_pct")
for (cc in cols_est) mc[classe_gini == "suprimir" & cc %like% "gini", (cc) := NA]
for (cc in cols_est) mc[classe_media == "suprimir" & cc %like% "media", (cc) := NA]
# razão de rendas médias branca / preta ou parda, só quando as duas médias são publicáveis
raz <- dcast(mc, codigo ~ grupo, value.var = "media")
setnames(raz, c("Branca", "Preta ou parda"), c("m_b", "m_pp"))
raz[, razao_media_branca_preta_parda := m_b / m_pp]
mc <- merge(mc, raz[, .(codigo, razao_media_branca_preta_parda)], by = "codigo")
mc[, `:=`(n_pessoas = fifelse(classe_gini == "suprimir" & classe_media == "suprimir", NA_integer_, n_pessoas))]
fwrite(mc[, !c("nivel", "n_domicilios")], file.path(CFG$dir_tabelas, "r4_municipios_cor.csv"), bom = TRUE)

# ---- município × sexo do responsável (D26), mesmas regras da tabela por cor (sem populações)
ms <- merge(nomes, mun[grupo %chin% c("Responsável homem", "Responsável mulher")], by = "codigo")
for (cc in cols_est) ms[classe_gini == "suprimir" & cc %like% "gini", (cc) := NA]
for (cc in cols_est) ms[classe_media == "suprimir" & cc %like% "media", (cc) := NA]
raz_s <- dcast(ms, codigo ~ grupo, value.var = "media")
setnames(raz_s, c("Responsável homem", "Responsável mulher"), c("m_h", "m_m"))
raz_s[, razao_media_resp_homem_mulher := m_h / m_m]
ms <- merge(ms, raz_s[, .(codigo, razao_media_resp_homem_mulher)], by = "codigo")
ms[, `:=`(n_pessoas = fifelse(classe_gini == "suprimir" & classe_media == "suprimir", NA_integer_, n_pessoas))]
fwrite(ms[, !c("nivel", "n_domicilios")], file.path(CFG$dir_tabelas, "r4_municipios_sexo_responsavel.csv"), bom = TRUE)

ap <- merge(ap, unique(base[, .(codigo = P0090, municipio = P0080)]), by = "codigo")
ap <- merge(ap, unique(base[, .(municipio = P0080, nome_municipio)]), by = "municipio")
fwrite(ap[, !c("grupo", "nivel")], file.path(CFG$dir_tabelas, "r4_ap.csv"), bom = TRUE)

cat("OK.", format(difftime(Sys.time(), t0, units = "mins"), digits = 3), "\n")
print(mun_tot[, .N, by = classe_gini]); print(mun_tot[, .N, by = comparacao_rs]); print(ap[, .N, by = classe_gini])
print(mc[, .N, by = .(grupo, classe_gini)]); print(ms[, .N, by = .(grupo, classe_gini)]); print(corr)
