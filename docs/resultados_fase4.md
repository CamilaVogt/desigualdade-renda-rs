# Fase 4 — Resultados (gerado por código)

Gerado por `scripts/14_relatorio_fase4.R` em 22/12/2026 a partir de `outputs/tabelas/r4_*.csv`. Universo D10; renda D0360; peso P0111; IC 95%.

## 1. Panorama do RS

|Indicador                     |Estimativa |IC 95%           |Método do EP               |Classe |
|:-----------------------------|:----------|:----------------|:--------------------------|:------|
|Gini                          |0,484      |[0,482; 0,487]   |linearização (convey, D3)  |normal |
|Theil-T                       |0,466      |[0,447; 0,485]   |bootstrap Rao-Wu (R = 500) |normal |
|Atkinson (ε = 0,5)            |0,205      |[0,201; 0,208]   |bootstrap Rao-Wu (R = 500) |normal |
|S80/S20                       |13,630     |[13,469; 13,791] |bootstrap Rao-Wu (R = 500) |normal |
|Palma                         |2,917      |[2,876; 2,959]   |bootstrap Rao-Wu (R = 500) |normal |
|Parcela dos 10% mais ricos    |0,378      |[0,374; 0,381]   |bootstrap Rao-Wu (R = 500) |normal |
|Parcela dos 40% mais pobres   |0,129      |[0,129; 0,130]   |bootstrap Rao-Wu (R = 500) |normal |
|Parcela do 1% mais rico       |0,097      |[0,094; 0,101]   |bootstrap Rao-Wu (R = 500) |normal |
|Renda per capita média (R$)   |2.044      |[2.032; 2.057]   |bootstrap Rao-Wu (R = 500) |normal |
|Renda per capita mediana (R$) |1.333      |[1.331; 1.336]   |bootstrap Rao-Wu (R = 500) |normal |

Índices que não admitem zero (versão R1, só renda positiva, linearização):

|Indicador          |Versão                 |Estimativa |IC 95%         |
|:------------------|:----------------------|:----------|:--------------|
|Theil-L            |R1 (só renda positiva) |0,395      |[0,390; 0,399] |
|Atkinson (ε = 1)   |R1 (só renda positiva) |0,326      |[0,323; 0,329] |
|Theil-T            |R1 (só renda positiva) |0,444      |[0,425; 0,463] |
|Atkinson (ε = 0,5) |R1 (só renda positiva) |0,187      |[0,183; 0,190] |

## 2. Contexto nacional (universo D10, domicílios permanentes)

RS: Gini 0,484, IC [0,482; 0,487], 25ª maior desigualdade entre as 27 UFs (2 UFs têm Gini menor). Brasil: 0,542, IC [0,540; 0,543].
UFs estatisticamente menos desiguais que o RS: SC. UFs cujo IC se sobrepõe ao do RS: MT, RO, PR.
Regressão com a análise nacional (definição com improvisados): 27 de 27 UFs idênticas.

## 3. Território

Municípios por classe de divulgação do Gini: normal 474, cautela 23. Comparação com o Gini estadual: acima do RS 16, abaixo do RS 361, não difere do RS 120.
Regiões intermediárias: de 0,425 (Santa Cruz do Sul - Lajeado) a 0,512 (Porto Alegre). COREDEs: de 0,377 (Paranhana Encosta da Serra) a 0,552 (Metropolitano Delta do Jacuí). RM de Porto Alegre 0,520 × demais 0,459.

10 municípios com maior Gini:

|Município          |COREDE                       |Gini  |IC 95%         |Classe  |
|:------------------|:----------------------------|:-----|:--------------|:-------|
|Porto Alegre       |Metropolitano Delta do Jacuí |0,566 |[0,556; 0,576] |normal  |
|Muliterno          |Produção                     |0,555 |[0,525; 0,585] |normal  |
|Água Santa         |Nordeste                     |0,553 |[0,510; 0,596] |normal  |
|Nova Ramada        |Noroeste Colonial            |0,549 |[0,502; 0,595] |normal  |
|Charrua            |Norte                        |0,544 |[0,509; 0,578] |normal  |
|Jóia               |Noroeste Colonial            |0,542 |[0,492; 0,591] |normal  |
|Tiradentes do Sul  |Celeiro                      |0,541 |[0,492; 0,590] |normal  |
|São Valério do Sul |Celeiro                      |0,533 |[0,479; 0,587] |cautela |
|Gentil             |Produção                     |0,531 |[0,485; 0,576] |normal  |
|Rondinha           |Rio da Várzea                |0,530 |[0,497; 0,563] |normal  |

10 municípios com menor Gini:

