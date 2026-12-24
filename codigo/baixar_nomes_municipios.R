# Baixa (uma única vez) a lista oficial de municípios da API de localidades do IBGE
# e salva em dados_auxiliares/municipios_ibge.csv (código de 7 dígitos, nome, UF).
#
# Uso (a partir da pasta "Censo 2022"):
#   Rscript codigo/baixar_nomes_municipios.R
suppressPackageStartupMessages({
  library(jsonlite)
  library(data.table)
})

url <- "https://servicodados.ibge.gov.br/api/v1/localidades/municipios"
destino <- file.path("dados_auxiliares", "municipios_ibge.csv")
dir.create(dirname(destino), showWarnings = FALSE)

js <- fromJSON(url, flatten = TRUE)
# A UF fica em microrregiao.mesorregiao.UF.* (ou regiao-imediata... para municípios novos)
uf_id <- js[["microrregiao.mesorregiao.UF.id"]]
uf_sigla <- js[["microrregiao.mesorregiao.UF.sigla"]]
alt_id <- js[["regiao-imediata.regiao-intermediaria.UF.id"]]
alt_sigla <- js[["regiao-imediata.regiao-intermediaria.UF.sigla"]]
if (!is.null(alt_id)) {
  uf_id <- fifelse(is.na(uf_id), alt_id, uf_id)
  uf_sigla <- fifelse(is.na(uf_sigla), alt_sigla, uf_sigla)
}

mun <- data.table(
  cod_municipio = sprintf("%07d", as.integer(js$id)),
  nome_municipio = js$nome,
  cod_uf = sprintf("%02d", as.integer(uf_id)),
  sigla_uf = uf_sigla
)
setorder(mun, cod_municipio)
fwrite(mun, destino, bom = TRUE)
cat(sprintf("%d municípios salvos em %s\n", nrow(mun), destino))
