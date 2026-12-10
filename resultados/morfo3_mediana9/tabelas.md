# Resultados — morfo3_mediana9

## Imagens reais

| Imagem | Resolução | Total | Inteiras | Cortadas pela borda | Área média (px) |
|---|---|---|---|---|---|
| cebola_azul_alongada.jpg | 960x640 | 27 | 7 | 20 | 15053 |
| cebola_azul_nucleos.jpg | 1280x851 | 25 | 8 | 17 | 37539 |
| cebola_bolhas_ar.jpg | 1250x798 | 38 | 18 | 20 | 22551 |
| cebola_campo_circular.jpg | 960x999 | 16 | 14 | 2 | 37799 |
| cebola_verde_grandes.jpg | 1280x960 | 13 | 1 | 12 | 9592 |
| cebola_violeta.jpg | 548x364 | 29 | 8 | 21 | 6613 |

## Validação com gabarito de células inteiras (imagens sintéticas)

| Densidade | Gabarito (média) | Contado (média) | Erro absoluto médio (%) |
|---|---|---|---|
| baixa | 6.7 | 6.7 | 0.0 |
| media | 34.0 | 34.3 | 0.9 |
| alta | 107.3 | 108.7 | 1.3 |
| muito_alta | 236.3 | 238.7 | 1.0 |

## Desempenho CPU x GPU (ms, média de 10 execuções)

| Resolução | CPU | GPU (só kernels) | GPU (com transferências) | Speedup | Speedup c/ transf. | Pixels diferentes |
|---|---|---|---|---|---|---|
| 512x384 | 159.7 | 0.43 | 0.51 | 371.3x | 311.7x | 0 |
| 1024x768 | 657.7 | 1.63 | 1.94 | 403.7x | 339.6x | 0 |
| 2048x1536 | 2344.7 | 6.05 | 7.11 | 387.8x | 329.9x | 0 |
| 4096x3072 | 8790.7 | 22.89 | 27.50 | 384.0x | 319.7x | 0 |