|Município             |COREDE                     |Gini  |IC 95%         |Classe |
|:---------------------|:--------------------------|:-----|:--------------|:------|
|Alto Feliz            |Vale do Caí                |0,284 |[0,258; 0,310] |normal |
|Relvado               |Vale do Taquari            |0,285 |[0,265; 0,306] |normal |
|Presidente Lucena     |Paranhana Encosta da Serra |0,288 |[0,265; 0,312] |normal |
|São José do Hortêncio |Vale do Caí                |0,293 |[0,276; 0,310] |normal |
|Santa Maria do Herval |Paranhana Encosta da Serra |0,296 |[0,268; 0,323] |normal |
|Vale Real             |Vale do Caí                |0,297 |[0,279; 0,314] |normal |
|Morro Reuter          |Paranhana Encosta da Serra |0,301 |[0,285; 0,317] |normal |
|Nova Hartz            |Vale do Rio dos Sinos      |0,304 |[0,285; 0,324] |normal |
|São Vendelino         |Vale do Caí                |0,308 |[0,288; 0,328] |normal |
|Mampituba             |Litoral                    |0,310 |[0,290; 0,330] |normal |

Municípios × cor ou raça (Gini): Branca/normal 461; Preta ou parda/cautela 123; Preta ou parda/suprimir 101; Preta ou parda/normal 273; Branca/cautela 35; Branca/suprimir 1.

Municípios × sexo do responsável (Gini): Responsável homem/normal 420; Responsável mulher/cautela 98; Responsável homem/cautela 75; Responsável mulher/normal 375; Responsável mulher/suprimir 24; Responsável homem/suprimir 2. Razão das médias responsável homem / mulher (municípios com as duas médias publicáveis, n = 497): mediana 1,20; acima de 1 em 443.

## 4. Recortes (renda domiciliar per capita da pessoa)

|Recorte          |Grupo                                      |n amostra |Gini  |IC Gini        |Média (R$) |IC média       |
|:----------------|:------------------------------------------|:---------|:-----|:--------------|:----------|:--------------|
|sexo             |Homens                                     |677.904   |0,486 |[0,483; 0,489] |2.078      |[2.064; 2.093] |
|sexo             |Mulheres                                   |710.292   |0,483 |[0,480; 0,485] |2.014      |[2.002; 2.026] |
|sexo_responsavel |Responsável homem                          |767.734   |0,481 |[0,477; 0,485] |2.272      |[2.251; 2.293] |
|sexo_responsavel |Responsável mulher                         |620.462   |0,481 |[0,479; 0,484] |1.796      |[1.785; 1.806] |
|cor_raca         |Amarela                                    |838       |0,565 |[0,511; 0,619] |3.469      |[2.745; 4.194] |
|cor_raca         |Branca                                     |1.094.062 |0,484 |[0,481; 0,487] |2.222      |[2.207; 2.237] |
|cor_raca         |Indígena                                   |10.541    |0,510 |[0,490; 0,531] |866        |[815; 918]     |
|cor_raca         |Parda                                      |207.163   |0,440 |[0,436; 0,444] |1.431      |[1.418; 1.444] |
|cor_raca         |Preta                                      |76.037    |0,431 |[0,426; 0,436] |1.345      |[1.328; 1.362] |
|cor_raca_2       |Branca                                     |1.094.062 |0,484 |[0,481; 0,487] |2.222      |[2.207; 2.237] |
|cor_raca_2       |Preta ou parda                             |283.200   |0,437 |[0,435; 0,440] |1.405      |[1.394; 1.416] |
|faixa_etaria     |0 a 14 anos                                |243.799   |0,492 |[0,489; 0,495] |1.395      |[1.382; 1.407] |
|faixa_etaria     |15 a 29 anos                               |273.593   |0,455 |[0,452; 0,458] |1.749      |[1.736; 1.762] |
|faixa_etaria     |30 a 44 anos                               |297.832   |0,484 |[0,482; 0,487] |2.159      |[2.142; 2.176] |
|faixa_etaria     |45 a 59 anos                               |279.147   |0,477 |[0,473; 0,481] |2.315      |[2.292; 2.338] |
|faixa_etaria     |60 anos ou mais                            |294.316   |0,466 |[0,457; 0,474] |2.520      |[2.479; 2.562] |
|escolaridade     |1 Sem instrução ou fundamental incompleto  |402.315   |0,386 |[0,384; 0,389] |1.491      |[1.484; 1.498] |
|escolaridade     |2 Fundamental completo ou médio incompleto |150.323   |0,414 |[0,411; 0,417] |1.623      |[1.611; 1.636] |
|escolaridade     |3 Médio completo ou superior incompleto    |266.699   |0,425 |[0,422; 0,428] |2.175      |[2.162; 2.188] |
|escolaridade     |4 Superior completo                        |147.250   |0,451 |[0,443; 0,458] |4.498      |[4.426; 4.569] |
|situacao         |Rural                                      |304.139   |0,468 |[0,465; 0,472] |1.646      |[1.631; 1.662] |
|situacao         |Urbana                                     |1.084.548 |0,484 |[0,482; 0,487] |2.101      |[2.087; 2.115] |

