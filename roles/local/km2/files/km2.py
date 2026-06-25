#!/usr/bin/env python3

import argparse
import json
import logging
import os
import re
import subprocess
import sys
import time

import requests

from requests.auth import HTTPBasicAuth

try:
    import yaml
except ImportError:
    print("Error: PyYAML is not installed. Please install it using: pip install PyYAML", file=sys.stderr)
    sys.exit(1)

# Global IP cache to avoid querying virsh repeatedly for the same VM across multiple rules
MACHINES = {}


def get_running_vms():
    """
    Returns a list of all currently running VMs via virsh.
    """
    logging.info("Fetching running VMs")

    try:
        result = subprocess.run(
            ["virsh", "list", "--name", "--state-running"],
            capture_output=True, text=True, check=True
        )
        running_vms = [name.strip() for name in result.stdout.splitlines() if name.strip()]
    except subprocess.CalledProcessError as e:
        logging.error(f"Error executing virsh: {e.stderr}")
        sys.exit(1)

    for name in running_vms:
        MACHINES[name] = {}

    return running_vms


def get_vm_ip(vm_name, enable_retries: False):
    """
    Retrieves the IPv4 address of a VM using the qemu-guest-agent, utilizing a cache.
    """
    cached_ip = MACHINES[vm_name].get("ip_address")

    if cached_ip is not None:
        logging.info(f"Using IP from cache for VM '{vm_name}'")
        return cached_ip

    MACHINES[vm_name]["ip_address"] = None

    retry_max = 6
    retry_count = 0
    retry_sleep = 10

    while True:
        try:
            result = subprocess.run(
                ["virsh", "--quiet", "domifaddr", "--domain", vm_name, "--source", "agent", "--full"],
                capture_output=True, text=True, check=True
            )
            break
        except subprocess.CalledProcessError:
            if enable_retries:
                retry_count += 1

                if retry_count <= retry_max:
                    logging.warning(f"Could not fetch agent interfaces for '{vm_name}'. Retrying in {retry_sleep}s... [{retry_count}/{retry_max}]")
                    time.sleep(retry_sleep)
                    continue

            logging.error(f"Could not fetch agent interfaces for '{vm_name}'.")
            return

    ignore_ifaces = re.compile(r"^(lo|docker.*|veth.*|br-.*|virbr.*|cni.*|flannel.*)$")
    current_iface = None

    vm_ip = None

    for line in result.stdout.splitlines():
        parts = line.split()

        if len(parts) < 3:
            continue

        if parts[0] != "-":
            current_iface = parts[0]

        proto = parts[-2]
        cidr = parts[-1]

        if not current_iface or ignore_ifaces.match(current_iface):
            continue

        if proto == "ipv4":
            vm_ip = cidr.split("/")[0]
            logging.info(f"Fetched IP '{vm_ip}' for VM '{vm_name}'")
            break

    MACHINES[vm_name]["ip_address"] = vm_ip
    return vm_ip


def get_existing_rewrites(adguard_url, auth):
    """
    Fetches the list of existing DNS rewrites from AdGuard Home.
    """
    url = f"{adguard_url.rstrip('/')}/control/rewrite/list"

    try:
        response = requests.get(url, auth=auth, timeout=5)
        response.raise_for_status()
        data = response.json()

        if isinstance(data, list):
            return data

        if isinstance(data, dict):
            for _, value in data.items():
                if isinstance(value, list):
                    return value

        return []
    except requests.exceptions.RequestException as e:
        logging.error(f"Failed to fetch existing AdGuard rewrites. Aborting: {e}")
        sys.exit(1)


def validate_only_if_conditions(commands, vm_name, ip):
    """
    Executes a list of shell commands.
    Returns True if ALL commands return a 0 exit code (success), or if the commands list is empty.
    """
    if not commands:
        return True

    for cmd_template in commands:
        # Support substituting both ${ip} and ${name} in the command
        cmd = cmd_template.replace("${ip}", ip).replace("${name}", vm_name)

        try:
            result = subprocess.run(
                cmd,
                shell=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL
            )

            # ALL commands must have a return code == 0 (success).
            # Therefore, if any command returns != 0, the condition fails.
            if result.returncode != 0:
                logging.debug(f"Command failed with exit code {result.returncode}: {cmd}")
                return False
        except Exception as e:
            logging.error(f"Error executing only_if command '{cmd}': {e}")
            return False

    return True


