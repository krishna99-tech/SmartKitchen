# Auto-Zero Tracking (Creep Compensation)
**Component:** ESP32 Firmware (`SensorManager.cpp`)

## Background & The "Phantom Scoop" Problem
Standard HX711 load cells are highly susceptible to **thermal drift**. As room temperatures fluctuate (e.g., day to night), the metal in the load cell minutely expands or contracts. 

In a highly sensitive smart scale (configured to detect changes as small as `2.0g`), this thermal drift can accumulate over several hours. For example, a slow drift over 7 hours might register as a `7.2g` change. The previous firmware logic would interpret this accumulated drift as a slow, human interaction and falsely trigger a "Consumption" event to the AWS cloud (a "phantom scoop").

## The Solution: Hardware Auto-Scaling
To completely eliminate environmental drift while preserving `2.0g` sensitivity for real interactions, we implemented a professional scale technique known as **Auto-Zero Tracking (or Creep Compensation)**.

### 1. The 60-Second Stability Heartbeat
The tracking logic relies on a background timer that runs continuously, but *only* triggers if the scale has been perfectly stable (fluctuations `< 5.0g`) for exactly **60 seconds**.

```cpp
if (stableNow && scaleIsStable && (millis() - stableTimestamp > 60000)) { 
    // Logic runs...
}
```

### 2. Delta Evaluation
When the heartbeat triggers, the firmware compares the `actualWeight` against its baseline memory (`lastStableWeight`) to calculate the total drift over the last minute.

```cpp
float totalDelta = lastStableWeight - actualWeight;
```

### 3. The Auto-Zero Filter (Drift Absorption)
The firmware evaluates the `totalDelta` to determine if the change was caused by the environment or a human:

```cpp
// If the change over 60s is very small (less than 2.0g), it is thermal drift.
if (abs(totalDelta) > 0.0 && abs(totalDelta) < MIN_EVENT_DELTA) {
    lastStableWeight = actualWeight; // Absorb drift silently
} 
```
If the delta is **less than `MIN_EVENT_DELTA` (2.0g)**—for example, a drift of `0.05g`—the firmware recognizes this is too slow to be a human scoop. 
It **silently updates its baseline memory (`lastStableWeight`)** to match the new weight. By erasing this tiny delta every minute, the thermal drift is absorbed in real-time and never allowed to accumulate into a phantom cloud event.

### 4. Preserving Slow-Scoop Detection
If a user interacts with the scale so gently that it never registers as "unstable" (vibrations `< 5.0g`), the 60-second heartbeat acts as a fail-safe to detect the interaction:

```cpp
else if (abs(totalDelta) >= MIN_EVENT_DELTA && abs(totalDelta) < MAX_REASONABLE_DELTA) {
    // 2.0g or greater change within 60 seconds!
    UpdateMessage msg;
    // ... publish MQTT event ...
}
```
If the delta over the last 60 seconds is **greater than or equal to `2.0g`**, the firmware immediately recognizes a human interaction and publishes a real-time event to AWS.

## Conclusion
By continuously absorbing microscopic weight changes into the baseline memory every 60 seconds, the Smart Kitchen ESP32 acts like a commercial smart scale—entirely immune to long-term environmental drift while maintaining laser-sharp precision for real interactions.
