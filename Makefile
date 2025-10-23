SHELL := /bin/bash
ENV_FILE := .env

include $(ENV_FILE)
export $(shell sed 's/=.*//' $(ENV_FILE))

# 依 DISABLE_LE 判斷協定
ifeq ($(DISABLE_LE),true)
PROTO=http
else
PROTO=https
endif

.PHONY: dev dev-stop dev-down dev-logs dev-bash dev-install dev-mode reindex cache-clean url info

dev:
	@docker network inspect nginx-proxy >/dev/null 2>&1 || docker network create nginx-proxy
	@if [ "$(DISABLE_LE)" = "true" ]; then \
		echo ">>> DISABLE_LE=true：不啟用 Let's Encrypt（只用 HTTP）"; \
		export LETSENCRYPT_HOST=""; export LETSENCRYPT_EMAIL=""; \
	fi
	docker compose up -d

dev-stop:
	docker compose stop

dev-down:
	docker compose down -v

dev-logs:
	docker compose logs -f --tail=200

dev-bash:
	docker exec -it $(PROJECT_NAME)_php bash

# 初次安裝
dev-install:
	@if [ ! -d "$(APP_PATH)/vendor" ]; then \
	  echo ">>> 安裝 Magento 2.4.7-p3 到 $(APP_PATH)"; \
	  if [ -n "$(MAGENTO_PUBLIC_KEY)" ] && [ -n "$(MAGENTO_PRIVATE_KEY)" ]; then \
	    docker exec -it $(PROJECT_NAME)_php bash -lc "\
	      composer config --global http-basic.repo.magento.com $(MAGENTO_PUBLIC_KEY) $(MAGENTO_PRIVATE_KEY) && \
	      composer create-project --repository-url=https://repo.magento.com/ magento/project-community-edition=2.4.7-p3 ."; \
	  else \
	    docker exec -it $(PROJECT_NAME)_php bash -lc "\
	      composer create-project --repository-url=https://repo.magento.com/ magento/project-community-edition=2.4.7-p3 ."; \
	  fi; \
	fi; \
	echo ">>> 執行 bin/magento setup:install（$(PROTO)）"; \
	docker exec -it $(PROJECT_NAME)_php bash -lc "\
	  bin/magento setup:install \
	  --base-url=$(PROTO)://$(APP_DOMAIN)/ \
	  --db-host=$(PROJECT_NAME)_mysql \
	  --db-name=$(MYSQL_DATABASE) \
	  --db-user=$(MYSQL_USER) \
	  --db-password=$(MYSQL_PASSWORD) \
	  --backend-frontname=$(MAGENTO_BACKEND_FRONTNAME) \
	  --admin-firstname=$(MAGENTO_ADMIN_FIRSTNAME) \
	  --admin-lastname=$(MAGENTO_ADMIN_LASTNAME) \
	  --admin-email=$(MAGENTO_ADMIN_EMAIL) \
	  --admin-user=$(MAGENTO_ADMIN_USER) \
	  --admin-password='$(MAGENTO_ADMIN_PASSWORD)' \
	  --language=$(MAGENTO_LANGUAGE) \
	  --currency=$(MAGENTO_CURRENCY) \
	  --timezone=$(MAGENTO_TIMEZONE) \
	  --use-rewrites=1 \
	  --search-engine=opensearch \
	  --opensearch-host=$(PROJECT_NAME)_opensearch \
	  --opensearch-port=9200 \
	  --opensearch-index-prefix=magento \
	  --session-save=redis \
	  --session-save-redis-host=$(PROJECT_NAME)_redis \
	  --session-save-redis-port=6379 \
	  --cache-backend=redis \
	  --cache-backend-redis-server=$(PROJECT_NAME)_redis \
	  --cache-backend-redis-port=6379"; \
	echo ">>> 開發模式與常用設定"; \
	docker exec -it $(PROJECT_NAME)_php bash -lc "\
	  bin/magento deploy:mode:set developer && \
	  bin/magento config:set web/url/use_rewrites 1 && \
	  bin/magento cache:flush"

dev-mode:
	docker exec -it $(PROJECT_NAME)_php bash -lc "bin/magento deploy:mode:set developer"

reindex:
	docker exec -it $(PROJECT_NAME)_php bash -lc "bin/magento indexer:reindex"

cache-clean:
	docker exec -it $(PROJECT_NAME)_php bash -lc "bin/magento cache:clean && bin/magento cache:flush"

url:
	@echo "Frontend: $(PROTO)://$(APP_DOMAIN)/"
	@echo "Admin   : $(PROTO)://$(APP_DOMAIN)/$(MAGENTO_BACKEND_FRONTNAME)"

info:
	@echo "Compose Project: $(PROJECT_NAME)"
	@echo "Domain        : $(APP_DOMAIN)"
	@echo "PHP Container : $(PROJECT_NAME)_php"
	@echo "Protocol      : $(PROTO)"
