COLLECTIONS_EXTERNAL_DIR := collections_external
ROLES_EXTERNAL_DIR := roles_external

VENV_DIR := $(HOME)/.virtualenvs/fcorp-ansible-playbooks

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
install-ansible:  ## Install Ansible in a virtualenv
	@if [ -n '$(GITLAB_CI)' ] ; then \
		echo "NOTE: GitLab CI environment detected, skipping virtualenv creation." ; \
	elif [ ! -d '$(VENV_DIR)' ] ; then \
		( \
			set -x ; \
			python3 -m venv --clear --upgrade-deps '$(VENV_DIR)' ; \
		) \
	fi
	@[ -d '$(VENV_DIR)' ] && echo "\nVirtualenv is ready on '$(VENV_DIR)' directory!\n" || true
	pip install --upgrade pip -r requirements.txt
	@echo
	@echo 'Done! Run "make install-galaxy-deps" to install Galaxy dependencies.'
	@echo

.PHONY: install-galaxy-deps
install-galaxy-deps:  ## Install Galaxy dependencies from requirements.yml
	ansible-galaxy collection install --upgrade --requirements-file requirements.yml --collections-path '$(COLLECTIONS_EXTERNAL_DIR)'
	@echo
	ansible-galaxy role install --role-file requirements.yml --roles-path '$(ROLES_EXTERNAL_DIR)'
	@echo
	@echo 'Done! Run "eval $$( make activate )" to use Ansible in the current shell.'
	@echo

.PHONY: install-all
install-all: install-ansible install-galaxy-deps  ## Install Ansible and Galaxy dependencies

.PHONY: activate
activate:  ## Print the virtualenv activation command. Usage: eval $( make activate )
	@echo source $(VENV_DIR)/bin/activate

.PHONY: uninstall
uninstall:  ## Remove the Ansible virtualenv
	rm -rf '$(VENV_DIR)'
	rm -rf '$(COLLECTIONS_EXTERNAL_DIR)' '$(ROLES_EXTERNAL_DIR)'

.PHONY: vault-password-file
vault-password-file: VAULT_PASSWORD_FILE := $(shell grep 'vault_password_file' ansible.cfg | tr -d ' ' | cut -d '=' -f 2)
vault-password-file:  ## Create the Ansible Vault password file
	doppler secrets get 'ANSIBLE_VAULT_PASSWORD' --project ansible-playbooks --config production --plain > $(VAULT_PASSWORD_FILE)
	@echo
	@echo "File '$(VAULT_PASSWORD_FILE)' successfully created!"
