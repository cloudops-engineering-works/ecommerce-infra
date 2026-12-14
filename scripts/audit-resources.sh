#!/usr/bin/env bash
set -Eeuo pipefail

: "${EXPECTED_AWS_ACCOUNT_ID:?Account ID required}"

export AWS_PROFILE=ecommerce-lab
export AWS_REGION=eu-north-1

unset AWS_ACCESS_KEY_ID
unset AWS_SECRET_ACCESS_KEY
unset AWS_SESSION_TOKEN

ACCOUNT="$(aws sts get-caller-identity \
  --query Account \
  --output text)"

[[ "$ACCOUNT" == "$EXPECTED_AWS_ACCOUNT_ID" ]]

echo "===== EC2 INSTANCES ====="

aws ec2 describe-instances \
  --filters \
  "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query 'Reservations[].Instances[].{
    ID:InstanceId,
    Type:InstanceType,
    State:State.Name
  }' \
  --output table

echo "===== EBS VOLUMES ====="

aws ec2 describe-volumes \
  --query 'Volumes[].{
    ID:VolumeId,
    Size:Size,
    State:State
  }' \
  --output table

echo "===== NAT GATEWAYS ====="

aws ec2 describe-nat-gateways \
  --filter \
  "Name=state,Values=pending,available,deleting" \
  --query 'NatGateways[].{
    ID:NatGatewayId,
    State:State
  }' \
  --output table

echo "===== ELASTIC IP ADDRESSES ====="

aws ec2 describe-addresses \
  --query 'Addresses[].{
    IP:PublicIp,
    Allocation:AllocationId
  }' \
  --output table

echo "===== LOAD BALANCERS ====="

aws elbv2 describe-load-balancers \
  --query 'LoadBalancers[].{
    Name:LoadBalancerName,
    Type:Type,
    State:State.Code
  }' \
  --output table

echo "===== EBS SNAPSHOTS ====="

aws ec2 describe-snapshots \
  --owner-ids self \
  --query 'Snapshots[].{
    ID:SnapshotId,
    Size:VolumeSize,
    State:State
  }' \
  --output table

echo "===== S3 BUCKETS ====="

aws s3api list-buckets \
  --query 'Buckets[].Name' \
  --output table

echo "===== AUDIT COMPLETE ====="
