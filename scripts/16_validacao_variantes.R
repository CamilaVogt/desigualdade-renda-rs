# Fase 5 — Investigação das diferenças entre o Gini D10 e o SIDRA 10301 (UFs com |dif| > arredondamento).
# Testa variantes de peso e de renda em RR, ES, RN e AC (maiores diferenças) e em RS e RJ (controles).
#   Rscript -e "source('scripts/16_validacao_variantes.R', encoding = 'UTF-8')"
# Saída: outputs/tabelas/v5_gini_variantes.csv (só agregados)
source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({ library(data.table); pkgload::load_all(".", quiet = TRUE) })
amb <- new.env(); sys.source(file.path("codigo", "R", "funcoes_gini.R"), envir = amb)
lay_p <- amb$ler_layout(CFG$layout_controlado, "PESS", c("P0100", "P0111", "P0130", "P0170"))
lay_d <- amb$ler_layout(CFG$layout_controlado, "DOMI", c("D0100", "D0111", "D0350", "D0360"))
gi <- fread("dados_auxiliares/gini_ibge_sidra10301.csv", colClasses = c(cod = "character"))
out <- list()
for (uf in c("14", "32", "24", "12", "43", "33")) {
  p <- amb$ler_posicional(CFG$zip_controlado, sprintf("%s/Pessoas_%s_controlado.txt", uf, uf), lay_p)
  d <- amb$ler_posicional(CFG$zip_controlado, sprintf("%s/Domicilios_%s_controlado.txt", uf, uf), lay_d)
  amb$converter_numericas(p, lay_p, "P0111"); amb$converter_numericas(d, lay_d, c("D0111", "D0350", "D0360"))
  p <- merge(p, d, by.x = "P0100", by.y = "D0100", all.x = TRUE)
  u <- p[P0130 == "01" & !P0170 %chin% c("17", "18", "19") & !is.na(D0360)]
  u[, nmor := .N, by = P0100]
  out[[uf]] <- data.table(uf,
    ibge = gi[cod == uf, gini_ibge],
    base_P0111 = gini_ponderado(u$D0360, u$P0111),
    peso_D0111 = gini_ponderado(u$D0360, u$D0111),
    renda_inteira = gini_ponderado(floor(u$D0360), u$P0111),
    D0350_nmor = gini_ponderado(u$D0350 / u$nmor, u$P0111),
    sem_zeros = gini_ponderado(u[D0360 > 0]$D0360, u[D0360 > 0]$P0111))
}
r <- rbindlist(out); num <- names(r)[-(1:2)]
r[, menor_dif_abs_entre_variantes := apply(abs(as.matrix(r[, .(base_P0111, peso_D0111, renda_inteira, D0350_nmor)]) - ibge), 1, min)]
setnames(r, c("ibge"), c("gini_ibge"))
fwrite(r, file.path(CFG$dir_tabelas, "v5_gini_variantes.csv"), bom = TRUE)
print(r)
cat("OK\n")
