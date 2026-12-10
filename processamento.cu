// processamento.cu — segmentação das células.
//
// Etapas (iguais na GPU e na CPU, com a mesma aritmética inteira, para que
// as duas máscaras possam ser comparadas pixel a pixel):
//   1. cinza            (77 R + 150 G + 29 B + 128) >> 8
//   2. suavização       mediana 9x9 / 11x11 ou bilateral 7x7 / 9x9
//   3. limiar           adaptativo: parede se valor < média da janela - C
//   4. morfologia       5x5: fechamento nas paredes, inversão, abertura nas células

#include "processamento.h"

#include <cuda_runtime.h>
#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdlib>
#include <stdexcept>
#include <utility>
#include <vector>

// ====================================================================
// GPU (CUDA)
// ====================================================================

#define BLOCO 16  // blocos de 16 x 16 threads, uma thread por pixel

static void verificar(cudaError_t erro) {
    if (erro != cudaSuccess) throw std::runtime_error(cudaGetErrorString(erro));
}

__device__ int limitar(int v, int lo, int hi) { return min(max(v, lo), hi); }

// 1. Cinza
__global__ void kernelCinza(const unsigned char* bgr, unsigned char* cinza, int largura, int altura) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= largura || y >= altura) return;
    int i = y * largura + x;
    int b = bgr[3 * i], g = bgr[3 * i + 1], r = bgr[3 * i + 2];
    cinza[i] = (unsigned char)((77 * r + 150 * g + 29 * b + 128) >> 8);
}

// 2a. Mediana (9x9 e 11x11). Cada bloco copia para a memória compartilhada os seus
//     16x16 pixels mais uma borda de R pixels e cada thread calcula a mediana da
//     janela (2R+1)x(2R+1) via histograma em dois níveis (4 bits altos + 4 bits baixos).
template <int R>
__device__ void medianaDevice(const unsigned char* in, unsigned char* out, int largura, int altura) {
    constexpr int L = 2 * R + 1;
    constexpr int MEIO = (L * L) / 2;
    __shared__ unsigned char tile[BLOCO + 2 * R][BLOCO + 2 * R];

    int x0 = blockIdx.x * BLOCO - R;
    int y0 = blockIdx.y * BLOCO - R;
    for (int ty = threadIdx.y; ty < BLOCO + 2 * R; ty += BLOCO)
        for (int tx = threadIdx.x; tx < BLOCO + 2 * R; tx += BLOCO) {
            int gx = limitar(x0 + tx, 0, largura - 1);
            int gy = limitar(y0 + ty, 0, altura - 1);
            tile[ty][tx] = in[gy * largura + gx];
        }
    __syncthreads();

    int x = blockIdx.x * BLOCO + threadIdx.x;
    int y = blockIdx.y * BLOCO + threadIdx.y;
    if (x >= largura || y >= altura) return;

    int hist[16] = {0};
    for (int j = 0; j < L; j++)
        for (int i = 0; i < L; i++)
            hist[tile[threadIdx.y + j][threadIdx.x + i] >> 4]++;

    int count = 0, b = 0;
    for (; b < 16; b++) {
        if (count + hist[b] > MEIO) break;
        count += hist[b];
    }

    for (int k = 0; k < 16; k++) hist[k] = 0;
    for (int j = 0; j < L; j++)
        for (int i = 0; i < L; i++) {
            unsigned char p = tile[threadIdx.y + j][threadIdx.x + i];
            if ((p >> 4) == b) hist[p & 0xF]++;
        }

    int k = 0;
    for (; k < 16; k++) {
        if (count + hist[k] > MEIO) break;
        count += hist[k];
    }
    out[y * largura + x] = (unsigned char)((b << 4) | k);
}

__global__ void kernelMediana9x9(const unsigned char* in, unsigned char* out, int largura, int altura) {
    medianaDevice<4>(in, out, largura, altura);
}

__global__ void kernelMediana11x11(const unsigned char* in, unsigned char* out, int largura, int altura) {
    medianaDevice<5>(in, out, largura, altura);
}

// 2b. Filtro Bilateral (7x7 e 9x9) com aritmética inteira idêntica na GPU e CPU.
//     Tabelas de pesos pré-computadas (escala 256): wEsp[dx^2 + dy^2] e wCor[|p - centro|].
__constant__ int dPesoEspacial[33];  // max d2 para R=4 é 4^2 + 4^2 = 32
__constant__ int dPesoCor[256];

