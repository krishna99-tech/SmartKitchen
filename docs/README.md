# KitchenOS Documentation (`docs/`)

Central technical documentation for the KitchenOS dual-node ESP32 firmware, AWS serverless Cloud Brain, hardware pinouts, CI/CD workflows, and Flutter mobile client.

## Complete System Reference
- **`KitchenOS_Complete_System_Documentation.pdf`** — End-to-end engineering manual covering Node A & Node B pinouts, FreeRTOS tasks, 512-byte EEPROM layout, BLE/MQTT/UART/Fleet Provisioning protocols, 4-stage weight stabilization & FSM algorithms, sync/minimums/events, AWS Cloud Brain guards & APIs, TFT display state machine, and Flutter app integration.

## Architecture, Firmware & Hardware Specs
- **`KitchenOS_Production_Architecture.md`** — Production system architecture overview.
- **`KitchenOS_Production_Hardening_and_Audit_Report.md`** — Production hardening, security, and audit findings.
- **`KitchenOS_Scale_Stability_Algorithm.pdf`** — Detailed scale stabilization algorithm specification.
- **`KitchenOS_Tare_Calibration_Architecture_and_Flow.md`** — Tare and 2-step calibration architecture and end-to-end flow.
- **`KitchenOS_Hardware_to_Cloud_Protocol_Spec.pdf`** — Hardware-to-cloud telemetry and command protocol specification.
- **`KitchenOS_Phase2_Architecture_Specification.pdf`** — Phase 2 dual-node architecture specification.
- **`KitchenOS_Firmware_Documentation_v3.docx`** / **`KitchenOS_Firmware_Update_and_Analysis_Report.pdf`** — Firmware v3 documentation and update analysis.
- **`KitchenOS_Detailed_Working_Flow.docx`** — Detailed operational working flow.
- **`ESP32_Memory_Report.docx`** / **`ESP32_Storage_Documentation.docx`** / **`memory_analysis.md`** / **`partitions_explained.docx`** — ESP32 RAM, flash, EEPROM, SPIFFS, and partition layout analysis.
- **`gpio_summary.pdf`** — ESP32 GPIO pinout summary.
- **`Local_vs_Cloud_Config.docx`** — Local EEPROM/SPIFFS vs. Cloud DynamoDB configuration boundaries.

## Cloud, Provisioning, CI/CD & Reports
- **`Fleetprovisioning.md`** — AWS IoT Fleet Provisioning claim-certificate workflow.
- **`autoscaling.md`** — AWS Lambda and DynamoDB scaling behavior.
- **`edge_to_cloud_migration.md`** — Edge-to-cloud business logic migration notes.
- **`usergroups.md`** — AWS Cognito user pool groups (`Admins`, `Premium`).
- **`KitchenOS_CI_CD_Workflow_and_Troubleshooting_Guide.md`** — GitHub Actions CI/CD setup and troubleshooting.
- **`KitchenOS_Sample_Executive_Report_KitchenOS-F07AB00B65F4_2026-11-09.pdf`** & **`KitchenOS_Sample_Executive_Report_Preview.html`** — Sample automated executive PDF/HTML report outputs.
