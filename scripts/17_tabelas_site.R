# Fase 6 — Tabelas, malhas e figuras para o site (somente agregados, com a supressão D16 aplicada).
#   Rscript -e "source('scripts/17_tabelas_site.R', encoding = 'UTF-8')"
#
# Regra: toda estimativa classificada como "suprimir" vira NA (e seu IC também) antes de chegar ao
# site. Município × cor: populações não publicadas (D23). As páginas .qmd leem só site/dados/.
# Saídas: site/dados/*.csv, site/dados/*.geojson, site/figuras/*.png (+ texto alternativo).

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({ library(data.table); library(sf) })
t0 <- Sys.time()
DIR <- file.path("site", "dados"); FIG <- file.path("site", "figuras")
for (d in c(DIR, FIG)) dir.create(d, recursive = TRUE, showWarnings = FALSE)
TAB <- function(x) fread(file.path(CFG$dir_tabelas, x), encoding = "UTF-8")
grava <- function(x, nome) fwrite(x, file.path(DIR, nome), bom = TRUE)

# Supressão: zera estimativa e IC das células "suprimir"
suprime <- function(x, valor, inf, sup, classe) {
  s <- !is.na(x[[classe]]) & x[[classe]] == "suprimir"
  for (v in intersect(c(valor, inf, sup), names(x))) set(x, which(s), v, NA)
  x
}

ROT_IND <- c(gini = "Índice de Gini", theil_t = "Índice de Theil-T", atkinson_05 = "Índice de Atkinson (ε = 0,5)",
             s80_s20 = "Razão S80/S20", palma = "Razão de Palma", parcela_10_mais_ricos = "Parcela dos 10% mais ricos",
             parcela_40_mais_pobres = "Parcela dos 40% mais pobres", parcela_1_mais_ricos = "Parcela do 1% mais rico",
             media = "Renda per capita média (R$)", mediana = "Renda per capita mediana (R$)")
ROT_PART <- c(estado = "Rio Grande do Sul", sexo = "Sexo", sexo_responsavel = "Sexo do responsável pelo domicílio", cor_raca = "Cor ou raça", cor_raca_2 = "Cor ou raça (2 grupos)",
              faixa_etaria = "Idade", escolaridade = "Escolaridade (25 anos ou mais)", situacao = "Situação do domicílio",
              rm_poa = "Região Metropolitana de Porto Alegre", regiao_intermediaria = "Região geográfica intermediária",
              regiao_imediata = "Região geográfica imediata", corede = "COREDE", municipio = "Município")

# ---- 1. Estimativas do RS (estado, recortes, regiões, municípios) em formato longo
e <- TAB("r4_estimativas_rs.csv")
e <- suprime(e, "estimativa", "ic95_inf", "ic95_sup", "classificacao")
e[, `:=`(rotulo_indicador = ROT_IND[indicador], rotulo_particao = ROT_PART[particao],
         categoria = sub("^[0-9] (?=[[:upper:]])", "", categoria, perl = TRUE))]
cols <- c("particao", "rotulo_particao", "categoria", "indicador", "rotulo_indicador", "n_pessoas", "n_domicilios",
          "populacao", "estimativa", "ep", "ic95_inf", "ic95_sup", "metodo_ep", "classificacao")
grava(e[!grepl("^d[0-9]{2}$", indicador), ..cols], "estimativas_rs.csv")
grava(e[particao == "estado" & grepl("^d[0-9]{2}$", indicador), .(decimo = as.integer(sub("d", "", indicador)),
        parcela = estimativa, ep, ic95_inf, ic95_sup)], "decimos_rs.csv")
grava(TAB("r4_lorenz_rs.csv"), "lorenz_rs.csv")

