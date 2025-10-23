# Readme

## 一次建立需要的資料夾

```
mkdir -p src proxy/certs proxy/vhost.d proxy/html proxy/acme
```

## 啟動服務（第一次會拉 image）

```
make dev
```

## 初始化 Magento（首次）

```
make dev-install
```

## 看網址

```
make url
```