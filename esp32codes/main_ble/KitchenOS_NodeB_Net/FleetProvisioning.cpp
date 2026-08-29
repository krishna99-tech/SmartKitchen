#include "FleetProvisioning.h"
#include "StorageManager.h"
#include "Config.h"
#include <ArduinoJson.h>

ProvisioningState provState = PROV_STATE_IDLE;
String pendingCert = "";
String pendingKey = "";
String certOwnershipToken = "";

void subscribeToProvisioningTopics(PubSubClient& mqttClient) {
  Serial.println("Subscribing to Provisioning topics...");
  mqttClient.subscribe("$aws/certificates/create/json/accepted");
  mqttClient.subscribe("$aws/certificates/create/json/rejected");
  char provAcc[128]; sprintf(provAcc, "$aws/provisioning-templates/%s/provision/json/accepted", PROVISIONING_TEMPLATE_NAME);
  char provRej[128]; sprintf(provRej, "$aws/provisioning-templates/%s/provision/json/rejected", PROVISIONING_TEMPLATE_NAME);
  mqttClient.subscribe(provAcc);
  mqttClient.subscribe(provRej);
  provState = PROV_STATE_CREATE_CERT;
}

void performProvisioningStep(PubSubClient& mqttClient) {
  if (provState == PROV_STATE_CREATE_CERT) {
    Serial.println("Publishing to create certificate...");
    mqttClient.publish("$aws/certificates/create/json", "{}");
    provState = PROV_STATE_WAIT_CERT;
  } else if (provState == PROV_STATE_REGISTER_THING) {
    Serial.println("Publishing to register thing...");
    DynamicJsonDocument doc(2048);
    doc["certificateOwnershipToken"] = certOwnershipToken;
    doc["parameters"]["SerialNumber"] = DEVICE_ID.substring(10); // Extract MAC string
    String payload;
    serializeJson(doc, payload);
    char provTop[128]; sprintf(provTop, "$aws/provisioning-templates/%s/provision/json", PROVISIONING_TEMPLATE_NAME);
    mqttClient.publish(provTop, payload.c_str());
    provState = PROV_STATE_WAIT_REGISTER;
  }
}

bool handleProvisioningCallback(const String& topic, const String& message) {
  if (topic.endsWith("/create/json/accepted")) {
    DynamicJsonDocument doc(8192);
    deserializeJson(doc, message);
    pendingCert = doc["certificatePem"].as<String>();
    certOwnershipToken = doc["certificateOwnershipToken"].as<String>();
    pendingKey = doc["privateKey"].as<String>();
    Serial.println("Received new certificates from AWS!");
    provState = PROV_STATE_REGISTER_THING;
    return true;
  } else if (topic.endsWith("/create/json/rejected")) {
    Serial.println("Cert creation rejected!");
    return true;
  } else if (topic.endsWith("/provision/json/accepted")) {
    Serial.println("Thing registered successfully! Saving certs to SPIFFS and rebooting...");
    savePermanentCerts(pendingCert, pendingKey);
    delay(2000);
    ESP.restart();
    return true;
  } else if (topic.endsWith("/provision/json/rejected")) {
    Serial.println("Thing registration rejected!");
    return true;
  }
  return false;
}