# ---- 2. Municípios (Gini e média oficiais do script 09) + demais indicadores (script 08)
m <- TAB("r4_municipios.csv")
m <- suprime(m, "gini", "ic95_inf_gini", "ic95_sup_gini", "classe_gini")
m <- suprime(m, "media", "ic95_inf_media", "ic95_sup_media", "classe_media")
outros <- dcast(e[particao == "municipio" & indicador %in% c("theil_t", "palma", "s80_s20", "parcela_10_mais_ricos",
                 "parcela_40_mais_pobres", "parcela_1_mais_ricos", "mediana")],
                categoria ~ indicador, value.var = "estimativa")
stopifnot(!anyDuplicated(outros$categoria), all(m$nome_municipio %in% outros$categoria))
m <- merge(m, outros, by.x = "nome_municipio", by.y = "categoria", all.x = TRUE)
setorder(m, codigo)
grava(m, "municipios.csv")

# ---- 3. Município × cor (sem populações) e APs
mc <- TAB("r4_municipios_cor.csv")
mc <- suprime(mc, "gini", "ic95_inf_gini", "ic95_sup_gini", "classe_gini")
mc <- suprime(mc, "media", "ic95_inf_media", "ic95_sup_media", "classe_media")
# a razão branca / preta ou parda só existe se as duas médias forem publicáveis
sup_media <- mc[classe_media == "suprimir", unique(codigo)]
mc[codigo %in% sup_media, razao_media_branca_preta_parda := NA]
stopifnot(!"populacao" %in% names(mc))
grava(mc, "municipios_cor.csv")
ms <- TAB("r4_municipios_sexo_responsavel.csv")   # D26
ms <- suprime(ms, "gini", "ic95_inf_gini", "ic95_sup_gini", "classe_gini")
ms <- suprime(ms, "media", "ic95_inf_media", "ic95_sup_media", "classe_media")
ms[codigo %in% ms[classe_media == "suprimir", unique(codigo)], razao_media_resp_homem_mulher := NA]
stopifnot(!"populacao" %in% names(ms))
grava(ms, "municipios_sexo_responsavel.csv")
ap <- TAB("r4_ap.csv")
ap <- suprime(ap, "gini", "ic95_inf_gini", "ic95_sup_gini", "classe_gini")
ap <- suprime(ap, "media", "ic95_inf_media", "ic95_sup_media", "classe_media")
setnames(ap, c("municipio", "codigo"), c("cod_municipio", "cod_ap"))
grava(ap, "areas_ponderacao.csv")

# ---- 4. Demais tabelas (já sem células suprimidas ou sem necessidade de supressão)
grava(TAB("r4_decomposicao_theil.csv"), "decomposicao_theil.csv")
grava(TAB("r4_correlacoes_municipais.csv"), "correlacoes_municipais.csv")
grava(TAB("r4_sensibilidade_estado.csv")[, !"limiar_p999"], "sensibilidade_estado.csv")
grava(TAB("r4_sensibilidade_municipios.csv"), "sensibilidade_municipios.csv")
grava(TAB("r4_theil_l_atk1_rs.csv"), "theil_l_atkinson1_rs.csv")
tr <- TAB("r4_trabalho_estimativas.csv")
tr <- suprime(tr, "estimativa", "ic95_inf", "ic95_sup", "classificacao")
ROT_TR <- replace(ROT_IND, c("media", "mediana"), c("Rendimento médio do trabalho (R$)", "Rendimento mediano do trabalho (R$)"))
tr[, `:=`(rotulo_indicador = ROT_TR[indicador], categoria = sub("^[0-9] (?=[[:upper:]])", "", categoria, perl = TRUE))]
grava(tr, "trabalho.csv")
grava(TAB("r4_trabalho_robustez.csv"), "trabalho_robustez.csv")
grava(TAB("r4_uf_d10.csv"), "ufs.csv")
grava(TAB("r4_brasil_d10.csv"), "brasil.csv")
grava(TAB("r4_base_contagens.csv"), "contagens.csv")
grava(TAB("m2_fracao_amostral_resumo.csv"), "fracao_amostral.csv")
grava(TAB("r4_evidencias_achados.csv"), "evidencias_achados.csv")
for (v in c("v5_resumo_validacao", "v5_gini_ibge", "v5_gini_trabalho_ibge", "v5_populacao_rs", "v5_gini_variantes"))
  grava(TAB(paste0(v, ".csv")), paste0(sub("^v5_", "validacao_", v), ".csv"))
