const { ApiGatewayManagementApiClient, PostToConnectionCommand } = require("@aws-sdk/client-apigatewaymanagementapi");

async function testWebSocket() {
    const apiGwClient = new ApiGatewayManagementApiClient({ endpoint: "https://aogj67w0wc.execute-api.ap-south-1.amazonaws.com/production" });

    const payload = {
        deviceId: "scale_01",
        type: "consumption",
        material: "Salt",
        amountGrams: 50,
        currentWeightGrams: 300,
        timestamp: Date.now()
    };

    const connections = ['gSZpNi_8sC5gKEhxTA==', 'gSZOCY_S3C5gKEhwPA=='];

    for (const conn of connections) {
        try {
            await apiGwClient.send(new PostToConnectionCommand({
                ConnectionId: conn,
                Data: Buffer.from(JSON.stringify(payload))
            }));
            console.log("Successfully sent to", conn);
        } catch (e) {
            console.error("Failed to send to", conn, e.message);
        }
    }
}

testWebSocket();
