# Fase 1 — Converte para Parquet os registros do Rio Grande do Sul (UF 43) dos
# microdados de acesso CONTROLADO (arquivos posicionais dentro do zip).
#
# - Lê o arquivo em blocos de CFG$linhas_por_bloco linhas (sem extrair o zip).
# - Posições, tamanhos e casas decimais vêm do layout oficial (xlsx), sem nada fixo.
# - Variáveis tipo "N" viram numéricas (com os decimais implícitos aplicados);
#   tipos "C"/"A" ficam como texto, preservando zeros à esquerda e códigos especiais.
# - Campos em branco viram NA (o significado do branco é documentado no dicionário).
# - Registra linhas lidas e mantidas em data/processed/log_conversao.csv.
#
# Uso: Rscript -e "source('scripts/01_converter_rs_parquet.R', encoding = 'UTF-8')"

source(file.path("scripts", "00_config.R"), encoding = "UTF-8")
suppressPackageStartupMessages({
  library(data.table)
  library(openxlsx)
  library(arrow)
  library(stringi)
})

# Identificadores ficam como texto mesmo sendo do tipo N no layout (são chaves, não medidas)
VARS_ID <- c("D0100", "P0100", "P0101")

ler_layout_completo <- function(arquivo, sheet) {
  d <- as.data.table(read.xlsx(arquivo, sheet, colNames = FALSE, startRow = 3))
  setnames(d, 1:7, c("var", "nome", "ini", "fim", "int", "dec", "tipo"))
  d <- d[!is.na(var) & !is.na(ini)]
  d[, `:=`(ini = as.integer(ini), fim = as.integer(fim), dec = as.integer(dec),
           tipo = gsub("[[:space:]\u00a0]", "", tipo), nome = trimws(gsub("\\s+", " ", sub("\n.*", "", nome))))]
  d[]
}

converter_bloco <- function(linhas, lay) {
  out <- vector("list", nrow(lay))
  names(out) <- lay$var
  for (k in seq_len(nrow(lay))) {
    x <- stri_trim_both(substr(linhas, lay$ini[k], lay$fim[k]))
    x[x == ""] <- NA_character_
    if (lay$tipo[k] == "N" && !lay$var[k] %in% VARS_ID) {
      out[[k]] <- as.numeric(x) / 10^lay$dec[k]
    } else {
      out[[k]] <- x
    }
  }
  setDT(out)
}

converter_arquivo <- function(tipo_reg, sheet) {
  lay <- ler_layout_completo(CFG$layout_controlado, sheet)
  interno <- sprintf("%s/%s_%s_controlado.txt", CFG$uf, tipo_reg, CFG$uf)
  destino <- file.path(CFG$dir_processed, sprintf("%s_%s.parquet", tolower(tipo_reg), CFG$uf))
  larg_esperada <- max(lay$fim)

  # unz() não permite leitura incremental neste R; usa-se "unzip -p" em fluxo (sem extrair)
  unzip_bin <- Sys.which("unzip")
  if (unzip_bin == "") unzip_bin <- "C:/Program Files/Git/usr/bin/unzip.exe"
  if (!file.exists(unzip_bin)) stop("Executável 'unzip' não encontrado (instale Git for Windows).")
  # shortPathName evita aspas, que o cmd.exe do pipe() descarta em caminhos com espaços
  con <- pipe(sprintf("%s -p %s %s", shortPathName(unzip_bin),
                      shortPathName(normalizePath(CFG$zip_controlado)), interno), open = "r")
  on.exit(close(con))
  blocos <- list(); n_lidas <- 0L; n_mantidas <- 0L; n_largura_errada <- 0L; i <- 0L
  repeat {
    linhas <- readLines(con, n = CFG$linhas_por_bloco, warn = FALSE, encoding = "latin1")
    if (length(linhas) == 0L) break
    i <- i + 1L
    linhas <- sub("\r$", "", linhas)
    n_lidas <- n_lidas + length(linhas)
    n_largura_errada <- n_largura_errada + sum(nchar(linhas, type = "bytes") != larg_esperada)
    var_uf <- paste0(substr(lay$var[1], 1, 1), "0020")  # D0020 ou P0020
    manter <- substr(linhas, lay[var == var_uf, ini], lay[var == var_uf, fim]) == CFG$uf
    n_mantidas <- n_mantidas + sum(manter)
    blocos[[i]] <- converter_bloco(linhas[manter], lay)
    cat(sprintf("  %s: bloco %d, %s linhas acumuladas\n", tipo_reg, i, format(n_lidas, big.mark = ".", decimal.mark = ",")))
  }
  dt <- rbindlist(blocos)
  write_parquet(dt, destino, compression = "zstd")
  data.table(arquivo_origem = paste0(CFG$zip_controlado, "::", interno),
             arquivo_destino = destino, n_variaveis = nrow(lay),
             largura_registro_esperada = larg_esperada,
             linhas_lidas = n_lidas, linhas_largura_diferente = n_largura_errada,
             linhas_mantidas_uf43 = n_mantidas, blocos = i,
             tamanho_parquet_mb = round(file.size(destino) / 2^20, 1))
}

t0 <- Sys.time()
log_conv <- rbindlist(list(
  converter_arquivo("Domicilios", "DOMI"),
  converter_arquivo("Pessoas", "PESS")
))
log_conv[, data_execucao := format(Sys.time(), "%Y-%m-%d %H:%M")]
fwrite(log_conv, file.path(CFG$dir_processed, "log_conversao.csv"), bom = TRUE)
print(log_conv)
cat(sprintf("Tempo: %.1f min\n", as.numeric(difftime(Sys.time(), t0, units = "mins"))))
