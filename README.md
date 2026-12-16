# JFrog Artifactory

[Условия заданий](https://github.com/vladoky/artifactory-lab-students)

Приложение состоит из Python-скрипта и файла `VERSION`. В Artifactory каждая версия лежит в своём каталоге. При загрузке, скачивании и переносе между репозиториями проверяется SHA-256.

## Запуск

Нужны Docker Compose v2, Bash, curl, jq, tar, shasum, unzip и OpenSSL. Для обновления отчётов нужен Python 3.9 или новее. Команды выполняются из корня проекта в Bash. Для первого запуска выделите порты 8081 и 8082. На Mac с Apple Silicon контейнер Artifactory работает в режиме amd64.

```bash
./stand.sh
```

Скрипт создаёт локальный пароль PostgreSQL в `.env` и ключ `keys/master.key`, запускает оба контейнера и проверяет готовность API и UI. Сохраните оба файла, если планируете вернуться к существующим томам. Откройте [JFrog](http://localhost:8082/ui/), при первом входе смените начальный пароль администратора. В Administration → Repositories создайте Local Repository с типом Generic и ключом `myapp-local`.

```bash
read -rsp 'Пароль admin: ' ART_PASSWORD && echo
export ART_PASSWORD
./basic.sh first
```

В разделе Artifacts откройте файл версии 1.0.0 и вкладку Checksums. Затем выполните два этапа. После первого можно увидеть в дереве обе версии до создания тестовой папки `1.0.1-checked`.

```bash
./basic.sh release
./basic.sh checks
```

## Дополнительные задания

Начинайте каждый полный прогон на отдельном чистом учебном стенде с базовых заданий. Первый этап удалит тестовую папку `1.0.1-checked` и оставит две старшие числовые версии в `myapp-local/myapp`. Этапы 01–09 образуют одну последовательность. Вывод команд сохраняется в `results/`.

```bash
./pro.sh 01 02 03
```

В Administration → User Management создайте пользователя `developer` и разрешение `myapp-dev`. В нём выберите только `myapp-local` и выдайте пользователю Read и Deploy/Cache. Оставьте Delete/Overwrite выключенным.

```bash
read -rsp 'Пароль developer: ' DEV_PASSWORD && echo
export DEV_PASSWORD
./pro.sh 04 05
unset DEV_PASSWORD
```

Создайте следующие репозитории в разделе Administration → Repositories.

| Ключ | Вид | Тип | Настройка |
| --- | --- | --- | --- |
| `maven-central` | Remote | Maven | `https://repo1.maven.org/maven2` |
| `myapp-all` | Virtual | Maven | Включить `maven-central` |
| `myapp-dev-local` | Local | Generic | Исходный архив |
| `myapp-prod-local` | Local | Generic | Проверенная копия |

```bash
./pro.sh 06 07 08 09
unset ART_PASSWORD
docker compose down
```

Для отдельного запуска `publish.sh` аргумент должен совпадать с `pro02-publish/myapp/VERSION`. Скрипт деплоя выбирает последнюю версию по числам, например 1.0.10 идёт после 1.0.9.



## GitHub Actions

[Workflow publish](.github/workflows/publish.yml) запускается при push в `main` или вручную. Для публикации нужны секреты проекта `ART_URL` (адрес до `/artifactory` включительно), `ART_USER` и `ART_PASSWORD`. Сервер должен быть доступен с runner. Если все три секрета отсутствуют, выполняется сборка с проверкой архива. При частичной настройке workflow завершается с ошибкой.
