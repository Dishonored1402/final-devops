# Final DevOps Project: AWS + Terraform + EKS + CI/CD (GitOps) + Monitoring

Привіт! Це мій фінальний проєкт з курсу DevOps. Головна мета роботи — на практиці пройти весь шлях від «голої» хмари AWS до повністю автоматизованого розгортання Django-застосунку в Kubernetes (Amazon EKS) з налаштованим CI/CD за принципом GitOps, базою даних RDS, моніторингом та автомасштабуванням.

Оскільки всі ці сервіси вперше збиралися разом в одному проєкті, довелося розібратися з великою кількістю нюансів: як правильно пов'язати модулі в Terraform, навіщо потрібен віддалений стейт, чому Kubernetes не запускає всі поди на одній маленькій ноді і як Jenkins може автоматично оновлювати конфігурацію для Argo CD без ручного втручання.

---

## 1. Архітектура проєкту: що тут є і навіщо я це додавав

Уся інфраструктура описана як код (Infrastructure as Code) за допомогою Terraform і розбита на окремі модулі, щоб було зручніше підтримувати та не плутатися в одному величезному файлі:

- Terraform + Remote Backend (`backend.tf`, `modules/s3-backend`):
  Спочатку стейт Terraform зберігається локально, але для нормальної роботи його потрібно виносити у віддалене сховище. Я створив S3-бакет для файлу стану та таблицю DynamoDB для блокування (state locking), щоб під час змін не пошкодити конфігурацію.

- Мережа та безпека (`modules/vpc`):
  Окрема ізольована мережа VPC у регіоні `eu-central-1` з публічними й приватними підмережами, Internet Gateway та таблицями маршрутизації. Це потрібно, щоб база даних і внутрішні сервіси не стирчали просто в інтернет, а трафік контролювався через Security Groups та IAM-ролі.

- Amazon ECR (`modules/ecr`):
  Приватний реєстр Docker-образів усередині AWS. Замість того щоб пушити образи в публічний Docker Hub, Jenkins збирає `django-app` і відправляє його сюди з унікальним тегом збірки (`BUILD_NUMBER`).

- Amazon RDS / Aurora (`modules/rds`):
  Керована база даних для Django-застосунку. Ендпойнт бази передається в змінні середовища Helm-чарту, щоб застосунок міг підключатися до неї (перевірка через `/db/`).

- Amazon EKS (`modules/eks`):
  Керований кластер Kubernetes (`final-eks`) разом із плагіном `aws_ebs_csi_driver`, який дозволяє подам створювати постійні диски (PV/PVC) у AWS — без нього, наприклад, той самий Jenkins чи Prometheus не зможуть нормально зберігати дані.
  Важливий момент, з яким я зіткнувся: на початковій кількості вузлів (`t3.small`) не вистачало пам'яті та ліміту подів на одночасну роботу Jenkins, Argo CD, Prometheus, Grafana та самого застосунку. Після того як я збільшив кількість робочих нод до 4 (`desiredSize=4`), усі сервіси стабільно запустилися й перейшли в стан `Ready` / `Running`.

- Jenkins (`modules/jenkins`, `Django/Jenkinsfile`):
  Це частина CI (Continuous Integration). Я налаштував пайплайн так, щоб Jenkins брав код із гілки `final-project`, збирав Docker-образ за допомогою Kaniko, пушив його в ECR із новим тегом (наприклад, `2`), а потім сам змінював рядок `tag:` у файлі `charts/django-app/values.yaml` і робив коміт назад у GitHub.

- Argo CD (`modules/argo_cd`):
  Це частина CD (Continuous Delivery / GitOps). Замість ручних команд `helm upgrade` я підключив Argo CD до репозиторію `https://github.com/Dishonored1402/final-devops.git` (гілка `final-project`, шлях `charts/django-app`). Argo CD сам бачить новий коміт від Jenkins і приводить кластер у відповідність до Git (`Deployment`, `Service`, `ConfigMap`, `HPA`).

- Моніторинг та автомасштабування (`modules/monitoring`, `charts/django-app/templates/hpa.yaml`):
  Prometheus збирає метрики з кластера й нод, Grafana показує це на дашбордах (для перевірки використовував стандартний дашборд Node Exporter Full, ID `1860`). А `HorizontalPodAutoscaler` слідкує за навантаженням на CPU `django-app`: у спокійному стані працює 2 репліки, при рості навантаження понад 70% Kubernetes автоматично піднімає до 6 реплік.

---

## 2. Як працює весь цикл CI/CD

Схема вийшла така:

    GitHub (гілка final-project)
        -> Jenkins (запуск пайплайну, збірка образу через Kaniko)
        -> AWS ECR (пуш образу django-app:<BUILD_NUMBER>)
        -> Jenkins оновлює charts/django-app/values.yaml і пушить у GitHub
        -> Argo CD бачить зміни в Git і синхронізує Helm-чарт
        -> Amazon EKS (оновлюється Deployment django-app)

