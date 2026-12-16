# JFrog Artifactory

[Условия лабораторной работы](https://github.com/vladoky/artifactory-lab-students)

Приложение состоит из Python-скрипта и файла `VERSION`. В Artifactory каждая версия лежит в своём каталоге. При загрузке, скачивании и переносе между репозиториями проверяется SHA-256.

| Часть | Что проверено |
| --- | --- |
| [ДЗ 1 · task01–task15](HW1.md) | Запуск стенда, публикация двух версий, сверка SHA-256, отказ при неверной сумме и поиск по AQL |
| [ДЗ 2 · pro01–pro10](HW2.md) | Очистка версий, деплой, права доступа, кэш Maven, перенос в prod, пайплайн и GitHub Actions |

[Запуск на Artifactory OSS 7.161.26](https://github.com/spqrty/artifactory-lab/actions/runs/49775370627) · [Сборка в GitHub Actions](https://github.com/spqrty/artifactory-lab/actions/runs/49775101677) · [Логи и скриншоты](results)

## Запуск

Нужны Docker Compose v2, Bash, curl, jq, tar, shasum, unzip и OpenSSL. Команды выполняются из корня проекта в Bash. Порты 8081 и 8082 должны быть свободны. Для повторения используйте отдельную копию проекта, поскольку команды обновляют файлы в `results/`. На Mac с Apple Silicon контейнер Artifactory работает в режиме amd64.

```bash
./stand.sh
```

Скрипт создаёт локальный пароль PostgreSQL в `.env` и ключ `keys/master.key`, запускает оба контейнера и проверяет готовность API и UI. Сохраните оба файла, если планируете вернуться к существующим томам. Откройте [JFrog](http://localhost:8082/ui/), при первом входе смените начальный пароль администратора. В Administration → Repositories создайте Local Repository с типом Generic и ключом `myapp-local`.

```bash
read -rsp 'Пароль admin: ' ART_PASSWORD && echo
export ART_PASSWORD
./basic.sh first
```

В разделе Artifacts откройте файл версии 1.0.0 и вкладку Checksums. Затем выполните два этапа. После первого в дереве видны обе версии. Следующий этап создаёт тестовую папку `1.0.1-checked`.

```bash
./basic.sh release
./basic.sh checks
```

## Дополнительные задания

Начинайте каждый полный прогон на отдельном чистом учебном стенде с базовых заданий. Первый этап удалит тестовую папку `1.0.1-checked` и оставит две старшие числовые версии в `myapp-local/myapp`. Этапы 01–09 образуют одну последовательность. Вывод команд сохраняется в `results/`.

```bash
./pro.sh 01 02 03
```

В Administration → User Management создайте пользователя `developer` и разрешение `myapp-dev`. В нём выберите только `myapp-local` и выдайте пользователю Read и Deploy/Cache. Оставьте Delete/Overwrite выключенным. При выборе Deploy/Cache интерфейс может включить Annotate автоматически.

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

В `pro02-publish/myapp` сохранена версия 1.3.0. Для проверки публикации 1.1.0 выполните `./pro.sh 02`, для 1.2.0 — `./pro.sh 05`. Эти команды сначала обновляют `main.py` и `VERSION`. При прямом запуске `publish.sh` сверяет аргумент с `VERSION` и прекращает работу при несовпадении. Именно так в `pro09` проверяется отказ для версии 9.9.9.

## GitHub Actions

[Workflow publish](.github/workflows/publish.yml) запускается при push в `main` или вручную. Для публикации нужны секреты проекта `ART_URL` (адрес до `/artifactory` включительно), `ART_USER` и `ART_PASSWORD`. Сервер должен быть доступен машине, на которой выполняется сборка. Если все три секрета отсутствуют, выполняется сборка с проверкой архива. При частичной настройке workflow завершается с ошибкой.
