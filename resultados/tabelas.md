# Resultados

## Imagens reais

| Imagem | Resolução | Inteiras | Cortadas pela borda | Área média (px) |
|---|---|---|---|---|
| cebola_azul_alongada.jpg | 960x640 | 18 | 25 | 9592 |
| cebola_azul_nucleos.jpg | 1280x851 | 9 | 19 | 33478 |
| cebola_bolhas_ar.jpg | 1250x798 | 24 | 24 | 19510 |
| cebola_campo_circular.jpg | 960x999 | 21 | 2 | 24573 |
| cebola_verde_grandes.jpg | 1280x960 | 3 | 15 | 5945 |
| cebola_violeta.jpg | 548x364 | 8 | 21 | 6446 |

## Validação com gabarito (imagens sintéticas)

| Densidade | Gabarito (média) | Contado (média) | Erro absoluto médio (%) |
|---|---|---|---|
| baixa | 6.7 | 6.7 | 0.0 |
| media | 34.0 | 34.3 | 0.9 |
| alta | 107.3 | 108.7 | 1.3 |
| muito_alta | 236.3 | 238.0 | 0.7 |

## Desempenho CPU x GPU (ms, média de 10 execuções)

| Resolução | CPU | GPU (só kernels) | GPU (com transferências) | Speedup | Speedup c/ transf. | Pixels diferentes |
|---|---|---|---|---|---|---|
| 512x384 | 50.9 | 0.08 | 0.16 | 674.8x | 313.4x | 0 |
| 1024x768 | 203.3 | 0.21 | 0.52 | 984.1x | 389.4x | 0 |
| 2048x1536 | 814.7 | 0.73 | 1.77 | 1119.7x | 460.0x | 0 |
| 4096x3072 | 3275.7 | 3.16 | 7.63 | 1036.3x | 429.5x | 0 |
