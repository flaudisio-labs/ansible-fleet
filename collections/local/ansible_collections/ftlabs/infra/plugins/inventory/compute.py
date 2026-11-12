#!/usr/bin/env python3

import json

import httpx

from ansible.errors import AnsibleError
from ansible.plugins.inventory import BaseInventoryPlugin

DOCUMENTATION = """
author: Flaudísio Tolentino (flaudisio@gmail.com)
name: compute
short_description: FTLabs' Compute inventory source
description:
  - Uses a YAML configuration file with a valid YAML extension.
requirements:
  - httpx
options:
  plugin:
    description: Token to ensure this is a source file for the `compute` plugin
    required: true
    type: string
    choices: [compute, ftlabs, ftlabs.infra.compute]
  api_endpoint:
    description: The API endpoint
    required: false
    type: string
    env:
      - name: FTLABS_INFRA_API_ENDPOINT
    default: http://infra-api.home.flaudisio.cloud
  source_file:
    description: >-
      Path to a local file to act as the API data source. If defined, it has
      precedence over `api_endpoint`
    required: false
    type: string
  filter_tags:
    description: A dict of tag key/values to filter instances
    required: false
    type: dict
    default: {}
  group_tags:
    description: A list of tag names to be used as inventory groups
    required: false
    type: list
    default: []
  groups:
    description: A list of static groups to include all instances
    required: false
    type: list
    default: []
"""

EXAMPLES = """
---
# Basic usage
plugin: ftlabs.infra.compute

---
# Filter instances by tags, then create inventory groups using their tag keys.
# Also, add all filtered hosts to the 'homelab' group.
plugin: ftlabs.infra.compute
filter_tags:
  service-name: nomad-server
  environment: production
group_tags:
  - environment
  - service-name
groups:
  - homelab

---
# Custom API endpoint
plugin: ftlabs.infra.compute
api_endpoint: http://api.example.com:8080

---
# Use local file instead of the API
plugin: ftlabs.infra.compute
source_file: /tmp/api-data.json
"""


class InventoryModule(BaseInventoryPlugin):
    NAME = "ftlabs.infra.compute"
    INVENTORY_FILE_SUFFIXES = ("ftlabs.yml", "ftlabs.yaml", "compute.yml",
                               "compute.yaml")

    # httpx enforces a timeout and does not follow redirects by default; keep
    # the redirect behaviour the plugin had with `requests`, and cap the wait.
    API_TIMEOUT = 10.0
    API_FOLLOW_REDIRECTS = True

    def parse(self, inventory, loader, path, cache=False):
        # Ensure properties are available for use with other helper methods
        super().parse(inventory, loader, path, cache)

        # Parse "common format" inventory sources and update any options
        # declared in DOCUMENTATION as needed
        self._read_config_data(path)

        source_file = self.get_option("source_file")

        if source_file is not None:
            api_data = self._load_data_from_file(source_file)
        else:
            api_endpoint = self.get_option("api_endpoint")
            api_url = f"{api_endpoint}/v1/instances"
            api_data = self._load_data_from_api(api_url)

        filter_tags = self.get_option("filter_tags")

        instances = api_data.get("instances")

        if len(filter_tags) > 0:
            # The filter() call below is equivalent to:
            # instances = [
            #     i for i in instances if self._filter_by_tags(i, filter_tags)
            # ]
            # Ref: https://stackoverflow.com/a/34610018
            instances = filter(lambda i: self._filter_by_tags(i, filter_tags),
                               instances)

        static_group_names = [self._sanitize_group_name(g) for g in self.get_option("groups")]

        # Register static groups in inventory
        for group in static_group_names:
            self.inventory.add_group(group)

        group_tags = self.get_option("group_tags")

        for instance in instances:
            hostname = instance.get("name")
            ip_address = instance.get("ip_address")

            # Add instance to the global inventory pool
            self.inventory.add_host(hostname)
            self.inventory.set_variable(hostname, "ansible_host", ip_address)

            # Add instance to static groups
            for group in static_group_names:
                self.inventory.add_child(group, hostname)

            # Add instance to defined group tags
            for key, value in instance.get("tags", {}).items():
                if key not in group_tags:
                    continue

                group = self._sanitize_group_name(value)
                self.inventory.add_group(group)
                self.inventory.add_child(group, hostname)

    def _load_data_from_file(self, filepath: str) -> dict:
        with open(filepath) as fh:
            data = json.load(fh)

        return data

    def _load_data_from_api(self, url: str) -> dict:
        try:
            response = httpx.get(
                url,
                timeout=self.API_TIMEOUT,
                follow_redirects=self.API_FOLLOW_REDIRECTS,
            )
            response.raise_for_status()
        except httpx.HTTPStatusError as exc:
            raise AnsibleError(
                f"Failed to fetch inventory data from {url}: "
                f"HTTP {exc.response.status_code}"
            ) from exc
        except httpx.HTTPError as exc:
            raise AnsibleError(
                f"Failed to reach the API at {url}: {exc}"
            ) from exc

        try:
            return response.json()
        except ValueError as exc:
            raise AnsibleError(
                f"Invalid JSON payload returned by {url}: {exc}"
            ) from exc

    def _filter_by_tags(self, instance: dict, filter_tags: dict) -> bool:
        tags = instance.get("tags", {})

        # Check if filter tags dict is a subset of the instance tags (if any)
        # Ref: https://stackoverflow.com/a/41579450
        return filter_tags.items() <= tags.items()
