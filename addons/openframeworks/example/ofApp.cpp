// Example openFrameworks ofApp.cpp snippet using ofxKanti
#include "ofxKanti.h"

class ofApp {
    ofxKanti kanti;
public:
    void setup() {
        kanti.setup();
        kanti.speakAsync("OpenFrameworks audio engine ready.");
    }
    void audioOut(float *buffer, size_t frames, int channels, double rate) {
        kanti.mixInto(buffer, frames, channels, rate);
    }
};