static void prepararTabelaBilateral(int* wEsp, int* wCor) {
    constexpr double sigmaS = 3.0;
    constexpr double sigmaC = 25.0;
    for (int d2 = 0; d2 <= 32; d2++)
        wEsp[d2] = (int)std::lround(256.0 * std::exp(-d2 / (2.0 * sigmaS * sigmaS)));
    for (int dc = 0; dc < 256; dc++)
        wCor[dc] = (int)std::lround(256.0 * std::exp(-(dc * dc) / (2.0 * sigmaC * sigmaC)));
}

template <int R>
__device__ void bilateralDevice(const unsigned char* in, unsigned char* out, int largura, int altura) {
    __shared__ unsigned char tile[BLOCO + 2 * R][BLOCO + 2 * R];

    int x0 = blockIdx.x * BLOCO - R;
    int y0 = blockIdx.y * BLOCO - R;
    for (int ty = threadIdx.y; ty < BLOCO + 2 * R; ty += BLOCO)
        for (int tx = threadIdx.x; tx < BLOCO + 2 * R; tx += BLOCO) {
            int gx = limitar(x0 + tx, 0, largura - 1);
            int gy = limitar(y0 + ty, 0, altura - 1);
            tile[ty][tx] = in[gy * largura + gx];
        }
    __syncthreads();

    int x = blockIdx.x * BLOCO + threadIdx.x;
    int y = blockIdx.y * BLOCO + threadIdx.y;
    if (x >= largura || y >= altura) return;

    int centro = tile[threadIdx.y + R][threadIdx.x + R];
    int soma = 0, somaW = 0;
    for (int dy = -R; dy <= R; dy++)
        for (int dx = -R; dx <= R; dx++) {
            int p = tile[threadIdx.y + R + dy][threadIdx.x + R + dx];
            int w = dPesoEspacial[dx * dx + dy * dy] * dPesoCor[abs(p - centro)];
            soma += w * p;
            somaW += w;
        }
    out[y * largura + x] = (unsigned char)((soma + somaW / 2) / somaW);
}

__global__ void kernelBilateral7x7(const unsigned char* in, unsigned char* out, int largura, int altura) {
    bilateralDevice<3>(in, out, largura, altura);
}

__global__ void kernelBilateral9x9(const unsigned char* in, unsigned char* out, int largura, int altura) {
    bilateralDevice<4>(in, out, largura, altura);
}

// 3. Limiar adaptativo: soma da janela w x w feita em duas passadas
//    (linhas e colunas) para ler 2w pixels em vez de w².
__global__ void kernelSomaLinhas(const unsigned char* in, int* soma, int largura, int altura, int r) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= largura || y >= altura) return;
    int s = 0;
    for (int k = -r; k <= r; k++) s += in[y * largura + limitar(x + k, 0, largura - 1)];
    soma[y * largura + x] = s;
}

__global__ void kernelLimiar(const unsigned char* in, const int* soma, unsigned char* mascara,
                             int largura, int altura, int r, int C) {
    int x = blockIdx.x * blockDim.x + threadIdx.x;
    int y = blockIdx.y * blockDim.y + threadIdx.y;
    if (x >= largura || y >= altura) return;
    int s = 0;
    for (int k = -r; k <= r; k++) s += soma[limitar(y + k, 0, altura - 1) * largura + x];
    int area = (2 * r + 1) * (2 * r + 1);
    // valor < média - C, sem divisão:  valor * área < soma - C * área
    mascara[y * largura + x] = (in[y * largura + x] * area < s - C * area) ? 255 : 0;
}

