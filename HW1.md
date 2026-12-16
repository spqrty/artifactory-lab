# ДЗ 1. Публикация и проверка артефактов

[К запуску стенда](README.md) · [Условия заданий](https://github.com/vladoky/artifactory-lab-students) · [ДЗ 2](HW2.md)

[Запуск в GitHub Actions](https://github.com/spqrty/artifactory-lab/actions/runs/49775370627) · [Все результаты команд](results)

## 01–02. Запуск и готовность

[Docker Compose](docker-compose.yml) поднимает PostgreSQL 16 и Artifactory OSS. JDBC-адрес указывает на `postgres:5432/artifactory`. Сначала Compose проверяет готовность базы командой `pg_isready`, затем [stand.sh](stand.sh) запрашивает состояние сервисов и код ответа веб-интерфейса.

```bash
docker compose ps
curl -sS -w '\nHTTP %{http_code}\n' http://localhost:8082/router/api/v1/system/health
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://localhost:8082/ui/
```

Оба контейнера получили статус `healthy`. [Полный вывод docker compose ps](results/task01.txt)

| Контейнер | Сервис | Статус | Порты |
| --- | --- | --- | --- |
| artifactory | Artifactory OSS 7.161.26 | Up (healthy) | 8081, 8082 |
| artifactory-postgres | PostgreSQL 16 | Up (healthy) | 5432 в сети Compose |

Маршрутизатор и все девять сервисов вернули `HEALTHY`. [Полный JSON и коды ответа](results/task02.txt)

```text
Health HTTP 200
UI HTTP 200
OK
```

## 03–04. Настройка в интерфейсе

В мастере первого входа я сменил пароль администратора и пропустил настройку прокси. В Administration → Repositories создал `myapp-local` с типом Generic для хранения архивов.

![Главная страница после входа и смены пароля](results/task03.png)

[Подтверждение создания](results/task04.png). На снимке ниже виден `myapp-local` в полном списке после настройки репозиториев для второго ДЗ.

![Список репозиториев, включая myapp-local](results/repositories.png)

## 05–07. Сборка и публикация версии 1.0.0

В ответе `GET /artifactory/api/repositories` скрипт ищет ключ `myapp-local` с типом LOCAL и форматом Generic.

```text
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

[Исходные файлы версии 1.0.0](task06-build-app/myapp) помещаются в корень архива. Так после распаковки можно сразу прочитать `VERSION`.

```bash
cd task06-build-app
tar -czf myapp-1.0.0.tar.gz -C myapp .
tar -tzf myapp-1.0.0.tar.gz
```

```text
./
./VERSION
./main.py
```

[upload.sh](task07-upload/upload.sh) передаёт архив методом PUT в `myapp-local/myapp/1.0.0/`. SHA-256 из ответа совпал с локальной суммой.

Размер файла — 213 байт. SHA-256 — `0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439`.

[Полный ответ сервера](results/task07.txt)

## 08–10. Скачивание и проверка SHA-256

На вкладке Checksums сумма SHA-256 совпала с ответом на PUT. Скрипт [basic.sh](basic.sh) скачал архив по тому же пути, дописал в локальную копию строку и повторно скачал оригинал. Только изменённый файл дал другую сумму.

![Контрольные суммы myapp-1.0.0.tar.gz](results/task08.png)

```text
-rw-r--r-- 1 runner runner 213 Dec 16 10:35 task09-download/myapp-1.0.0.tar.gz
```

```text
Скачанный файл      0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439
Storage API         0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439
После изменения     2fecd51f86e093825959458248b58a0165cf6c939686700ee4dda0b6ebf32c74
Повторная загрузка  0c3d419e638357a069c899315517228b092195352daa8237ce6113d417935439
```

## 11–12. Второй релиз и метаданные

У [версии 1.0.1](task11-new-version/myapp) изменились и `main.py`, и `VERSION`. Номер версии в пути позволяет сохранить оба архива. Для первого файла запрос к Storage API возвращает автора, время создания, размер, URL и контрольные суммы.

![Дерево версий 1.0.0 и 1.0.1](results/task11.png)

Размер файла — 217 байт. SHA-256 — `f0540133a2a8cbc78ffeced59e0af691c3ee8a7566313fd0db004d50f1cb200f`.

[Полный ответ сервера](results/task11.txt)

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

[checked-upload.sh](task14-checksum/checked-upload.sh) отправляет архив сначала с вычисленным значением `X-Checksum-Sha256`, затем с `0000`. Повторный GET к Storage API проверяет, что после отказа сервера сохранилась исходная сумма.

| Переданная сумма | HTTP | Результат |
| --- | --- | --- |
| SHA-256 версии 1.0.1 | 201 | Архив принят |
| `0000` | 409 | Запись отклонена |

После двух запросов на сервере осталась сумма `f0540133a2a8cbc78ffeced59e0af691c3ee8a7566313fd0db004d50f1cb200f`.

[Оба ответа и повторная сверка](results/task14.txt)

## 15. Поиск по AQL

[Первый запрос](task15-aql/all.aql) ищет все файлы с префиксом `myapp`. [Второй](task15-aql/version.aql) ограничивает поиск путями, начинающимися с нужной версии.

```text
items.find({"repo": "myapp-local", "path": {"$match": "myapp/1.0.0*"}})
```

Оба запроса вернули HTTP 200. Первый нашёл три архива, включая копию из задания 14. Второй вернул один файл — `myapp/1.0.0/myapp-1.0.0.tar.gz`.

[Оба запроса и результаты AQL](results/task15.txt)
