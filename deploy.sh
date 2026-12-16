#!/usr/bin/env bash
# Usage: ./deploy.sh          create/update the site
#        ./deploy.sh github OWNER/REPO   set up auto-deploy (run ./deploy.sh first)
#        ./deploy.sh destroy  delete everything
set -euo pipefail
cd "$(dirname "$0")"
STACK=cdn-static-site
export AWS_DEFAULT_REGION=us-east-2
out() { aws cloudformation describe-stacks --stack-name $STACK \
  --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text; }

if [[ "${1:-}" == "github" ]]; then
  slug="${2:?Usage: ./deploy.sh github OWNER/REPO}"
  acct=$(aws sts get-caller-identity --query Account --output text)
  arn="arn:aws:iam::$acct:oidc-provider/token.actions.githubusercontent.com"
  existing=""
  # Reuse a provider that already exists, unless our own stack created it
  if aws iam get-open-id-connect-provider --open-id-connect-provider-arn "$arn" >/dev/null 2>&1 &&
     ! aws cloudformation describe-stack-resource --stack-name $STACK-github --logical-resource-id Provider >/dev/null 2>&1; then
    existing="$arn"
  fi
  bucket=$(out BucketName); dist=$(out DistributionId)
  aws cloudformation deploy --stack-name $STACK-github --template-file github.yaml \
    --capabilities CAPABILITY_IAM --no-fail-on-empty-changeset --parameter-overrides \
    Owner="${slug%/*}" Repo="${slug#*/}" BucketName="$bucket" DistributionId="$dist" ExistingProviderArn="$existing"
  role=$(aws cloudformation describe-stacks --stack-name $STACK-github \
    --query "Stacks[0].Outputs[0].OutputValue" --output text)
  echo "Add these in GitHub > Settings > Secrets and variables > Actions > Variables:"
  echo "  AWS_ROLE_ARN    = $role"
  echo "  S3_BUCKET       = $bucket"
  echo "  DISTRIBUTION_ID = $dist"
  exit
fi

if [[ "${1:-}" == "destroy" ]]; then
  aws cloudformation delete-stack --stack-name $STACK-github
  aws cloudformation wait stack-delete-complete --stack-name $STACK-github
  aws s3 rm "s3://$(out BucketName)" --recursive
  aws cloudformation delete-stack --stack-name $STACK
  aws cloudformation wait stack-delete-complete --stack-name $STACK
  echo "Deleted."; exit
fi

aws cloudformation deploy --stack-name $STACK --template-file template.yaml --no-fail-on-empty-changeset
aws s3 sync site "s3://$(out BucketName)" --delete --exclude ".*"
aws cloudfront create-invalidation --distribution-id "$(out DistributionId)" --paths '/*' >/dev/null
echo "Live at: $(out URL)"