// 4. Morfologia 5x5. Cada bloco copia para a memória compartilhada os seus
//    16x16 pixels mais uma borda de 2 pixels (20x20) e cada thread lê os
//    25 vizinhos dali. Erosão = mínimo, dilatação = máximo.
__global__ void kernelMorfologia(const unsigned char* in, unsigned char* out,
                                 int largura, int altura, bool dilatar) {
    constexpr int R = 2;
    __shared__ unsigned char tile[BLOCO + 2 * R][BLOCO + 2 * R];
    unsigned char neutro = dilatar ? 0 : 255;  // valor que não altera o resultado

    int x0 = blockIdx.x * BLOCO - R, y0 = blockIdx.y * BLOCO - R;
    for (int ty = threadIdx.y; ty < BLOCO + 2 * R; ty += BLOCO)
        for (int tx = threadIdx.x; tx < BLOCO + 2 * R; tx += BLOCO) {
            int gx = x0 + tx, gy = y0 + ty;
            bool dentro = gx >= 0 && gx < largura && gy >= 0 && gy < altura;
            tile[ty][tx] = dentro ? in[gy * largura + gx] : neutro;
        }
    __syncthreads();

    int x = blockIdx.x * BLOCO + threadIdx.x;
    int y = blockIdx.y * BLOCO + threadIdx.y;
    if (x >= largura || y >= altura) return;
    int v = neutro;
    for (int j = 0; j < 5; j++)
        for (int i = 0; i < 5; i++) {
            int p = tile[threadIdx.y + j][threadIdx.x + i];
            v = dilatar ? max(v, p) : min(v, p);
        }
    out[y * largura + x] = (unsigned char)v;
}

__global__ void kernelInverter(unsigned char* m, int n) {
    int i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i < n) m[i] = 255 - m[i];
}

bool gpuDisponivel(std::string& nome) {
    int n = 0;
    if (cudaGetDeviceCount(&n) != cudaSuccess || n == 0) {
        cudaGetLastError();
        return false;
    }
    cudaDeviceProp prop;
    cudaGetDeviceProperties(&prop, 0);
    nome = prop.name;
    return true;
}

cv::Mat segmentarGPU(const cv::Mat& bgr, const Parametros& p, Tempos& t) {
    const int largura = bgr.cols, altura = bgr.rows, n = largura * altura;
    const cv::Mat entrada = bgr.isContinuous() ? bgr : bgr.clone();
    cv::Mat mascara(altura, largura, CV_8UC1);

    unsigned char *dBgr, *dCinza, *dSuave, *dA, *dB;
    int* dInt;
    verificar(cudaMalloc(&dBgr, 3 * n));
    verificar(cudaMalloc(&dCinza, n));
    verificar(cudaMalloc(&dSuave, n));
    verificar(cudaMalloc(&dA, n));
    verificar(cudaMalloc(&dB, n));
    verificar(cudaMalloc(&dInt, n * sizeof(int)));

    dim3 threads(BLOCO, BLOCO);
    dim3 blocos((largura + BLOCO - 1) / BLOCO, (altura + BLOCO - 1) / BLOCO);

    if (p.filtro == Filtro::Bilateral7x7 || p.filtro == Filtro::Bilateral9x9) {
        int wEsp[33], wCor[256];
        prepararTabelaBilateral(wEsp, wCor);
        verificar(cudaMemcpyToSymbol(dPesoEspacial, wEsp, sizeof(wEsp)));
        verificar(cudaMemcpyToSymbol(dPesoCor, wCor, sizeof(wCor)));
    }

    // Cronômetro com eventos CUDA: marca[0] .. marca[5] delimitam as etapas.
    cudaEvent_t marca[6];
    for (auto& e : marca) cudaEventCreate(&e);

    cudaEventRecord(marca[0]);
    verificar(cudaMemcpy(dBgr, entrada.data, 3 * n, cudaMemcpyHostToDevice));

    cudaEventRecord(marca[1]);
    kernelCinza<<<blocos, threads>>>(dBgr, dCinza, largura, altura);

    cudaEventRecord(marca[2]);
    switch (p.filtro) {
        case Filtro::Mediana9x9:
            kernelMediana9x9<<<blocos, threads>>>(dCinza, dSuave, largura, altura);
            break;
        case Filtro::Mediana11x11:
            kernelMediana11x11<<<blocos, threads>>>(dCinza, dSuave, largura, altura);
            break;
        case Filtro::Bilateral7x7:
            kernelBilateral7x7<<<blocos, threads>>>(dCinza, dSuave, largura, altura);
            break;
        case Filtro::Bilateral9x9:
            kernelBilateral9x9<<<blocos, threads>>>(dCinza, dSuave, largura, altura);
            break;
    }

    cudaEventRecord(marca[3]);
    int r = p.janela / 2;
    kernelSomaLinhas<<<blocos, threads>>>(dSuave, dInt, largura, altura, r);
    kernelLimiar<<<blocos, threads>>>(dSuave, dInt, dA, largura, altura, r, p.C);

    cudaEventRecord(marca[4]);
    
    unsigned char *atual = dA, *aux = dB;
    auto passo = [&](int vezes, bool dilatar) {
        for (int k = 0; k < vezes; k++) {
            kernelMorfologia<<<blocos, threads>>>(atual, aux, largura, altura, dilatar);
            std::swap(atual, aux);
        }
    };
    passo(p.fechamento, true);   // fechamento = dilatar e depois erodir as paredes
    passo(p.fechamento, false);
    kernelInverter<<<(n + 255) / 256, 256>>>(atual, n);  // paredes -> células
    passo(p.abertura, false);    // abertura = erodir e depois dilatar as células
    passo(p.abertura, true);
    verificar(cudaGetLastError());

    cudaEventRecord(marca[5]);
    verificar(cudaMemcpy(mascara.data, atual, n, cudaMemcpyDeviceToHost));
    cudaEvent_t fim;
    cudaEventCreate(&fim);
    cudaEventRecord(fim);
    cudaEventSynchronize(fim);

    float ms[5], download;
    for (int k = 0; k < 5; k++) cudaEventElapsedTime(&ms[k], marca[k], marca[k + 1]);
    cudaEventElapsedTime(&download, marca[5], fim);
    t.transferencia = ms[0] + download;
    t.cinza = ms[1];
    t.suavizacao = ms[2];
    t.limiar = ms[3];
    t.morfologia = ms[4];

    for (auto& e : marca) cudaEventDestroy(e);
    cudaEventDestroy(fim);
    cudaFree(dBgr); cudaFree(dCinza); cudaFree(dSuave); cudaFree(dA); cudaFree(dB); cudaFree(dInt);
    return mascara;
}

