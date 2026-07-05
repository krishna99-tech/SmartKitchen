const amplifyconfig = '''{
    "UserAgent": "aws-amplify-cli/2.0",
    "Version": "1.0",
    "api": {
        "plugins": {
            "awsAPIPlugin": {
                "KitchenOS_AppSync": {
                    "endpointType": "GraphQL",
                    "endpoint": "https://acstdcz6w5dnvonpdclf4ze22q.appsync-api.ap-south-1.amazonaws.com/graphql",
                    "region": "ap-south-1",
                    "authorizationType": "AMAZON_COGNITO_USER_POOLS"
                }
            }
        }
    },
    "auth": {
        "plugins": {
            "awsCognitoAuthPlugin": {
                "CognitoUserPool": {
                    "Default": {
                        "PoolId": "ap-south-1_N9ctWk5kP",
                        "AppClientId": "2ms7iapl94vbg9g0bhrs3qb1dj",
                        "Region": "ap-south-1"
                    }
                },
                "Auth": {
                    "Default": {
                        "OAuth": {
                            "WebDomain": "kitchenos-159407148215.auth.ap-south-1.amazoncognito.com",
                            "AppClientId": "2ms7iapl94vbg9g0bhrs3qb1dj",
                            "SignInRedirectURI": "com.slotdev.smartkitchen://callback",
                            "SignOutRedirectURI": "com.slotdev.smartkitchen://callback",
                            "Scopes": [
                                "email",
                                "openid",
                                "profile"
                            ]
                        },
                        "authenticationFlowType": "USER_SRP_AUTH",
                        "socialProviders": [],
                        "usernameAttributes": [
                            "EMAIL"
                        ],
                        "signupAttributes": [
                            "EMAIL"
                        ],
                        "passwordProtectionSettings": {
                            "passwordPolicyMinLength": 8,
                            "passwordPolicyCharacters": []
                        },
                        "mfaConfiguration": "OFF",
                        "mfaTypes": [
                            "SMS"
                        ],
                        "verificationMechanisms": [
                            "EMAIL"
                        ]
                    }
                }
            }
        }
    }
}''';
