#!/usr/bin/env bash
# Deploys a Lambda function behind an API Gateway v2 HTTP API on LocalStack,
# then prints a real, hittable URL. Re-runnable (cleans up the prior function).
set -euo pipefail

FN=hello-route
RUNTIME=python3.11
REGION=us-east-1
ROLE=arn:aws:iam::000000000000:role/lambda-role

# awslocal is the LocalStack-aware AWS CLI bundled inside the container.
dexec() { docker exec localstack awslocal --region "$REGION" "$@"; }

echo "==> Packaging Lambda..."
# Zip the handler inside the container's mounted dir so the runtime can read it.
docker exec localstack sh -c 'cd /opt/code/lambda && zip -q -r /tmp/fn.zip handler.py'

echo "==> Creating/Updating function '$FN'..."
if dexec lambda get-function --function-name "$FN" >/dev/null 2>&1; then
  dexec lambda update-function-code --function-name "$FN" --zip-file fileb:///tmp/fn.zip >/dev/null
else
  dexec lambda create-function \
    --function-name "$FN" \
    --runtime "$RUNTIME" \
    --handler handler.handler \
    --role "$ROLE" \
    --zip-file fileb:///tmp/fn.zip >/dev/null
fi

echo "==> Waiting for function to be Active..."
dexec lambda wait function-active-v2 --function-name "$FN"

echo "==> Creating HTTP API + default route -> Lambda..."
API_ID=$(dexec apigatewayv2 create-api \
  --name "$FN-api" \
  --protocol-type HTTP \
  --target "arn:aws:lambda:${REGION}:000000000000:function:${FN}" \
  --query ApiId --output text)

URL="http://localhost:4566/_aws/execute-api/${API_ID}/"
echo
echo "==================================================================="
echo " Route is live:"
echo "   ${URL}"
echo
echo " Try it:"
echo "   curl \"${URL}?name=Sultan\""
echo "==================================================================="
