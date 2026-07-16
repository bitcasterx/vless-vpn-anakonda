SSH_USER := root

# Подставьте IP ваших VPS
HOST_VPN1 :=
HOST_VPN2 :=

.PHONY: help menu vpn1 vpn2

.DEFAULT_GOAL := help

help:
	@echo 'VLESS Reality VPN — полезные команды:'
	@echo '  make menu   — SSH-меню (если заданы HOST_VPN*)'
	@echo '  make vpn1   — ssh $(SSH_USER)@$(HOST_VPN1)'
	@echo '  make vpn2   — ssh $(SSH_USER)@$(HOST_VPN2)'
	@echo ''
	@echo 'На сервере: ./installVlessReality.sh, ./makeNewVlessRealityClient.sh Имя'

menu:
	@bash -c ' \
		if [[ -z "$(HOST_VPN1)" && -z "$(HOST_VPN2)" ]]; then \
			echo "Задайте HOST_VPN1 / HOST_VPN2 в Makefile"; exit 1; \
		fi; \
		PS3="Выберите сервер (номер): "; \
		options=(); \
		[[ -n "$(HOST_VPN1)" ]] && options+=("vpn1 ($(HOST_VPN1))"); \
		[[ -n "$(HOST_VPN2)" ]] && options+=("vpn2 ($(HOST_VPN2))"); \
		select _ in "$${options[@]}"; do \
			case $$REPLY in \
				1) [[ -n "$(HOST_VPN1)" ]] && exec ssh $(SSH_USER)@$(HOST_VPN1) || echo "Неверный выбор";; \
				2) [[ -n "$(HOST_VPN2)" ]] && exec ssh $(SSH_USER)@$(HOST_VPN2) || echo "Неверный выбор";; \
				*) echo "Неверный выбор"; continue ;; \
			esac; \
		done \
	'

vpn1:
	@test -n "$(HOST_VPN1)" || (echo 'Задайте HOST_VPN1 в Makefile' && exit 1)
	ssh $(SSH_USER)@$(HOST_VPN1)

vpn2:
	@test -n "$(HOST_VPN2)" || (echo 'Задайте HOST_VPN2 в Makefile' && exit 1)
	ssh $(SSH_USER)@$(HOST_VPN2)
