#!/usr/bin/env python3

import json

import requests

from ansible.plugins.inventory import BaseInventoryPlugin

DOCUMENTATION = """
author: Flaudísio Tolentino (flaudisio@gmail.com)
name: compute
short_description: Flaudísio's Infrastructure inventory source
description:
  - Uses a YAML configuration file with a valid YAML extension.
requirements:
  - requests
options:
  plugin:
    description: Token to ensure this is a source file for the `compute` plugin
    required: true
    type: string
    choices: [compute, ftlabs.infra.compute]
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
  group_tags:
    description: A list of tag names to be used as inventory groups
    required: false
    type: list
    default: []
  filter_tags:
    description: A dict of tag key/values to filter instances
    required: false
    type: dict
    default: {}
"""

EXAMPLES = """
# Basic usage
plugin: ftlabs.infra.compute

# Create inventory groups using tag values. Also, only return instances which
# have ALL the defined filter tags
plugin: ftlabs.infra.compute
group_tags:
  - environment
  - service-name
filter_tags:
  service-name: nomad-server
  environment: production

# Custom API endpoint
plugin: ftlabs.infra.compute
api_endpoint: http://api.example.com:8080

# Use local file instead of the API
plugin: ftlabs.infra.compute
source_file: /tmp/api-data.json
"""


class InventoryModule(BaseInventoryPlugin):
    NAME = "ftlabs.infra.compute"
    INVENTORY_FILE_SUFFIXES = ("ftlabs.yml", "ftlabs.yaml", "compute.yml",
                               "compute.yaml")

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

        group_tags = self.get_option("group_tags")
        filter_tags = self.get_option("filter_tags")

        results = api_data.get("instances")

        if len(filter_tags) == 0:
            instances = results
        else:
            # The filter() call below is equivalent to:
            # instances = [
            #     i for i in results if self._filter_by_tags(i, filter_tags)
            # ]
            # Ref: https://stackoverflow.com/a/34610018
            instances = filter(lambda i: self._filter_by_tags(i, filter_tags),
                               results)

        for instance in instances:
            hostname = instance.get("hostname")
            ip_address = instance.get("ip_address")
            tags = instance.get("tags", {})

            self.inventory.add_host(hostname)
            self.inventory.set_variable(hostname, "ansible_host", ip_address)

            for key, value in tags.items():
                if key not in group_tags:
                    continue

                group = self._sanitize_group_name(value)
                self.inventory.add_group(group)
                self.inventory.add_host(hostname, group)

    def _load_data_from_file(self, filepath: str) -> dict:
        with open(filepath) as fh:
            data = json.load(fh)

        return data

    def _load_data_from_api(self, url: str) -> dict:
        response = requests.get(url)

        return response.json()

    def _filter_by_tags(self, instance: dict, filter_tags: dict) -> bool:
        tags = instance.get("tags", {})

        # Check if filter tags dict is a subset of the instance tags (if any)
        # Ref: https://stackoverflow.com/a/41579450
        return filter_tags.items() <= tags.items()