У результаті після успішної збірки `#2` у Jenkins образ `django-app:2` потрапив в ECR, `values.yaml` оновився автоматично, а Argo CD показав статуси `Synced` та `Healthy`.

---

## 3. Структура репозиторію

    final-devops/
    ├── main.tf                         # Головний файл, що збирає всі модулі докупи
    ├── backend.tf                      # Налаштування S3 + DynamoDB для стейту
    ├── variables.tf                    # Вхідні змінні
    ├── outputs.tf                      # Загальні виводи ресурсів
    ├── modules/
    │   ├── s3-backend/                 # S3-бакет і таблиця DynamoDB
    │   ├── vpc/                        # VPC, підмережі, маршрути, IGW
    │   ├── ecr/                        # Репозиторій ECR
    │   ├── eks/                        # Кластер EKS і плагін aws_ebs_csi_driver
    │   ├── rds/                        # База даних RDS / Aurora
    │   ├── jenkins/                    # Helm-встановлення Jenkins
    │   ├── argo_cd/                    # Helm-встановлення Argo CD і чарт для Application/Repository
    │   └── monitoring/                 # Helm-встановлення Prometheus і Grafana
    ├── charts/
    │   └── django-app/                 # Helm-чарт мого застосунку
    │       ├── Chart.yaml
    │       ├── values.yaml             # Тег образу (оновлює Jenkins) і змінні
    │       └── templates/
    │           ├── deployment.yaml
    │           ├── service.yaml
    │           ├── configmap.yaml
    │           └── hpa.yaml            # Автомасштабування (min 2, max 6, CPU 70%)
    └── Django/
        ├── app/                        # Код Django-застосунку
        ├── Dockerfile
        ├── Jenkinsfile                 # Опис CI-пайплайну
        └── docker-compose.yaml         # Для локальної перевірки застосунку

---

## 4. Як я розгортав проєкт (покроково)

Що потрібно на комп'ютері:
- Встановлені `aws-cli`, `terraform`, `kubectl`, `helm`, `git`.
- Налаштований доступ до AWS через `aws configure` (регіон `eu-central-1`).

Команди розгортання:
    terraform init
    terraform plan
    terraform apply
    aws eks update-kubeconfig --region eu-central-1 --name final-eks

---

## 5. Як я перевіряв, що все реально працює

Перевірка стану нод, неймспейсів, подів та HPA:
    kubectl get nodes
    kubectl get all -n jenkins
    kubectl get all -n argocd
    kubectl get all -n monitoring
    kubectl get pods,hpa

Оскільки сервіси всередині кластера мають тип `ClusterIP`, для доступу з браузера я використовував `kubectl port-forward` (кожен у своїй вкладці термінала):

- Jenkins (`http://localhost:8080`):
      kubectl port-forward svc/jenkins 8080:8080 -n jenkins

- Argo CD (`https://localhost:8081`, логін `admin`):
      kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo
      kubectl port-forward svc/argocd-server 8081:443 -n argocd

- Grafana (`http://localhost:3000`, джерело `Prometheus`, дашборд Node Exporter Full ID `1860`):
      kubectl port-forward svc/grafana 3000:80 -n monitoring

- Django-застосунок (`http://localhost:8000/` та перевірка БД `http://localhost:8000/db/`):
      kubectl port-forward svc/django-app 8000:80

---

## 6. Труднощі, з якими довелося розібратися

- Нестача ресурсів на нодах EKS: коли одночасно піднімалися Jenkins, Argo CD, Prometheus, Grafana та репліки Django, частина подів не вміщалася. Вирішив масштабуванням node group до 4 нод `t3.small`.
- Синхронізація GitOps: важливо було коректно налаштувати Jenkinsfile (оновлення `values.yaml` саме в гілці `final-project` і пуш через токен) і переконатися, що Argo CD дивиться в ту ж гілку й шлях.
- Доступ через локальні порти: для перевірки всіх сервісів одночасно потрібно тримати окремі `port-forward` тунелі — це нормально для навчального середовища без окремого Ingress/домену.

---

## 7. Важливе нагадування про видалення ресурсів

Після перевірки роботи проєкту потрібно обов'язково прибрати всі створені ресурси в AWS, щоб не йшли зайві нарахування:

    terraform destroy

Важливо пам'ятати: повний `terraform destroy` видаляє також S3-бакет і таблицю DynamoDB, де лежить Terraform state. Тому перед повторним розгортанням із нуля потрібно заново створити backend (або тимчасово повернути локальний стейт у `backend.tf` і виконати `terraform init -migrate-state`).
