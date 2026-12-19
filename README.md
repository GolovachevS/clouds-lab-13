# Практическая работа №13

Головачев Сергей, группа БПМИН231С.

Собирается образ Ubuntu 24.04 ARM64 с Flask, Gunicorn и Nginx. Packer запускает первый Playbook Ansible для установки и настройки приложения. Второй Playbook сам создает ВМ через QEMU, ждет SSH, включает службы и проверяет сайт.

Работа выполняется локально на macOS Apple Silicon с аппаратным ускорением QEMU HVF. ВМ использует 2 vCPU и 2048 МБ ОЗУ. Nginx слушает порт 80 внутри ВМ и передает запросы Gunicorn на `127.0.0.1:8000`. С хоста сайт доступен по **http://127.0.0.1:18080/**, SSH — на `127.0.0.1:12222`.

## Файлы проекта

```text
lab13.pkr.hcl                      шаблон Packer HCL2
ansible/image.yml                  Playbook подготовки образа
ansible/deploy.yml                 создание ВМ, запуск и проверка приложения
ansible/inventory.yml              локальный контроллер и рабочая ВМ
ansible/group_vars/all.yml         путь к образу и параметры ВМ
ansible/roles/image/tasks/main.yml  установка и настройка образа
ansible/roles/image/files/          app.py, Nginx и unit systemd
screenshots/                       скриншоты для README
```

## 1. Подготовка

Установка инструментов:

```bash
brew tap hashicorp/tap
brew install ansible qemu xorriso
brew install hashicorp/tap/packer
```
Создаем локальный SSH-ключ:

```bash
mkdir -p .local
ssh-keygen -t ed25519 -N '' -f .local/lab_ed25519
```

## 2. Сборка образа

```bash
packer init .
packer validate .
packer build .
```

## 3. Создание ВМ и запуск приложения

```bash
ansible-playbook -i ansible/inventory.yml ansible/deploy.yml
```

Переменная `image_path` находится в `ansible/group_vars/all.yml`. Ее можно передать явно:

```bash
ansible-playbook -i ansible/inventory.yml ansible/deploy.yml -e image_path=/absolute/path/to/lab13.qcow2
```

## 4. Проверки

HTTP через Nginx:

```bash
curl -i http://127.0.0.1:18080/
```

Проверка происхождения диска:

```bash
qemu-img info --backing-chain -U .state/vm/disk.qcow2
```

В backing file ожидается путь к `artifacts/lab13/lab13.qcow2`.

Перезагрузка и проверка автозапуска:

```bash
ansible-playbook -i ansible/inventory.yml ansible/deploy.yml -e verify_reboot=true
ansible -i ansible/inventory.yml application -b -m ansible.builtin.command -a "systemctl is-active lab13 nginx"
```

Повторный обычный запуск:

```bash
ansible-playbook -i ansible/inventory.yml ansible/deploy.yml
```

## Выполнение лабораторной работы

Фрагменты выводов сборки и проверок.

### Сборка образа с Ansible provisioner

```text
==> lab13.qemu.ubuntu_arm64: default                    : ok=11   changed=9    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0
Build 'lab13.qemu.ubuntu_arm64' finished after 1 minute 16 seconds.
--> lab13.qemu.ubuntu_arm64: VM files in directory: /Users/svgolovachev/clouds-lab-13/artifacts/lab13
```

### Создание ВМ задачами Ansible

```text
TASK [Show the application and VM identity]
ok: [lab13_app] => {
    "msg": {
        "http_status": 200,
        "image": "/Users/svgolovachev/clouds-lab-13/artifacts/lab13/lab13.qcow2",
        "image_id": "lab13-golovachev-231",
        "url": "http://127.0.0.1:18080/",
        "vm_pid": "14093"
    }
}

PLAY RECAP
lab13_app                  : ok=7    changed=1    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   
localhost                  : ok=10   changed=1    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
```

### HTTP через Nginx

```http
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)
Date: Sat, 19 Dec 2026 20:34:58 GMT
Content-Type: text/html; charset=utf-8
Content-Length: 328
Connection: keep-alive
```

Приложение вернуло страницу с `Sergey Golovachev, группа 231`. Внутри ВМ проверен маркер образа `lab13-golovachev-231`; backing file рабочего диска указывает на `/Users/svgolovachev/clouds-lab-13/artifacts/lab13/lab13.qcow2`.

### Перезагрузка и автозапуск

```text
TASK [Reboot the VM to check autostart] ****************************************
changed: [lab13_app]

TASK [Check services after reboot without restarting them manually] ************
ok: [lab13_app]

PLAY RECAP
lab13_app                  : ok=9    changed=1    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0
localhost                  : ok=4    changed=0    unreachable=0    failed=0    skipped=6    rescued=0    ignored=0
```

После перезагрузки отдельная проверка `systemctl is-active lab13 nginx` вернула:

```text
active
active
```

### Повторный запуск без изменений

```text
PLAY RECAP
lab13_app                  : ok=7    changed=0    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   
localhost                  : ok=4    changed=0    unreachable=0    failed=0    skipped=6    rescued=0    ignored=0   
```

PID процесса QEMU до перезагрузки и после повторного запуска — `14093`. Для лабы работает одна ВМ.

## Скриншоты

Скриншоты выполнения команд и страницы приложения находятся в `screenshots/`.

### Скриншот 1 — сборка образа


![Сборка образа Packer и Ansible provisioner](screenshots/01-build.png)

### Скриншот 2 — запуск приложения в ВМ

Второй Playbook завершился без ошибок: службы запущены, HTTP 200, PID ВМ — `14093`.

![Запуск приложения вторым Playbook](screenshots/02-deploy.png)

### Скриншот 3 — происхождение образа

Nginx возвращает HTTP 200. Backing file рабочего диска указывает на образ Packer `artifacts/lab13/lab13.qcow2`.

![ВМ использует образ Packer](screenshots/03-image.png)

### Скриншот 4 — страница приложения

Страница Flask через Nginx на `127.0.0.1:18080` с именем и группой.

![Flask-приложение через Nginx](screenshots/04-http.png)

### Скриншот 5 — перезагрузка

После перезагрузки обе службы активны, проверка HTTP возвращает 200. Единственное изменение в Playbook — сама перезагрузка.

![Автозапуск после перезагрузки](screenshots/05-reboot.png)

### Скриншот 6 — идемпотентность

Повторный запуск: `changed=0`, `unreachable=0`, `failed=0` для обоих хостов; PID ВМ остался `14093`.

![Повторный запуск без изменений](screenshots/06-idempotence.png)
