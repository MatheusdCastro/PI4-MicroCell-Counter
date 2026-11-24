CXX := g++
NVCC := nvcc
CFLAGS := $(shell pkg-config --cflags opencv4)
LIBS := $(shell pkg-config --libs opencv4)

all: contar_celulas

main.o: main.cpp processamento.h
	$(CXX) -O2 -std=c++17 $(CFLAGS) -c main.cpp -o main.o

processamento.o: processamento.cu processamento.h
	$(NVCC) -O2 -std=c++17 $(CFLAGS) -c processamento.cu -o processamento.o

contar_celulas: main.o processamento.o
	$(NVCC) main.o processamento.o -o contar_celulas $(LIBS)

clean:
	rm -f main.o processamento.o contar_celulas resultado/cinza.png resultado/mascara_binaria.png
	
.PHONY: all clean