
SET TIME ZONE 'UTC';


-- Завдання 3. Матеріалізоване представлення

-- Дашборд маркетингу з кількістю подій за джерелами
-- відкривають десятки разів на день, і щоразу база перераховує весь журнал,
-- тож збережіть готовий результат.

-- Створіть у 03_materialized_views.sql матеріалізоване представлення source_stats_mv
-- над events_flat з колонками:
-- source — без змін;
-- events_cnt — кількість подій кожного джерела.

-- Виконайте з EXPLAIN ANALYZE запит до events_flat із завдання 1,
-- а потім запит, який повертає source і events_cnt з source_stats_mv у тому самому порядку.
-- Під кожним планом запишіть у коментарі його Execution Time,
-- а під другим ще й який запит виконався швидше: до events_flat чи до source_stats_mv.

-- Створення матеріалізованого представлення
create materialized view source_stats_mv AS 
select
    source,
    count(*) as events_cnt 
from events_flat
group by source;

-- Запит до базового представлення events_flat:
explain analyze
select
    source, count(*) as events_cnt
from events_flat
group by source
order by events_cnt desc;

-- Коментар: час виконання запиту 38..40 мс

-- Запит до матеріалізованого представлення:
explain analyze
select source, events_cnt 
from source_stats_mv
order by events_cnt desc;

-- Коментар: час виконання запиту близько 50 мкс, в 1000 разів швидше 


-- Завдання 4. Застарілі дані

-- Магазин запустив рекламу в TikTok,
-- і маркетинг хоче бачити нове джерело на дашборді.

-- Додайте в 03_materialized_views.sql вставку перших подій з TikTok без змін:
INSERT INTO site_events (event_id, user_id, event_type, event_time, product_id, properties)
VALUES (500001, 1234, 'page_view',   '2026-01-05 10:00', 15, '{"source": "tiktok", "campaign": "launch"}'),
       (500002, 1234, 'add_to_cart', '2026-01-05 10:02', 15, '{"source": "tiktok", "campaign": "launch"}'),
       (500003, 1234, 'checkout',    '2026-01-05 10:05', 15, '{"source": "tiktok", "campaign": "launch"}');

-- Напишіть два запити, які повертають source і events_cnt для джерела tiktok:
-- перший — до events_flat,
-- другий — до source_stats_mv.
-- Під кожним запитом запишіть у коментарі, чи є в результаті рядок tiktok: так чи ні.

-- Запит до базового представлення events_flat:
select 
    source, count(*) as events_cnt
from events_flat
where source = 'tiktok'
group by source;

-- Коментар: рядок tiktok є в результаті запиту до events_flat

-- Запит до матеріалізованого представлення source_stats_mv:
select source, events_cnt
from source_stats_mv
where source = 'tiktok';

-- Коментар: рядок tiktok відсутній в результаті запиту до source_stats_mv

-- Оновіть source_stats_mv повним перерахунком і ще раз виконайте запит до source_stats_mv.
-- У коментарі під ним запишіть, чи є в результаті рядок tiktok: так чи ні.

refresh materialized view source_stats_mv;

select source, events_cnt
from source_stats_mv
where source = 'tiktok';

-- Коментар: після оновлення матеріалізового представлення рядок 'tiktok' присутній в результаті запиту


-- Завдання 5. Оновлення без блокування читання

-- Завдання 5.1. Унікальний індекс

-- Дашборд читають протягом усього дня,
-- тому оновлення source_stats_mv не має зупиняти запити користувачів.

-- Запустіть у 03_materialized_views.sql оновлення source_stats_mv,
-- під час якого читання не блокується.
-- Команда завершиться помилкою cannot refresh materialized view … concurrently: залиште її у файлі.

refresh materialized view CONCURRENTLY source_stats_mv;
-- Error: cannot refresh materialized view "public.source_stats_mv" concurrently

-- Створіть унікальний індекс source_stats_mv_key на колонці source матеріалізованого представлення source_stats_mv.
CREATE UNIQUE INDEX source_stats_mv_key ON source_stats_mv (source);


-- Завдання 5.2. Нове джерело без зупинки дашборда

-- Наступного дня магазин запустив рекламу в Instagram,
-- і дашборд має показати нове джерело, не зупиняючи читання.

-- Додайте в 03_materialized_views.sql вставку події з Instagram без змін:
INSERT INTO site_events (event_id, user_id, event_type, event_time, product_id, properties)
VALUES (500004, 2001, 'page_view', '2026-01-06 18:30', 42, '{"source": "instagram", "campaign": "launch"}');

-- Знову запустіть оновлення source_stats_mv без блокування читання;
-- тепер воно має пройти без помилок.
refresh materialized view concurrently source_stats_mv;

-- Напишіть запит, який повертає source і events_cnt з source_stats_mv. Відсортуйте за source.
select
    source,
    events_cnt
from source_stats_mv
order by source;

-- Коментар: результат налічує 6 рядків, джерела instagram та tiktok існують