def add_rewrite(adguard_url, auth, domain, ip, dry_run):
    """
    Helper to add a rewrite rule to AdGuard.
    """
    if dry_run:
        logging.info(f"Dry-run: Would ADD rule: {domain} -> {ip}")
        return

    url = f"{adguard_url.rstrip('/')}/control/rewrite/add"
    payload = {"domain": domain, "answer": ip}

    try:
        resp = requests.post(url, json=payload, auth=auth, timeout=5)

        if resp.status_code == 200:
            logging.info(f"Success: Added {domain} -> {ip}")
        else:
            logging.error(f"Failed to add {domain} -> {ip}. Status: {resp.status_code}, Error: {resp.text}")
    except requests.exceptions.RequestException as e:
        logging.error(f"Failed to reach AdGuard API during addition: {e}")


def delete_rewrite(adguard_url, auth, domain, ip, dry_run):
    """
    Helper to delete a rewrite rule from AdGuard.
    """
    if dry_run:
        logging.info(f"Dry-run: Would DELETE rule: {domain} -> {ip}")
        return

    url = f"{adguard_url.rstrip('/')}/control/rewrite/delete"
    payload = {"domain": domain, "answer": ip}

    try:
        resp = requests.post(url, json=payload, auth=auth, timeout=5)

        if resp.status_code == 200:
            logging.info(f"Deleted rule: {domain} -> {ip}")
        else:
            logging.error(f"Failed to delete {domain} -> {ip}. Status: {resp.status_code}")
    except requests.exceptions.RequestException as e:
        logging.error(f"Failed to reach AdGuard API during deletion: {e}")


def add_metadata(vm_name: str, rule: dict) -> None:
    """
    Add machine metadata to the global store.
    """
    MACHINES[vm_name].update(
        {
            "name": vm_name,
            "tags": rule.get("tags", {}),
        }
    )


def process_rule(rule, running_vms, existing_rewrites, adguard_url, auth, args):
    """
    Processes a single YAML rule block.
    """
    rule_name = rule.get("name", "<Unnamed rule>")
    pattern_str = rule.get("filter", ".*")
    record_template = rule.get("dns", {}).get("record", "")
    is_grouped = rule.get("dns", {}).get("grouped", False)
    only_if_cmds = rule.get("only_if", [])
    prune = not args.no_prune

    if not record_template:
        logging.warning(f"Rule '{rule_name}' is missing a 'record' template. Skipping.")
        return

    try:
        pattern = re.compile(pattern_str)
    except re.error as e:
        logging.error(f"Rule '{rule_name}' has an invalid regex filter: {e}")
        return

    logging.info(f"Evaluating rule '{rule_name}'")

    matched_vms = [vm for vm in running_vms if pattern.search(vm)]

    if is_grouped:
        # GROUP LOGIC (Multiple IPs per Domain)
        domain = record_template
        expected_ips = set()

        for vm_name in matched_vms:
            vm_ip = get_vm_ip(vm_name, args.enable_ip_fetch_retries)

            if not vm_ip:
                logging.warning(f"[{rule_name}] Skipped {vm_name}: No valid external IPv4 found.")
                continue

            if not validate_only_if_conditions(only_if_cmds, vm_name, vm_ip):
                logging.warning(f"[{rule_name}] Skipped {vm_name}: only_if condition failed.")
                continue

            add_metadata(vm_name, rule)
            expected_ips.add(vm_ip)

        current_ips = set(r.get("answer") for r in existing_rewrites if r.get("domain") == domain)

        for vm_ip in expected_ips - current_ips:
            add_rewrite(adguard_url, auth, domain, vm_ip, args.dry_run)

        if prune:
            for stale_ip in current_ips - expected_ips:
                delete_rewrite(adguard_url, auth, domain, stale_ip, args.dry_run)
    else:
        # INDIVIDUAL LOGIC (One IP per Domain)
        managed_domains = set()

        for vm_name in matched_vms:
            vm_ip = get_vm_ip(vm_name, args.enable_ip_fetch_retries)

            if not vm_ip:
                logging.warning(f"[{rule_name}] Skipped {vm_name}: No valid external IPv4 found.")
                continue

            if not validate_only_if_conditions(only_if_cmds, vm_name, vm_ip):
                logging.warning(f"[{rule_name}] Skipped {vm_name}: only_if condition failed.")
                continue

            add_metadata(vm_name, rule)
            domain = record_template.replace("${name}", vm_name)
            managed_domains.add(domain)

            current_ips = set(r.get("answer") for r in existing_rewrites if r.get("domain") == domain)

            if vm_ip not in current_ips:
                add_rewrite(adguard_url, auth, domain, vm_ip, args.dry_run)

            for wrong_ip in current_ips - {vm_ip}:
                delete_rewrite(adguard_url, auth, domain, wrong_ip, args.dry_run)

        if prune:
            escaped_template = re.escape(record_template)

            if r"\$\{name\}" in escaped_template:
                regex_str = "^" + escaped_template.replace(r"\$\{name\}", r"(.*)") + "$"
            else:
                regex_str = "^" + escaped_template + "$"

            domain_regex = re.compile(regex_str)

            for r in existing_rewrites:
                r_domain = r.get("domain", "")
                r_ip = r.get("answer", "")

                match = domain_regex.match(r_domain)
                if match:
                    extracted_name = match.group(1) if domain_regex.groups > 0 else ""
                    if (not extracted_name or pattern.search(extracted_name)):
                        if r_domain not in managed_domains:
                            delete_rewrite(adguard_url, auth, r_domain, r_ip, args.dry_run)


