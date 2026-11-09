import { DynamoDBClient } from "@aws-sdk/client-dynamodb";
import { DynamoDBDocumentClient } from "@aws-sdk/lib-dynamodb";
import { CognitoIdentityProviderClient } from "@aws-sdk/client-cognito-identity-provider";
import { IoTDataPlaneClient } from "@aws-sdk/client-iot-data-plane";
import { SESClient } from "@aws-sdk/client-ses";

export const isAwsConfigured = Boolean(
  process.env.AWS_ACCESS_KEY_ID &&
  process.env.AWS_SECRET_ACCESS_KEY &&
  process.env.AWS_REGION
);

const clientConfig = {
  region: process.env.AWS_REGION || "ap-south-1",
  credentials: isAwsConfigured
    ? {
        accessKeyId: process.env.AWS_ACCESS_KEY_ID!,
        secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY!,
      }
    : undefined,
};

// Singleton DynamoDB Clients
export const rawDynamoClient = new DynamoDBClient(clientConfig);
export const ddb = DynamoDBDocumentClient.from(rawDynamoClient, {
  marshallOptions: {
    removeUndefinedValues: true,
    convertClassInstanceToMap: true,
  },
});

export const cognitoClient = new CognitoIdentityProviderClient(clientConfig);
export const iotClient = new IoTDataPlaneClient(clientConfig);

export const sesClient = new SESClient({
  region: process.env.SES_REGION || "us-east-1",
  credentials: isAwsConfigured
    ? {
        accessKeyId: process.env.AWS_ACCESS_KEY_ID!,
        secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY!,
      }
    : undefined,
});

export const TABLE_NAMES = {
  DEVICES: process.env.DYNAMODB_DEVICE_TABLE || "KitchenOS_Devices",
  INVENTORY: process.env.DYNAMODB_INVENTORY_TABLE || "KitchenOS_Inventory",
  ACTIVITY: process.env.DYNAMODB_ACTIVITY_TABLE || "KitchenOS_Activity",
  USER_SETTINGS: process.env.DYNAMODB_USER_SETTINGS_TABLE || "KitchenOS_UserSettings",
  FCM_TOKENS: process.env.DYNAMODB_FCM_TOKEN_TABLE || "KitchenOS_FcmTokens",
  LOGS: process.env.DYNAMODB_LOGS_TABLE || "KitchenOS_Logs",
  REPORT_SCHEDULES: process.env.DYNAMODB_REPORT_SCHEDULES_TABLE || "KitchenOS_ReportSchedules",
};

export const COGNITO_CONFIG = {
  USER_POOL_ID: process.env.COGNITO_USER_POOL_ID || "",
  CLIENT_ID: process.env.COGNITO_CLIENT_ID || "",
  ISSUER: process.env.COGNITO_ISSUER || "",
};

