DEFAULT_BRANCH := main

RELEASES_SSH_BASE := ubuntu@releases.prd.lab.flaudisio.cloud:/storage/releases
RELEASES_REPO_URL := $(RELEASES_SSH_BASE)/git/ansible-playbooks.git

COLLECTIONS_PATH := collections
ROLES_PATH := roles/public

VENV_DIR ?= $(HOME)/.venvs/fcorp-ansible-playbooks

export PATH := $(VENV_DIR)/bin:$(PATH)

.PHONY: help
help:  ## Show available commands
	@echo "Available commands:"
	@echo
	@sed -n -E -e 's|^([A-Za-z0-9/_-]+):.+## (.+)|\1@\2|p' $(MAKEFILE_LIST) | column -s '@' -t

.PHONY: lint
lint:  ## Run lint commands
	pre-commit run --all-files --verbose --show-diff-on-failure --color always

.PHONY: install-ansible
install-ansible: REQUIREMENTS ?= _requirements/control-nodes.txt
install-ansible:  ## Install Ansible and dependencies in a virtualenv
	@if [ -n '$(GITLAB_CI)' ] ; then \
		echo "NOTE: GitLab CI environment detected, skipping virtualenv creation." ; \
	elif [ ! -d '$(VENV_DIR)' ] ; then \
		( \
			set -x ; \
			python3 -m venv --clear --upgrade-deps '$(VENV_DIR)' ; \
		) \
	fi
	@[ -d '$(VENV_DIR)' ] && echo "\nVirtualenv is ready on '$(VENV_DIR)' directory!\n" || true
	pip install --upgrade pip -r '$(REQUIREMENTS)'
	@echo
	@echo 'Done! Run "make install-galaxy-deps" to install Galaxy dependencies.'
	@echo

.PHONY: install-galaxy-deps
install-galaxy-deps:  ## Install Galaxy dependencies from requirements.yml
	ansible-galaxy collection install --upgrade --requirements-file collections/requirements.yml --collections-path '$(COLLECTIONS_PATH)'
	@echo
	ansible-galaxy role install --role-file roles/requirements.yml --roles-path '$(ROLES_PATH)'
	@echo
	@echo 'Done! Run "eval $$( make activate )" to use Ansible in the current shell.'
	@echo

.PHONY: install-all
install-all: install-ansible install-galaxy-deps  ## Install Ansible and Galaxy dependencies

.PHONY: activate
activate:  ## Print the virtualenv activation command. Usage: eval $( make activate )
	@echo source $(VENV_DIR)/bin/activate

.PHONY: clean
clean:  ## Remove all Ansible artifacts (virtualenv and external collections and roles)
	rm -rf '$(VENV_DIR)'
	git clean -fdx -- '$(COLLECTIONS_PATH)' '$(ROLES_PATH)'

.PHONY: vault-password
vault-password:  ## Save the Ansible Vault password to the system keyring
	@echo "Fetching Vault password from Doppler service"
	@echo
	@# Save to a temporary file so the script is not called if the command fails
	doppler secrets get 'ANSIBLE_VAULT_PASSWORD' --project ansible-playbooks --config production --plain > /tmp/doppler-output
	cat /tmp/doppler-output | _scripts/vault-password.sh set
	shred -n 5 /tmp/doppler-output
	@echo
	@echo "Done!"

.PHONY: local-bootstrap
local-bootstrap:  ## Run the bootstrap playbook against the local machine
	ansible-playbook --verbose --become --connection 'local' --inventory 'localhost,' playbooks/_common/maint-bootstrap-node.yml

.PHONY: build-semaphore-images
build-semaphore-images: REPO ?= fcorpteam/semaphore
build-semaphore-images:  ## Build and push Semaphore Docker images (optional: REPO=example/semaphore)
	SEMAPHORE_IMAGE_REPO=$(REPO) _scripts/build-images.py semaphore

.PHONY: build-housekeeper-images
build-housekeeper-images: REPO ?= fcorpteam/semaphore-housekeeper
build-housekeeper-images:  ## Build and push Semaphore Housekeeper Docker images (optional: REPO=example/housekeeper)
	HOUSEKEEPER_IMAGE_REPO=$(REPO) _scripts/build-images.py housekeeper

.PHONY: release
release:  ## Update Git repositories, mirrors and upload artifacts
	git push --follow-tags origin $(DEFAULT_BRANCH)
	@echo
	git push --mirror $(RELEASES_REPO_URL)
	@echo
	rsync -avhP --chmod=D755,F644 ./_scripts/ansible-runner.sh $(RELEASES_SSH_BASE)/ansible-runner/current.sh