// ====================================================================
// CPU (C++ sequencial, mesmas operações)
// ====================================================================

static int limitarCPU(int v, int lo, int hi) { return v < lo ? lo : (v > hi ? hi : v); }

static double agoraMs() {
    using namespace std::chrono;
    return duration<double, std::milli>(steady_clock::now().time_since_epoch()).count();
}

// Mediana (9x9 e 11x11) na CPU.
template <int R>
static void medianaCPUImpl(const cv::Mat& in, cv::Mat& out) {
    constexpr int L = 2 * R + 1;
    constexpr int N = L * L;
    constexpr int MEIO = N / 2;
    unsigned char janela[N];
    for (int y = 0; y < in.rows; y++)
        for (int x = 0; x < in.cols; x++) {
            int idx = 0;
            for (int dy = -R; dy <= R; dy++) {
                int gy = limitarCPU(y + dy, 0, in.rows - 1);
                for (int dx = -R; dx <= R; dx++)
                    janela[idx++] = in.at<unsigned char>(gy, limitarCPU(x + dx, 0, in.cols - 1));
            }
            std::nth_element(janela, janela + MEIO, janela + N);
            out.at<unsigned char>(y, x) = janela[MEIO];
        }
}

static void mediana9x9CPU(const cv::Mat& in, cv::Mat& out) { medianaCPUImpl<4>(in, out); }
static void mediana11x11CPU(const cv::Mat& in, cv::Mat& out) { medianaCPUImpl<5>(in, out); }

// Filtro Bilateral (7x7 e 9x9) na CPU com a mesma aritmética inteira da GPU.
template <int R>
static void bilateralCPUImpl(const cv::Mat& in, cv::Mat& out, const int* wEsp, const int* wCor) {
    for (int y = 0; y < in.rows; y++)
        for (int x = 0; x < in.cols; x++) {
            int centro = in.at<unsigned char>(y, x);
            int soma = 0, somaW = 0;
            for (int dy = -R; dy <= R; dy++) {
                int gy = limitarCPU(y + dy, 0, in.rows - 1);
                for (int dx = -R; dx <= R; dx++) {
                    int p = in.at<unsigned char>(gy, limitarCPU(x + dx, 0, in.cols - 1));
                    int w = wEsp[dx * dx + dy * dy] * wCor[std::abs(p - centro)];
                    soma += w * p;
                    somaW += w;
                }
            }
            out.at<unsigned char>(y, x) = (unsigned char)((soma + somaW / 2) / somaW);
        }
}

