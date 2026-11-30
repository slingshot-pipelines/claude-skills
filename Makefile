SHELL := bash

.PHONY: check
check: check-consistency validate

.PHONY: check-consistency
check-consistency:
	./scripts/check-marketplace.sh

.PHONY: validate
validate:
	claude plugin validate .
	@for dir in plugins/*/; do claude plugin validate "$$dir" || exit 1; done
