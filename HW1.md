# ДЗ 1. Публикация и проверка артефактов

[К запуску стенда](README.md) · [Условия заданий](https://github.com/vladoky/artifactory-lab-students) · [ДЗ 2](HW2.md)

[Запуск в GitHub Actions](https://github.com/spqrty/artifactory-lab/actions/runs/49775370627) · [Все результаты команд](results)

## 01. Запуск стенда

В [docker-compose.yml](docker-compose.yml) два сервиса. Artifactory подключается к PostgreSQL по адресу `jdbc:postgresql://postgres:5432/artifactory`. После запуска оба контейнера перешли в состояние `healthy`.

```text
NAME                   IMAGE                                                   COMMAND                  SERVICE       CREATED              STATUS                        PORTS
artifactory            releases-docker.jfrog.io/jfrog/artifactory-oss:latest   "/usr/local/bin/fips…"   artifactory   About a minute ago   Up About a minute (healthy)   127.0.0.1:8081-8082->8081-8082/tcp
artifactory-postgres   postgres:16-alpine                                      "docker-entrypoint.s…"   postgres      2 minutes ago        Up About a minute (healthy)   5432/tcp
```

[Вывод docker compose ps](results/task01.txt)

## 02. Проверка готовности

В [stand.sh](stand.sh) для проверки используются три запроса.

```bash
url=http://localhost:8082
curl -fsS -w '\nHealth HTTP %{http_code}\n' "$url/router/api/v1/system/health"
curl -fsS -o /dev/null -w 'UI HTTP %{http_code}\n' "$url/ui/"
curl -fsS --retry 20 --retry-delay 3 --retry-all-errors \
  http://localhost:8081/artifactory/api/system/ping
echo
```

Запросы к health и к интерфейсу вернули HTTP 200. У маршрутизатора и всех девяти сервисов статус `HEALTHY`, ответ на `ping` — `OK`.

<details>
<summary>Полный вывод проверки готовности</summary>

```text
{
	"router": {
		"node_id": "104a208953f0",
		"state": "HEALTHY",
		"message": "OK",
		"required_service_types": [
			"jfrt",
			"jfac",
			"jfmd",
			"jffe",
			"jfob",
			"jfcfg",
			"jfevt",
			"jftpl",
			"jfbus"
		]
	},
	"services": [
		{
			"service_id": "jfac@01m9z6g07ja4f41f4gvz2k11av",
			"node_id": "104a208953f0",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfbus@01m9z6fpjg2nrf091jw6vp1ne9",
			"node_id": "104a208953f0",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfcfg@01m9z6g07ja4f41f4gvz2k11av",
			"node_id": "104a208953f0",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfevt@01m9z6g07ja4f41f4gvz2k11av",
			"node_id": "104a208953f0",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jffe@01m9z6g07ja4f41f4gvz2k11av",
			"node_id": "104a208953f0",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfmd@01m9z6fz62aztvk2q29hr8388h",
			"node_id": "104a208953f0",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfob@01m9z6fpjg2nrf091jw6vp1ne9",
			"node_id": "104a208953f0",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jfrt@01m9z6ftfe3cm214xp7kha0hkf",
			"node_id": "104a208953f0",
			"state": "HEALTHY",
			"message": "OK"
		},
		{
			"service_id": "jftpl@0000",
			"node_id": "104a208953f0",
			"state": "HEALTHY",
			"message": "OK"
		}
	]
}
Health HTTP 200
UI HTTP 200
OK
```

</details>

[Ответы health, UI и ping](results/task02.txt)

## 03. Вход в Artifactory

При первом входе под `admin` сменил пароль. Настройку прокси пропустил.

![Главная страница после входа и смены пароля](results/task03.png)

## 04. Создание репозитория

В Administration → Repositories создал локальный репозиторий `myapp-local` типа Generic. На [первом снимке](results/task04.png) видно подтверждение создания. В списке ниже также видны репозитории, созданные во втором ДЗ.

![Список репозиториев, включая myapp-local](results/repositories.png)

## 05. Список репозиториев через API

В ответе на `GET /artifactory/api/repositories` есть два локальных репозитория. У `myapp-local` в поле `packageType` указано `Generic`.

```json
[ {
  "key" : "example-repo-local",
  "description" : "Example artifactory repository",
  "type" : "LOCAL",
  "url" : "http://localhost:8081/artifactory/example-repo-local",
  "packageType" : "Generic"
}, {
  "key" : "myapp-local",
  "description" : "",
  "type" : "LOCAL",
  "url" : "http://localhost:8081/artifactory/myapp-local",
  "packageType" : "Generic"
} ]
```

## 06. Сборка архива 1.0.0

[Исходные файлы версии 1.0.0](task06-build-app/myapp) помещаются в корень архива. Так после распаковки можно сразу прочитать `VERSION`.

```bash
v0=myapp-1.0.0.tar.gz
tar -czf "task06-build-app/$v0" -C task06-build-app/myapp .
tar -tzf "task06-build-app/$v0"
```

```text
./
./VERSION
./main.py
```

## 07. Публикация архива

[upload.sh](task07-upload/upload.sh) отправил файл методом PUT. В ответе Artifactory указаны путь к архиву, размер 213 байт и контрольные суммы.

```json
{
  "repo" : "myapp-local",
  "path" : "/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "created" : "2026-12-16T10:34:49.467Z",
  "createdBy" : "admin",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "mimeType" : "application/x-gzip",
  "size" : "213",
  "checksums" : {
    "sha1" : "943f0f5e005ced971b8e4eb9fb63df017d405b9b",
    "md5" : "cfafd2af36d6d8cdd33be00bf26fc502",
    "sha256" : "0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439"
  },
  "originalChecksums" : {
    "sha256" : "0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439"
  },
  "uri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz"
}
```

[Ответ сервера](results/task07.txt)

## 08. Контрольные суммы в интерфейсе

У `myapp-1.0.0.tar.gz` в разделе Checksums указана та же сумма SHA-256, что и в ответе на PUT.

![Контрольные суммы myapp-1.0.0.tar.gz](results/task08.png)

## 09. Скачивание архива

После скачивания проверил размер командой `ls -la task09-download/myapp-1.0.0.tar.gz`. Размер совпал с ответом на PUT.

```text
-rw-r--r-- 1 runner runner 213 Dec 16 10:35 task09-download/myapp-1.0.0.tar.gz
```

## 10. Проверка целостности

[Скрипт проверки](basic.sh) добавил строку в скачанную копию, пересчитал SHA-256 и заново скачал архив. Сумма изменилась только у испорченной копии.

```text
Скачанный файл      0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439
Storage API         0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439
После изменения     2fecd51f86e093825959458248b58a0165cf6c939686700ee4dda0b6ebf32c74
Повторная загрузка  0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439
```

## 11. Выпуск версии 1.0.1

У [версии 1.0.1](task11-new-version/myapp) изменились и `main.py`, и `VERSION`. Оба архива остались в дереве, у каждого свой каталог.

![Дерево версий 1.0.0 и 1.0.1](results/task11.png)

Размер файла — 217 байт. SHA-256 — `f0540133a2a8cbc78ffeced59e0af691c3ee8a7566313fd0db004d50f1cb200f`.

[Полный ответ сервера](results/task11.txt)

## 12. Метаданные файла

Версию `1.0.0` загрузил пользователь `admin`. Этот архив создан 16 декабря 2026 года в 10:34:49 UTC.

<details>
<summary>Паспорт файла из Storage API</summary>

```json
{
  "repo" : "myapp-local",
  "path" : "/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "created" : "2026-12-16T10:34:49.467Z",
  "createdBy" : "admin",
  "lastModified" : "2026-12-16T10:34:49.467Z",
  "modifiedBy" : "admin",
  "lastUpdated" : "2026-12-16T10:34:49.508Z",
  "downloadUri" : "http://localhost:8081/artifactory/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz",
  "mimeType" : "application/x-gzip",
  "size" : "213",
  "checksums" : {
    "sha1" : "943f0f5e005ced971b8e4eb9fb63df017d405b9b",
    "md5" : "cfafd2af36d6d8cdd33be00bf26fc502",
    "sha256" : "0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439"
  },
  "originalChecksums" : {
    "sha256" : "0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439"
  },
  "uri" : "http://localhost:8081/artifactory/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz"
}
```

</details>

[Исходный ответ Storage API](results/task12.txt)

## 13. Извлечение SHA-256

[info.sh](task13-pipe/info.sh) форматирует JSON перед поиском, чтобы результат не зависел от переносов строк. Если `checksums` и `originalChecksums` содержат одну сумму, `sort -u` выводит её один раз.

```bash
curl -fsS -u "${ART_USER:-admin}:$PASSWORD" \
  "${ART_URL%/}/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz" \
  | jq -M . | grep '"sha256"' | cut -d'"' -f4 | sort -u
```

```text
0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439
```

## 14. Проверка при загрузке

В [basic.sh](basic.sh) скрипт [checked-upload.sh](task14-checksum/checked-upload.sh) запускается дважды. При первом вызове он вычисляет SHA-256 архива, при втором передаёт `0000` в заголовке `X-Checksum-Sha256`.

```bash
bash task14-checksum/checked-upload.sh
bash task14-checksum/checked-upload.sh 0000
```

| Переданная сумма | HTTP | Результат |
| --- | --- | --- |
| SHA-256 версии 1.0.1 | 201 | Архив принят |
| `0000` | 409 | Запись отклонена |

Повторный запрос к Storage API подтвердил, что сохранилась исходная сумма `f0540133a2a8cbc78ffeced59e0af691c3ee8a7566313fd0db004d50f1cb200f`.

[Оба ответа и повторная сверка](results/task14.txt)

## 15. Поиск по AQL

[Первый запрос](task15-aql/all.aql) ищет все файлы с префиксом `myapp`. [Второй](task15-aql/version.aql) ограничивает поиск путями, начинающимися с нужной версии.

```text
items.find({"repo": "myapp-local", "path": {"$match": "myapp/1.0.0*"}})
```

Оба запроса вернули HTTP 200. Первый нашёл три архива, включая копию из задания 14. Второй вернул один файл — `myapp/1.0.0/myapp-1.0.0.tar.gz`.

[Оба запроса и результаты AQL](results/task15.txt)
