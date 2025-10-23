# Readme

## 一次建立需要的資料夾

```
mkdir -p src proxy/certs proxy/vhost.d proxy/html proxy/acme
```

## 啟動服務（第一次會拉 image）

```
make dev
```

## 設定 Key

```
composer config --global --auth http-basic.repo.magento.com <public_key> <private_key>
```

public_key / private_key 查詢 notion 筆記

或

https://commercemarketplace.adobe.com/customer/accessKeys/



## 初始化 Magento（首次）




```
make dev-install
```

## 看網址

```
make url
```