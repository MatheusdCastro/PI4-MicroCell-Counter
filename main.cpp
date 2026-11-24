#include "processamento.h"
#include <opencv2/imgcodecs.hpp>

#include <filesystem>
#include <iostream>
#include <stdexcept>
#include <string>

namespace fs = std::filesystem;

void salvar(const fs::path& arquivo, const cv::Mat& imagem) {
    if (!cv::imwrite(arquivo.string(), imagem))
        throw std::runtime_error("Erro ao salvar " + arquivo.string());
}

int main(int argc, char** argv) try {
    if (argc != 4) {
        std::cerr << "Uso: contar_celulas imagem pasta_saida limiar\n";
        return 1;
    }

    const std::string argumento = argv[3];
    std::size_t fim = 0;
    const int limiar = std::stoi(argumento, &fim);
    if (fim != argumento.size() || limiar < 0 || limiar > 255)
        throw std::invalid_argument("O limiar deve ser um inteiro de 0 a 255.");

    const cv::Mat cinza = cv::imread(argv[1], cv::IMREAD_GRAYSCALE);
    if (cinza.empty())
        throw std::runtime_error("Erro ao abrir a imagem.");

    cv::Mat mascara;
    limiarizarCUDA(cinza, mascara, limiar);

    const fs::path pasta = argv[2];
    fs::create_directories(pasta);
    salvar(pasta / "cinza.png", cinza);
    salvar(pasta / "mascara_binaria.png", mascara);

    std::cout << "Limiar " << limiar << ". Imagens salvas em " << pasta << '\n';
    return 0;
} catch (const std::exception& erro) {
    std::cerr << erro.what() << '\n';
    return 1;
}