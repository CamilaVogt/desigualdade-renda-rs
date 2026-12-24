# Integra ao projeto as estimativas da análise nacional anterior (codigo/main.R ->
# gini_*.csv na raiz) e faz a CHECAGEM CRUZADA com os Parquet do RS desta análise.
#
# Checagem: recalcula, a partir de data/processed/*.parquet, o Gini do RS, dos municípios e
# das áreas de ponderação com EXATAMENTE a definição e a função da análise nacional e
# compara com os CSVs. Como as duas leituras dos microdados são independentes (vroom no
# nacional; leitura em blocos aqui), a concordância valida a conversão para Parquet.
# A definição nacional NÃO é a definição deste projeto (Fase 2 ainda em aberto).
#
# Saídas (somente agregados):
#   outputs/tabelas/nac_*.csv            estimativas nacionais para uso no site
#   outputs/tabelas/chk_nacional_vs_parquet_rs*.csv   resultado da checagem
#   outputs/tabelas/nac_PROCEDENCIA.md   origem, hashes e ressalvas
# Os CSVs originais da raiz são apenas lidos.
#
# Uso: Rscript -e "source('scripts/03_estimativas_nacionais.R', encoding = 'UTF-8')"

source(file.path("scripts", "00_config.R"), encoding = "UTF-8")
source(file.path("codigo", "R", "funcoes_gini.R"), encoding = "UTF-8")  # mesma função do nacional
suppressPackageStartupMessages(library(arrow))

ARQ_NAC <- c(brasil = "gini_brasil.csv", uf = "gini_uf.csv", municipio = "gini_municipio.csv",
             ap = "gini_area_ponderacao.csv", filtros = "log_filtros.csv")
faltam <- ARQ_NAC[!file.exists(ARQ_NAC)]
if (length(faltam)) stop("Rode antes codigo/main.R; faltam: ", paste(faltam, collapse = ", "))

ler_nac <- function(f) fread(f, encoding = "UTF-8",
                             colClasses = list(character = c("cod_uf", "cod_municipio",
                                                             "cod_area_ponderacao", "cod_pais")))
nac <- lapply(ARQ_NAC, function(f) suppressWarnings(ler_nac(f)))

# ---------------------------------------------------------------------------
# 1. Checagem cruzada: Parquet do RS x estimativas nacionais
# ---------------------------------------------------------------------------
p <- as.data.table(read_parquet(file.path(CFG$dir_processed, "pessoas_43.parquet"),
                                col_select = c("P0080", "P0090", "P0100", "P0111", "P0130", "P0170")))
d <- as.data.table(read_parquet(file.path(CFG$dir_processed, "domicilios_43.parquet"),
                                col_select = c("D0100", "D0360")))
# Mesma definição de codigo/main.R: exclui coletivos (P0130 = 06) e condições 17-19
u <- p[P0130 != "06" & !P0170 %chin% c("17", "18", "19")]
u <- merge(u, d, by.x = "P0100", by.y = "D0100")[!is.na(D0360)]
u <- u[, .(cod_municipio = P0080, cod_area_ponderacao = P0090, id_dom = P0100,
           peso = P0111, renda = D0360)]

arred <- function(dt) {
  for (v in c("gini", "gini_sem_zero", "prop_renda_zero")) set(dt, j = v, value = round(dt[[v]], 5))
  for (v in c("pop_ponderada", "renda_media_pc", "renda_mediana_pc")) set(dt, j = v, value = round(dt[[v]], 2))
  dt
}
novo <- list(
  uf = arred(resumir_gini(u, by = NULL))[, cod_uf := CFG$uf],
  municipio = arred(resumir_gini(u, by = "cod_municipio")),
  ap = arred(resumir_gini(u, by = "cod_area_ponderacao"))
)
chaves <- c(uf = "cod_uf", municipio = "cod_municipio", ap = "cod_area_ponderacao")
metricas <- c("n_obs", "n_domicilios", "pop_ponderada", "renda_media_pc", "renda_mediana_pc",
              "prop_renda_zero", "gini", "gini_sem_zero")
tol <- c(n_obs = 0, n_domicilios = 0, pop_ponderada = 0.011, renda_media_pc = 0.011,
         renda_mediana_pc = 0.011, prop_renda_zero = 1.1e-5, gini = 1.1e-5, gini_sem_zero = 1.1e-5)

