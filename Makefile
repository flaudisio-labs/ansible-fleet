DEFAULT_BRANCH := main

RELEASES_SSH_BASE := ubuntu@releases.prd.lab.flaudisio.cloud:/storage/releases
RELEASES_REPO_URL := ubuntu@git.prd.lab.flaudisio.cloud:/storage/git/ansible-playbooks.git

COLLECTIONS_PATH := collections/public
ROLES_PATH := roles/public

VENV_DIR ?= $(HOME)/.virtualenvs/fcorp-ansible-playbooks

export PATH := $(VENV_DIR)/bin:$(PATH)

.PHONY: help
help:  ## Show available commands
	@echo "Available commands:"
	@echo
	@sed -n -E -e 's|^([A-Za-z0-9/_-]+):.+## (.+)|\1@\2|p' $(MAKEFILE_LIST) | column -s '@' -t

.PHONY: pre-commit
pre-commit:  ## Run pre-commit (optional: HOOK=example)
	pre-commit run --all-files --verbose --show-diff-on-failure --color always $(HOOK)

.PHONY: install
install: install/ansible install/galaxy  ## Run all installation tasks

.PHONY: install/ansible
install/ansible:  ## Install Ansible and dependencies in a virtualenv
	@if [ ! -d '$(VENV_DIR)' ] ; then \
		( \
			set -x ; \
			python3 -m venv --clear --upgrade-deps '$(VENV_DIR)' ; \
		) \
	fi
	@[ -d '$(VENV_DIR)' ] && echo "\nVirtualenv is ready on '$(VENV_DIR)' directory!\n" || true
	pip install --upgrade pip -r requirements.txt
	@echo
	@echo 'Done! Run "make install/galaxy" to install Galaxy dependencies.'
	@echo

.PHONY: install/galaxy
install/galaxy:  ## Install Galaxy dependencies from requirements files
	ansible-galaxy collection install --upgrade --requirements-file requirements.yml --collections-path '$(COLLECTIONS_PATH)'
	@echo
	ansible-galaxy role install --role-file requirements.yml --roles-path '$(ROLES_PATH)'
	@echo
	@echo 'Done! Run "eval $$( make venv-activate )" to use Ansible in the current shell.'
	@echo

.PHONY: venv-activate
venv-activate:  ## Print the virtualenv activation command. Usage: eval $( make venv-activate )
	@echo source $(VENV_DIR)/bin/activate

.PHONY: show-env
show-env:  ## Print information about the environment
	ansible --version
	ansible-galaxy collection list
	ansible-galaxy role list

.PHONY: clean
clean:  ## Remove Ansible installation artifacts (virtualenv, external collections, external roles, etc)
	rm -rf -- '$(VENV_DIR)'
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

.PHONY: release
release:  ## Update Git repositories, mirrors and upload artifacts
	git push --follow-tags origin $(DEFAULT_BRANCH)
	@echo
	git push --mirror $(RELEASES_REPO_URL)
	@echo
	rsync -avhP --chmod=D755,F644 ./_scripts/ansible-runner.sh $(RELEASES_SSH_BASE)/ansible-runner/current.sh
