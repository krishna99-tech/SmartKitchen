#ifndef MULTIHX711_H
#define MULTIHX711_H

#include <Arduino.h>

#define MAX_SCALES 6

class MultiHX711 {
private:
    int PD_SCK;
    int DOUT[MAX_SCALES];
    int _count;
    float SCALE[MAX_SCALES];
    long OFFSET[MAX_SCALES];
    long LAST_VALID_RAW[MAX_SCALES];
    bool HAS_VALID_RAW[MAX_SCALES];

public:
    MultiHX711();
    ~MultiHX711();

    // begin() accepts an array of DT pins, the number of scales, and the shared SCK pin
    void begin(int* dtPins, int count, int sck);
    
    bool is_ready();
    bool is_channel_ready(int index);
    void wait_ready(unsigned long delay_ms = 0);
    bool wait_ready_retry(int retries = 3, unsigned long delay_ms = 0);
    bool wait_ready_timeout(unsigned long timeout = 1000, unsigned long delay_ms = 0);
    bool wait_channel_ready_timeout(int index, unsigned long timeout = 1000, unsigned long delay_ms = 0);
    
    // Reads all scales simultaneously into an output array
    void read_raw(long* out);
    void read_average(long* out, int times = 10);
    void get_value(float* out, int times = 1);
    void get_units(float* out, int times = 1);

    void tare(int index, int times = 10);
    void set_scale(int index, float scale = 1.f);
    void set_offset(int index, long offset = 0);
    float get_scale(int index);
    long get_offset(int index);
    int count();
};

#endif
