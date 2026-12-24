# Baixa (com cache em dados_auxiliares/) e valida as tabelas territoriais do RS:
#  - Malha municipal 2022 (geobr / IBGE)
#  - Regiões geográficas imediatas e intermediárias (API de localidades do IBGE)
#  - COREDEs (IEDE-RS, serviço "Coredes atual", SEPLAG), ligados aos municípios por
#    interseção espacial (ponto interior de cada município dentro do polígono do COREDE)
#  - Região Metropolitana de Porto Alegre (geobr::read_metro_area)
# Autorizado pelo usuário em 21/12/2026. Rodar de novo só baixa o que faltar
# (apague o arquivo para forçar novo download).
#
# Uso: Rscript -e "source('scripts/04_dados_auxiliares_rs.R', encoding = 'UTF-8')"

source(file.path("scripts", "00_config.R"), encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table)
  library(sf)
  library(geobr)
  library(jsonlite)
  library(arrow)
})
sf_use_s2(FALSE)
DIR_AUX <- "dados_auxiliares"
DIR_GEO <- file.path(DIR_AUX, "geo")
dir.create(DIR_GEO, recursive = TRUE, showWarnings = FALSE)

baixar_se_falta <- function(destino, fun) {
  if (!file.exists(destino)) { message("Baixando: ", destino); fun(destino) }
  invisible(destino)
}

# ---------------------------------------------------------------------------
# 1. Malha municipal 2022 e RM
# ---------------------------------------------------------------------------
ARQ_MUN <- file.path(DIR_GEO, "municipios_rs_2022.gpkg")
baixar_se_falta(ARQ_MUN, function(f)
  st_write(read_municipality(code_muni = "RS", year = 2022, showProgress = FALSE), f, quiet = TRUE))
mun_geo <- st_read(ARQ_MUN, quiet = TRUE)

ARQ_RM <- file.path(DIR_GEO, "regioes_metropolitanas_rs.gpkg")
ano_rm <- NA_integer_
baixar_se_falta(ARQ_RM, function(f) {
  for (a in c(2024, 2023, 2022, 2021, 2020, 2019, 2018)) {
    rm <- tryCatch(suppressWarnings(read_metro_area(year = a, showProgress = FALSE)), error = function(e) NULL)
    if (!is.null(rm)) { rm$ano_geobr <- a; st_write(rm[rm$abbrev_state == "RS", ], f, quiet = TRUE); break }
  }
})
rm_geo <- st_read(ARQ_RM, quiet = TRUE)

# ---------------------------------------------------------------------------
# 2. Regiões imediatas e intermediárias (API IBGE)
# ---------------------------------------------------------------------------
ARQ_REG <- file.path(DIR_AUX, "municipios_rs_regioes_ibge.csv")
baixar_se_falta(ARQ_REG, function(f) {
  js <- fromJSON("https://servicodados.ibge.gov.br/api/v1/localidades/estados/43/municipios", flatten = TRUE)
  fwrite(data.table(
    cod_municipio = as.character(js$id), nome_municipio = js$nome,
    cod_rgi = as.character(js[["regiao-imediata.id"]]), nome_rgi = js[["regiao-imediata.nome"]],
    cod_rgint = as.character(js[["regiao-imediata.regiao-intermediaria.id"]]),
    nome_rgint = js[["regiao-imediata.regiao-intermediaria.nome"]]
  ), f, bom = TRUE)
})
reg <- fread(ARQ_REG, colClasses = "character", encoding = "UTF-8")

# ---------------------------------------------------------------------------
# 3. COREDEs (IEDE-RS)
# ---------------------------------------------------------------------------
ARQ_COR <- file.path(DIR_GEO, "coredes_iede.geojson")
URL_COR <- "https://iede.rs.gov.br/server/rest/services/SEPLAG/coredes_atual/FeatureServer/0/query?where=1%3D1&outFields=*&outSR=4674&f=geojson"
baixar_se_falta(ARQ_COR, function(f) download.file(URL_COR, f, mode = "wb", quiet = TRUE))
cor_geo <- st_read(ARQ_COR, quiet = TRUE)

pts <- st_point_on_surface(st_transform(mun_geo, st_crs(cor_geo)))
lig <- st_join(pts[, c("code_muni", "name_muni")], cor_geo[, c("corede", "nome_corede", "rf")],
               join = st_within)
lig <- as.data.table(st_drop_geometry(lig))
lig[, cod_municipio := as.character(code_muni)]
n_por_mun <- lig[, .N, by = cod_municipio]

# ---------------------------------------------------------------------------
# 4. Tabela territorial única + validações
# ---------------------------------------------------------------------------
rm_poa <- as.data.table(st_drop_geometry(rm_geo))[grepl("Porto Alegre", name_metro)]
terr <- merge(reg, lig[, .(cod_municipio, cod_corede = corede, nome_corede, regiao_funcional = rf)],
              by = "cod_municipio", all = TRUE)
terr[, rm_porto_alegre := cod_municipio %chin% as.character(rm_poa$code_muni)]
fwrite(terr, file.path(DIR_AUX, "territorio_rs.csv"), bom = TRUE)

# Códigos de região nos microdados (P0050/P0060) x API IBGE
p <- unique(as.data.table(read_parquet(file.path(CFG$dir_processed, "pessoas_43.parquet"),
                                       col_select = c("P0050", "P0060", "P0080"))))
chk_reg <- merge(p, terr[, .(cod_municipio, cod_rgint, cod_rgi)], by.x = "P0080", by.y = "cod_municipio", all = TRUE)

val <- data.table(
  verificacao = c(
    "Municípios na malha geobr 2022", "Municípios na API do IBGE (RS)",
    "Municípios nos microdados (RS)",
    "Municípios dos microdados ausentes da tabela territorial",
    "Municípios ligados a exatamente 1 COREDE", "Municípios sem COREDE",
    "COREDEs distintos atribuídos",
    "Municípios em que P0050 ≠ região intermediária (API)",
    "Municípios em que P0060 ≠ região imediata (API)",
    "Regiões intermediárias / imediatas",
    "Municípios na RM de Porto Alegre (geobr)",
    "Ano da base de RMs do geobr"),
  valor = c(
    nrow(mun_geo), nrow(reg), uniqueN(p$P0080),
    length(setdiff(p$P0080, terr$cod_municipio)),
    n_por_mun[N == 1, .N], lig[is.na(corede), uniqueN(cod_municipio)],
    uniqueN(na.omit(lig$corede)),
    chk_reg[P0050 != cod_rgint | is.na(cod_rgint), .N],
    chk_reg[P0060 != cod_rgi | is.na(cod_rgi), .N],
    paste(uniqueN(reg$cod_rgint), uniqueN(reg$cod_rgi), sep = " / "),
    nrow(rm_poa), paste(unique(rm_geo$ano_geobr), collapse = ", "))
)
fwrite(val, file.path(CFG$dir_tabelas, "q1_validacao_territorio.csv"), bom = TRUE)
fwrite(terr[, .(n_municipios = .N), by = .(cod_corede, nome_corede, regiao_funcional)][order(as.integer(cod_corede))],
       file.path(CFG$dir_tabelas, "q1_municipios_por_corede.csv"), bom = TRUE)
print(val)
