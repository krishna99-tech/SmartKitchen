# KitchenOS Fleet Provisioning Architecture

This document outlines exactly how zero-touch device onboarding (Fleet Provisioning) is currently implemented in the KitchenOS ESP32 smart containers, along with future scaling strategies.

## 1. Existing Implementation Architecture
Instead of hardcoding permanent security certificates into every ESP32 firmware (which is insecure), KitchenOS uses **AWS IoT Fleet Provisioning by Claim**.

### The Provisioning State Machine (`esp32codes/main_ble/KitchenOS_main/FleetProvisioning.cpp`)
The ESP32 uses a state machine to securely acquire its identity from AWS:

1. **`PROV_STATE_IDLE` -> `PROV_STATE_CREATE_CERT`**
   On first boot, `StorageManager.cpp` detects that permanent certificates do not exist in SPIFFS. `NetworkManager` connects using a highly restricted **Claim Certificate** (`CLAIM_CERT`) defined in `Config.h`.

2. **`PROV_STATE_WAIT_CERT`**
   The ESP32 subscribes to the AWS provisioning topics and requests a new certificate:
   ```cpp
   mqttClient.subscribe("$aws/certificates/create/json/accepted");
   mqttClient.publish("$aws/certificates/create/json", "{}");
   ```
   *Note: In `NetworkManager.cpp`, `mqttClient.setBufferSize(4096)` is explicitly called because the AWS response payload containing the new certificate is very large (~4KB).*

3. **`PROV_STATE_REGISTER_THING`**
   Once AWS responds with the new certificate, private key, and an ownership token, the ESP32 parses it using `DynamicJsonDocument(8192)`. It then publishes to the provisioning template to register the device in the AWS IoT Registry:
   ```cpp
   doc["certificateOwnershipToken"] = certOwnershipToken;
   doc["parameters"]["SerialNumber"] = DEVICE_ID.substring(10); // Uses hardware MAC
   mqttClient.publish("$aws/provisioning-templates/KitchenOSProvisioningTemplate/provision/json", payload);
   ```

4. **`PROV_STATE_DONE`**
   Upon successful registration, the ESP32 calls `savePermanentCerts()` to store the permanent certificates securely in SPIFFS (`/device_cert.pem` and `/device_key.pem`). The ESP32 is then rebooted via `ESP.restart()`.

### The AWS Backend (`aws/template.yaml`)
On the cloud side, the provisioning is handled by the `KitchenOSProvisioningTemplate` resource:
```yaml
  KitchenOSProvisioningTemplate:
    Type: AWS::IoT::ProvisioningTemplate
    Properties:
      TemplateName: KitchenOSProvisioningTemplate
      ProvisioningRoleArn: !GetAtt ProvisioningRole.Arn
      Enabled: true
      TemplateBody: |
        {
          "Parameters": {
            "SerialNumber": { "Type": "String" },
            "AWS::IoT::Certificate::Id": { "Type": "String" }
          },
          "Resources": {
            "thing": {
              "Type": "AWS::IoT::Thing",
              "Properties": {
                "ThingName": {"Fn::Join": ["-", ["KitchenOS", {"Ref": "SerialNumber"}]]},
                "ThingTypeName": "SmartKitchenContainer"
              }
            },
            "certificate": {
              "Type": "AWS::IoT::Certificate",
              "Properties": {
                "CertificateId": {"Ref": "AWS::IoT::Certificate::Id"},
                "Status": "ACTIVE"
              }
            }
          }
        }
```

---

## 2. Next Implementation: IoT Thing Groups
Right now, devices are provisioned as individual Things. To enable bulk management and Over-The-Air (OTA) updates, devices should be grouped.

### Integration Plan:
To automatically add devices to a specific group during the Fleet Provisioning process, modify the `KitchenOSProvisioningTemplate` inside `aws/template.yaml`:

```yaml
            "thing": {
              "Type": "AWS::IoT::Thing",
              "Properties": {
                "ThingName": {"Fn::Join": ["-", ["KitchenOS", {"Ref": "SerialNumber"}]]},
                "ThingGroups": ["ProductionDevices"]  # <--- Adds to group upon registration
              }
            }
```

### Advanced Features:
- **`BetaTesters` Group:** If a user flags their app profile as a beta tester, the provisioning payload can tell AWS to put their smart container into the `BetaTestingDevices` IoT group to receive experimental OTA updates early.
- **Dynamic Policy Rotation:** If a device is marked as "stolen" in the database, a Lambda function can automatically move the Thing into a `QuarantineGroup` which has zero MQTT permissions, instantly bricking the device from accessing the cloud.