static void bilateral7x7CPU(const cv::Mat& in, cv::Mat& out, const int* wEsp, const int* wCor) {
    bilateralCPUImpl<3>(in, out, wEsp, wCor);
}

static void bilateral9x9CPU(const cv::Mat& in, cv::Mat& out, const int* wEsp, const int* wCor) {
    bilateralCPUImpl<4>(in, out, wEsp, wCor);
}

// Erosão ou dilatação 5x5 (vizinhos fora da imagem são ignorados).
static void morfologiaCPU(const cv::Mat& in, cv::Mat& out, bool dilatar) {
    out.create(in.size(), CV_8UC1);
    for (int y = 0; y < in.rows; y++)
        for (int x = 0; x < in.cols; x++) {
            int v = dilatar ? 0 : 255;
            for (int j = std::max(0, y - 2); j <= std::min(in.rows - 1, y + 2); j++)
                for (int i = std::max(0, x - 2); i <= std::min(in.cols - 1, x + 2); i++) {
                    int q = in.at<unsigned char>(j, i);
                    v = dilatar ? std::max(v, q) : std::min(v, q);
                }
            out.at<unsigned char>(y, x) = (unsigned char)v;
        }
}

cv::Mat segmentarCPU(const cv::Mat& bgr, const Parametros& p, Tempos& t) {
    const int largura = bgr.cols, altura = bgr.rows;
    cv::Mat cinza(altura, largura, CV_8UC1), suave(altura, largura, CV_8UC1);
    cv::Mat mascara(altura, largura, CV_8UC1);
    std::vector<int> tmp(largura * altura);
    t = Tempos{};

    // 1. Cinza
    double t0 = agoraMs();
    for (int y = 0; y < altura; y++)
        for (int x = 0; x < largura; x++) {
            cv::Vec3b c = bgr.at<cv::Vec3b>(y, x);
            cinza.at<unsigned char>(y, x) = (unsigned char)((77 * c[2] + 150 * c[1] + 29 * c[0] + 128) >> 8);
        }

    // 2. Suavização (mediana 9x9 / 11x11 ou bilateral 7x7 / 9x9)
    double t1 = agoraMs();
    switch (p.filtro) {
        case Filtro::Mediana9x9:
            mediana9x9CPU(cinza, suave);
            break;
        case Filtro::Mediana11x11:
            mediana11x11CPU(cinza, suave);
            break;
        case Filtro::Bilateral7x7: {
            int wEsp[33], wCor[256];
            prepararTabelaBilateral(wEsp, wCor);
            bilateral7x7CPU(cinza, suave, wEsp, wCor);
            break;
        }
        case Filtro::Bilateral9x9: {
            int wEsp[33], wCor[256];
            prepararTabelaBilateral(wEsp, wCor);
            bilateral9x9CPU(cinza, suave, wEsp, wCor);
            break;
        }
    }

    // 3. Limiar adaptativo
    double t2 = agoraMs();
    int r = p.janela / 2, area = p.janela * p.janela;
    for (int y = 0; y < altura; y++)
        for (int x = 0; x < largura; x++) {
            int s = 0;
            for (int k = -r; k <= r; k++) s += suave.at<unsigned char>(y, limitarCPU(x + k, 0, largura - 1));
            tmp[y * largura + x] = s;
        }
    for (int y = 0; y < altura; y++)
        for (int x = 0; x < largura; x++) {
            int s = 0;
            for (int k = -r; k <= r; k++) s += tmp[limitarCPU(y + k, 0, altura - 1) * largura + x];
            int v = suave.at<unsigned char>(y, x);
            mascara.at<unsigned char>(y, x) = (v * area < s - p.C * area) ? 255 : 0;
        }

    // 4. Morfologia
    double t3 = agoraMs();
    cv::Mat aux;
    auto passo = [&](int vezes, bool dilatar) {
        for (int k = 0; k < vezes; k++) {
            morfologiaCPU(mascara, aux, dilatar);
            std::swap(mascara, aux);
        }
    };
    passo(p.fechamento, true);
    passo(p.fechamento, false);
    mascara = 255 - mascara;
    passo(p.abertura, false);
    passo(p.abertura, true);
    double t4 = agoraMs();

    t.cinza = t1 - t0;
    t.suavizacao = t2 - t1;
    t.limiar = t3 - t2;
    t.morfologia = t4 - t3;
    return mascara;
}
