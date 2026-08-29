#ifndef FLEETPROVISIONING_H
#define FLEETPROVISIONING_H

#include <Arduino.h>
#include <PubSubClient.h>

enum ProvisioningState {
  PROV_STATE_IDLE = 0,
  PROV_STATE_CREATE_CERT,
  PROV_STATE_WAIT_CERT,
  PROV_STATE_REGISTER_THING,
  PROV_STATE_WAIT_REGISTER,
  PROV_STATE_DONE
};

extern ProvisioningState provState;

void subscribeToProvisioningTopics(PubSubClient& mqttClient);
void performProvisioningStep(PubSubClient& mqttClient);
bool handleProvisioningCallback(const String& topic, const String& message);

#endif
