# Resultados — morfo3_mediana11

## Imagens reais

| Imagem | Resolução | Total | Inteiras | Cortadas pela borda | Área média (px) |
|---|---|---|---|---|---|
| cebola_azul_alongada.jpg | 960x640 | 26 | 6 | 20 | 17829 |
| cebola_azul_nucleos.jpg | 1280x851 | 22 | 7 | 15 | 43357 |
| cebola_bolhas_ar.jpg | 1250x798 | 34 | 16 | 18 | 21912 |
| cebola_campo_circular.jpg | 960x999 | 14 | 12 | 2 | 44215 |
| cebola_verde_grandes.jpg | 1280x960 | 14 | 1 | 13 | 9342 |
| cebola_violeta.jpg | 548x364 | 29 | 8 | 21 | 6629 |

## Validação com gabarito de células inteiras (imagens sintéticas)

| Densidade | Gabarito (média) | Contado (média) | Erro absoluto médio (%) |
|---|---|---|---|
| baixa | 6.7 | 6.3 | 4.8 |
| media | 34.0 | 34.3 | 0.9 |
| alta | 107.3 | 108.7 | 1.3 |
| muito_alta | 236.3 | 199.0 | 16.2 |

## Desempenho CPU x GPU (ms, média de 10 execuções)

| Resolução | CPU | GPU (só kernels) | GPU (com transferências) | Speedup | Speedup c/ transf. | Pixels diferentes |
|---|---|---|---|---|---|---|
| 512x384 | 195.9 | 0.60 | 0.68 | 326.1x | 287.4x | 0 |
| 1024x768 | 813.8 | 2.26 | 2.55 | 359.4x | 319.0x | 0 |
| 2048x1536 | 2835.9 | 8.32 | 9.37 | 340.7x | 302.6x | 0 |
| 4096x3072 | 10436.6 | 31.41 | 35.84 | 332.3x | 291.2x | 0 |
