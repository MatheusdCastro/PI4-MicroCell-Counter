#include "processamento.h"
#include <cuda_runtime.h>
#include <stdexcept>
#include <string>

// Cada thread identifica um pixel escuro da imagem.
__global__ void kernelLimiar(const unsigned char* entrada,
                            unsigned char* saida,
                            int largura, int altura, int limiar) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= largura || y >= altura) return;
    int i = y * largura + x;
    saida[i] = (entrada[i] <= limiar) ? 255 : 0;
}

static void verificar(cudaError_t erro) {
    if (erro != cudaSuccess)
        throw std::runtime_error(cudaGetErrorString(erro));
}

void limiarizarCUDA(const cv::Mat& entrada, cv::Mat& mascara, int limiar) {
    if (entrada.type() != CV_8UC1 || !entrada.isContinuous())
        throw std::runtime_error("Entrada deve ser CV_8UC1 continua");
    mascara.create(entrada.size(), CV_8UC1);
    size_t bytes = entrada.total();
    unsigned char *d_entrada = nullptr, *d_saida = nullptr;
    try {
        verificar(cudaMalloc(&d_entrada, bytes));
        verificar(cudaMalloc(&d_saida, bytes));
        verificar(cudaMemcpy(d_entrada, entrada.data, bytes, cudaMemcpyHostToDevice));
        dim3 threads(16, 16);
        dim3 blocos((entrada.cols + 15) / 16, (entrada.rows + 15) / 16);
        kernelLimiar<<<blocos, threads>>>(d_entrada, d_saida, entrada.cols, entrada.rows, limiar);
        verificar(cudaGetLastError());
        verificar(cudaMemcpy(mascara.data, d_saida, bytes, cudaMemcpyDeviceToHost));
    } catch (...) {
        cudaFree(d_entrada);
        cudaFree(d_saida);
        throw;
    }
    cudaFree(d_entrada);
    cudaFree(d_saida);
}
