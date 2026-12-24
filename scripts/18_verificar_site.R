# Fase 6: verificação de divulgação do site renderizado (site/_site/).
#   Rscript -e "source('scripts/18_verificar_site.R', encoding = 'UTF-8')"
# Rodar depois de renderizar o site. Falha (stop) se encontrar qualquer problema.
# Saída: outputs/tabelas/f6_verificacao_site.csv (só o resultado das checagens)

source("scripts/00_config.R", encoding = "UTF-8")
suppressPackageStartupMessages({ library(data.table); pkgload::load_all(".", quiet = TRUE) })
SITE <- file.path("site", "_site")
stopifnot(dir.exists(SITE))
arq <- list.files(SITE, recursive = TRUE, full.names = TRUE)
ext <- tolower(tools::file_ext(arq))
res <- list()
chk <- function(nome, ok, detalhe = "") {
  res[[length(res) + 1L]] <<- data.table(checagem = nome, aprovado = isTRUE(ok), detalhe = detalhe)
}

# 1. Tipos de arquivo: nada de microdados nem formatos binários de dados
proib <- c("parquet", "rds", "rda", "feather", "zip", "gz", "sav", "dta", "xlsx", "sqlite", "duckdb", "gpkg")
chk("Sem arquivos de dados binários (parquet, rds, zip...)", !any(ext %in% proib),
    paste(basename(arq[ext %in% proib]), collapse = "; "))
chk("Sem arquivos NAO_PUBLICAR", !any(grepl("NAO_PUBLICAR", arq)), paste(arq[grepl("NAO_PUBLICAR", arq)], collapse = "; "))
txts <- arq[ext == "txt" & !grepl("site_libs", arq)]
chk("Sem .txt fora das bibliotecas", length(txts) == 0L, paste(txts, collapse = "; "))

# 2. CSVs publicados: sem identificadores, sem tabelas do tamanho de microdados
csvs <- arq[ext == "csv"]
ids <- c("P0100", "P0101", "D0100", "P0111", "D0111", "controle", "id_pessoa", "id_domicilio")
lin <- integer(0); com_id <- character(0); sem_classe_ok <- character(0)
L <- LIMITES_D16
for (f in csvs) {
  x <- fread(f, encoding = "UTF-8")
  lin[basename(f)] <- nrow(x)
  if (any(toupper(names(x)) %in% toupper(ids))) com_id <- c(com_id, basename(f))
  # estimativas publicadas com amostra abaixo do limite de sigilo
  if ("n_pessoas" %in% names(x)) {
    est_cols <- intersect(c("estimativa", "gini", "media"), names(x))
    for (v in est_cols) {
      ruim <- x[!is.na(get(v)) & n_pessoas < L$min_pessoas, .N]
      if (ruim > 0) sem_classe_ok <- c(sem_classe_ok, sprintf("%s:%s (%d)", basename(f), v, ruim))
    }
  }
  # células classificadas "suprimir" com valor publicado
  pares <- list(c("classificacao", "estimativa"), c("classe_gini", "gini"), c("classe_media", "media"))
  for (p in pares) if (all(p %in% names(x))) {
    ruim <- x[get(p[1]) == "suprimir" & !is.na(get(p[2])), .N]
    if (ruim > 0) sem_classe_ok <- c(sem_classe_ok, sprintf("%s:%s suprimido com valor (%d)", basename(f), p[2], ruim))
  }
}
chk("CSVs sem colunas de identificação ou peso individual", length(com_id) == 0L, paste(com_id, collapse = "; "))
chk("Nenhum CSV com 10.000 linhas ou mais", all(lin < 10000L), sprintf("máximo %d linhas (%s)", max(lin), names(which.max(lin))))
chk(sprintf("Nenhuma estimativa com menos de %d pessoas e nenhuma célula suprimida com valor", L$min_pessoas),
    length(sem_classe_ok) == 0L, paste(sem_classe_ok, collapse = "; "))
chk("Município × cor e município × sexo do responsável sem populações (D23, D26)",
    !"populacao" %in% names(fread(file.path(SITE, "dados", "municipios_cor.csv"), nrows = 1)) &&
    !"populacao" %in% names(fread(file.path(SITE, "dados", "municipios_sexo_responsavel.csv"), nrows = 1)), "")

# 3. Rendas individuais extremas (top 10, D08) não aparecem em nenhum arquivo de texto do site
top <- fread(file.path(CFG$dir_processed, "NAO_PUBLICAR_top10_rendas.csv"))
vals <- unique(top$valor[top$valor >= 100000])
texto <- arq[ext %in% c("html", "csv", "json", "js") & !grepl("site_libs", arq)]
padroes <- unique(c(formatC(vals, format = "d", big.mark = ".", decimal.mark = ","), format(vals, scientific = FALSE),
                    paste0(format(vals, scientific = FALSE), ".0"), sprintf("%.2f", vals), format(vals, scientific = TRUE)))
achados <- character(0)
for (f in texto) {
  s <- paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  for (p in padroes) if (grepl(paste0("(?<![0-9.,])", gsub(".", "\\.", p, fixed = TRUE), "(?![0-9])"), s, perl = TRUE))
    achados <- c(achados, sprintf("%s: %s", basename(f), p))
}
chk("Rendas individuais do top 10 ausentes do site", length(achados) == 0L, paste(head(achados, 10), collapse = "; "))

# 4. Tamanho total
tam <- sum(file.size(arq)) / 1024^2
chk("Tamanho total do site < 50 MB", tam < 50, sprintf("%.1f MB, %d arquivos", tam, length(arq)))

out <- rbindlist(res)
fwrite(out, file.path(CFG$dir_tabelas, "f6_verificacao_site.csv"), bom = TRUE)
print(out)
if (!all(out$aprovado)) stop("Verificação do site falhou: veja outputs/tabelas/f6_verificacao_site.csv")
cat("OK: site sem microdados e com supressão aplicada.\n")