def dump_machines(filepath: str) -> None:
    """
    Output machines as JSON to stdout.
    """
    output = {
        "instances": [],
    }

    [output["instances"].append(vm) for _, vm in MACHINES.items() if vm["ip_address"]]

    if filepath == "-":
        print(json.dumps(output, indent=2), file=sys.stdout)
        return

    try:
        with open(filepath, "w") as fh:
            json.dump(output, fh, indent=2)

        logging.info(f"Output written to '{filepath}'")
    except Exception as e:
        logging.error(f"Failed to write JSON file: {e}")


def parse_args() -> argparse.Namespace:
    """
    Parse script arguments.
    """
    parser = argparse.ArgumentParser(description="Map running QEMU/KVM VM IPs to AdGuard Home rewrites via YAML.")

    parser.add_argument("-c", "--config", default="/etc/km2.yaml", help="Path to config file")
    parser.add_argument("--hook", action="store_true", help="Enable libvirt hook mode")
    parser.add_argument("--hook-args", help="Libvirt hook arguments")
    parser.add_argument("--hook-dns-domain", default="vm.home.flaudisio.cloud", help="DNS domain for the VM passed via hook")
    parser.add_argument("--enable-ip-fetch-retries", action="store_true", help="Enable retries in VM IP fetching")
    parser.add_argument("--dry-run", action="store_true", help="Print actions without modifying AdGuard Home")
    parser.add_argument("--no-prune", action="store_true", help="Do not delete AdGuard records for VMs that match a rule but are no longer running")
    parser.add_argument("--json-out", help="Output machines as JSON to the specified file (or '-' to stdout)")

    return parser.parse_args()


def load_config(config_path: str) -> dict:
    """
    Load script configuration.
    """
    if not os.path.exists(config_path):
        logging.error(f"Config file not found: {config_path}")
        sys.exit(1)

    try:
        with open(config_path, "r") as f:
            config = yaml.safe_load(f)
    except yaml.YAMLError as e:
        logging.error(f"Failed to parse YAML file: {e}")
        sys.exit(1)

    return config


def main():
    """
    Script entrypoint.
    """
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s [%(levelname)s] %(message)s",
        datefmt="%Y-%m-%d %H:%M:%S"
    )

    args = parse_args()
    config = load_config(args.config)

    adguard_cfg = config.get("adguard", {})
    adguard_url = adguard_cfg.get("host")
    adguard_user = adguard_cfg.get("user")
    adguard_pass = adguard_cfg.get("pass")

    if not adguard_url:
        logging.error("Missing 'adguard.host' in the configuration file.")
        sys.exit(1)

    rules = []

    if args.hook and args.hook_args:
        logging.info("Running in libvirt hook mode")

        # Ref: https://libvirt.org/hooks.html#etc-libvirt-hooks-qemu
        hook_args = args.hook_args.split(" ")
        vm_name = hook_args[0]
        action = hook_args[1]
        status = hook_args[2]

        if action == "started" and status == "begin":
            rules.append({})
            rules[0]["name"] = f"libvirt hook: {hook_args}"
            rules[0]["filter"] = rf"^{vm_name}$"
            rules[0]["dns"] = {"record": f"{vm_name}.{args.hook_dns_domain}"}
        else:
            logging.info(f"Ignoring event: {hook_args}")
            sys.exit(0)
    else:
        logging.info("Running in config rules mode")

        rules = config.get("rules", [])

        if not rules:
            logging.warning("No 'rules' defined in the configuration file. Exiting.")
            sys.exit(0)

    auth = HTTPBasicAuth(adguard_user, adguard_pass) if adguard_user and adguard_pass else None

    running_vms = get_running_vms()
    existing_rewrites = get_existing_rewrites(adguard_url, auth)

    for rule in rules:
        process_rule(rule, running_vms, existing_rewrites, adguard_url, auth, args)

    if args.json_out:
        dump_machines(args.json_out)


if __name__ == "__main__":
    main()
