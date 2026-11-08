# Auto-Zero Tracking (Creep Compensation & Auto-Scaling)

**Component:** ESP32 Firmware (`SensorManager.cpp`, Node A UI)

## Background & The "Phantom Scoop" Problem

Standard HX711 load cells are highly susceptible to **thermal drift**. As room temperatures fluctuate (e.g., day to night), the metal strain gauges minutely expand or contract.

In a highly sensitive smart scale configured to detect changes as small as `1.5g` (`MIN_EVENT_DELTA`), thermal drift can accumulate over hours (e.g. `2.0g` to `3.8g`), causing false "Unattended Shift" or "Consumption" events when the kitchen is empty.

## The Solution: Continuous Hardware Auto-Scaling

To completely eliminate environmental drift while preserving responsiveness for genuine interactions, KitchenOS implements **Auto-Zero Tracking (AZT)** via a multi-tiered filter:

### 1. 5-Point Median Filter & Increased Debounce
A 5-point sliding window median filter removes high-frequency RF spikes caused by the ESP32 Wi-Fi antenna and switching power rail transients before stability evaluation. Debounce time is set to `2500ms` to allow strain gauges and 3.3V power rails to settle.

### 2. 5-Second Slew-Rate Drift Absorber
Rather than waiting for a rigid 60-second timer that can be starved by minor noise, the firmware runs a continuous slew-rate filter every 5 seconds whenever the scale is stable in `STATE_IDLE`:

```cpp
if (millis() - lastCreepCheck[sIdx] >= 5000) {
    lastCreepCheck[sIdx] = millis();
    float driftDelta = actualWeight - lastStableWeight[sIdx];
    if (abs(driftDelta) > 0.05f && abs(driftDelta) < MIN_EVENT_DELTA) {
        // Slew baseline smoothly by up to 0.05g per 5s (~0.6g/min max drift absorption)
        if (driftDelta > 0.0f) {
            lastStableWeight[sIdx] += min(driftDelta, 0.05f);
        } else {
            lastStableWeight[sIdx] += max(driftDelta, -0.05f);
        }
    }
}
```

### 3. Reduced Minimum Weight Threshold (`5.0g`)
`MIN_WEIGHT_THRESHOLD` is lowered from `10.0g` to `5.0g` in `Config.h`. Containers and lighter materials resting on the scale remain within the active tracking state down to `5.0g`, preventing edge-threshold starvation.

### 4. Preserving Human Interaction Detection
When a genuine human interaction occurs (a scoop or refill), the weight change shifts by $\ge 1.5\text{g}$ within 1–2 seconds. The condition `abs(driftDelta) < MIN_EVENT_DELTA` evaluates to `false`, and the state machine immediately transitions to `STATE_WAIT_STABLE` to publish an MQTT event.
