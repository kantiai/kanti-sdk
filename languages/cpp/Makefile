CXX ?= c++
CXXFLAGS ?= -O2 -std=c++17 -Wall -Wextra
C_DIR = ../c
UNAME_S := $(shell uname -s)

ifeq ($(UNAME_S),Darwin)
  RPATH_FLAG = -Wl,-rpath,@executable_path/../c/build
else
  RPATH_FLAG = -Wl,-rpath,'$$ORIGIN/../c/build'
endif

.PHONY: all test example clean

all: kanti_cpp_example kanti_cpp_test

$(C_DIR)/build/libkanti.a:
	$(MAKE) -C $(C_DIR) all

kanti_cpp_example: example/main.cpp include/kanti.hpp $(C_DIR)/build/libkanti.a
	$(CXX) $(CXXFLAGS) -Iinclude -I$(C_DIR)/include example/main.cpp $(C_DIR)/build/libkanti.a -lm -lpthread -o $@

kanti_cpp_test: test/test_kanti_cpp.cpp include/kanti.hpp $(C_DIR)/build/libkanti.a
	$(CXX) $(CXXFLAGS) -Iinclude -I$(C_DIR)/include test/test_kanti_cpp.cpp $(C_DIR)/build/libkanti.a -lm -lpthread -o $@

example: kanti_cpp_example
	./kanti_cpp_example "Your coffee is ready." kanti.wav

test: kanti_cpp_test
	./kanti_cpp_test ../test/sentences.txt ../test/expected.txt

clean:
	rm -f kanti_cpp_example kanti_cpp_test kanti.wav
