const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, PutCommand, DeleteCommand } = require("@aws-sdk/lib-dynamodb");

const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);

const CONNECTIONS_TABLE = process.env.CONNECTIONS_TABLE || "KitchenOS_Connections";

exports.handler = async (event, context) => {
    // console.log("Received WebSocket Event:", JSON.stringify(event));

    if (!event.requestContext || !event.requestContext.connectionId) {
        return { statusCode: 400, body: "Not a WebSocket event" };
    }

    const connectionId = event.requestContext.connectionId;
    const routeKey = event.requestContext.routeKey;

    try {
        if (routeKey === "$connect") {
            return { statusCode: 200, body: "Connected" };
        } else if (routeKey === "$disconnect") {
            await docClient.send(new DeleteCommand({ TableName: CONNECTIONS_TABLE, Key: { connectionId } }));
            return { statusCode: 200, body: "Disconnected" };
        } else if (routeKey === "subscribe") {
            const body = JSON.parse(event.body || '{}');
            const deviceId = body.deviceId;
            if (deviceId) {
                await docClient.send(new PutCommand({ TableName: CONNECTIONS_TABLE, Item: { connectionId, deviceId } }));
                return { statusCode: 200, body: "Subscribed" };
            }
            return { statusCode: 400, body: "Missing deviceId" };
        }
        
        return { statusCode: 400, body: "Unknown route" };
    } catch (err) {
        console.error("WebSocket Route Error:", err);
        return { statusCode: 500, body: "Internal Server Error" };
    }
};
