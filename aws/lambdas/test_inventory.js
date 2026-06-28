const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient, GetCommand } = require("@aws-sdk/lib-dynamodb");

const client = new DynamoDBClient({});
const docClient = DynamoDBDocumentClient.from(client);

async function testInventory() {
    const invResp = await docClient.send(new GetCommand({ TableName: "KitchenOS_Inventory", Key: { deviceId: "scale_01", material: "Salt" } }));
    console.log(JSON.stringify(invResp.Item, null, 2));
}

testInventory();
