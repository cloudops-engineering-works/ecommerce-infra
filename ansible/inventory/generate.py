#!/usr/bin/env python3

import json
import os
import re
import subprocess
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[2]
TF_ROOT = ROOT / "terraform/environments/lab"
DEST = ROOT / "ansible/inventory/generated/hosts.yml"

os.umask(0o077)


def fail(message):
    raise SystemExit(f"[FAIL] {message}")


def run(command):
    return subprocess.check_output(
        command,
        text=True
    )


expected_account = os.environ.get(
    "EXPECTED_AWS_ACCOUNT_ID", ""
)

if not re.fullmatch(r"\d{12}", expected_account):
    fail("Set EXPECTED_AWS_ACCOUNT_ID first")

identity = json.loads(run([
    "aws", "sts", "get-caller-identity",
    "--profile", "ecommerce-lab",
    "--region", "eu-north-1",
    "--output", "json"
]))

if identity["Account"] != expected_account:
    fail("AWS account mismatch")

outputs = json.loads(run([
    "terraform",
    f"-chdir={TF_ROOT}",
    "output",
    "-json"
]))


def output(name):
    if name not in outputs:
        fail(f"Missing Terraform output: {name}")

    return outputs[name]["value"]


nodes = output("ansible_nodes")
data_volumes = output("postgresql_data_volume_ids")

api_endpoint = output("kubernetes_api_endpoint")
api_hostname = urlsplit(api_endpoint).hostname

if not api_hostname:
    fail("Invalid Kubernetes API endpoint")

ssh_key = Path.home() / ".ssh/ecommerce-lab"

if not ssh_key.is_file():
    fail("SSH private key not found")

inventory = {
    "all": {
        "vars": {
            "ansible_user": "ubuntu",
            "ansible_ssh_private_key_file": str(ssh_key),
            "kubernetes_api_endpoint": api_endpoint,
            "kubernetes_api_hostname": api_hostname,
            "postgresql_endpoint": output(
                "postgresql_endpoint"
            ),
            "postgresql_backup_bucket": output(
                "postgresql_backup_bucket"
            ),
            "postgresql_backup_prefix": output(
                "postgresql_backup_prefix"
            ),
            "application_url": output(
                "application_url"
            )
        },
        "children": {}
    }
}

for group in ("kubernetes", "postgresql"):
    group_nodes = nodes[group]

    if len(group_nodes) != 3:
        fail(f"Expected three nodes in {group}")

    hosts = {}

    for name, node in sorted(group_nodes.items()):
        instance_id = node["instance_id"]

        if not re.fullmatch(r"i-[0-9a-f]+", instance_id):
            fail(f"Invalid instance ID for {name}")

        hosts[name] = {
            "ansible_host": instance_id,
            "private_ip": node["private_ip"],
            "availability_zone": node["availability_zone"],
            "instance_id": instance_id,
            "ansible_ssh_common_args": (
                '-o ProxyCommand="aws ssm start-session '
                '--target %h '
                '--document-name AWS-StartSSHSession '
                '--parameters portNumber=%p '
                '--profile ecommerce-lab '
                '--region eu-north-1"'
            )
        }

        if group == "postgresql":
            hosts[name]["data_volume_id"] = data_volumes[name]

    inventory["all"]["children"][group] = {
        "hosts": hosts
    }

DEST.parent.mkdir(parents=True, exist_ok=True)

temporary = DEST.with_suffix(".tmp")

temporary.write_text(
    json.dumps(inventory, indent=2) + "\n"
)

temporary.chmod(0o600)
temporary.replace(DEST)

print(f"[PASS] Inventory generated: {DEST}")
print("[PASS] Kubernetes nodes: 3")
print("[PASS] PostgreSQL nodes: 3")