Razões de médias (EP bootstrap): branca / preta ou parda 1,58 (0,008); homens / mulheres 1,032 (0,003); responsável homem / responsável mulher 1,265 (0,007); superior completo / sem instrução ou fundamental incompleto 3,02 (0,025).

## 5. Decomposição do Theil (entre e dentro)

|Partição                   | Grupos|Theil-T total |Parcela entre (T) |IC 95% (T)     |Parcela entre (L, R1) |
|:--------------------------|------:|:-------------|:-----------------|:--------------|:---------------------|
|Sexo                       |      2|0,466         |0,0%              |[0,0%; 0,0%]   |0,0%                  |
|Sexo do responsável        |      2|0,466         |1,5%              |[1,3%; 1,6%]   |1,7%                  |
|Cor ou raça (5)            |      5|0,466         |3,3%              |[3,2%; 3,4%]   |4,4%                  |
|Branca × preta ou parda    |      2|0,465         |3,1%              |[3,0%; 3,3%]   |4,1%                  |
|Idade (5)                  |      5|0,466         |4,1%              |[4,0%; 4,3%]   |5,2%                  |
|Escolaridade (25+, 4)      |      4|0,452         |22,2%             |[21,6%; 22,8%] |23,9%                 |
|Urbano × rural             |      2|0,466         |0,6%              |[0,6%; 0,7%]   |0,7%                  |
|RM de POA × demais         |      2|0,466         |0,7%              |[0,6%; 0,8%]   |0,8%                  |
|Regiões intermediárias (8) |      8|0,466         |0,9%              |[0,9%; 1,0%]   |1,2%                  |
|Regiões imediatas (43)     |     43|0,466         |2,3%              |[2,1%; 2,4%]   |2,8%                  |
|COREDEs (28)               |     28|0,466         |2,7%              |[2,6%; 2,9%]   |3,3%                  |
|Municípios (497)           |    497|0,466         |7,3%              |[7,0%; 7,6%]   |8,5%                  |

## 6. Correlações municipais (Gini × características; n = municípios publicáveis; associação ecológica)

|Variável                                    |   n|Pearson |IC Pearson     |p (Pearson) |Spearman |p (Spearman) |
|:-------------------------------------------|---:|:-------|:--------------|:-----------|:--------|:------------|
|Renda domiciliar per capita média (log)     | 497|0,08    |[-0,01; 0,16]  |0,088       |0,04     |0,33         |
|População (log)                             | 497|0,19    |[0,10; 0,27]   |2,1e-05     |0,16     |0,00026      |
|% em situação urbana                        | 497|0,06    |[-0,03; 0,15]  |0,17        |0,08     |0,082        |
|% preta ou parda                            | 497|0,30    |[0,22; 0,38]   |4,4e-12     |0,33     |7,4e-14      |
|% com superior completo (25 anos ou mais)   | 497|0,22    |[0,13; 0,30]   |1,3e-06     |0,19     |3e-05        |
|% com 60 anos ou mais                       | 497|-0,03   |[-0,12; 0,06]  |0,53        |-0,04    |0,36         |
|% ocupados com rendimento (14 anos ou mais) | 497|-0,34   |[-0,41; -0,26] |1,2e-14     |-0,33    |1,9e-14      |
|% em domicílios com renda zero              | 497|0,33    |[0,25; 0,41]   |3,7e-14     |0,39     |8e-20        |
|% em domicílios com responsável mulher      | 497|0,05    |[-0,04; 0,14]  |0,25        |0,09     |0,053        |

## 7. Sensibilidade

Estado:

|Versão                                   |n amostra |Gini  |IC 95%         |Dif. Gini |Dif. em EPs |Palma |S80/S20 |Média (R$) |
|:----------------------------------------|:---------|:-----|:--------------|:---------|:-----------|:-----|:-------|:----------|
|Principal (D10, com zeros)               |1.388.687 |0,484 |[0,482; 0,487] |0,0000    |0,0         |2,92  |13,63   |2.044      |
|R1: sem renda zero                       |1.360.090 |0,473 |[0,470; 0,475] |-0,0117   |-8,8        |2,72  |11,67   |2.091      |
|R2: D0350 / D0150 (todos os moradores)   |1.389.179 |0,484 |[0,482; 0,487] |-0,0001   |-0,0        |2,92  |13,63   |2.044      |
|R3: P1110 de todos os moradores / D0150  |1.389.179 |0,484 |[0,482; 0,487] |-0,0001   |-0,1        |2,92  |13,62   |2.044      |
|R4a: exclui os 0,1% de maior renda       |1.387.665 |0,474 |[0,473; 0,476] |-0,0102   |-7,7        |2,76  |13,11   |2.001      |
|R4b: winsorização no percentil 99,9      |1.388.687 |0,480 |[0,479; 0,482] |-0,0043   |-3,2        |2,85  |13,42   |2.028      |
|R5: inclui domicílios improvisados       |1.389.675 |0,484 |[0,482; 0,487] |0,0000    |0,0         |2,92  |13,63   |2.044      |
|R6: exclui domicílios com renda imputada |1.323.188 |0,483 |[0,481; 0,484] |-0,0019   |-1,4        |2,89  |13,62   |2.006      |

