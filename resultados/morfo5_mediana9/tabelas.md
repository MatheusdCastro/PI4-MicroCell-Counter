# Resultados — morfo5_mediana9

## Imagens reais

| Imagem | Resolução | Total | Inteiras | Cortadas pela borda | Área média (px) |
|---|---|---|---|---|---|
| cebola_azul_alongada.jpg | 960x640 | 32 | 11 | 21 | 16738 |
| cebola_azul_nucleos.jpg | 1280x851 | 27 | 8 | 19 | 38242 |
| cebola_bolhas_ar.jpg | 1250x798 | 47 | 24 | 23 | 19945 |
| cebola_campo_circular.jpg | 960x999 | 27 | 25 | 2 | 20837 |
| cebola_verde_grandes.jpg | 1280x960 | 20 | 6 | 14 | 29295 |
| cebola_violeta.jpg | 548x364 | 31 | 9 | 22 | 5667 |

## Validação com gabarito de células inteiras (imagens sintéticas)

| Densidade | Gabarito (média) | Contado (média) | Erro absoluto médio (%) |
|---|---|---|---|
| baixa | 6.7 | 6.7 | 0.0 |
| media | 34.0 | 35.7 | 5.0 |
| alta | 107.3 | 110.3 | 2.9 |
| muito_alta | 236.3 | 228.3 | 3.4 |

## Desempenho CPU x GPU (ms, média de 10 execuções)

| Resolução | CPU | GPU (só kernels) | GPU (com transferências) | Speedup | Speedup c/ transf. | Pixels diferentes |
|---|---|---|---|---|---|---|
| 512x384 | 182.8 | 0.45 | 0.53 | 408.7x | 344.4x | 0 |
| 1024x768 | 746.7 | 1.70 | 1.99 | 438.6x | 376.1x | 0 |
| 2048x1536 | 2709.7 | 6.33 | 7.38 | 428.2x | 367.3x | 0 |
| 4096x3072 | 10237.9 | 23.96 | 28.37 | 427.3x | 360.9x | 0 |
