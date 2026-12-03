#include "MultiHX711.h"

MultiHX711::MultiHX711() {
    _count = 0;
    PD_SCK = -1;
    for (int i = 0; i < MAX_SCALES; i++) {
        DOUT[i] = -1;
        SCALE[i] = 1.0f;
        OFFSET[i] = 0;
        LAST_VALID_RAW[i] = 0;
        HAS_VALID_RAW[i] = false;
    }
}

MultiHX711::~MultiHX711() {}

void MultiHX711::begin(int* dtPins, int count, int sck) {
    _count = (count > MAX_SCALES) ? MAX_SCALES : count;
    PD_SCK = sck;

    pinMode(PD_SCK, OUTPUT);
    digitalWrite(PD_SCK, LOW);

    for (int i = 0; i < _count; i++) {
        DOUT[i] = dtPins[i];
        pinMode(DOUT[i], INPUT);  // HX711 DOUT is an active push-pull output; pull-up not needed
    }
}

bool MultiHX711::is_ready() {
    // Ready if at least one connected scale has pulled DOUT LOW
    for (int i = 0; i < _count; i++) {
        if (digitalRead(DOUT[i]) == LOW) return true;
    }
    return false;
}

bool MultiHX711::is_channel_ready(int index) {
    if (index < 0 || index >= _count) return false;
    return digitalRead(DOUT[index]) == LOW;
}

void MultiHX711::wait_ready(unsigned long delay_ms) {
    // Non-hanging safe timeout (1000ms max)
    wait_ready_timeout(1000, delay_ms);
}

bool MultiHX711::wait_ready_retry(int retries, unsigned long delay_ms) {
    for (int c = 0; c < retries; c++) {
        if (is_ready()) return true;
        delay(delay_ms);
    }
    return false;
}

bool MultiHX711::wait_ready_timeout(unsigned long timeout, unsigned long delay_ms) {
    unsigned long start = millis();
    while (millis() - start < timeout) {
        if (is_ready()) return true;
        if (delay_ms > 0) delay(delay_ms);
        else delayMicroseconds(250);
    }
    return false;
}

bool MultiHX711::wait_channel_ready_timeout(int index, unsigned long timeout, unsigned long delay_ms) {
    if (index < 0 || index >= _count) return false;
    unsigned long start = millis();
    while (millis() - start < timeout) {
        if (is_channel_ready(index)) return true;
        if (delay_ms > 0) delay(delay_ms);
        else delayMicroseconds(200);
    }
    return false;
}

void MultiHX711::read_raw(long* out) {
    for (int i = 0; i < MAX_SCALES; i++) {
        out[i] = HAS_VALID_RAW[i] ? LAST_VALID_RAW[i] : OFFSET[i];
    }

    // Wait up to 120ms for at least one HX711 channel to pull DOUT LOW
    if (!wait_ready_timeout(120, 0)) {
        return;
    }

    // Wait up to 105ms (full 10Hz conversion period) for remaining active channels so no channel is clocked while DOUT is HIGH
    unsigned long syncStart = millis();
    while (millis() - syncStart < 105) {
        bool allReady = true;
        for (int i = 0; i < _count; i++) {
            if (digitalRead(DOUT[i]) == HIGH) { allReady = false; break; }
        }
        if (allReady) break;
        delayMicroseconds(200);
    }

    bool chReady[MAX_SCALES] = {false};
    for (int i = 0; i < _count; i++) {
        chReady[i] = (digitalRead(DOUT[i]) == LOW);
    }

    long counts[MAX_SCALES] = {0};

    noInterrupts();

    // Read 24 bits simultaneously from all DT pins on each SCK pulse
    for (int bit = 0; bit < 24; bit++) {
        digitalWrite(PD_SCK, HIGH);
        delayMicroseconds(2);

        for (int i = 0; i < _count; i++) {
            counts[i] = (counts[i] << 1) | (digitalRead(DOUT[i]) ? 1 : 0);
        }

        digitalWrite(PD_SCK, LOW);
        delayMicroseconds(2);
    }

    // One extra pulse to set gain to 128 for next read
    digitalWrite(PD_SCK, HIGH);
    delayMicroseconds(2);
    digitalWrite(PD_SCK, LOW);
    delayMicroseconds(2);

    interrupts();

    // Sign-extend 24-bit two's complement values and reject unready or saturated rail reads
    for (int i = 0; i < _count; i++) {
        if (!chReady[i] || counts[i] == 0xFFFFFF || counts[i] == 0x7FFFFF || counts[i] == 0x800000) {
            out[i] = HAS_VALID_RAW[i] ? LAST_VALID_RAW[i] : OFFSET[i];
            continue;
        }
        if (counts[i] & 0x800000) counts[i] |= 0xFF000000;
        out[i] = counts[i];
        LAST_VALID_RAW[i] = counts[i];
        HAS_VALID_RAW[i] = true;
    }
}

void MultiHX711::read_average(long* out, int times) {
    long sums[MAX_SCALES] = {0};
    long tmp[MAX_SCALES];

    for (int t = 0; t < times; t++) {
        read_raw(tmp);
        for (int i = 0; i < _count; i++) sums[i] += tmp[i];
    }

    for (int i = 0; i < _count; i++) out[i] = sums[i] / times;
}

void MultiHX711::get_value(float* out, int times) {
    long raw[MAX_SCALES];
    read_average(raw, times);
    for (int i = 0; i < _count; i++) {
        out[i] = (float)raw[i] - (float)OFFSET[i];
    }
}

void MultiHX711::get_units(float* out, int times) {
    float vals[MAX_SCALES];
    get_value(vals, times);
    for (int i = 0; i < _count; i++) {
        out[i] = vals[i] / SCALE[i];
    }
}

void MultiHX711::tare(int index, int times) {
    if (index < 0 || index >= _count) return;
    long sum = 0;
    int valid = 0;
    long raw[MAX_SCALES];
    // Cap times to at most 5 with 120ms timeout to avoid task starvation
    int actualTimes = (times > 5) ? 5 : ((times < 1) ? 1 : times);
    for (int t = 0; t < actualTimes; t++) {
        if (wait_channel_ready_timeout(index, 120, 1)) {
            read_raw(raw);
            sum += raw[index];
            valid++;
        }
    }
    if (valid > 0) {
        OFFSET[index] = sum / valid;
    }
}

void MultiHX711::set_scale(int index, float scale) {
    if (index < 0 || index >= _count) return;
    SCALE[index] = scale;
}

void MultiHX711::set_offset(int index, long offset) {
    if (index < 0 || index >= _count) return;
    OFFSET[index] = offset;
}

float MultiHX711::get_scale(int index) {
    if (index < 0 || index >= _count) return 1.0f;
    return SCALE[index];
}

long MultiHX711::get_offset(int index) {
    if (index < 0 || index >= _count) return 0;
    return OFFSET[index];
}

int MultiHX711::count() {
    return _count;
}