Municípios (Gini por versão × principal):

|Versão                                   |Spearman vs principal |Dif. abs. média |Dif. abs. máxima | Municípios com dif. > semi-IC| Top 10 mantidos|
|:----------------------------------------|:---------------------|:---------------|:----------------|-----------------------------:|---------------:|
|R1: sem renda zero                       |0,961                 |0,0110          |0,115            |                            39|              10|
|R2: D0350 / D0150 (todos os moradores)   |1,000                 |0,0002          |0,003            |                             0|              10|
|R3: P1110 de todos os moradores / D0150  |1,000                 |0,0001          |0,002            |                             0|              10|
|R4a: exclui os 0,1% de maior renda       |0,978                 |0,0057          |0,063            |                             8|               6|
|R4b: winsorização no percentil 99,9      |0,998                 |0,0015          |0,035            |                             1|               8|
|R5: inclui domicílios improvisados       |1,000                 |0,0002          |0,011            |                             0|              10|
|R6: exclui domicílios com renda imputada |0,989                 |0,0043          |0,057            |                             1|               7|

Municípios com Gini (estimativa pontual) abaixo do Gini estadual da mesma versão: R1 452; R2 450; R3 450; R4a 447; R4b 447; R5 450; R6 445; principal 450. Pelo IC 95%, na versão principal, são 361.

## 8. Medida secundária: rendimento do trabalho (ocupados 14+)

Gini 0,461, IC [0,458; 0,463]; média R$ 3.081; mediana R$ 2.000; Palma 2,53.
Razões de médias: mulheres / homens 0,77; preta ou parda / branca 0,67.

|Versão                                          |n amostra |Gini  |IC 95%         |Dif.    |Média (R$) |
|:-----------------------------------------------|:---------|:-----|:--------------|:-------|:----------|
|Principal: ocupados 14+ com rendimento (D14)    |648.908   |0,461 |[0,458; 0,463] |0,0000  |3.081      |
|Robustez: 16 a 64 anos                          |617.246   |0,454 |[0,452; 0,456] |-0,0067 |3.057      |
|Robustez: inclui não remunerados com renda zero |656.593   |0,466 |[0,463; 0,468] |0,0049  |3.053      |
|Robustez: exclui condições 17 a 19              |648.559   |0,461 |[0,458; 0,463] |0,0000  |3.082      |

## 9. Evidências para os achados robustos e frágeis

|achado             |evidencia                                                                                                              |
|:------------------|:----------------------------------------------------------------------------------------------------------------------|
|gini_rs            |Gini 0,484, IC [0,482; 0,487]; amplitude entre as 8 versões = 0,012                                                    |
|uf_posicao         |2 UFs com Gini menor que o RS; ICs se sobrepõem com: MT, RO, PR                                                        |
|escolaridade_entre |Escolaridade: 22,2% entre grupos (T), 23,9% (L, R1); próxima maior: Municípios (497)                                   |
|municipios_abaixo  |Municípios abaixo do Gini estadual por versão: R1=452, R2=450, R3=450, R4a=447, R4b=447, R5=450, R6=445, principal=450 |
|cor_razao          |Razão das médias branca / preta ou parda = 1,58 (EP bootstrap 0,008)                                                   |
|sexo_entre         |Parcela entre sexos = 0,03% do Theil-T; razão das médias H/M = 1,032 (EP 0,003)                                        |
|sexo_responsavel   |Responsável homem / responsável mulher: razão das médias = 1,265 (EP 0,007); parcela entre = 1,46% do Theil-T          |
|ranking_municipal  |Top 10 municipal mantido: R4a 6, R4b 8, R6 7 de 10                                                                     |
|zeros_municipais   |R1 (sem zeros): dif. máx. 0,115 no Gini municipal; 39 municípios com dif. > semi-IC                                    |
|ap_instavel        |APs: 983 normais, 76 cautela, 6 suprimidas de 1065                                                                     |
|s80_regra          |S80/S20 = 13,63 (principal) e 11,67 (R1, sem zeros); convey dá valor diferente (D22)                                   |
