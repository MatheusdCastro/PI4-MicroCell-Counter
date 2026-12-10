# Resultados — morfo5_mediana11

## Imagens reais

| Imagem | Resolução | Total | Inteiras | Cortadas pela borda | Área média (px) |
|---|---|---|---|---|---|
| cebola_azul_alongada.jpg | 960x640 | 28 | 8 | 20 | 21158 |
| cebola_azul_nucleos.jpg | 1280x851 | 27 | 7 | 20 | 41987 |
| cebola_bolhas_ar.jpg | 1250x798 | 43 | 20 | 23 | 19751 |
| cebola_campo_circular.jpg | 960x999 | 27 | 25 | 2 | 20941 |
| cebola_verde_grandes.jpg | 1280x960 | 15 | 1 | 14 | 7317 |
| cebola_violeta.jpg | 548x364 | 30 | 9 | 21 | 5710 |

## Validação com gabarito de células inteiras (imagens sintéticas)

| Densidade | Gabarito (média) | Contado (média) | Erro absoluto médio (%) |
|---|---|---|---|
| baixa | 6.7 | 6.7 | 0.0 |
| media | 34.0 | 35.7 | 5.0 |
| alta | 107.3 | 110.3 | 2.9 |
| muito_alta | 236.3 | 221.7 | 7.8 |

## Desempenho CPU x GPU (ms, média de 10 execuções)

| Resolução | CPU | GPU (só kernels) | GPU (com transferências) | Speedup | Speedup c/ transf. | Pixels diferentes |
|---|---|---|---|---|---|---|
| 512x384 | 219.6 | 0.62 | 0.70 | 355.5x | 313.3x | 0 |
| 1024x768 | 904.8 | 2.34 | 2.63 | 386.9x | 344.6x | 0 |
| 2048x1536 | 3198.3 | 8.60 | 9.65 | 372.1x | 331.6x | 0 |
| 4096x3072 | 11898.8 | 32.46 | 37.00 | 366.6x | 321.6x | 0 |
