# kubernetes-templating

Helm-чарт `homework-app/` упаковывает nginx-приложение из домашнего задания по *kubernetes-controllers*
(init-контейнер скачивает `index.html`, а nginx раздаёт его на порту 8000) и добавляет
[bitnami/redis](https://github.com/bitnami/charts/tree/main/bitnami/redis) в качестве зависимости.

## Установка

```bash
cd kubernetes-templating/homework-app
helm dependency build            # загружает redis из Chart.lock в charts/
helm upgrade --install hw . -n homework --create-namespace
```

После установки `NOTES.txt` выводит адрес (хост ingress или команду для NodePort, LoadBalancer либо port-forward — в зависимости от настроек).

## Полезные переопределения

| Что | Пример |
|------|---------|
| количество реплик | `--set replicaCount=2` |
| репозиторий / тег образа (отдельные параметры) | `--set app.image.repository=nginx --set app.image.tag=1.28` |
| имена контейнеров | `--set app.containerName=web --set init.containerName=fetch` |
| порт | `--set app.port=8080 --set service.port=80` |
| имя хоста | `--set ingress.hosts[0].host=myapp.local` |
| отключить пробы | `--set probes.liveness.enabled=false --set probes.readiness.enabled=false` |
| без ingress, NodePort | `--set ingress.enabled=false --set service.type=NodePort` |
| имена объектов | `--set fullnameOverride=my-app` |
| привязка к узлу, как в предыдущих ДЗ | `--set nodeSelector.homework=true` |
| убрать зависимость Redis | `--set redis.enabled=false` |

Приложение получает подключение к Redis через переменные `REDIS_HOST`, `REDIS_PORT` и `REDIS_PASSWORD` (пароль берётся из Secret чарта Redis).

## Именование / метки

* Объекты называются `<release>-<chart>` (ограничение в 63 символа; поддерживаются `nameOverride` и `fullnameOverride`) и не привязаны жёстко к пространству имён. Используйте `-n`.
* Рекомендуемые метки: `app.kubernetes.io/{name,instance,version,managed-by}` и `helm.sh/chart`.
  Селекторы используют только стабильные метки `name` и `instance`.
* Конфигурация nginx хранится в ConfigMap. Аннотация с контрольной суммой перезапускает поды при изменении конфигурации.

# Kafka через helmfile (`kafka/`)

```bash
cd kubernetes-templating/kafka
helmfile sync                # оба релиза
helmfile -l env=dev sync     # или только один
```

| | prod | dev |
|---|---|---|
| пространство имён | `prod` | `dev` |
| чарт | bitnami/kafka 25.3.5 | bitnami/kafka 32.4.3 (последняя версия) |
| Kafka | 3.5.2 (`bitnamilegacy/kafka:3.5.2-debian-12-r30`) | 4.0.0 (`bitnamilegacy/kafka:4.0.0-debian-12-r10`) |
| брокеры | 5 (`kafka-broker-0..4`) + 3 KRaft-контроллера | 1 (совмещённый контроллер+брокер) |
| клиент / inter-broker | SASL_PLAINTEXT (PLAIN) | PLAINTEXT, без аутентификации, `allow.everyone.if.no.acl.found=true` |

Примечания:
* Ни один чарт Bitnami не поставлялся с Kafka 3.5.2 (в 25.3.x была 3.5.1, а 26.0.0 сразу перешла на 3.6.0), поэтому в prod используется
  последний чарт ветки 3.5.x с тегом образа, закреплённым на 3.5.2.
* В 2025 году Bitnami прекратила публиковать версионированные образы в `docker.io/bitnami`. Оба релиза используют
  образы из `docker.io/bitnamilegacy` (Kafka 4.0.0 — самая новая версия там).
* Пароль prod-клиента находится в Secret `kafka-user-passwords` (пользователь `user1`):
  `kubectl -n prod get secret kafka-user-passwords -o jsonpath='{.data.client-passwords}' | base64 -d`

Проверка:
```bash
kubectl -n prod exec kafka-broker-0 -- ls /opt/bitnami/kafka/libs | grep '^kafka_'          # kafka_2.12-3.5.2.jar
kubectl -n prod exec kafka-broker-0 -- grep security.protocol.map /opt/bitnami/kafka/config/server.properties
kubectl -n dev  exec kafka-controller-0 -- kafka-topics.sh --bootstrap-server kafka.dev.svc:9092 --list
```
