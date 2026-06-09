import json


def handler(event, context):
    # API Gateway (HTTP API / payload v2) puts request info under these keys.
    method = event.get("requestContext", {}).get("http", {}).get("method", "GET")
    path = event.get("rawPath", "/")
    name = event.get("queryStringParameters", {}).get("name", "world") if event.get("queryStringParameters") else "world"

    body = {
        "message": f"Hello, {name}! Your route is live on LocalStack.",
        "method": method,
        "path": path,
    }
    return {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body),
    }