vpm <- TAB("v5_populacao_municipios.csv")
grava(vpm, "validacao_populacao_municipios.csv")

# ---- 4b. Parâmetros de método (para citar no site sem digitar números à mão)
pkgload::load_all(".", quiet = TRUE)
s08 <- readLines("scripts/08_estimativas_rs.R", encoding = "UTF-8")
semente <- as.integer(sub(".*SEMENTE <- ([0-9]+)L.*", "\\1", grep("^SEMENTE <- ", s08, value = TRUE)))
r_boot <- unique(as.integer(sub(".*R = ([0-9]+).*", "\\1", grep("bootstrap", e$metodo_ep, value = TRUE))))
stopifnot(length(semente) == 1L, length(r_boot) == 1L)
grava(data.table(parametro = c("semente", "r_bootstrap", names(LIMITES_D16)),
                 valor = c(semente, r_boot, unlist(LIMITES_D16))), "parametros.csv")

# ---- 5. Malhas simplificadas (WGS84) para o leaflet
simpl <- function(x, tol) st_transform(st_simplify(st_transform(st_make_valid(x), 5880), dTolerance = tol,
                                                    preserveTopology = TRUE), 4326)
mun <- st_read("dados_auxiliares/geo/municipios_rs_2022.gpkg", quiet = TRUE)
mun <- simpl(mun[, c("code_muni")], 250)
mun$code_muni <- as.integer(mun$code_muni)
cor <- st_read("dados_auxiliares/geo/coredes_iede.geojson", quiet = TRUE)
cor <- simpl(cor[, c("nome_corede")], 400)
rm <- st_read("dados_auxiliares/geo/regioes_metropolitanas_rs.gpkg", quiet = TRUE)
rm <- rm[grepl("Porto Alegre", rm$name_metro), ]
rm <- simpl(st_sf(geometry = st_union(st_make_valid(rm))), 300)
for (f in c("municipios_rs.geojson", "coredes_rs.geojson", "rm_porto_alegre.geojson")) unlink(file.path(DIR, f))
st_write(mun, file.path(DIR, "municipios_rs.geojson"), quiet = TRUE, layer_options = "COORDINATE_PRECISION=4")
st_write(cor, file.path(DIR, "coredes_rs.geojson"), quiet = TRUE, layer_options = "COORDINATE_PRECISION=4")
st_write(rm, file.path(DIR, "rm_porto_alegre.geojson"), quiet = TRUE, layer_options = "COORDINATE_PRECISION=4")

# ---- 6. Figuras e texto alternativo
file.copy(list.files(CFG$dir_figuras, full.names = TRUE), FIG, overwrite = TRUE)

# ---- 7. Checagens de divulgação
stopifnot(
  e[classificacao == "suprimir", all(is.na(estimativa))],
  m[classe_gini == "suprimir", all(is.na(gini))],
  mc[classe_gini == "suprimir", all(is.na(gini))], mc[classe_media == "suprimir", all(is.na(media))],
  ms[classe_gini == "suprimir", all(is.na(gini))], ms[classe_media == "suprimir", all(is.na(media))],
  ap[classe_gini == "suprimir", all(is.na(gini))],
  !any(grepl("P0100|P0101|parquet|NAO_PUBLICAR", list.files("site", recursive = TRUE)))
)
tam <- file.info(list.files(DIR, full.names = TRUE))
print(data.table(arquivo = basename(rownames(tam)), kb = round(tam$size / 1024))[order(-kb)][1:8])
cat("OK.", round(as.numeric(difftime(Sys.time(), t0, units = "secs"))), "s\n")
