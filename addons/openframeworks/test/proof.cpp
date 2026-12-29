#include <cassert>
#include <fstream>
#include <iostream>
#include <string>
#include <vector>
#include "ofxKanti.h"

static uint32_t fnv1a(const std::vector<int16_t> &pcm) {
    uint32_t sum = 2166136261u;
    for (int16_t s : pcm) {
        uint16_t v = static_cast<uint16_t>(s);
        sum = (sum ^ (v & 255u)) * 16777619u;
        sum = (sum ^ (v >> 8)) * 16777619u;
    }
    return sum;
}

int main(int argc, char **argv) {
    if (argc != 3) {
        std::cerr << "usage: proof sentences.txt expected.txt\n";
        return 2;
    }
    ofxKanti kanti;
    kanti.setup();

    bool threwEmpty = false;
    try {
        kanti.say("   \t ");
    } catch (const ofxKantiEmptyTextError &) {
        threwEmpty = true;
    }
    assert(threwEmpty);

    std::ifstream fs(argv[1]);
    std::ifstream fe(argv[2]);
    std::string sline, eline;
    int idx = 0;
    while (std::getline(fs, sline) && std::getline(fe, eline)) {
        if (!sline.empty() && sline.back() == '\r') sline.pop_back();
        if (!eline.empty() && eline.back() == '\r') eline.pop_back();
        if (sline.empty()) continue;
        idx++;
        auto pcm = kanti.say(sline);
        std::string got = std::to_string(idx) + " " + std::to_string(pcm.size()) + " " + std::to_string(fnv1a(pcm));
        if (got != eline) {
            std::cerr << "Mismatch on line " << idx << ": got '" << got << "', expected '" << eline << "'\n";
            return 1;
        }
    }
    assert(idx == 50);

    auto wav = kanti.sayWav("Hello! Welcome to Kanti.");
    assert(wav.size() > 44 && wav[0] == 'R' && wav[1] == 'I');
    std::cout << "PASS openframeworks: 50 of 50 sentences match, sample for sample\n";
    return 0;
}
