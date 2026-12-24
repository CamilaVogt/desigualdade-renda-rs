# Fase 3 — Checagem das funções do pacote local (R/) nos dados reais do RS.
# Não é resultado final (a Fase 4 faz as estimativas com IC); serve para conferir que as funções
# rodam no universo completo, quanto tempo levam e se concordam com o convey e com a Fase 2.
#
# Saída: outputs/tabelas/f3_checagem_funcoes_rs.csv (somente agregados)
# Rodar da raiz:  Rscript -e "source('scripts/06_checagem_funcoes_rs.R', encoding = 'UTF-8')"

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table); library(arrow); library(survey); library(convey)
  pkgload::load_all(".", quiet = TRUE, export_all = FALSE)
})

p <- as.data.table(read_parquet(file.path(CFG$dir_processed, "pessoas_43.parquet"),
                                col_select = c("P0100", "P0111", "P0130", "P0170", "P0090")))
d <- as.data.table(read_parquet(file.path(CFG$dir_processed, "domicilios_43.parquet"),
                                col_select = c("D0100", "D0360")))
u <- merge(p[P0130 == "01" & !P0170 %chin% c("17", "18", "19")], d, by.x = "P0100", by.y = "D0100")
u <- u[!is.na(D0360)]
y <- u$D0360; w <- u$P0111; pos <- y > 0

tempo <- function(expr) { t <- system.time(v <- expr)[["elapsed"]]; list(v = v, t = t) }
linhas <- list()
add <- function(indicador, versao, x, convey = NA_real_) {
  linhas[[length(linhas) + 1L]] <<- data.table(indicador = indicador, versao = versao,
    valor = x$v, segundos = x$t, convey = convey, dif_convey = x$v - convey)
}
des <- convey_prep(svydesign(ids = ~1, weights = ~P0111, data = u))
dpos <- subset(des, D0360 > 0)
add("Gini", "principal (com zeros)", tempo(gini_ponderado(y, w)), coef(svygini(~D0360, des)))
add("Gini", "R1 (sem zeros)", tempo(gini_ponderado(y[pos], w[pos])), coef(svygini(~D0360, dpos)))
add("Theil-T", "principal (com zeros)", tempo(theil_t(y, w)))
add("Theil-T", "R1 (sem zeros)", tempo(theil_t(y[pos], w[pos])), coef(svygei(~D0360, dpos, epsilon = 1)))
add("Theil-L", "R1 (sem zeros)", tempo(theil_l(y[pos], w[pos])), coef(svygei(~D0360, dpos, epsilon = 0)))
add("Atkinson 0,5", "principal (com zeros)", tempo(atkinson(y, w, 0.5)))
add("Atkinson 0,5", "R1 (sem zeros)", tempo(atkinson(y[pos], w[pos], 0.5)), coef(svyatk(~D0360, dpos, epsilon = 0.5)))
add("Atkinson 1", "R1 (sem zeros)", tempo(atkinson(y[pos], w[pos], 1)), coef(svyatk(~D0360, dpos, epsilon = 1)))
add("S80/S20", "principal (com zeros)", tempo(razao_s80_s20(y, w)), coef(svyqsr(~D0360, des)))
add("Palma", "principal (com zeros)", tempo(razao_palma(y, w)))
pq <- parcelas_quantis(y, w)
add("Parcela do 1º décimo", "principal (com zeros)", list(v = pq$parcela_renda[1], t = NA_real_))
add("Parcela do 10º décimo", "principal (com zeros)", list(v = pq$parcela_renda[10], t = NA_real_))
out <- rbindlist(linhas)

# referência da Fase 2 (piloto, mesmo universo, Gini por trapézios no bootstrap)
pil <- fread(file.path(CFG$dir_tabelas, "m2_piloto_incerteza_rs.csv"))
out[, gini_fase2_convey := fifelse(indicador == "Gini" & versao %like% "principal",
                                   pil[metodo == "D2_dom_estrato_ap", gini], NA_real_)]
fwrite(out, file.path(CFG$dir_tabelas, "f3_checagem_funcoes_rs.csv"), bom = TRUE)
print(out)
