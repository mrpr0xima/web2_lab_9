# Лабораторна робота № 4 — Web-2 у PostgreSQL

Навчальна реалізація завдання Access на PostgreSQL 17 Alpine, Docker Compose та DBeaver. Всі дані вигадані. Графічні форми замінені редактором даних і SQL-функціями, макроси — тригером і процедурою, звіти — представленнями.

## 1. Запуск

Підняти PG

```bash
docker compose up -d --wait
```

## 2. Креди та таблиці, створені при запуску після виконання скриптів з init директорії

| Поле | Значення |
|---|---|
| Host | localhost |
| Port | 5433 |
| Database | web2 |
| Username | admin |
| Password | 111111 |

| Таблиця | Призначення |
|---|---|
| persons | Користувачі, персональний код — identity |
| activity | Сфери діяльності |
| countries, cities | Країни і міста |
| age_groups | Сім вікових груп із методички |
| passwords | Пароль користувача |
| platforms | Соціальні платформи |
| my_profiles | Профілі осіб на платформах  |
| blogs, videos, music, photos | Види активності, таблиця має зовнішній ключ на my_profiles |
| mongodb_raw | Необроблені JSON-документи |
| mongodb_person | Перетворені поля користувачів із MongoDB |
| persons_copy | Копія persons, доповнена імпортованими записами |

## 3. Тестові запити 

```sql
-- 1. Довідники
SELECT * FROM persons;
SELECT * FROM cities;
SELECT * FROM my_profiles;
SELECT * FROM videos;

-- 2. Звичайна вибірка з JOIN.
SELECT * FROM v_persons ORDER BY person_id;
SELECT * FROM v_profiles ORDER BY profile_id;

-- 3. Параметричний запит (DBeaver попросить значення country_id, введіть 1).
SELECT city_id, name FROM cities WHERE country_id = :country_id ORDER BY name;

-- 4. Звіти з агрегацією, включно з людьми без активності.
SELECT * FROM v_activity_report ORDER BY total DESC, person_id;
SELECT * FROM v_country_report ORDER BY users_count DESC;
SELECT * FROM v_network_activity ORDER BY person_id, kind;

-- 5. Паролі (формуються тригером під час INSERT)
SELECT * FROM v_passwords ORDER BY person_id;

-- 6. Вхід наявного користувача: пароль першого тестового запису.
SELECT * FROM user_activity('user', 'K1а202');
-- Новий користувач без активності (особа 6).
SELECT * FROM user_activity('user', 'H6а203');
-- Неправильний пароль: 0 рядків.
SELECT * FROM user_activity('user', 'wrong');

-- 7. Реєстрація. При повторі змініть email, щоб уникнути UNIQUE violation.
SELECT * FROM register_person('Романенко','Юлія','Ж','(067) 111-2233',2,1,2,'yuliia@example.com',4);

-- 8. Запит на оновлення: демонстрація без збереження змін.
BEGIN;
UPDATE persons SET mobile_phone='(067) 555-1234' WHERE person_id=1 RETURNING *;
ROLLBACK;

-- 9. Запит на видалення: демонстрація без збереження змін.
BEGIN;
DELETE FROM photos WHERE photo_id=1 RETURNING *;
ROLLBACK;

-- 10. Імпорт MongoDB: первинний імпорт вже виконано при запуску Docker.
SELECT * FROM mongodb_raw;
SELECT * FROM mongodb_person;
SELECT * FROM persons_copy ORDER BY person_id;

CALL import_mongodb_person();
SELECT (SELECT count(*) FROM persons) AS original,
       (SELECT count(*) FROM mongodb_person) AS imported,
       (SELECT count(*) FROM persons_copy) AS after_import;
       
-- 11. Метадані FK: підтвердження реальних зв'язків, а не лише JOIN.
SELECT conrelid::regclass AS source_table, confrelid::regclass AS target_table,
       pg_get_constraintdef(oid) AS definition
FROM pg_constraint WHERE contype='f' ORDER BY 1,2;

```