detalhe <- list(); resumo <- list()
for (niv in names(chaves)) {
  k <- chaves[[niv]]
  ref <- nac[[niv]][cod_uf == CFG$uf]
  m <- merge(ref[, c(k, metricas), with = FALSE], novo[[niv]][, c(k, metricas), with = FALSE],
             by = k, suffixes = c("_nacional", "_parquet"), all = TRUE)
  so_um_lado <- m[is.na(gini_nacional) != is.na(gini_parquet) | is.na(n_obs_nacional) | is.na(n_obs_parquet), .N]
  for (mt in metricas) {
    dif <- abs(m[[paste0(mt, "_nacional")]] - m[[paste0(mt, "_parquet")]])
    resumo[[length(resumo) + 1L]] <- data.table(
      nivel = niv, metrica = mt, unidades_nacional = nrow(ref), unidades_parquet = nrow(novo[[niv]]),
      unidades_sem_par = so_um_lado, dif_abs_maxima = max(dif, na.rm = TRUE),
      unidades_acima_tolerancia = sum(dif > tol[[mt]], na.rm = TRUE), tolerancia = tol[[mt]])
  }
  m[, nivel := niv]
  setnames(m, k, "codigo")
  detalhe[[niv]] <- m
}
resumo <- rbindlist(resumo)
resumo[, aprovado := unidades_sem_par == 0 & unidades_acima_tolerancia == 0]
fwrite(resumo, file.path(CFG$dir_tabelas, "chk_nacional_vs_parquet_rs.csv"), bom = TRUE)
fwrite(rbindlist(detalhe, use.names = TRUE),
       file.path(CFG$dir_tabelas, "chk_nacional_vs_parquet_rs_detalhe.csv"), bom = TRUE)

# Universo: contagem de pessoas no log nacional x Parquet
filt_rs <- nac$filtros[cod_uf == CFG$uf]
n_univ_nac <- filt_rs[passo == "4_excl_renda_domiciliar_pc_ausente", n_registros]
n_lidas_nac <- filt_rs[passo == "0_pessoas_lidas", n_registros]

# ---------------------------------------------------------------------------
# 2. Estimativas nacionais para o site (somente agregados)
# ---------------------------------------------------------------------------
uf <- copy(nac$uf)
uf[, `:=`(posicao_gini_desc = frank(-gini, ties.method = "min"), eh_rs = cod_uf == CFG$uf)]
setorder(uf, -gini)
fwrite(nac$brasil, file.path(CFG$dir_tabelas, "nac_gini_brasil.csv"), bom = TRUE)
fwrite(uf, file.path(CFG$dir_tabelas, "nac_gini_uf.csv"), bom = TRUE)
fwrite(nac$municipio[cod_uf == CFG$uf], file.path(CFG$dir_tabelas, "nac_gini_municipio_rs.csv"), bom = TRUE)
fwrite(nac$ap[cod_uf == CFG$uf], file.path(CFG$dir_tabelas, "nac_gini_ap_rs.csv"), bom = TRUE)
fwrite(filt_rs, file.path(CFG$dir_tabelas, "nac_log_filtros_rs.csv"), bom = TRUE)

# ---------------------------------------------------------------------------
# 3. Procedência
# ---------------------------------------------------------------------------
fontes <- c(ARQ_NAC, "codigo/main.R", "codigo/R/funcoes_gini.R")
hashes <- tools::md5sum(fontes)
L <- c(
  "# Procedência das tabelas `nac_*` (estimativas nacionais)",
  "",
  sprintf("*Gerado por `scripts/03_estimativas_nacionais.R` em %s.*", format(Sys.time(), "%d/%m/%Y %H:%M")),
  "",
  "Origem: análise nacional anterior (`codigo/main.R`), com os mesmos microdados de acesso controlado.",
  "",
  "## Definição usada nessas estimativas (diferente da deste projeto, ainda em aberto na Fase 2)",
  "- Renda: D0360 atribuída a cada morador; pesos P0111.",
  "- Universo: domicílios particulares **permanentes e improvisados**; exclui coletivos e as condições 17 a 19.",
  "- Gini por Lorenz/trapézio; mediana ponderada inferior; NA se n < 30 ou renda total zero.",
  "- **Sem intervalos de confiança.** São estimativas pontuais e não podem ser comparadas entre si com significância estatística.",
  "- Valores oficiais do IBGE (população e Gini) usados naquela análise **não** foram importados; só entram na Fase 5, com os valores fornecidos pelo usuário.",
  "",
  "## Checagem cruzada com os Parquet do RS",
  sprintf("- Pessoas lidas: %s no nacional; %s no Parquet.", n_lidas_nac, nrow(p)),
  sprintf("- Universo de análise: %s no nacional; %s no Parquet.", n_univ_nac, nrow(u)),
  sprintf("- Combinações de nível e métrica aprovadas: %d de %d (detalhe em `chk_nacional_vs_parquet_rs.csv`).",
          sum(resumo$aprovado), nrow(resumo)),
  "",
  "## Arquivos de origem (MD5)",
  paste0("- `", names(hashes), "`: ", unname(hashes))
)
writeLines(enc2utf8(L), file.path(CFG$dir_tabelas, "nac_PROCEDENCIA.md"), useBytes = TRUE)

print(resumo[, .(nivel, metrica, unidades_nacional, unidades_parquet, dif_abs_maxima, aprovado)])
cat(sprintf("Universo RS: nacional %s x Parquet %s\n", n_univ_nac, nrow(u)))
cat(sprintf("Checagem: %d/%d aprovadas\n", sum(resumo$aprovado), nrow(resumo)))
